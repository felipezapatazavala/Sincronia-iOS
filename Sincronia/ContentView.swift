import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import Charts
import PhotosUI
import UserNotifications
import StoreKit

// MARK: - Sistema de Diseño Visual "Sincronía Brand" (Violeta, Púrpura & Coral)
enum TemaSalud {
    /// Violeta Sincronía (#8525DE claro / #A855F7 oscuro): color insignia inspirado en el ícono de la app
    static let primario = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.66, green: 0.33, blue: 0.97, alpha: 1.0)
            : UIColor(red: 0.52, green: 0.15, blue: 0.87, alpha: 1.0)
    })
    /// Coral Sincronía (#F06060 claro / #FF6B72 oscuro): acento cálido tomado de los bloques de calendario del logo
    static let secundario = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.98, green: 0.44, blue: 0.48, alpha: 1.0)
            : UIColor(red: 0.94, green: 0.38, blue: 0.40, alpha: 1.0)
    })
    /// Magenta transición (#B040D0 claro / #C067E6 oscuro): puente cromático del lazo infinito de Sincronía
    static let magenta = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.75, green: 0.40, blue: 0.90, alpha: 1.0)
            : UIColor(red: 0.69, green: 0.25, blue: 0.82, alpha: 1.0)
    })
    /// Púrpura Sincronía (#6B21A8 claro / #9E4DF7 oscuro): telemedicina, analítica y badges PRO
    static let indigo = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.62, green: 0.30, blue: 0.97, alpha: 1.0)
            : UIColor(red: 0.42, green: 0.13, blue: 0.66, alpha: 1.0)
    })
    /// Alias informativo alineado al Púrpura Sincronía
    static let info = indigo
    /// Azul Zafiro (#1D4ED8 claro / #60A5FA oscuro): sesiones pagadas con boleta SII pendiente
    static let pagadoSinBoleta = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.38, green: 0.65, blue: 0.98, alpha: 1.0)
            : UIColor(red: 0.11, green: 0.35, blue: 0.85, alpha: 1.0)
    })
    /// Menta Esmeralda (#059669 claro / #34D399 oscuro): ingresos confirmados, citas realizadas y boletas timbradas
    static let exito = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.20, green: 0.83, blue: 0.60, alpha: 1.0)
            : UIColor(red: 0.04, green: 0.62, blue: 0.43, alpha: 1.0)
    })
    /// Ámbar Dorado (#D97706 claro / #FBBF24 oscuro): pendientes de cobro y retención tributaria SII
    static let advertencia = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.98, green: 0.75, blue: 0.14, alpha: 1.0)
            : UIColor(red: 0.85, green: 0.48, blue: 0.02, alpha: 1.0)
    })
    /// Carmesí Clínico (#E11D48 claro / #FB7185 oscuro): alertas críticas y anulaciones
    static let alerta = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.98, green: 0.44, blue: 0.52, alpha: 1.0)
            : UIColor(red: 0.88, green: 0.11, blue: 0.28, alpha: 1.0)
    })

    static let fondoSuave = Color(uiColor: .systemGroupedBackground)
    static let tarjeta = Color(uiColor: .secondarySystemGroupedBackground)

    static let gradienteSalud = LinearGradient(
        colors: [
            Color(red: 0.52, green: 0.15, blue: 0.87),
            Color(red: 0.69, green: 0.25, blue: 0.82),
            Color(red: 0.94, green: 0.38, blue: 0.40)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let gradientePro = LinearGradient(
        colors: [
            Color(red: 0.28, green: 0.06, blue: 0.48),
            Color(red: 0.52, green: 0.15, blue: 0.87),
            Color(red: 0.85, green: 0.27, blue: 0.58)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

enum TipoContribuyenteSII: String, CaseIterable, Identifiable {
    case personaNatural = "persona_natural"
    case sociedadProfesionales = "sociedad_profesionales"
    case empresaPrimeraCat = "empresa_primera_cat"

    var id: String { rawValue }

    var titulo: String {
        switch self {
        case .personaNatural: return "Persona Natural (BHE)"
        case .sociedadProfesionales: return "Sociedad de Profesionales (BHE)"
        case .empresaPrimeraCat: return "Empresa 1ª Cat. (e-Boleta SII)"
        }
    }
}

enum RegimenBoletaSII: String, CaseIterable, Identifiable {
    case emisor = "emisor"
    case receptor = "receptor"
    case sinRetencion = "sin_retencion"
    case eboletaExenta = "eboleta_exenta"
    case eboletaAfecta = "eboleta_afecta"

    var id: String { rawValue }

    var tipoDocumentoAPI: String {
        switch self {
        case .eboletaExenta: return "eboleta_exenta"
        case .eboletaAfecta: return "eboleta_afecta"
        case .emisor, .receptor, .sinRetencion: return "bhe"
        }
    }

    var tipoRetencionAPI: String {
        switch self {
        case .emisor: return "emisor"
        case .receptor: return "receptor"
        case .sinRetencion, .eboletaExenta, .eboletaAfecta: return "sin_retencion"
        }
    }

    var esEBoleta: Bool { self == .eboletaExenta || self == .eboletaAfecta }

    var titulo: String {
        switch self {
        case .emisor: return "BHE · Retiene Emisor (15,25% PPM)"
        case .receptor: return "BHE · Retiene Receptor (15,25%)"
        case .sinRetencion: return "BHE · Sin Retención (Sociedad 0%)"
        case .eboletaExenta: return "e-Boleta Exenta IVA (DTE 41)"
        case .eboletaAfecta: return "e-Boleta Afecta 19% IVA (DTE 39)"
        }
    }
}

// MARK: - Calculadora Tributaria de Boletas (BHE 2ª Cat. y e-Boleta 1ª Cat.)
struct CalculadoraHonorarios {
    // Tasa legal de retención BHE en Chile para el año tributario 2026: 15.25%
    static let tasaRetencion2026: Double = 0.1525
    static let tasaIVA: Double = 0.19
    
    /// El monto cobrado al paciente corresponde al Total del documento.
    static func calcularRetencion(desdeBruto bruto: Int) -> Int {
        guard bruto > 0 else { return 0 }
        return Int(round(Double(bruto) * tasaRetencion2026))
    }
    
    static func calcularLiquido(desdeBruto bruto: Int) -> Int {
        guard bruto > 0 else { return 0 }
        return max(0, bruto - calcularRetencion(desdeBruto: bruto))
    }

    static func calcularDesglose(
        desdeBruto bruto: Int,
        tipoDocumento: String,
        tipoRetencion: String
    ) -> (bruto: Int, retencion: Int, liquido: Int, neto: Int, iva: Int) {
        guard bruto > 0 else { return (0, 0, 0, 0, 0) }
        let doc = tipoDocumento.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let retModo = tipoRetencion.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if doc == "eboleta_exenta" {
            return (bruto, 0, bruto, bruto, 0)
        }
        if doc == "eboleta_afecta" {
            let neto = Int(round(Double(bruto) / (1.0 + tasaIVA)))
            let iva = max(0, bruto - neto)
            return (bruto, 0, bruto, neto, iva)
        }
        if retModo == "sin_retencion" {
            return (bruto, 0, bruto, bruto, 0)
        }
        let ret = calcularRetencion(desdeBruto: bruto)
        return (bruto, ret, max(0, bruto - ret), bruto, 0)
    }
}

// MARK: - Gestor Centralizado de Boletas SII (Exclusivo PRO / Prueba inicial 30 días)
@MainActor
enum GestorBoletas {
    static let cupoMensualGratuito = 0
    static let cupoAnulacionesGratuitas = 0

    private static var periodoMesActual: String {
        let df = DateFormatter()
        df.calendar = Calendar(identifier: .gregorian)
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone(identifier: "America/Santiago") ?? .current
        df.dateFormat = "yyyy-MM"
        return df.string(from: Date())
    }

    static var boletasEmitidasMes: Int {
        get {
            verificarPeriodo()
            return UserDefaults.standard.integer(forKey: "bhe_emitidas_mes")
        }
        set {
            verificarPeriodo()
            UserDefaults.standard.set(max(0, newValue), forKey: "bhe_emitidas_mes")
            SincroniaStoreManager.shared.notificarCambioCupo()
        }
    }

    static var boletasAnuladasMes: Int {
        get {
            verificarPeriodo()
            return UserDefaults.standard.integer(forKey: "bhe_anuladas_mes")
        }
        set {
            verificarPeriodo()
            UserDefaults.standard.set(max(0, newValue), forKey: "bhe_anuladas_mes")
            SincroniaStoreManager.shared.notificarCambioCupo()
        }
    }

    static var esUsuarioPro: Bool {
        SincroniaStoreManager.shared.esUsuarioPro
    }

    static var boletasRestantesMes: Int {
        esUsuarioPro ? Int.max : max(0, cupoMensualGratuito - boletasEmitidasMes)
    }

    static var anulacionesRestantesMes: Int {
        esUsuarioPro ? Int.max : max(0, cupoAnulacionesGratuitas - boletasAnuladasMes)
    }

    static var puedeEmitirBoleta: Bool {
        esUsuarioPro || boletasRestantesMes > 0
    }

    static var puedeAnularBoleta: Bool {
        esUsuarioPro || anulacionesRestantesMes > 0
    }

    static var textoEstadoResumen: String {
        let cloud = SincroniaCloudManager.shared
        if SincroniaDemoManager.shared.modoDemoActivo {
            return "Modo Demo · Prueba gratuita PRO simulada (30 días restantes) · Boletas SII ilimitadas"
        }
        if cloud.esEnPruebaGratuita {
            return "Prueba gratuita PRO · \(cloud.textoTiempoRestantePrueba) · Boletas SII ilimitadas"
        }
        if esUsuarioPro {
            return "Sincronía PRO activo · Boletas y anulación SII ilimitadas"
        }
        if cloud.trialBloqueadoPorRut {
            return "Plan Esencial ($0) · Prueba de 30 días finalizada (sin emisión SII directa)"
        }
        return "Plan Esencial ($0) · 30 días gratis de PRO disponibles al crear tu cuenta"
    }

    private static func verificarPeriodo() {
        let guardado = UserDefaults.standard.string(forKey: "bhe_periodo_mes") ?? ""
        let actual = periodoMesActual
        if guardado != actual {
            UserDefaults.standard.set(actual, forKey: "bhe_periodo_mes")
            UserDefaults.standard.set(0, forKey: "bhe_emitidas_mes")
            UserDefaults.standard.set(0, forKey: "bhe_anuladas_mes")
        }
    }

    static func sincronizarConServidor(usadas: Int, anuladas: Int? = nil, periodoServidor: String? = nil) {
        verificarPeriodo()
        let actual = periodoMesActual
        if let periodoServidor, !periodoServidor.isEmpty, periodoServidor != actual {
            UserDefaults.standard.set(periodoServidor, forKey: "bhe_periodo_mes")
        }
        UserDefaults.standard.set(max(0, usadas), forKey: "bhe_emitidas_mes")
        if let anuladas {
            UserDefaults.standard.set(max(0, anuladas), forKey: "bhe_anuladas_mes")
        }
        SincroniaStoreManager.shared.notificarCambioCupo()
    }

    static func marcarCupoGratuitoAgotado() {
        verificarPeriodo()
        let actual = UserDefaults.standard.integer(forKey: "bhe_emitidas_mes")
        if actual < cupoMensualGratuito {
            UserDefaults.standard.set(cupoMensualGratuito, forKey: "bhe_emitidas_mes")
            SincroniaStoreManager.shared.notificarCambioCupo()
        }
    }

    static func marcarCupoAnulacionGratuitoAgotado() {
        verificarPeriodo()
        let actual = UserDefaults.standard.integer(forKey: "bhe_anuladas_mes")
        if actual < cupoAnulacionesGratuitas {
            UserDefaults.standard.set(cupoAnulacionesGratuitas, forKey: "bhe_anuladas_mes")
            SincroniaStoreManager.shared.notificarCambioCupo()
        }
    }

    static func registrarEmision() -> Bool {
        verificarPeriodo()
        if esUsuarioPro {
            boletasEmitidasMes += 1
            return true
        }
        guard boletasEmitidasMes < cupoMensualGratuito else {
            return false
        }
        boletasEmitidasMes += 1
        return true
    }

    static func registrarAnulacion() -> Bool {
        verificarPeriodo()
        if esUsuarioPro {
            boletasAnuladasMes += 1
            return true
        }
        guard boletasAnuladasMes < cupoAnulacionesGratuitas else {
            return false
        }
        boletasAnuladasMes += 1
        return true
    }

    static func revertirEmisionPorAnulacion() {
        verificarPeriodo()
        if boletasEmitidasMes > 0 {
            boletasEmitidasMes -= 1
        }
    }
}

extension Cita {
    /// Detecta si existe una cita activa que se superponga con el rango [inicio, inicio + duracionMinutos).
    static func encontrarTopeHorario(
        en citas: [Cita],
        inicio: Date,
        duracionMinutos: Int,
        excluyendoCitaID: UUID? = nil
    ) -> Cita? {
        let finNuevo = inicio.addingTimeInterval(TimeInterval(max(1, duracionMinutos) * 60))
        return citas.first { existente in
            if let excluyendoCitaID, existente.id == excluyendoCitaID {
                return false
            }
            guard existente.estado != .cancelada else { return false }
            let inicioExistente = existente.fecha
            let finExistente = inicioExistente.addingTimeInterval(TimeInterval(max(1, existente.duracion) * 60))
            return inicio < finExistente && inicioExistente < finNuevo
        }
    }
}

enum TopeHorarioAgenda {
    case cita(Cita)
    case bloqueo(BloqueoAgenda)
    case externo(SincroniaExternalBusyEvent)

    var tituloBanner: String {
        switch self {
        case .cita:
            return "Tope de horario detectado"
        case .bloqueo:
            return "Horario bloqueado (no disponible)"
        case .externo(let ev):
            return "Ocupado en \(ev.fuenteEtiqueta)"
        }
    }

    var mensajeCorto: String {
        switch self {
        case .cita(let c):
            return "Coincide con \(c.nombrePaciente) a las \(formatearHoraEspanol(c.fecha)) (\(c.duracion) min)."
        case .bloqueo(let b):
            return "Coincide con espacio reservado \"\(b.motivo)\" a las \(formatearHoraEspanol(b.fechaInicio)) (\(b.duracionMinutos) min)."
        case .externo(let ev):
            return "Coincide con \"\(ev.title)\" en \(ev.calendarName) (\(formatearHoraEspanol(ev.start)))."
        }
    }

    var mensajeAlertaSobrecupo: String {
        switch self {
        case .cita(let c):
            return "Ya existe una cita agendada con \(c.nombrePaciente) el \(formatearFechaEspanol(c.fecha)) a las \(formatearHoraEspanol(c.fecha)) (\(c.duracion) min).\n\n¿Deseas guardar esta sesión de todas formas como sobrecupo?"
        case .bloqueo(let b):
            return "Este horario figura bloqueado como \"\(b.motivo)\" el \(formatearFechaEspanol(b.fechaInicio)) a las \(formatearHoraEspanol(b.fechaInicio)) (\(b.duracionMinutos) min).\n\n¿Deseas agendar igualmente en un horario marcado como no disponible?"
        case .externo(let ev):
            return "Este horario coincide con \"\(ev.title)\" en tu \(ev.fuenteEtiqueta) (\(formatearHoraEspanol(ev.start))).\n\n¿Deseas guardar la cita igualmente?"
        }
    }
}

func encontrarTopeHorarioAgenda(
    en citas: [Cita],
    bloqueos: [BloqueoAgenda],
    externos: [SincroniaExternalBusyEvent] = [],
    inicio: Date,
    duracionMinutos: Int,
    excluyendoCitaID: UUID? = nil,
    excluyendoBloqueoID: UUID? = nil
) -> TopeHorarioAgenda? {
    if let citaTope = Cita.encontrarTopeHorario(
        en: citas,
        inicio: inicio,
        duracionMinutos: duracionMinutos,
        excluyendoCitaID: excluyendoCitaID
    ) {
        return .cita(citaTope)
    }
    if let bloqueoTope = BloqueoAgenda.encontrarTopeHorario(
        en: bloqueos,
        inicio: inicio,
        duracionMinutos: duracionMinutos,
        excluyendoBloqueoID: excluyendoBloqueoID
    ) {
        return .bloqueo(bloqueoTope)
    }
    if let extTope = externos.first(where: { $0.colisiona(inicio: inicio, duracionMinutos: duracionMinutos) }) {
        return .externo(extTope)
    }
    return nil
}

let horasAgendaCatalogo: [String] = {
    var horas: [String] = []
    for h in 7...21 {
        horas.append(String(format: "%02d:00", h))
        horas.append(String(format: "%02d:30", h))
    }
    return horas
}()

// MARK: - Modal Compartido para Anular Boletas SII desde la App
struct ModalAnularBoletaView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var storeManager = SincroniaStoreManager.shared

    let pago: Pago
    let paciente: Paciente?
    var alCompletar: ((ResultadoAnulacionApp) -> Void)? = nil

    @State private var motivoSeleccionado: MotivoAnulacionBHE = .errorDigitacion
    @State private var soloRegistroLocal = false
    @State private var procesando = false
    @State private var errorAnulacion: String?
    @State private var resultadoExito: ResultadoAnulacionApp?
    @State private var mostrarPaywall = false

    private var tieneFolioValido: Bool {
        (pago.folioBoleta ?? 0) > 0
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    resumenBoletaCard
                    if pago.tipoDocumento == "eboleta_exenta" || pago.tipoDocumento == "eboleta_afecta" {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "doc.text.magnifyingglass")
                                .foregroundStyle(TemaSalud.primario)
                            Text("Las e-Boletas de 1ª Categoría se anulan mediante Nota de Crédito Electrónica en sii.cl. Si el portal solicita código CAPTCHA, emítela directo en sii.cl y usa \"Solo restablecer estado local\".")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .padding(12)
                        .background(TemaSalud.primario.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    avisoReingresoCard
                    selectorMotivoCard
                    opcionLocalCard

                    if let errorAnulacion {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(TemaSalud.alerta)
                                Text(errorAnulacion)
                                    .font(.caption)
                                    .foregroundStyle(TemaSalud.alerta)
                            }
                            if !GestorBoletas.puedeAnularBoleta {
                                Button {
                                    mostrarPaywall = true
                                } label: {
                                    Label("Ver Planes Sincronía PRO", systemImage: "crown.fill")
                                        .font(.caption.bold())
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(TemaSalud.gradientePro)
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(TemaSalud.alerta.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    botonConfirmar
                }
                .padding()
            }
            .background(TemaSalud.fondoSuave)
            .navigationTitle("Anular Boleta SII")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") { dismiss() }
                        .disabled(procesando)
                }
            }
            .onAppear {
                if !tieneFolioValido {
                    soloRegistroLocal = true
                }
            }
            .alert("Anulación Procesada", isPresented: Binding(
                get: { resultadoExito != nil },
                set: { if !$0 { resultadoExito = nil } }
            )) {
                Button("Entendido") {
                    if let res = resultadoExito {
                        alCompletar?(res)
                    }
                    dismiss()
                }
            } message: {
                Text(resultadoExito?.mensaje ?? "")
            }
            .sheet(isPresented: $mostrarPaywall) {
                PantallaPaywallView()
            }
        }
    }

    private var resumenBoletaCard: some View {
        let receptor = paciente?.receptorFiscal
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(
                    tieneFolioValido ? "Boleta N° \(pago.folioBoleta ?? 0)" : "Boleta sin folio SII",
                    systemImage: "doc.text.fill"
                )
                .font(.headline.bold())
                .foregroundStyle(TemaSalud.alerta)

                Spacer()

                Text(formatearPesos(pago.monto))
                    .font(.headline.bold())
                    .foregroundStyle(.primary)
            }

            Divider()

            VStack(alignment: .leading, spacing: 4) {
                Text("Paciente: \(paciente?.nombre ?? pago.nombrePaciente)")
                    .font(.subheadline.weight(.medium))
                if let receptor {
                    Text("Receptor BHE: \(receptor.nombre) • \(receptor.rut)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text("Fecha pago: \(formatearFechaEspanol(pago.fecha))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(TemaSalud.alerta.opacity(0.25), lineWidth: 1)
        )
    }

    private var avisoReingresoCard: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "arrow.uturn.backward.circle.fill")
                .font(.title3)
                .foregroundStyle(TemaSalud.indigo)

            VStack(alignment: .leading, spacing: 4) {
                Text("Volverá a 'Boleta pendiente'")
                    .font(.subheadline.bold())
                Text("Al anular, el folio dejará de estar vigente en el SII y este cobro volverá a estado pendiente para que puedas editar el monto, datos del paciente y emitir una boleta corregida.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if !storeManager.esUsuarioPro && tieneFolioValido {
                    Text("La anulación directa en el SII requiere Sincronía PRO (incluido durante los primeros 30 días sin costo al crear cuenta). También puedes usar 'Solo restablecer estado local'.")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(TemaSalud.indigo)
                        .padding(.top, 2)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(TemaSalud.indigo.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var selectorMotivoCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Motivo oficial ante el SII")
                .font(.subheadline.bold())

            ForEach(MotivoAnulacionBHE.allCases) { motivo in
                let seleccionado = motivoSeleccionado == motivo
                Button {
                    motivoSeleccionado = motivo
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: seleccionado ? "largecircle.fill.circle" : "circle")
                            .foregroundStyle(seleccionado ? TemaSalud.primario : .secondary)
                            .padding(.top, 2)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(motivo.titulo)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(motivo.descripcion)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.leading)
                        }
                        Spacer()
                    }
                    .padding(10)
                    .background(seleccionado ? TemaSalud.primario.opacity(0.09) : TemaSalud.fondoSuave)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .opacity(soloRegistroLocal ? 0.5 : 1)
        .disabled(soloRegistroLocal)
    }

    private var opcionLocalCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Toggle(isOn: $soloRegistroLocal) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Solo restablecer registro local en la app")
                        .font(.subheadline.weight(.medium))
                    Text("Actívalo únicamente si ya anulaste esta boleta directamente en sii.cl o corresponde a una prueba sin folio oficial.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .tint(TemaSalud.primario)
            .disabled(!tieneFolioValido)
        }
        .padding(14)
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var botonConfirmar: some View {
        Button {
            ejecutarAnulacion()
        } label: {
            HStack(spacing: 8) {
                if procesando {
                    ProgressView().tint(.white)
                    Text("Procesando en SII...")
                } else {
                    Image(systemName: soloRegistroLocal ? "arrow.counterclockwise.circle.fill" : "xmark.shield.fill")
                    Text(soloRegistroLocal ? "Restablecer a Boleta Pendiente" : "Anular Boleta en SII")
                }
            }
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 50)
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .background(TemaSalud.alerta)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .shadow(color: TemaSalud.alerta.opacity(0.28), radius: 8, y: 3)
        }
        .disabled(procesando)
    }

    private func ejecutarAnulacion() {
        errorAnulacion = nil
        procesando = true
        Task { @MainActor in
            do {
                let resultado = try await SincroniaBHEService.shared.anularDesdePerfilYActualizar(
                    pago: pago,
                    motivo: motivoSeleccionado,
                    soloRegistroLocal: soloRegistroLocal,
                    context: modelContext
                )
                procesando = false
                resultadoExito = resultado
            } catch SincroniaBHEService.BHEClientError.cuotaGratuitaAgotada(let msg) {
                procesando = false
                #if DEBUG
                if SincroniaStoreManager.shared.estaSimulandoProDebug && !SincroniaStoreManager.shared.tieneSuscripcionAppStoreActiva {
                    errorAnulacion = "Simular PRO (Solo Debug) solo desbloquea la interfaz local.\n\nEl servidor validó tu cuenta real y respondió:\n\(msg)"
                    return
                }
                #endif
                errorAnulacion = msg
                mostrarPaywall = true
            } catch SincroniaBHEService.BHEClientError.requierePro(let msg) {
                procesando = false
                #if DEBUG
                if SincroniaStoreManager.shared.estaSimulandoProDebug && !SincroniaStoreManager.shared.tieneSuscripcionAppStoreActiva {
                    errorAnulacion = "Simular PRO (Solo Debug) solo desbloquea la interfaz local.\n\nEl servidor validó tu cuenta real y respondió:\n\(msg)"
                    return
                }
                #endif
                errorAnulacion = msg
                mostrarPaywall = true
            } catch {
                procesando = false
                errorAnulacion = error.localizedDescription
            }
        }
    }
}

// MARK: - Normalizador de Teléfono para WhatsApp (Chile)
func normalizarTelefonoWhatsApp(_ telefono: String) -> String {
    let digitos = telefono.filter(\.isNumber)
    if digitos.hasPrefix("56") {
        return digitos
    } else if digitos.count == 9 && digitos.hasPrefix("9") {
        return "56" + digitos
    } else if digitos.count == 8 {
        return "569" + digitos
    }
    return digitos
}

// MARK: - Gestor Centralizado de WhatsApp
struct GestorWhatsApp {
    static func enviarMensaje(telefono: String, mensaje: String) {
        let limpio = normalizarTelefonoWhatsApp(telefono)
        guard !limpio.isEmpty else { return }
        
        let codificado = mensaje.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if let url = URL(string: "https://wa.me/\(limpio)?text=\(codificado)") {
            UIApplication.shared.open(url)
        }
    }
}

// MARK: - Gestor Centralizado de Notificaciones Locales
struct GestorNotificaciones {
    static func solicitarPermiso() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }
    
    static func programar(cita: Cita, minutosAntes: Int = 15) {
        guard UserDefaults.standard.object(forKey: "alertas_proximas_sesiones") as? Bool ?? true else { return }
        guard cita.estado == .agendada else { return }
        let fechaAlarma = cita.fecha.addingTimeInterval(-TimeInterval(minutosAntes * 60))
        guard fechaAlarma > Date() else { return }
        
        let contenido = UNMutableNotificationContent()
        contenido.title = "Próxima Consulta (\(cita.modalidad.rawValue))"
        contenido.body = "Sesión con \(cita.nombrePaciente) a las \(formatearHoraEspanol(cita.fecha))."
        contenido.sound = .default
        
        let componentes = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fechaAlarma)
        let disparador = UNCalendarNotificationTrigger(dateMatching: componentes, repeats: false)
        
        let solicitud = UNNotificationRequest(
            identifier: cita.id.uuidString,
            content: contenido,
            trigger: disparador
        )
        UNUserNotificationCenter.current().add(solicitud)
    }
    
    static func cancelar(citaID: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [citaID.uuidString])
    }

    static let idInactividad48h = "sincronia-inactividad-48h"

    static func cancelarRecordatorioInactividad() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [idInactividad48h])
    }

    @MainActor
    static func reprogramarRecordatorioInactividad(context: ModelContext, segundos: TimeInterval = 48 * 3600) {
        cancelarRecordatorioInactividad()
        guard UserDefaults.standard.object(forKey: "alertas_inactividad_48h") as? Bool ?? true else { return }

        let pacientes = (try? context.fetchCount(FetchDescriptor<Paciente>())) ?? 0
        let citas = (try? context.fetchCount(FetchDescriptor<Cita>())) ?? 0
        let pagosAll = (try? context.fetch(FetchDescriptor<Pago>())) ?? []
        let boletasEmitidas = pagosAll.filter(\.boletaEmitida).count

        let titulo: String
        let cuerpo: String
        if pacientes == 0 {
            titulo = "Sincronía: inicia tu gestión hoy"
            cuerpo = "Agrega tu primer paciente o importa tu listado para empezar a organizar tu consulta."
        } else if citas == 0 {
            titulo = "Sincronía: organiza tu agenda"
            cuerpo = "Ya tienes pacientes cargados; agenda tu próxima sesión o activa tu link de reservas."
        } else if pagosAll.isEmpty || boletasEmitidas == 0 {
            titulo = "Sincronía: cobros y boletas SII"
            cuerpo = "Registra los pagos de tus sesiones y emite tu boleta SII en segundos."
        } else {
            titulo = "Tu consulta te espera en Sincronía"
            cuerpo = "Llevas 48 h sin pasar: revisa tu agenda de la semana y boletas pendientes."
        }

        let intervalo = max(60, segundos)
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
                return
            }
            let contenido = UNMutableNotificationContent()
            contenido.title = titulo
            contenido.body = cuerpo
            contenido.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: intervalo, repeats: false)
            let req = UNNotificationRequest(identifier: idInactividad48h, content: contenido, trigger: trigger)
            UNUserNotificationCenter.current().add(req)
        }
    }
}

