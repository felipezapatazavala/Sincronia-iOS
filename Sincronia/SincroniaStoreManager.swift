import Foundation
import StoreKit
import SwiftUI

// MARK: - Resultados y Modelos de Suscripción StoreKit 2
enum ResultadoCompraStoreKit {
    case exito
    case cancelada
    case pendiente
    case productoNoDisponible(String)
    case fallida(String)
}

enum SincroniaProductoID {
    static let mensual = "com.felipe.consulta360.pro.mensual"
    static let semestral = "com.felipe.consulta360.pro.semestral"
    static let anual = "com.felipe.consulta360.pro.anual"
    static let todos: [String] = [anual, semestral, mensual]
}

// MARK: - Gestor Oficial de Suscripciones (StoreKit 2)
@MainActor
final class SincroniaStoreManager: ObservableObject {
    static let shared = SincroniaStoreManager()
    nonisolated static let keyUsuarioPro = "es_usuario_pro"
    nonisolated static let keyDebugSimularPro = "debug_simular_pro"

    @Published private(set) var productosPorID: [String: Product] = [:]
    @Published private(set) var elegibleOfertaIntroPorID: [String: Bool] = [:]
    @Published private(set) var cargandoProductos = false
    @Published private(set) var procesandoOperacion = false
    @Published private(set) var esUsuarioPro = false
    @Published private(set) var planActivoID: String?
    @Published private(set) var fechaRenovacionActual: Date?
    @Published private(set) var transaccionesJWSActivas: [String] = []
    @Published private(set) var errorTienda: String?
    @Published private(set) var revisionCupoBoletas = 0
    @Published private(set) var cloudAccountEsPro = false

    private var storeKitTienePro = false
    private var demoModeProActivo = false

    var tieneSuscripcionAppStoreActiva: Bool {
        storeKitTienePro
    }

    var estaSimulandoProDebug: Bool {
        #if DEBUG
        return !ProcessInfo.processInfo.arguments.contains("--demo-free")
            && UserDefaults.standard.bool(forKey: Self.keyDebugSimularPro)
        #else
        return false
        #endif
    }
    private var listenerTask: Task<Void, Never>?
    private var yaPreparado = false

    private init() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--demo-pro") {
            UserDefaults.standard.set(true, forKey: Self.keyDebugSimularPro)
        } else if ProcessInfo.processInfo.arguments.contains("--demo-free") {
            UserDefaults.standard.set(false, forKey: Self.keyDebugSimularPro)
        }
        let sim = UserDefaults.standard.bool(forKey: Self.keyDebugSimularPro)
        self.esUsuarioPro = sim
        UserDefaults.standard.set(sim, forKey: Self.keyUsuarioPro)
        #else
        self.esUsuarioPro = false
        UserDefaults.standard.set(false, forKey: Self.keyUsuarioPro)
        #endif

        listenerTask = iniciarEscuchaTransacciones()
    }

    deinit {
        listenerTask?.cancel()
    }

    /// Inicializa catálogo y valida entitlements vigentes al abrir la app.
    func prepararTienda() async {
        if !yaPreparado {
            yaPreparado = true
            await cargarProductos()
        }
        await actualizarEntitlements()
    }

    func cargarProductos() async {
        guard !cargandoProductos else { return }
        cargandoProductos = true
        errorTienda = nil
        defer { cargandoProductos = false }

        do {
            let productos = try await Product.products(for: SincroniaProductoID.todos)
            var mapa: [String: Product] = [:]
            var elegibles: [String: Bool] = [:]
            for producto in productos {
                mapa[producto.id] = producto
                if let sub = producto.subscription, sub.introductoryOffer != nil {
                    elegibles[producto.id] = await sub.isEligibleForIntroOffer
                }
            }
            productosPorID = mapa
            elegibleOfertaIntroPorID = elegibles
            #if DEBUG
            let resumen = productos.map { "\($0.id)=\($0.displayPrice)" }.joined(separator: ", ")
            print("[StoreKit] Productos cargados (\(productos.count)): \(resumen)")
            #endif
        } catch {
            errorTienda = "No se pudo conectar con App Store: \(error.localizedDescription)"
        }
    }

    func producto(paraID id: String) -> Product? {
        productosPorID[id]
    }

    func ofertaIntroElegible(paraID id: String) -> Product.SubscriptionOffer? {
        guard elegibleOfertaIntroPorID[id] == true,
              let offer = productosPorID[id]?.subscription?.introductoryOffer else {
            return nil
        }
        return offer
    }

    static func descripcionPeriodo(_ period: Product.SubscriptionPeriod) -> String {
        let val = period.value
        switch period.unit {
        case .day: return val == 1 ? "día" : "\(val) días"
        case .week: return val == 1 ? "semana" : "\(val) semanas"
        case .month: return val == 1 ? "mes" : "\(val) meses"
        case .year: return val == 1 ? "año" : "\(val) años"
        @unknown default: return "\(val) período(s)"
        }
    }

    func textoResumenOfertaIntro(paraID id: String) -> String? {
        guard let offer = ofertaIntroElegible(paraID: id) else { return nil }
        let totalCiclos = max(1, offer.periodCount)
        let mesesTotales = offer.period.value * totalCiclos
        switch offer.paymentMode {
        case .freeTrial:
            return "Prueba gratis por \(Self.descripcionPeriodo(offer.period))"
        case .payAsYouGo:
            if offer.period.unit == .month && offer.period.value == 1 && totalCiclos > 1 {
                return "Oferta: \(offer.displayPrice)/mes los primeros \(mesesTotales) meses"
            }
            return "Oferta: \(offer.displayPrice) / \(Self.descripcionPeriodo(offer.period)) (\(totalCiclos)x)"
        case .payUpFront:
            if id == SincroniaProductoID.semestral, let prod = producto(paraID: id) {
                let eq = (offer.price / Decimal(6)).formatted(prod.priceFormatStyle)
                return "Oferta 6 meses: \(offer.displayPrice) (\(eq)/mes)"
            }
            return "Oferta inicial: \(offer.displayPrice) por \(Self.descripcionPeriodo(offer.period))"
        default:
            return "Oferta de lanzamiento: \(offer.displayPrice)"
        }
    }

    var textoSubtituloPreciosCorto: String {
        let pMensual = producto(paraID: SincroniaProductoID.mensual)?.displayPrice ?? "$14.990"
        let pSemestral = ofertaIntroElegible(paraID: SincroniaProductoID.semestral)?.displayPrice
            ?? "$54.990"
        let pAnual = producto(paraID: SincroniaProductoID.anual)?.displayPrice ?? "$149.990"
        if let intro = ofertaIntroElegible(paraID: SincroniaProductoID.mensual),
           intro.paymentMode == .payAsYouGo {
            let ciclos = max(1, intro.periodCount) * intro.period.value
            return "30 días $0 • Luego \(intro.displayPrice)/mes x \(ciclos)m • 6m \(pSemestral) • Anual \(pAnual)"
        }
        return "30 días $0 • Luego $9.990/mes x 6m (normal \(pMensual)) • 6m \(pSemestral)"
    }

    var tituloBannerDesdeMensual: String {
        if let intro = ofertaIntroElegible(paraID: SincroniaProductoID.mensual),
           intro.paymentMode == .payAsYouGo {
            return "30 días gratis · Luego \(intro.displayPrice)/mes"
        }
        return "30 días gratis · Luego $9.990/mes"
    }

    var subtituloBannerPlanes: String {
        let pSemestral = ofertaIntroElegible(paraID: SincroniaProductoID.semestral)?.displayPrice
            ?? "$54.990"
        let reg = producto(paraID: SincroniaProductoID.mensual)?.displayPrice ?? "$14.990"
        return "Luego 6m a $9.990/mes (normal \(reg)) o 6 meses \(pSemestral)"
    }

    func comprar(productID: String) async -> ResultadoCompraStoreKit {
        guard !procesandoOperacion else { return .cancelada }
        procesandoOperacion = true
        defer { procesandoOperacion = false }

        if productosPorID[productID] == nil {
            await cargarProductos()
        }

        guard let producto = productosPorID[productID] else {
            #if DEBUG
            return .productoNoDisponible(
                "Aún no se cargaron los planes desde App Store Connect (\(productID)). Verifica 'SincroniaProducts.storekit' en Edit Scheme → Run → Options → StoreKit Configuration."
            )
            #else
            return .productoNoDisponible(
                "No pudimos cargar los planes de Sincronía PRO desde App Store en este momento. Verifica tu conexión a internet e intenta nuevamente."
            )
            #endif
        }

        do {
            let resultado = try await producto.purchase()
            switch resultado {
            case .success(let verificacion):
                let transaccion = try verificarTransaccion(verificacion)
                await transaccion.finish()
                await actualizarEntitlements()
                return .exito

            case .userCancelled:
                return .cancelada

            case .pending:
                return .pendiente

            @unknown default:
                return .fallida("La compra devolvió un estado no reconocido por el dispositivo.")
            }
        } catch {
            return .fallida("No se pudo completar la suscripción: \(error.localizedDescription)")
        }
    }

    /// Sincroniza compras previas del Apple ID del usuario mediante StoreKit 2 (`AppStore.sync()`).
    func restaurarCompras() async throws -> Bool {
        guard !procesandoOperacion else { return esUsuarioPro }
        procesandoOperacion = true
        defer { procesandoOperacion = false }

        try await AppStore.sync()
        await actualizarEntitlements()
        return esUsuarioPro
    }

    /// Recalcula el estado PRO verificando criptográficamente `Transaction.currentEntitlements`.
    func actualizarEntitlements() async {
        var mejorTransaccion: StoreKit.Transaction?
        var jwsActivos: [String] = []

        for await resultado in StoreKit.Transaction.currentEntitlements {
            guard let transaccion = try? verificarTransaccion(resultado) else {
                continue
            }
            guard SincroniaProductoID.todos.contains(transaccion.productID),
                  transaccion.revocationDate == nil else {
                continue
            }
            if let expiracion = transaccion.expirationDate, expiracion <= Date() {
                continue
            }

            jwsActivos.append(resultado.jwsRepresentation)

            if let actual = mejorTransaccion {
                let expActual = actual.expirationDate ?? .distantFuture
                let expNueva = transaccion.expirationDate ?? .distantFuture
                let prioActual = prioridadPlan(actual.productID)
                let prioNueva = prioridadPlan(transaccion.productID)
                if prioNueva > prioActual || (prioNueva == prioActual && expNueva > expActual) {
                    mejorTransaccion = transaccion
                }
            } else {
                mejorTransaccion = transaccion
            }
        }

        let jwsCambio = transaccionesJWSActivas != jwsActivos
        transaccionesJWSActivas = jwsActivos
        planActivoID = mejorTransaccion?.productID
        fechaRenovacionActual = mejorTransaccion?.expirationDate
        storeKitTienePro = (mejorTransaccion != nil)

        recalcularEstadoPro(jwsCambio: jwsCambio)

        let cloudDesincronizado = SincroniaCloudManager.shared.estaAutenticado
            && !jwsActivos.isEmpty
            && SincroniaCloudManager.shared.planCuenta != "pro"
        if !jwsActivos.isEmpty && (jwsCambio || cloudDesincronizado) {
            await SincroniaCloudManager.shared.sincronizarSuscripcionAppleSoloSiAutenticado()
        }
    }

    func actualizarEstadoProCuentaNube(_ activo: Bool) {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--demo-free") {
            cloudAccountEsPro = false
            recalcularEstadoPro(jwsCambio: false)
            return
        }
        #endif
        guard cloudAccountEsPro != activo else { return }
        cloudAccountEsPro = activo
        recalcularEstadoPro(jwsCambio: false)
    }

    func actualizarEstadoProModoDemo(_ activo: Bool) {
        guard demoModeProActivo != activo else { return }
        demoModeProActivo = activo
        recalcularEstadoPro(jwsCambio: false)
    }

    private func recalcularEstadoPro(jwsCambio: Bool) {
        #if DEBUG
        let demoFree = ProcessInfo.processInfo.arguments.contains("--demo-free")
        let simulado = !demoFree && UserDefaults.standard.bool(forKey: Self.keyDebugSimularPro)
        let proActivo = demoModeProActivo || (!demoFree && (storeKitTienePro || simulado || cloudAccountEsPro))
        #else
        let proActivo = demoModeProActivo || storeKitTienePro || cloudAccountEsPro
        #endif

        let estadoCambio = esUsuarioPro != proActivo || jwsCambio
        esUsuarioPro = proActivo
        UserDefaults.standard.set(proActivo, forKey: Self.keyUsuarioPro)

        if estadoCambio {
            SincroniaBHEService.shared.invalidarSesion()
        }
    }

    var planEfectivo: PlanEfectivoCuenta {
        let diasTrial = SincroniaCloudManager.shared.esEnPruebaGratuita
            ? SincroniaCloudManager.shared.diasRestantesPruebaGratuita
            : nil
        let cloudPlan = SincroniaCloudManager.shared.estaAutenticado
            ? (SincroniaCloudManager.shared.esEnPruebaGratuita ? "trial" : SincroniaCloudManager.shared.planCuenta)
            : nil
        #if DEBUG
        let simDebug = estaSimulandoProDebug
        #else
        let simDebug = false
        #endif
        return PlanEfectivoCuenta.resolver(
            storeKitTienePro: storeKitTienePro,
            planActivoID: planActivoID,
            cloudPlanRaw: cloudPlan,
            diasRestantesTrial: diasTrial,
            demoActivo: demoModeProActivo || SincroniaDemoManager.shared.modoDemoActivo,
            simulacionDebugActiva: simDebug
        )
    }

    func notificarCambioCupo() {
        revisionCupoBoletas &+= 1
    }

    #if DEBUG
    func definirSimulacionDebug(_ activo: Bool) async {
        UserDefaults.standard.set(activo, forKey: Self.keyDebugSimularPro)
        await actualizarEntitlements()
    }
    #endif

    // MARK: - Helpers Privados de Verificación
    private func iniciarEscuchaTransacciones() -> Task<Void, Never> {
        Task { [weak self] in
            for await resultado in StoreKit.Transaction.updates {
                guard let self else { break }
                if let transaccion = try? self.verificarTransaccion(resultado) {
                    await transaccion.finish()
                    await self.actualizarEntitlements()
                }
            }
        }
    }

    private func prioridadPlan(_ productID: String) -> Int {
        switch productID {
        case SincroniaProductoID.anual: return 3
        case SincroniaProductoID.semestral: return 2
        case SincroniaProductoID.mensual: return 1
        default: return 0
        }
    }

    private func verificarTransaccion<T>(_ resultado: VerificationResult<T>) throws -> T {
        switch resultado {
        case .verified(let elemento):
            return elemento
        case .unverified(_, let error):
            throw error
        }
    }
}