// MARK: - Almacenamiento Centralizado del Perfil Profesional
enum PerfilStorage {
    static var nombre: String {
        get { UserDefaults.standard.string(forKey: "prof_nombre") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "prof_nombre") }
    }
    static var profesion: String {
        get {
            let val = UserDefaults.standard.string(forKey: "prof_profesion") ?? ""
            if val == "Psicóloga Clínica" {
                UserDefaults.standard.removeObject(forKey: "prof_profesion")
                return ""
            }
            return val
        }
        set { UserDefaults.standard.set(newValue, forKey: "prof_profesion") }
    }
    static var correo: String {
        get { UserDefaults.standard.string(forKey: "prof_correo") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "prof_correo") }
    }
    static var telefono: String {
        get { UserDefaults.standard.string(forKey: "prof_telefono") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "prof_telefono") }
    }
    static var direccionConsulta: String {
        get {
            let val = UserDefaults.standard.string(forKey: "prof_direccion") ?? ""
            if val == "Santiago, Chile" {
                UserDefaults.standard.removeObject(forKey: "prof_direccion")
                return ""
            }
            return val
        }
        set { UserDefaults.standard.set(newValue, forKey: "prof_direccion") }
    }
    
    // Redes Sociales
    static var instagram: String {
        get { UserDefaults.standard.string(forKey: "prof_instagram") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "prof_instagram") }
    }
    static var facebook: String {
        get { UserDefaults.standard.string(forKey: "prof_facebook") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "prof_facebook") }
    }
    static var tiktok: String {
        get { UserDefaults.standard.string(forKey: "prof_tiktok") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "prof_tiktok") }
    }
    static var redX: String {
        get { UserDefaults.standard.string(forKey: "prof_x") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "prof_x") }
    }
    
    // Link de Conexión Virtual (Google Meet, Zoom, Teams, etc.)
    static var linkReunionVirtual: String {
        get { UserDefaults.standard.string(forKey: "prof_link_virtual") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "prof_link_virtual") }
    }
    
    // Datos Bancarios y Tributarios
    static var titularCuenta: String {
        get { UserDefaults.standard.string(forKey: "prof_banco_titular") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "prof_banco_titular") }
    }
    static var rutBanco: String {
        get { UserDefaults.standard.string(forKey: "prof_banco_rut") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "prof_banco_rut") }
    }
    static var nombreBanco: String {
        get { UserDefaults.standard.string(forKey: "prof_banco_nombre") ?? "Banco Estado" }
        set { UserDefaults.standard.set(newValue, forKey: "prof_banco_nombre") }
    }
    static var tipoCuenta: String {
        get { UserDefaults.standard.string(forKey: "prof_banco_tipo") ?? "Cuenta Corriente" }
        set { UserDefaults.standard.set(newValue, forKey: "prof_banco_tipo") }
    }
    static var numeroCuenta: String {
        get { UserDefaults.standard.string(forKey: "prof_banco_numero") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "prof_banco_numero") }
    }
    
    // Credenciales SII para Emisión Oficial Directa en sii.cl
    static var rutSII: String {
        get {
            let r = UserDefaults.standard.string(forKey: "sii_rut") ?? ""
            return r.isEmpty ? rutBanco : r
        }
        set { UserDefaults.standard.set(newValue, forKey: "sii_rut") }
    }
    static var tipoContribuyenteSII: String {
        get { UserDefaults.standard.string(forKey: "sii_tipo_contribuyente") ?? "persona_natural" }
        set { UserDefaults.standard.set(newValue, forKey: "sii_tipo_contribuyente") }
    }
    static var razonSocialSII: String {
        get { UserDefaults.standard.string(forKey: "sii_razon_social") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "sii_razon_social") }
    }
    static var rutRepresentanteSII: String {
        get { UserDefaults.standard.string(forKey: "sii_rut_representante") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "sii_rut_representante") }
    }
    static var regimenBoletaSII: String {
        get { UserDefaults.standard.string(forKey: "sii_regimen_boleta") ?? "emisor" }
        set { UserDefaults.standard.set(newValue, forKey: "sii_regimen_boleta") }
    }
    static var regimenActivo: RegimenBoletaSII {
        if let reg = RegimenBoletaSII(rawValue: regimenBoletaSII) {
            if tipoContribuyenteSII == TipoContribuyenteSII.empresaPrimeraCat.rawValue && !reg.esEBoleta {
                return .eboletaExenta
            }
            if tipoContribuyenteSII != TipoContribuyenteSII.empresaPrimeraCat.rawValue && reg.esEBoleta {
                return tipoContribuyenteSII == TipoContribuyenteSII.sociedadProfesionales.rawValue ? .sinRetencion : .emisor
            }
            return reg
        }
        return tipoContribuyenteSII == TipoContribuyenteSII.empresaPrimeraCat.rawValue ? .eboletaExenta : .emisor
    }
    static var nombreEmisorTributario: String {
        razonSocialSII.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nombre : razonSocialSII
    }
    static var claveTributaria: String {
        get { KeychainHelper.obtenerClaveTributaria() }
        set { KeychainHelper.guardarClaveTributaria(newValue) }
    }
    
    // Foto de Perfil
    static var fotoData: Data? {
        get { UserDefaults.standard.data(forKey: "prof_foto_data") }
        set { UserDefaults.standard.set(newValue, forKey: "prof_foto_data") }
    }
    
    static func generarFirma() -> String {
        var lineas: [String] = []
        let n = nombre.isEmpty ? "Tu Nombre Profesional" : nombre
        lineas.append(n)
        if !profesion.isEmpty { lineas.append(profesion) }
        if !telefono.isEmpty { lineas.append("Tel / WhatsApp: \(telefono)") }
        if !correo.isEmpty { lineas.append("Correo: \(correo)") }
        
        var redes: [String] = []
        if !instagram.isEmpty { redes.append("IG: \(instagram)") }
        if !tiktok.isEmpty { redes.append("TikTok: \(tiktok)") }
        if !facebook.isEmpty { redes.append("FB: \(facebook)") }
        if !redX.isEmpty { redes.append("X: \(redX)") }
        
        if !redes.isEmpty {
            lineas.append(redes.joined(separator: " | "))
        }
        
        lineas.append("")
        lineas.append("—")
        lineas.append("◈ SINCRONÍA APP ◈")
        lineas.append("Plataforma de Gestión Clínica & Emisión BHE")
        lineas.append("📲 Descarga la App en App Store: https://apps.apple.com/app/id6833744970")
        return lineas.joined(separator: "\n")
    }
    
    static func generarBloqueBancario() -> String {
        guard !numeroCuenta.isEmpty else {
            return "\n[Solicita los datos de transferencia directamente a tu profesional]\n"
        }
        let t = titularCuenta.isEmpty ? nombre : titularCuenta
        return """
        
        --- DATOS PARA TRANSFERENCIA ---
        Titular: \(t)
        RUT: \(rutBanco)
        Banco: \(nombreBanco)
        Tipo de Cuenta: \(tipoCuenta)
        N° de Cuenta: \(numeroCuenta)
        Correo: \(correo)
        --------------------------------
        """
    }
}

// MARK: - Gestor y Almacenamiento de Plantillas de Mensajes Personalizables
enum TipoPlantillaMensaje: String, CaseIterable, Identifiable {
    case confirmacionCita = "confirmacion_cita"
    case recordatorioSesion = "recordatorio_sesion"
    case cobroWhatsApp = "cobro_whatsapp"
    case cobroCorreo = "cobro_correo"
    case comprobantePago = "comprobante_pago"
    case envioBoleta = "envio_boleta"
    
    var id: String { rawValue }
    
    var titulo: String {
        switch self {
        case .confirmacionCita: return "Confirmación al Agendar Cita"
        case .recordatorioSesion: return "Aviso y Recordatorio de Sesión"
        case .cobroWhatsApp: return "Cobro por WhatsApp"
        case .cobroCorreo: return "Cobro por Correo Electrónico"
        case .comprobantePago: return "Comprobante de Pago Recibido"
        case .envioBoleta: return "Envío de Boleta de Honorarios SII"
        }
    }
    
    var descripcionCorta: String {
        switch self {
        case .confirmacionCita: return "Se envía por correo al agendar una sesión individual o periódica."
        case .recordatorioSesion: return "Se envía el día de la cita para recordar horario y conexión."
        case .cobroWhatsApp: return "Mensaje enviado desde 'Por Cobrar' con datos de transferencia."
        case .cobroCorreo: return "Correo formal de cobro enviado desde la sección 'Por Cobrar'."
        case .comprobantePago: return "Correo enviado al registrar un pago como acuse de recibo."
        case .envioBoleta: return "Correo con el que se despacha la Boleta BHE del SII timbrada."
        }
    }
    
    var icono: String {
        switch self {
        case .confirmacionCita: return "calendar.badge.clock"
        case .recordatorioSesion: return "bell.badge.fill"
        case .cobroWhatsApp: return "message.fill"
        case .cobroCorreo: return "envelope.badge.fill"
        case .comprobantePago: return "creditcard.fill"
        case .envioBoleta: return "doc.text.fill"
        }
    }
    
    var variablesDisponibles: [String] {
        switch self {
        case .confirmacionCita, .recordatorioSesion:
            return ["{paciente}", "{fecha}", "{hora}", "{modalidad}", "{link_virtual}", "{profesional}", "{especialidad}", "{firma}"]
        case .cobroWhatsApp:
            return ["{paciente}", "{receptor}", "{fecha}", "{monto}", "{datos_bancarios}", "{profesional}"]
        case .cobroCorreo:
            return ["{paciente}", "{receptor}", "{fecha}", "{monto}", "{datos_bancarios}", "{profesional}", "{especialidad}", "{firma}"]
        case .comprobantePago:
            return ["{paciente}", "{receptor}", "{fecha}", "{monto}", "{medio_pago}", "{observacion}", "{profesional}", "{especialidad}", "{firma}"]
        case .envioBoleta:
            return ["{paciente}", "{receptor}", "{rut_receptor}", "{fecha}", "{monto}", "{modalidad}", "{folio_boleta}", "{profesional}", "{rut_profesional}", "{especialidad}", "{firma}"]
        }
    }
    
    var textoPorDefecto: String {
        switch self {
        case .confirmacionCita:
            return """
Hola {paciente},

Te confirmo que tu cita ha sido agendada para el {fecha} a las {hora}.

Modalidad: {modalidad}
{link_virtual}

Por favor avísanos con al menos 24 horas de antelación si requieres reprogramar tu sesión.

Saludos cordiales,

{firma}
"""
        case .recordatorioSesion:
            return """
Hola {paciente},

Te recuerdo que tenemos programada nuestra sesión para el {fecha} a las {hora}.

Modalidad: {modalidad}
{link_virtual}

Saludos cordiales,

{firma}
"""
        case .cobroWhatsApp:
            return """
Hola {receptor}, espero que te encuentres muy bien.
Te escribo para compartir los datos de transferencia correspondientes a la sesión del {fecha} por {monto}:
{datos_bancarios}
Una vez realizada la transferencia, te emitiré tu Boleta de Honorarios del SII para reembolso. ¡Muchas gracias!
"""
        case .cobroCorreo:
            return """
Estimado(a) {receptor},

Junto con saludar cordialmente, te compartimos los datos de transferencia bancaria correspondientes a la atención de salud de {paciente} realizada el {fecha} por un monto de {monto}:
{datos_bancarios}
Una vez recibido tu comprobante, generaremos tu Boleta de Honorarios Electrónica (BHE) del SII válida para reembolso en Isapre, Fonasa o seguro complementario.

Atentamente,

{firma}
"""
        case .comprobantePago:
            return """
Estimado(a) {receptor},

Confirmamos la correcta recepción de tu pago por {monto} correspondiente a la sesión de salud de {paciente} del {fecha}.

• Medio de pago: {medio_pago}
• Detalle / Observación: {observacion}

A la brevedad emitiremos tu Boleta de Honorarios Electrónica en el SII para su correspondiente reembolso.

Atentamente,

{firma}
"""
        case .envioBoleta:
            return """
Estimado(a) {receptor},

Junto con saludar, te compartimos tu Boleta de Honorarios Electrónica N° {folio_boleta} emitida ante el Servicio de Impuestos Internos (SII), correspondiente a la sesión de salud ({modalidad}) de {paciente} realizada el {fecha}.

--- DETALLE DEL DOCUMENTO ---
• Profesional emisor: {profesional} (RUT: {rut_profesional})
• Especialidad: {especialidad}
• Paciente atendido: {paciente}
• Receptor de la boleta: {receptor} (RUT: {rut_receptor})
• Total Honorarios (Bruto): {monto}
-----------------------------

Adjuntamos tu Boleta de Honorarios Electrónica en formato PDF oficial emitido ante el SII.

Este documento es oficial y válido para reembolso en Isapre, Fonasa o Seguro Complementario de Salud.

Atentamente,

{firma}
"""
        }
    }
}

enum PlantillasMensajesStorage {
    static func obtenerTexto(para tipo: TipoPlantillaMensaje) -> String {
        let clave = "plantilla_msg_\(tipo.rawValue)"
        let guardado = UserDefaults.standard.string(forKey: clave) ?? ""
        return guardado.isEmpty ? tipo.textoPorDefecto : guardado
    }
    
    static func guardarTexto(_ texto: String, para tipo: TipoPlantillaMensaje) {
        let clave = "plantilla_msg_\(tipo.rawValue)"
        UserDefaults.standard.set(texto, forKey: clave)
    }
    
    static func restablecer(tipo: TipoPlantillaMensaje) {
        let clave = "plantilla_msg_\(tipo.rawValue)"
        UserDefaults.standard.removeObject(forKey: clave)
    }
    
    static func aplicarVariables(
        plantilla: String,
        paciente: String = "Paciente Ejemplo",
        receptor: String = "Receptor / Apoderado",
        rutReceptor: String = "12.345.678-9",
        fecha: String = "lunes 12 de noviembre",
        hora: String = "11:00",
        modalidad: String = "Online",
        linkVirtual: String = "",
        monto: String = "$35.000",
        medioPago: String = "Transferencia bancaria",
        observacion: String = "Sesión completada",
        folioBoleta: String = "101",
        linkBoleta: String = ""
    ) -> String {
        var resultado = plantilla
        let esPresencial = modalidad
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .localizedCaseInsensitiveContains("presencial")
        let linkLimpio = esPresencial ? "" : linkVirtual.trimmingCharacters(in: .whitespacesAndNewlines)
        let linkFormateado = linkLimpio.isEmpty ? "" : "Enlace de conexión virtual:\n\(linkLimpio)\n"

        if linkFormateado.isEmpty {
            // Si la cita es presencial o no hay link virtual, elimina también etiquetas manuales huérfanas antes de {link_virtual}
            resultado = resultado.replacingOccurrences(
                of: #"(?im)^[^\n]*(?:enlace|link|conexi[oó]n\s+virtual|videollamada)[^\n]*\{link_virtual\}[^\n]*\n?"#,
                with: "",
                options: .regularExpression
            )
            resultado = resultado.replacingOccurrences(
                of: #"(?im)^[^\n]*\{link_virtual\}[^\n]*\n?"#,
                with: "",
                options: .regularExpression
            )
            if esPresencial {
                resultado = resultado.replacingOccurrences(
                    of: #"(?im)^[^\n]*(?:enlace de conexi[oó]n virtual|enlace de videollamada|link de reuni[oó]n|link virtual)[^\n]*\n?"#,
                    with: "",
                    options: .regularExpression
                )
            }
        }

        resultado = resultado.replacingOccurrences(of: "{paciente}", with: paciente)
        resultado = resultado.replacingOccurrences(of: "{receptor}", with: receptor)
        resultado = resultado.replacingOccurrences(of: "{rut_receptor}", with: rutReceptor)
        resultado = resultado.replacingOccurrences(of: "{fecha}", with: fecha)
        resultado = resultado.replacingOccurrences(of: "{hora}", with: hora)
        resultado = resultado.replacingOccurrences(of: "{modalidad}", with: modalidad)
        resultado = resultado.replacingOccurrences(of: "{link_virtual}", with: linkFormateado)
        resultado = resultado.replacingOccurrences(of: "{monto}", with: monto)
        resultado = resultado.replacingOccurrences(of: "{datos_bancarios}", with: PerfilStorage.generarBloqueBancario())
        resultado = resultado.replacingOccurrences(of: "{profesional}", with: PerfilStorage.nombre.isEmpty ? "Profesional de la Salud" : PerfilStorage.nombre)
        resultado = resultado.replacingOccurrences(of: "{rut_profesional}", with: PerfilStorage.rutBanco.isEmpty ? "N/A" : PerfilStorage.rutBanco)
        resultado = resultado.replacingOccurrences(of: "{especialidad}", with: PerfilStorage.profesion)
        resultado = resultado.replacingOccurrences(of: "{medio_pago}", with: medioPago)
        resultado = resultado.replacingOccurrences(of: "{observacion}", with: observacion.isEmpty ? "Ninguna" : observacion)
        resultado = resultado.replacingOccurrences(of: "{folio_boleta}", with: folioBoleta)
        resultado = resultado.replacingOccurrences(of: "{link_boleta}", with: linkBoleta)
        resultado = resultado.replacingOccurrences(of: "{firma}", with: PerfilStorage.generarFirma())

        resultado = resultado.replacingOccurrences(
            of: #"\n{3,}"#,
            with: "\n\n",
            options: .regularExpression
        )
        return resultado.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    static func generarConfirmacionCita(paciente: Paciente, fecha: Date, modalidad: ModalidadAtencion, linkVirtual: String) -> String {
        let base = obtenerTexto(para: .confirmacionCita)
        let linkFinal = modalidad == .online ? (linkVirtual.isEmpty ? PerfilStorage.linkReunionVirtual : linkVirtual) : ""
        return aplicarVariables(
            plantilla: base,
            paciente: paciente.nombre,
            receptor: paciente.receptorFiscal.nombre,
            fecha: formatearFechaEspanol(fecha),
            hora: formatearHoraEspanol(fecha),
            modalidad: modalidad.rawValue,
            linkVirtual: linkFinal
        )
    }
    
    static func generarRecordatorioSesion(cita: Cita, paciente: Paciente?) -> String {
        let base = obtenerTexto(para: .recordatorioSesion)
        let pNombre = paciente?.nombre ?? cita.nombrePaciente
        let rNombre = paciente?.receptorFiscal.nombre ?? pNombre
        let linkFinal = cita.modalidad == .online ? (cita.linkReunion.isEmpty ? PerfilStorage.linkReunionVirtual : cita.linkReunion) : ""
        return aplicarVariables(
            plantilla: base,
            paciente: pNombre,
            receptor: rNombre,
            fecha: formatearFechaEspanol(cita.fecha),
            hora: formatearHoraEspanol(cita.fecha),
            modalidad: cita.modalidad.rawValue,
            linkVirtual: linkFinal
        )
    }
    
    static func generarCobroWhatsApp(cita: Cita, paciente: Paciente, monto: Int) -> String {
        let base = obtenerTexto(para: .cobroWhatsApp)
        let receptor = paciente.receptorFiscal
        return aplicarVariables(
            plantilla: base,
            paciente: paciente.nombre,
            receptor: receptor.nombre,
            fecha: formatearFechaEspanol(cita.fecha),
            modalidad: cita.modalidad.rawValue,
            linkVirtual: "",
            monto: formatearPesos(monto)
        )
    }
    
    static func generarCobroCorreo(cita: Cita, paciente: Paciente, monto: Int) -> String {
        let base = obtenerTexto(para: .cobroCorreo)
        let receptor = paciente.receptorFiscal
        return aplicarVariables(
            plantilla: base,
            paciente: paciente.nombre,
            receptor: receptor.nombre,
            fecha: formatearFechaEspanol(cita.fecha),
            modalidad: cita.modalidad.rawValue,
            linkVirtual: "",
            monto: formatearPesos(monto)
        )
    }

    static func generarCobroMultipleWhatsApp(citas: [Cita], paciente: Paciente, valorSesion: Int) -> String {
        if citas.count == 1, let unica = citas.first {
            return generarCobroWhatsApp(cita: unica, paciente: paciente, monto: valorSesion)
        }
        let receptor = paciente.receptorFiscal
        let total = citas.count * valorSesion
        let detalleSesiones = citas.map { c in
            "• \(formatearFechaEspanol(c.fecha)) (\(formatearHoraEspanol(c.fecha))): \(formatearPesos(valorSesion))"
        }.joined(separator: "\n")
        return """
        Hola \(receptor.nombre), espero que te encuentres muy bien.
        Te comparto el detalle de las \(citas.count) sesiones pendientes de pago\(receptor.esApoderado ? " correspondientes a \(paciente.nombre)" : "") por un total de \(formatearPesos(total)):
        
        \(detalleSesiones)
        \(PerfilStorage.generarBloqueBancario())
        Una vez realizada la transferencia, emitiré tus Boletas de Honorarios del SII para reembolso. ¡Muchas gracias!
        """
    }

    static func generarCobroMultipleCorreo(citas: [Cita], paciente: Paciente, valorSesion: Int) -> String {
        if citas.count == 1, let unica = citas.first {
            return generarCobroCorreo(cita: unica, paciente: paciente, monto: valorSesion)
        }
        let receptor = paciente.receptorFiscal
        let total = citas.count * valorSesion
        let detalleSesiones = citas.map { c in
            "• \(formatearFechaEspanol(c.fecha)) a las \(formatearHoraEspanol(c.fecha)) — \(formatearPesos(valorSesion))"
        }.joined(separator: "\n")
        return """
        Estimado(a) \(receptor.nombre),
        
        Junto con saludar cordialmente, te compartimos los datos de transferencia bancaria correspondientes a \(citas.count) sesiones de salud de \(paciente.nombre) por un monto total de \(formatearPesos(total)):
        
        \(detalleSesiones)
        \(PerfilStorage.generarBloqueBancario())
        Una vez recibido tu comprobante, generaremos las Boletas de Honorarios Electrónicas (BHE) del SII válidas para reembolso.
        
        Atentamente,
        
        \(PerfilStorage.generarFirma())
        """
    }
    
    static func generarComprobantePago(pago: Pago, paciente: Paciente, cita: Cita?) -> String {
        let base = obtenerTexto(para: .comprobantePago)
        let receptor = paciente.receptorFiscal
        let fechaSesion = cita != nil ? formatearFechaEspanol(cita!.fecha) : formatearFechaEspanol(pago.fecha)
        return aplicarVariables(
            plantilla: base,
            paciente: paciente.nombre,
            receptor: receptor.nombre,
            fecha: fechaSesion,
            monto: formatearPesos(pago.monto),
            medioPago: pago.medio,
            observacion: pago.observacion
        )
    }
    
    static func generarEnvioBoleta(pago: Pago, paciente: Paciente, receptor: ReceptorFiscal, folio: Int, urlBoleta: String, modalidad: String) -> String {
        let base = obtenerTexto(para: .envioBoleta)
        return aplicarVariables(
            plantilla: base,
            paciente: paciente.nombre,
            receptor: receptor.nombre,
            rutReceptor: receptor.rut,
            fecha: formatearFechaEspanol(pago.fecha),
            modalidad: modalidad,
            monto: formatearPesos(pago.monto),
            folioBoleta: String(folio),
            linkBoleta: urlBoleta
        )
    }
}

// MARK: - Formateadores Cacheados de Alto Rendimiento (Delegados a SincroniaFormato §10)
private enum Formatters {
    static let localeCL = SincroniaFormato.localeCL
    static let hora: DateFormatter = {
        let df = DateFormatter()
        df.locale = SincroniaFormato.localeCL
        df.timeZone = SincroniaFormato.zonaHorariaChile
        df.dateFormat = "HH:mm"
        return df
    }()
}

func formatearFechaEspanol(_ fecha: Date, formato: String? = nil) -> String {
    if let f = formato {
        let df = DateFormatter()
        df.locale = SincroniaFormato.localeCL
        df.timeZone = SincroniaFormato.zonaHorariaChile
        df.dateFormat = f
        return SincroniaFormato.capitalizarInicial(df.string(from: fecha))
    }
    return SincroniaFormato.fechaLarga(fecha, capitalizarInicio: true)
}

func formatearFechaCompactaEspanol(_ fecha: Date) -> String {
    SincroniaFormato.fechaCompacta(fecha, capitalizarInicio: true)
}

func formatearMesAnoEspanol(_ fecha: Date) -> String {
    SincroniaFormato.mesAno(fecha)
}

func formatearHoraEspanol(_ fecha: Date) -> String {
    SincroniaFormato.hora(fecha, incluirHrs: true)
}

func formatearPesos(_ valor: Int) -> String {
    SincroniaFormato.pesos(valor)
}

func extraerMontoPesos(_ texto: String) -> Int? {
    let digitos = String(texto.filter(\.isNumber))
    guard !digitos.isEmpty else { return nil }
    return Int(digitos)
}

func formatearTextoPesosInput(_ raw: String) -> String {
    guard let valor = extraerMontoPesos(raw) else { return "" }
    return formatearPesos(valor)
}

struct ColumnaHoraDuracionView: View {
    let fecha: Date
    let duracionMinutos: Int
    var colorAcento: Color = TemaSalud.primario
    @ScaledMetric(relativeTo: .subheadline) private var anchoColumna: CGFloat = 74

    var body: some View {
        VStack(alignment: .center, spacing: 3) {
            Text(formatearHoraEspanol(fecha))
                .font(.subheadline.bold().monospacedDigit())
                .foregroundStyle(colorAcento)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text("\(duracionMinutos) min")
                .font(.footnote.monospacedDigit())
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(width: anchoColumna, alignment: .center)
    }
}

func formatearPesosCompacto(_ valor: Int) -> String {
    if valor >= 1_000_000 {
        let millones = Double(valor) / 1_000_000.0
        return String(format: "$%.1fM", millones)
    } else if valor >= 1_000 {
        return "$\(valor / 1_000)K"
    } else {
        return "$\(valor)"
    }
}

// MARK: - Gestor Centralizado de Correo
struct GestorCorreo {
    static func enviar(
        a destinatario: String,
        cc: String = "",
        asunto: String,
        cuerpo: String,
        preferirGmail: Bool = true
    ) {
        guard !destinatario.isEmpty else { return }
        
        let asuntoCod = asunto.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let cuerpoCod = cuerpo.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let ccCod = cc.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let ccParam = ccCod.isEmpty ? "" : "&cc=\(ccCod)"
        
        if preferirGmail, let gmailURL = URL(string: "googlegmail:///co?to=\(destinatario)\(ccParam)&subject=\(asuntoCod)&body=\(cuerpoCod)") {
            UIApplication.shared.open(gmailURL) { exito in
                if !exito {
                    if let mailtoURL = URL(string: "mailto:\(destinatario)?subject=\(asuntoCod)\(ccParam)&body=\(cuerpoCod)") {
                        UIApplication.shared.open(mailtoURL)
                    }
                }
            }
        } else if let mailtoURL = URL(string: "mailto:\(destinatario)?subject=\(asuntoCod)\(ccParam)&body=\(cuerpoCod)") {
            UIApplication.shared.open(mailtoURL)
        }
    }
}

// MARK: - Modelos de Datos
enum ModalidadAtencion: String, CaseIterable, Identifiable, Codable {
    case presencial = "Presencial"
    case online = "Online"
    var id: String { rawValue }
    
    var icono: String {
        switch self {
        case .presencial: return "building.2.crop.circle.fill"
        case .online: return "video.circle.fill"
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = (try? container.decode(String.self)) ?? ModalidadAtencion.presencial.rawValue
        self = ModalidadAtencion(rawValue: raw) ?? .presencial
    }
}

enum EstadoCita: String, CaseIterable, Identifiable, Codable {
    case agendada = "Agendada"
    case realizada = "Realizada"
    case inasistencia = "Inasistencia"
    case cancelada = "Cancelada"
    var id: String { rawValue }
}

enum CriterioOrdenPaciente: String, CaseIterable, Identifiable {
    case alfabetico = "A-Z"
    case fechaRegistro = "Recientes"
    case fechaPrimeraSesion = "Antigüedad"
    var id: String { rawValue }
}

enum FiltroEstadoPaciente: String, CaseIterable, Identifiable {
    case activos = "Activos"
    case deAlta = "Pausa / Alta"
    case todos = "Todos"
    var id: String { rawValue }
}

@Model
final class Paciente {
    var id: UUID = UUID()
    var nombre: String = ""
    var rut: String = ""
    var direccion: String = ""
    var adultoResponsable: String = ""
    var telefono: String = ""
    var correo: String = ""
    var valorSesion: Int = 35000
    var modalidad: ModalidadAtencion = ModalidadAtencion.presencial
    var fechaRegistro: Date = Date()
    var fechaPrimeraSesion: Date = Date()
    var esActivo: Bool = true
    
    // Diferenciación Menor / Mayor de Edad y Datos Tributarios SII
    var esMenorDeEdad: Bool = false
    var parentescoApoderado: String = "Madre"
    var telefonoApoderado: String = ""
    
    // Datos de Facturación / Reembolso Isapre
    var boletaAOtro: Bool = false
    var nombreBoleta: String = ""
    var rutBoleta: String = ""
    var correoBoleta: String = ""
    
    init(
        id: UUID = UUID(),
        nombre: String,
        rut: String = "",
        direccion: String = "",
        adultoResponsable: String = "",
        telefono: String = "",
        correo: String = "",
        valorSesion: Int = 35000,
        modalidad: ModalidadAtencion = .presencial,
        fechaRegistro: Date = Date(),
        fechaPrimeraSesion: Date = Date(),
        esActivo: Bool = true,
        esMenorDeEdad: Bool = false,
        parentescoApoderado: String = "Madre",
        telefonoApoderado: String = "",
        boletaAOtro: Bool = false,
        nombreBoleta: String = "",
        rutBoleta: String = "",
        correoBoleta: String = ""
    ) {
        self.id = id
        self.nombre = nombre
        self.rut = rut
        self.direccion = direccion
        self.adultoResponsable = adultoResponsable
        self.telefono = telefono
        self.correo = correo
        self.valorSesion = valorSesion
        self.modalidad = modalidad
        self.fechaRegistro = fechaRegistro
        self.fechaPrimeraSesion = fechaPrimeraSesion
        self.esActivo = esActivo
        self.esMenorDeEdad = esMenorDeEdad
        self.parentescoApoderado = parentescoApoderado
        self.telefonoApoderado = telefonoApoderado
        self.boletaAOtro = boletaAOtro
        self.nombreBoleta = nombreBoleta
        self.rutBoleta = rutBoleta
        self.correoBoleta = correoBoleta
    }
    
    /// Teléfono prioritario para contacto (del apoderado si es menor)
    var telefonoContacto: String {
        if esMenorDeEdad && !telefonoApoderado.trimmingCharacters(in: .whitespaces).isEmpty {
            return telefonoApoderado
        }
        return telefono
    }
    
    /// Correo prioritario para envío de boletas y avisos
    var correoContacto: String {
        if esMenorDeEdad && !correoBoleta.trimmingCharacters(in: .whitespaces).isEmpty {
            return correoBoleta
        }
        return correo
    }
    
    /// Resuelve automáticamente a quién se debe emitir la boleta (Paciente o Apoderado/Persona a cargo)
    var receptorFiscal: ReceptorFiscal {
        if esMenorDeEdad {
            let n = !nombreBoleta.trimmingCharacters(in: .whitespaces).isEmpty ? nombreBoleta :
                    (!adultoResponsable.trimmingCharacters(in: .whitespaces).isEmpty ? adultoResponsable : nombre)
            let r = !rutBoleta.trimmingCharacters(in: .whitespaces).isEmpty ? rutBoleta : rut
            let c = !correoBoleta.trimmingCharacters(in: .whitespaces).isEmpty ? correoBoleta : correo
            return ReceptorFiscal(nombre: n, rut: r, correo: c, direccion: direccion, esApoderado: true)
        } else if boletaAOtro {
            let n = nombreBoleta.trimmingCharacters(in: .whitespaces).isEmpty ? nombre : nombreBoleta
            let r = rutBoleta.trimmingCharacters(in: .whitespaces).isEmpty ? rut : rutBoleta
            let c = correoBoleta.trimmingCharacters(in: .whitespaces).isEmpty ? correo : correoBoleta
            return ReceptorFiscal(nombre: n, rut: r, correo: c, direccion: direccion, esApoderado: true)
        } else {
            return ReceptorFiscal(nombre: nombre, rut: rut, correo: correo, direccion: direccion, esApoderado: false)
        }
    }
}

struct ReceptorFiscal: Sendable {
    let nombre: String
    let rut: String
    let correo: String
    let direccion: String
    let esApoderado: Bool
}

@Model
final class Cita {
    var id: UUID = UUID()
    var pacienteID: UUID = UUID()
    var nombrePaciente: String = ""
    var fecha: Date = Date()
    var duracion: Int = 60
    var modalidad: ModalidadAtencion = ModalidadAtencion.presencial
    var estado: EstadoCita = EstadoCita.agendada
    var notas: String = ""
    var linkReunion: String = ""
    var cobrarInasistencia: Bool = false
    
    init(
        id: UUID = UUID(),
        pacienteID: UUID,
        nombrePaciente: String,
        fecha: Date,
        duracion: Int = 60,
        modalidad: ModalidadAtencion = .presencial,
        estado: EstadoCita = .agendada,
        notas: String = "",
        linkReunion: String = "",
        cobrarInasistencia: Bool = false
    ) {
        self.id = id
        self.pacienteID = pacienteID
        self.nombrePaciente = nombrePaciente
        self.fecha = fecha
        self.duracion = duracion
        self.modalidad = modalidad
        self.estado = estado
        self.notas = notas
        self.linkReunion = linkReunion
        self.cobrarInasistencia = cobrarInasistencia
    }

    var habilitaCobroYBoleta: Bool {
        estado == .realizada || (estado == .inasistencia && cobrarInasistencia)
    }
}

@Model
final class BloqueoAgenda {
    var id: UUID = UUID()
    var fechaInicio: Date = Date()
    var duracionMinutos: Int = 60
    var motivo: String = "Espacio no disponible"
    var nota: String = ""

    init(
        id: UUID = UUID(),
        fechaInicio: Date = Date(),
        duracionMinutos: Int = 60,
        motivo: String = "Espacio no disponible",
        nota: String = ""
    ) {
        self.id = id
        self.fechaInicio = fechaInicio
        self.duracionMinutos = max(15, duracionMinutos)
        let limpio = motivo.trimmingCharacters(in: .whitespacesAndNewlines)
        self.motivo = limpio.isEmpty ? "Espacio no disponible" : limpio
        self.nota = nota
    }

    var fechaFin: Date {
        fechaInicio.addingTimeInterval(TimeInterval(max(15, duracionMinutos) * 60))
    }

    static func encontrarTopeHorario(
        en bloqueos: [BloqueoAgenda],
        inicio: Date,
        duracionMinutos: Int,
        excluyendoBloqueoID: UUID? = nil
    ) -> BloqueoAgenda? {
        let finNuevo = inicio.addingTimeInterval(TimeInterval(max(15, duracionMinutos) * 60))
        return bloqueos.first { bloqueo in
            if let excluyendoBloqueoID, bloqueo.id == excluyendoBloqueoID {
                return false
            }
            return inicio < bloqueo.fechaFin && bloqueo.fechaInicio < finNuevo
        }
    }
}

@Model
final class Pago {
    var id: UUID = UUID()
    var pacienteID: UUID = UUID()
    var nombrePaciente: String = ""
    var citaID: UUID?
    var fecha: Date = Date()
    var monto: Int = 35000
    var medio: String = "Transferencia bancaria"
    var observacion: String = ""
    
    // Control de Boleta Electrónica SII (BHE 2ª Cat. o e-Boleta 1ª Cat.)
    var boletaEmitida: Bool = false
    var folioBoleta: Int? = nil
    var urlPdfBoleta: String = ""
    var retencionSII: Int = 0
    var montoBruto: Int = 0
    var tipoDocumento: String = "bhe"
    var tipoRetencion: String = ""

    // Tracking administrativo de envío al paciente
    var documentoEnviado: Bool = false
    var documentoEnviadoCanal: String = ""
    var documentoEnviadoFecha: Date? = nil

    func registrarEnvioDocumento(canal: String, fecha: Date = Date()) {
        let limpio = canal.trimmingCharacters(in: .whitespacesAndNewlines)
        if !documentoEnviadoCanal.isEmpty,
           !limpio.isEmpty,
           !documentoEnviadoCanal.localizedCaseInsensitiveContains(limpio) {
            documentoEnviadoCanal = "\(documentoEnviadoCanal) · \(limpio)"
        } else if !limpio.isEmpty {
            documentoEnviadoCanal = limpio
        }
        documentoEnviado = true
        documentoEnviadoFecha = fecha
    }

    func limpiarRegistroEnvio() {
        documentoEnviado = false
        documentoEnviadoCanal = ""
        documentoEnviadoFecha = nil
    }
    
    var desgloseTributario: (bruto: Int, retencion: Int, liquido: Int) {
        if boletaEmitida && montoBruto > 0 {
            if tipoDocumento == "eboleta_exenta" || tipoDocumento == "eboleta_afecta" || tipoRetencion == "sin_retencion" {
                return (montoBruto, 0, montoBruto)
            }
            if retencionSII > 0 || tipoRetencion == "emisor" || tipoRetencion == "receptor" {
                return (montoBruto, retencionSII, max(0, montoBruto - retencionSII))
            }
            let retencion = CalculadoraHonorarios.calcularRetencion(desdeBruto: montoBruto)
            return (montoBruto, retencion, max(0, montoBruto - retencion))
        }
        let reg = PerfilStorage.regimenActivo
        let calc = CalculadoraHonorarios.calcularDesglose(
            desdeBruto: max(0, monto),
            tipoDocumento: reg.tipoDocumentoAPI,
            tipoRetencion: reg.tipoRetencionAPI
        )
        return (calc.bruto, calc.retencion, calc.liquido)
    }
    
    init(
        id: UUID = UUID(),
        pacienteID: UUID,
        nombrePaciente: String,
        citaID: UUID? = nil,
        fecha: Date = Date(),
        monto: Int = 35000,
        medio: String = "Transferencia bancaria",
        observacion: String = "",
        boletaEmitida: Bool = false,
        folioBoleta: Int? = nil,
        urlPdfBoleta: String = "",
        retencionSII: Int = 0,
        montoBruto: Int = 0,
        tipoDocumento: String = "bhe",
        tipoRetencion: String = "",
        documentoEnviado: Bool = false,
        documentoEnviadoCanal: String = "",
        documentoEnviadoFecha: Date? = nil
    ) {
        self.id = id
        self.pacienteID = pacienteID
        self.nombrePaciente = nombrePaciente
        self.citaID = citaID
        self.fecha = fecha
        self.monto = monto
        self.medio = medio
        self.observacion = observacion
        self.boletaEmitida = boletaEmitida
        self.folioBoleta = folioBoleta
        self.urlPdfBoleta = urlPdfBoleta
        self.retencionSII = retencionSII
        self.montoBruto = montoBruto
        self.tipoDocumento = tipoDocumento
        self.tipoRetencion = tipoRetencion
        self.documentoEnviado = documentoEnviado
        self.documentoEnviadoCanal = documentoEnviadoCanal
        self.documentoEnviadoFecha = documentoEnviadoFecha
    }
}

// MARK: - Barra de Navegación Inferior (5 Pestañas)
enum PestañaApp: String, CaseIterable, Identifiable {
    case inicio = "Inicio"
    case agenda = "Agenda"
    case pacientes = "Pacientes"
    case pagos = "Finanzas"
    case perfil = "Mi consulta"
    
    var id: String { rawValue }
    
    var icono: String {
        switch self {
        case .inicio: return "heart.text.square.fill"
        case .agenda: return "calendar"
        case .pacientes: return "person.2.fill"
        case .pagos: return "doc.text.magnifyingglass"
        case .perfil: return "person.crop.circle.badge.checkmark"
        }
    }
}

struct ContentView: View {
    @Environment(\.modelContext) private var context
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared
    @ObservedObject private var demoManager = SincroniaDemoManager.shared

    @State private var pestañaActual: PestañaApp = {
        #if DEBUG
        for arg in ProcessInfo.processInfo.arguments {
            switch arg {
            case "--demo-tab=resumen": return .inicio
            case "--demo-tab=agenda": return .agenda
            case "--demo-tab=pacientes": return .pacientes
            case "--demo-tab=cobros": return .pagos
            case "--demo-tab=perfil": return .perfil
            default: break
            }
        }
        #endif
        return .inicio
    }()
    @AppStorage("ha_visto_onboarding_v1") private var haVistoOnboarding = false
    @State private var mostrarOnboarding = false
    
    var body: some View {
        VStack(spacing: 0) {
            if demoManager.modoDemoActivo {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles.rectangle.stack.fill")
                        .font(.subheadline.bold())
                    Text("Modo Demo (datos ficticios aislados)")
                        .font(.footnote.bold())
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Button("Reiniciar") {
                        demoManager.reiniciarDemo()
                    }
                    .font(.footnote.bold())
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .tint(.white)

                    Button("Salir") {
                        demoManager.desactivarModoDemo()
                    }
                    .font(.footnote.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.white)
                    .foregroundStyle(TemaSalud.indigo)
                    .clipShape(Capsule())
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(TemaSalud.indigo)
            }

            ZStack {
                switch pestañaActual {
                case .inicio:
                    InicioView(irAPestaña: { pestañaActual = $0 })
                case .agenda:
                    AgendaView()
                case .pacientes:
                    PacientesView()
                case .pagos:
                    PagosView()
                case .perfil:
                    PerfilProfesionalView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            barraNavegacionInferior
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .onAppear {
            #if DEBUG
            let args = ProcessInfo.processInfo.arguments
            if !args.contains("--demo-screenshots") && !args.contains("--demo-empty") && haVistoOnboarding && !demoManager.modoDemoActivo {
                GestorNotificaciones.solicitarPermiso()
            }
            #else
            if haVistoOnboarding {
                GestorNotificaciones.solicitarPermiso()
            }
            #endif
            if !haVistoOnboarding && !demoManager.modoDemoActivo {
                mostrarOnboarding = true
            }
            if UIApplication.shared.supportsAlternateIcons, UIApplication.shared.alternateIconName != nil {
                UIApplication.shared.setAlternateIconName(nil)
            }
            if UserDefaults.standard.string(forKey: "prof_profesion") == "Psicóloga Clínica" {
                UserDefaults.standard.removeObject(forKey: "prof_profesion")
            }
            if UserDefaults.standard.string(forKey: "prof_direccion") == "Santiago, Chile" {
                UserDefaults.standard.removeObject(forKey: "prof_direccion")
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave)) { _ in
            guard !demoManager.modoDemoActivo else { return }
            cloudManager.programarSincronizacionPorCambios(context: context)
            SincroniaCalendarManager.shared.programarReconciliacion(context: context)
        }
        .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)) { _ in
            guard !demoManager.modoDemoActivo else { return }
            cloudManager.programarSincronizacionSiCambioPerfil(context: context)
        }
        .onChange(of: pestañaActual) { _, _ in
            guard !demoManager.modoDemoActivo else { return }
            Task {
                await cloudManager.sincronizarSiCorrespondePorTiempo(context: context, intervaloMinimo: 20)
            }
        }
        .onAppear {
            SincroniaNavegacionRouter.shared.alCambiarPestaña = { destino in
                withAnimation(.snappy(duration: 0.2)) {
                    pestañaActual = destino
                }
            }
        }
        .sheet(isPresented: $mostrarOnboarding) {
            PantallaBienvenidaOnboardingView {
                haVistoOnboarding = true
            }
        }
    }
    
    private var barraNavegacionInferior: some View {
        HStack(spacing: 0) {
            ForEach(PestañaApp.allCases) { pestaña in
                let seleccionada = pestañaActual == pestaña
                Button {
                    withAnimation(.snappy(duration: 0.2)) {
                        pestañaActual = pestaña
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: pestaña.icono)
                            .font(.title3.weight(seleccionada ? .bold : .medium))
                            .foregroundStyle(seleccionada ? TemaSalud.primario : Color.secondary)
                        
                        Text(pestaña.rawValue)
                            .font(.caption.weight(seleccionada ? .bold : .medium))
                            .foregroundStyle(seleccionada ? TemaSalud.primario : Color.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(seleccionada ? TemaSalud.primario.opacity(0.10) : Color.clear)
                            .padding(.horizontal, 6)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.large)
        .padding(.horizontal, 8)
        .padding(.top, 6)
        .padding(.bottom, 2)
        .background(
            Rectangle()
                .fill(.regularMaterial)
                .shadow(color: Color.black.opacity(0.06), radius: 8, y: -2)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

// MARK: - Modal Directo para Regularizar Citas Pasadas sin Confirmar
struct SnapshotCambioCita: Identifiable {
    let id = UUID()
    let cambios: [(citaID: UUID, estadoAnterior: EstadoCita, cobrarAnterior: Bool)]
    let resumen: String
}

// Nota: RegularizarCitasPasadasSheet e InicioView viven ahora en SincroniaInicioViews.swift.

@ViewBuilder
func badgeEstadoCita(_ estado: EstadoCita, fechaCita: Date? = nil) -> some View {
    let esPasadaSinConfirmar = estado == .agendada && (fechaCita ?? .distantFuture) < Date()
    let color: Color = {
        if esPasadaSinConfirmar { return TemaSalud.advertencia }
        switch estado {
        case .agendada: return TemaSalud.primario
        case .realizada: return TemaSalud.exito
        case .inasistencia: return TemaSalud.advertencia
        case .cancelada: return TemaSalud.alerta
        }
    }()
    let texto = esPasadaSinConfirmar ? "Sin confirmar" : estado.rawValue

    Text(texto)
        .font(.footnote.bold())
        .lineLimit(1)
        .fixedSize()
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(color.opacity(0.14))
        .foregroundStyle(color)
        .clipShape(Capsule())
}

enum EstadoFinancieroSesion {
    case pendientePago
    case pasadoSinConfirmar
    case proyectadoFuturo
    case pagadoAnticipado
    case pagadoCancelada
    case pagadoInasistencia
    case inasistenciaSinCobro
    case pagadoSinBoleta
    case boletaEmitida(folio: Int?, enviado: Bool)

    static func resolver(pago: Pago?, estadoCita: EstadoCita, fechaCita: Date? = nil, cobrarInasistencia: Bool = false) -> EstadoFinancieroSesion? {
        if let pago {
            if pago.boletaEmitida {
                return .boletaEmitida(folio: pago.folioBoleta, enviado: pago.documentoEnviado)
            }
            switch estadoCita {
            case .agendada: return .pagadoAnticipado
            case .cancelada: return .pagadoCancelada
            case .inasistencia: return cobrarInasistencia ? .pagadoSinBoleta : .pagadoInasistencia
            case .realizada: return .pagadoSinBoleta
            }
        }
        switch estadoCita {
        case .realizada:
            return .pendientePago
        case .inasistencia:
            return cobrarInasistencia ? .pendientePago : .inasistenciaSinCobro
        case .agendada:
            if let fechaCita, fechaCita < Date() {
                return .pasadoSinConfirmar
            }
            return fechaCita != nil ? .proyectadoFuturo : .pendientePago
        case .cancelada:
            return nil
        }
    }

    var tituloBadge: String {
        switch self {
        case .pendientePago: return "Por cobrar"
        case .pasadoSinConfirmar: return "Asistencia por confirmar"
        case .proyectadoFuturo: return "Agendada"
        case .pagadoAnticipado: return "Pago anticipado"
        case .pagadoCancelada: return "Cancelada · Pago registrado"
        case .pagadoInasistencia: return "No asistió · Cobro acordado"
        case .inasistenciaSinCobro: return "No asistió · Sin cobro"
        case .pagadoSinBoleta: return "Por emitir"
        case .boletaEmitida(let folio, let enviado):
            let base = folio.map { "N° \($0)" } ?? "Emitida"
            return enviado ? "Enviada · \(base)" : "Emitida · \(base) · Envío pendiente"
        }
    }

    var icono: String {
        switch self {
        case .pendientePago, .pasadoSinConfirmar, .pagadoCancelada, .pagadoInasistencia: return "clock.badge.exclamationmark.fill"
        case .proyectadoFuturo: return "calendar.badge.clock"
        case .inasistenciaSinCobro: return "person.fill.xmark"
        case .pagadoAnticipado: return "clock.badge.checkmark.fill"
        case .pagadoSinBoleta: return "doc.badge.gearshape.fill"
        case .boletaEmitida(_, let enviado):
            return enviado ? "paperplane.circle.fill" : "checkmark.seal.fill"
        }
    }

    var color: Color {
        switch self {
        case .pendientePago, .pasadoSinConfirmar, .pagadoCancelada, .pagadoInasistencia, .pagadoSinBoleta:
            return TemaSalud.advertencia
        case .inasistenciaSinCobro:
            return .secondary
        case .proyectadoFuturo, .pagadoAnticipado:
            return TemaSalud.primario
        case .boletaEmitida:
            return TemaSalud.exito
        }
    }
}

@ViewBuilder
func badgeEstadoFinanciero(
    pago: Pago?,
    estadoCita: EstadoCita = .realizada,
    fechaCita: Date? = nil,
    cobrarInasistencia: Bool = false,
    compacto: Bool = false
) -> some View {
    if let estado = EstadoFinancieroSesion.resolver(pago: pago, estadoCita: estadoCita, fechaCita: fechaCita, cobrarInasistencia: cobrarInasistencia) {
        HStack(spacing: 5) {
            Image(systemName: estado.icono)
                .font(.footnote.bold())
            Text(estado.tituloBadge)
                .font(.footnote.bold())
        }
        .lineLimit(2)
        .minimumScaleFactor(0.85)
        .padding(.horizontal, compacto ? 8 : 10)
        .padding(.vertical, compacto ? 4 : 5)
        .background(estado.color.opacity(0.14))
        .foregroundStyle(estado.color)
        .clipShape(Capsule())
    }
}

@ViewBuilder
func detallesCitaStacked(modalidad: ModalidadAtencion, pago: Pago?, estado: EstadoCita, fechaCita: Date? = nil, cobrarInasistencia: Bool = false) -> some View {
    VStack(alignment: .leading, spacing: 5) {
        HStack(spacing: 5) {
            Image(systemName: modalidad.icono)
                .font(.footnote)
            Text(modalidad.rawValue.capitalized)
                .font(.footnote)
        }
        .foregroundStyle(.secondary)
        .lineLimit(1)

        badgeEstadoFinanciero(pago: pago, estadoCita: estado, fechaCita: fechaCita, cobrarInasistencia: cobrarInasistencia, compacto: true)
    }
}

/// Indicador visual de 5 etapas administrativas para pagos y documentos tributarios
struct IndicadorPipelineTributarioView: View {
    let pago: Pago
    let cita: Cita?

    private var atencionConfirmada: Bool {
        cita == nil || cita?.estado == .realizada || (cita?.estado == .inasistencia && cita?.cobrarInasistencia == true)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                let estadoLabel = atencionConfirmada
                    ? "Atención OK"
                    : (cita?.estado == .inasistencia ? "Inasistencia" : (cita?.estado == .cancelada ? "Cancelada" : "Por atender"))
                let estadoColor = atencionConfirmada
                    ? TemaSalud.exito
                    : (cita?.estado == .cancelada ? TemaSalud.alerta : TemaSalud.advertencia)
                pasoChip(
                    titulo: estadoLabel,
                    color: estadoColor,
                    completado: atencionConfirmada
                )
                pasoChip(
                    titulo: "Pago OK",
                    color: TemaSalud.exito,
                    completado: true
                )
                pasoChip(
                    titulo: pago.boletaEmitida ? (pago.folioBoleta.map { "SII N° \($0)" } ?? "Emitida") : "Falta boleta",
                    color: pago.boletaEmitida ? TemaSalud.exito : TemaSalud.advertencia,
                    completado: pago.boletaEmitida
                )
                if pago.boletaEmitida {
                    pasoChip(
                        titulo: pago.documentoEnviado ? "Enviada" : "Sin enviar",
                        color: pago.documentoEnviado ? TemaSalud.exito : TemaSalud.advertencia,
                        completado: pago.documentoEnviado
                    )
                }
            }

            if pago.boletaEmitida {
                if pago.documentoEnviado {
                    HStack(spacing: 5) {
                        Image(systemName: "paperplane.fill")
                            .font(.footnote)
                        let canalTexto = pago.documentoEnviadoCanal.isEmpty ? "Paciente" : pago.documentoEnviadoCanal
                        let fechaTexto = pago.documentoEnviadoFecha.map {
                            " • \(formatearFechaCompactaEspanol($0)) \(formatearHoraEspanol($0))"
                        } ?? ""
                        Text("Documento enviado por \(canalTexto)\(fechaTexto)")
                            .font(.footnote.weight(.medium))
                    }
                    .foregroundStyle(TemaSalud.exito)
                } else {
                    HStack(spacing: 5) {
                        Image(systemName: "envelope.badge.fill")
                            .font(.footnote)
                        Text("Comunicación pendiente: envía el documento al paciente por Correo o WhatsApp.")
                            .font(.footnote.weight(.medium))
                    }
                    .foregroundStyle(TemaSalud.advertencia)
                }
            }
        }
    }

    private func pasoChip(titulo: String, color: Color, completado: Bool) -> some View {
        HStack(spacing: 3) {
            Image(systemName: completado ? "checkmark.circle.fill" : "clock.fill")
                .font(.caption.bold())
            Text(titulo)
                .font(.caption.bold())
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .background(color.opacity(0.14))
        .foregroundStyle(color)
        .clipShape(Capsule())
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
}

func iconoFilaAjuste(_ systemName: String, color: Color = TemaSalud.primario) -> some View {
    ZStack {
        RoundedRectangle(cornerRadius: 9, style: .continuous)
            .fill(color.opacity(0.14))
            .frame(width: 34, height: 34)
        Image(systemName: systemName)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(color)
    }
}

// Nota: Agenda y Pacientes viven ahora en SincroniaAgendaViews.swift y SincroniaPacientesViews.swift.

// Nota: Finanzas (Por cobrar, Boletas, Estadísticas, Pagos) vive ahora en SincroniaFinanzasViews.swift.

// Nota: Mi consulta (Perfil, Glosas, Plantillas, Suscripción, Ayuda) vive ahora en SincroniaMiConsultaViews.swift.

enum PlanSuscripcion: String, CaseIterable, Identifiable {
    case semestral = "6 Meses"
    case anual = "Anual"
    case mensual = "Mensual"
    
    var id: String { rawValue }
    
    var productID: String {
        switch self {
        case .semestral: return SincroniaProductoID.semestral
        case .anual: return SincroniaProductoID.anual
        case .mensual: return SincroniaProductoID.mensual
        }
    }

    var titulo: String {
        switch self {
        case .semestral: return "Plan 6 Meses"
        case .anual: return "Plan Anual"
        case .mensual: return "Plan Mensual"
        }
    }
    
    var precioTexto: String {
        switch self {
        case .semestral: return "Primeros 6 meses $54.990 • Luego $74.990 / 6 meses"
        case .anual: return "$149.990 CLP / año"
        case .mensual: return "Primeros 6 meses $9.990/mes • Luego $14.990/mes"
        }
    }

    var precioCompacto: String {
        switch self {
        case .semestral: return "$54.990"
        case .anual: return "$149.990"
        case .mensual: return "$9.990"
        }
    }

    var sufijoPeriodo: String {
        switch self {
        case .semestral: return "6 meses"
        case .anual: return "año"
        case .mensual: return "mes"
        }
    }

    func precioMostrado(con producto: Product?, ofertaIntro: String? = nil) -> String {
        if let producto {
            if let ofertaIntro, !ofertaIntro.isEmpty {
                return "\(ofertaIntro) primeros 6m • Luego \(producto.displayPrice) / \(sufijoPeriodo)"
            }
            return "\(producto.displayPrice) / \(sufijoPeriodo)"
        }
        return precioTexto
    }

    func tituloBotonSuscripcion(con producto: Product?, ofertaElegible: Product.SubscriptionOffer? = nil) -> String {
        if let ofertaElegible {
            if ofertaElegible.paymentMode == .freeTrial {
                return "Comenzar Prueba Gratis (\(producto?.displayPrice ?? precioCompacto)/\(sufijoPeriodo))"
            }
            return "Suscribirme al \(titulo) (\(ofertaElegible.displayPrice))"
        }
        let precio = producto?.displayPrice ?? precioCompacto
        return "Suscribirme al \(titulo) (\(precio))"
    }
    
    var meses: Decimal {
        switch self {
        case .semestral: return 6
        case .anual: return 12
        case .mensual: return 1
        }
    }

    var equivalenteMensual: String {
        switch self {
        case .semestral: return "Equivale a $9.165/mes los primeros 6 meses • Cancela cuando quieras"
        case .anual: return "Equivale a $12.499/mes • Pagas 10 meses y tienes 12"
        case .mensual: return "6 meses promocionales a $9.990/mes • Cancela cuando quieras"
        }
    }
    
    var etiquetaAhorro: String? {
        switch self {
        case .semestral: return "MEJOR QUE MENSUAL"
        case .anual: return "PAGA 10, USA 12"
        case .mensual: return "6 MESES A $9.990"
        }
    }

    func equivalenteMensual(con producto: Product?, mensual productoMensual: Product?, resumenIntro: String? = nil) -> String {
        if let resumenIntro, !resumenIntro.isEmpty {
            return "\(resumenIntro) • Cancela cuando quieras"
        }
        guard let producto else {
            return equivalenteMensual
        }
        if self == .mensual {
            return "Facturación mensual flexible • cancela cuando quieras"
        }
        let precioPorMes = (producto.price / meses).formatted(producto.priceFormatStyle)
        if let productoMensual {
            let ahorro = (productoMensual.price * meses) - producto.price
            if ahorro > 0 {
                let ahorroTexto = ahorro.formatted(producto.priceFormatStyle)
                return "Equivale a \(precioPorMes)/mes • Ahorras \(ahorroTexto) vs. plan mensual"
            }
        }
        let detallePeriodo = self == .anual ? "Facturación anual" : "Facturación cada 6 meses"
        return "Equivale a \(precioPorMes)/mes • \(detallePeriodo)"
    }

    func etiquetaAhorro(con producto: Product?, mensual productoMensual: Product?, tieneOfertaIntro: Bool = false) -> String? {
        if tieneOfertaIntro {
            return self == .semestral ? "MEJOR QUE MENSUAL" : "6 MESES A $9.990"
        }
        if self == .mensual { return nil }
        guard let producto else {
            return etiquetaAhorro
        }
        if let productoMensual {
            let costoMensualEquivalente = productoMensual.price * meses
            let ahorro = costoMensualEquivalente - producto.price
            if ahorro > 0 {
                if self == .anual {
                    let proporcion = NSDecimalNumber(decimal: ahorro / costoMensualEquivalente).doubleValue
                    if proporcion >= 0.16 && proporcion <= 0.18 {
                        return "PAGA 10, USA 12"
                    }
                }
                return "AHORRA \(ahorro.formatted(producto.priceFormatStyle))"
            }
        }
        return self == .anual ? "MEJOR VALOR" : "PLAN 6 MESES"
    }
}

struct PantallaPaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var storeManager = SincroniaStoreManager.shared
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared
    @State private var planSeleccionado: PlanSuscripcion = {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--demo-plan=anual") { return .anual }
        if ProcessInfo.processInfo.arguments.contains("--demo-plan=mensual") { return .mensual }
        #endif
        return .semestral
    }()
    @State private var mostrarAlertaExito = false
    @State private var mostrarAlertaTienda = false
    @State private var tituloAlertaTienda = "Suscripción App Store"
    @State private var mensajeAlertaTienda = ""
    @State private var mostrarGestionSuscripciones = false
    @State private var mostrarAuthPruebaGratis = false
    
    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 10) {
                    cabeceraHero
                    if cloudManager.esEnPruebaGratuita {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 10) {
                                Image(systemName: "checkmark.seal.fill")
                                    .font(.title3)
                                    .foregroundStyle(TemaSalud.exito)
                                Text("Prueba gratuita activa · \(cloudManager.textoTiempoRestantePrueba) ($0 cobrado)")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.primary)
                                Spacer(minLength: 0)
                            }
                            Text("Durante tus primeros 30 días tienes boletas SII ilimitadas y cero cobros. Si no deseas continuar luego, pasas gratis al Plan Esencial ($0) sin emisión SII directa.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .padding(12)
                        .background(TemaSalud.exito.opacity(0.11))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    } else if SincroniaDemoManager.shared.modoDemoActivo {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 10) {
                                Image(systemName: "sparkles.rectangle.stack.fill")
                                    .font(.title3)
                                    .foregroundStyle(TemaSalud.primario)
                                Text("Modo Demo · Prueba gratuita PRO simulada (30 días restantes)")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.primary)
                                Spacer(minLength: 0)
                            }
                            Text("Al crear tu cuenta real recibes 30 días sin costo con boletas SII ilimitadas; después eliges tu plan PRO o sigues gratis en Plan Esencial ($0).")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .padding(12)
                        .background(TemaSalud.primario.opacity(0.10))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    } else if cloudManager.trialBloqueadoPorRut && !storeManager.esUsuarioPro {
                        Text("La prueba gratuita de 30 días sin costo ya fue utilizada anteriormente para este RUT SII. Puedes activar Sincronía PRO con los precios promocionales vigentes:")
                            .font(.footnote)
                            .foregroundStyle(TemaSalud.advertencia)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(TemaSalud.advertencia.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    } else if !storeManager.esUsuarioPro {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 8) {
                                Image(systemName: "gift.fill")
                                    .font(.title3)
                                    .foregroundStyle(TemaSalud.exito)
                                Text("Primeros 30 días sin costo — Hoy pagas $0")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.primary)
                            }
                            Text(
                                !cloudManager.estaAutenticado
                                    ? "Crea tu Cuenta Sincronía gratis para probar todas las funciones PRO durante 30 días sin ingresar tarjeta. Durante esos 30 días no se cobrará nada y luego aplican los precios indicados abajo."
                                    : "Los primeros 30 días para cuentas nuevas son 100% gratis ($0 cobrado hoy). Al terminar tu prueba, aplican los precios indicados abajo."
                            )
                                .font(.footnote)
                                .foregroundStyle(.secondary)

                            if !cloudManager.estaAutenticado {
                                Button {
                                    mostrarAuthPruebaGratis = true
                                } label: {
                                    Label("Activar 30 días gratis ($0 hoy)", systemImage: "person.badge.plus")
                                        .font(.subheadline.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(TemaSalud.exito)
                            }
                        }
                        .padding(12)
                        .background(TemaSalud.exito.opacity(0.11))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    listaBeneficios
                    comparativaPlanEsencialYPostPrueba
                    if !storeManager.esUsuarioPro || cloudManager.esEnPruebaGratuita {
                        selectorPlanes
                        botonAccionPrincipal
                    } else {
                        estadoProActivoCard
                    }
                    enlacesLegalesYRestaurar
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 22)
            }
            .background(TemaSalud.fondoSuave)
            .task {
                await storeManager.prepararTienda()
            }
            .manageSubscriptionsSheet(isPresented: $mostrarGestionSuscripciones)
            .sheet(isPresented: $mostrarAuthPruebaGratis) {
                SincroniaCuentaAuthSheetView(modoInicial: .crearCuenta) {
                    Task { await cloudManager.refrescarCuenta() }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .alert("¡Bienvenida a Sincronía PRO!", isPresented: $mostrarAlertaExito) {
                Button("Comenzar", role: .cancel) {
                    dismiss()
                }
            } message: {
                Text("Tu suscripción está activa. Ya tienes boletas y anulaciones SII ilimitadas, PDF oficial para Correo/WhatsApp y reportes avanzados.")
            }
            .alert(tituloAlertaTienda, isPresented: $mostrarAlertaTienda) {
                Button("Entendido", role: .cancel) {}
            } message: {
                Text(mensajeAlertaTienda)
            }
        }
    }
    
    private var cabeceraHero: some View {
        VStack(spacing: 6) {
            ZStack(alignment: .bottomTrailing) {
                Image("AppIcon-Master")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .stroke(Color(red: 0.78, green: 0.62, blue: 0.28).opacity(0.45), lineWidth: 1.4)
                    )
                    .shadow(color: Color.black.opacity(0.14), radius: 10, y: 4)
                
                Image(systemName: "sparkles")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(5)
                    .background(TemaSalud.primario)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(TemaSalud.fondoSuave, lineWidth: 2))
                    .offset(x: 5, y: 5)
            }
            .padding(.top, 2)
            
            HStack(spacing: 6) {
                Text("SINCRONÍA")
                    .font(.title2.bold())
                    .foregroundStyle(.primary)
                
                Text("PRO")
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(TemaSalud.gradientePro)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
            }
            
            Text("Tu consulta de salud en piloto automático")
                .font(.headline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.primary)
            
            Text("Concéntrate en tus pacientes: emite y anula boletas ante el SII sin límite mensual, automatiza el envío por correo y controla tus ingresos por semana.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)
        }
    }
    
    private var listaBeneficios: some View {
        VStack(spacing: 9) {
            itemBeneficio(
                icono: "doc.badge.gearshape.fill",
                color: TemaSalud.primario,
                titulo: "Emisión SII Directa sin Topes Mensuales",
                descripcion: "Emite BHE (Persona Natural o Sociedad con/sin retención) o e-Boletas 1ª Categoría (Exenta o Afecta IVA) sin límite mensual y con PDF oficial."
            )
            
            itemBeneficio(
                icono: "xmark.shield.fill",
                color: TemaSalud.alerta,
                titulo: "Anulación Directa en el SII sin Límites",
                descripcion: "Anula boletas o emite Notas de Crédito Electrónicas en el SII al instante directamente desde la app."
            )
            
            itemBeneficio(
                icono: "chart.bar.xaxis",
                color: TemaSalud.advertencia,
                titulo: "Control de Deudas y Reportes Excel / PDF",
                descripcion: "Separa deudas reales de ingresos proyectados, regulariza sesiones en bloque y exporta reportes contables en PDF y Excel."
            )
            
            itemBeneficio(
                icono: "paperplane.fill",
                color: TemaSalud.exito,
                titulo: "Envío Automático y Control de Entrega",
                descripcion: "Despacha cada boleta oficial en PDF al paciente o apoderado con glosas clínicas y verifica cuándo y por qué canal fue enviada."
            )
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var comparativaPlanEsencialYPostPrueba: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.shield.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(TemaSalud.primario)
                Text("¿Qué pasa después de los 30 días si no pago?")
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
            }

            Text("No hay ningún cobro automático. Pasas gratis al Plan Esencial ($0): conservas todos tus pacientes, agenda, citas, recordatorios, cobros manuales, analítica y tu Sitio Personal de Reservas. Solo se pausan las boletas SII directas y su anulación hasta que actives PRO.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top, spacing: 6) {
                    Text("• Plan Esencial ($0/mes):")
                        .font(.footnote.bold())
                        .foregroundStyle(.primary)
                    Text("Agenda, pacientes sin duplicados, Sitio de Reservas, recordatorios, analítica y cobros manuales.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                HStack(alignment: .top, spacing: 6) {
                    Text("• Sincronía PRO:")
                        .font(.footnote.bold())
                        .foregroundStyle(TemaSalud.primario)
                    Text("Todo lo anterior + boletas y anulación directa SII ilimitadas, PDF oficial para Correo/WhatsApp y reportes avanzados.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(TemaSalud.primario.opacity(0.18), lineWidth: 1)
        )
    }

    private var estadoProActivoCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.title2)
                    .foregroundStyle(TemaSalud.exito)
                VStack(alignment: .leading, spacing: 2) {
                    Text(tituloPlanActivo)
                        .font(.subheadline.bold())
                    if let renovacion = storeManager.fechaRenovacionActual {
                        Text("Vigente • Próxima renovación: \(formatearFechaEspanol(renovacion))")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Todas las funciones de Sincronía PRO están habilitadas en tu cuenta.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }

            if storeManager.planActivoID != nil {
                Button {
                    mostrarGestionSuscripciones = true
                } label: {
                    Label("Administrar o cancelar suscripción en Apple", systemImage: "person.badge.key.fill")
                        .font(.caption.bold())
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.bordered)
                .tint(TemaSalud.primario)
            }
        }
        .padding(14)
        .background(TemaSalud.exito.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(TemaSalud.exito.opacity(0.35), lineWidth: 1)
        )
    }

    private var tituloPlanActivo: String {
        switch storeManager.planActivoID {
        case SincroniaProductoID.semestral: return "Plan Sincronía PRO 6 Meses Activo"
        case SincroniaProductoID.anual: return "Plan Sincronía PRO Anual Activo"
        case SincroniaProductoID.mensual: return "Plan Sincronía PRO Mensual Activo"
        default: return "Suscripción Sincronía PRO Activa"
        }
    }
    
    private func itemBeneficio(icono: String, color: Color, titulo: String, descripcion: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.14))
                    .frame(width: 32, height: 32)
                Image(systemName: icono)
                    .font(.footnote.bold())
                    .foregroundStyle(color)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(titulo)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                Text(descripcion)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
        }
    }
    
    private var selectorPlanes: some View {
        VStack(spacing: 8) {
            if storeManager.cargandoProductos {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("Cargando planes vigentes desde App Store...")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            } else if let errorTienda = storeManager.errorTienda, storeManager.productosPorID.isEmpty {
                VStack(spacing: 6) {
                    Text(errorTienda)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button("Reintentar conexión con App Store") {
                        Task { await storeManager.cargarProductos() }
                    }
                    .font(.caption.bold())
                }
                .padding(.vertical, 4)
            }

            let productoMensual = storeManager.producto(paraID: PlanSuscripcion.mensual.productID)
            ForEach(PlanSuscripcion.allCases) { plan in
                let seleccionado = planSeleccionado == plan
                let producto = storeManager.producto(paraID: plan.productID)
                let introResumen = storeManager.textoResumenOfertaIntro(paraID: plan.productID)
                let introOferta = storeManager.ofertaIntroElegible(paraID: plan.productID)
                
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        planSeleccionado = plan
                    }
                } label: {
                    HStack(alignment: .center, spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Text(plan.titulo)
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                
                                if let etiqueta = plan.etiquetaAhorro(
                                    con: producto,
                                    mensual: productoMensual,
                                    tieneOfertaIntro: introOferta != nil
                                ) {
                                    Text(etiqueta)
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background((plan == .semestral || introOferta != nil ? TemaSalud.advertencia : TemaSalud.exito).opacity(0.16))
                                        .foregroundStyle(plan == .semestral || introOferta != nil ? TemaSalud.advertencia : TemaSalud.exito)
                                        .clipShape(Capsule())
                                        .fixedSize(horizontal: true, vertical: false)
                                }
                            }
                            
                            Text(plan.equivalenteMensual(con: producto, mensual: productoMensual, resumenIntro: introResumen))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            
                            Text(plan.precioMostrado(con: producto, ofertaIntro: introOferta?.displayPrice))
                                .font(.footnote.bold())
                                .foregroundStyle(TemaSalud.primario)
                        }
                        
                        Spacer(minLength: 4)
                        
                        Image(systemName: seleccionado ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(seleccionado ? TemaSalud.primario : .secondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(TemaSalud.tarjeta)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(
                                seleccionado ? TemaSalud.primario : Color.clear,
                                lineWidth: 2
                            )
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    private var botonAccionPrincipal: some View {
        let producto = storeManager.producto(paraID: planSeleccionado.productID)
        let introOferta = storeManager.ofertaIntroElegible(paraID: planSeleccionado.productID)
        return VStack(spacing: 8) {
            Button {
                ejecutarCompra()
            } label: {
                Group {
                    if storeManager.procesandoOperacion {
                        ProgressView().tint(.white)
                    } else {
                        Text(planSeleccionado.tituloBotonSuscripcion(con: producto, ofertaElegible: introOferta))
                            .font(.headline)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                    }
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 52)
                .padding(.vertical, 10)
                .padding(.horizontal, 14)
                .background(TemaSalud.gradienteSalud)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .shadow(color: TemaSalud.primario.opacity(0.35), radius: 10, y: 4)
            }
            .disabled(storeManager.procesandoOperacion || storeManager.cargandoProductos)
            
            Text("Con Cuenta Sincronía nueva tienes 30 días gratis sin tarjeta ($0 hoy). Al suscribirte en App Store aplican las tarifas vigentes y se renueva automáticamente salvo cancelación 24 horas antes del próximo período; si decides no continuar, mantienes tu Plan Esencial ($0).")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 2)
    }
    
    private var enlacesLegalesYRestaurar: some View {
        VStack(spacing: 6) {
            Button("Restaurar compras anteriores") {
                restaurarCompras()
            }
            .disabled(storeManager.procesandoOperacion)
            .font(.caption.bold())
            .foregroundStyle(.secondary)
            
            HStack(spacing: 10) {
                Link("Términos del Servicio", destination: URL(string: "\(SincroniaBackendConfig.baseURL)/terminos")!)
                Text("•")
                Link("Política de Privacidad", destination: URL(string: "\(SincroniaBackendConfig.baseURL)/privacidad")!)
            }
            .font(.caption)
            .foregroundStyle(.tertiary)
        }
        .padding(.top, 4)
    }
    
    private func ejecutarCompra() {
        Task {
            let resultado = await storeManager.comprar(productID: planSeleccionado.productID)
            switch resultado {
            case .exito:
                mostrarAlertaExito = true
            case .cancelada:
                break
            case .pendiente:
                tituloAlertaTienda = "Compra Pendiente"
                mensajeAlertaTienda = "Tu suscripción quedó pendiente de aprobación por Apple (por ejemplo, Solicitar Comprar). Se activará automáticamente al aprobarse."
                mostrarAlertaTienda = true
            case .productoNoDisponible(let detalle):
                tituloAlertaTienda = "Plan aún no disponible"
                mensajeAlertaTienda = detalle
                mostrarAlertaTienda = true
            case .fallida(let detalle):
                tituloAlertaTienda = "No se pudo completar la compra"
                mensajeAlertaTienda = detalle
                mostrarAlertaTienda = true
            }
        }
    }

    private func restaurarCompras() {
        Task {
            do {
                let restaurada = try await storeManager.restaurarCompras()
                if restaurada {
                    mostrarAlertaExito = true
                } else {
                    tituloAlertaTienda = "Sin suscripciones activas"
                    mensajeAlertaTienda = "No encontramos una suscripción Sincronía PRO vigente asociada a tu Apple ID."
                    mostrarAlertaTienda = true
                }
            } catch {
                tituloAlertaTienda = "Error al restaurar"
                mensajeAlertaTienda = "No pudimos sincronizar con App Store: \(error.localizedDescription)"
                mostrarAlertaTienda = true
            }
        }
    }
}





