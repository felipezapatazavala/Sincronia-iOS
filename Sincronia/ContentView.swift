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
        let finNuevo = inicio.addingTimeInterval(TimeInterval(duracionMinutos * 60))
        return citas.first { existente in
            if let excluyendoCitaID, existente.id == excluyendoCitaID {
                return false
            }
            guard existente.estado != .cancelada else { return false }
            let inicioExistente = existente.fecha
            let finExistente = inicioExistente.addingTimeInterval(TimeInterval(existente.duracion * 60))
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

        let contenido = UNMutableNotificationContent()
        if pacientes == 0 {
            contenido.title = "Sincronía: inicia tu gestión hoy"
            contenido.body = "Agrega tu primer paciente o importa tu listado para empezar a organizar tu consulta."
        } else if citas == 0 {
            contenido.title = "Sincronía: organiza tu agenda"
            contenido.body = "Ya tienes pacientes cargados; agenda tu próxima sesión o activa tu link de reservas."
        } else if pagosAll.isEmpty || boletasEmitidas == 0 {
            contenido.title = "Sincronía: cobros y boletas SII"
            contenido.body = "Registra los pagos de tus sesiones y emite tu boleta SII en segundos."
        } else {
            contenido.title = "Tu consulta te espera en Sincronía"
            contenido.body = "Llevas 48 h sin pasar: revisa tu agenda de la semana y boletas pendientes."
        }
        contenido.sound = .default

        let intervalo = max(60, segundos)
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
                return
            }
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

// MARK: - Formateadores Cacheados de Alto Rendimiento
private enum Formatters {
    static let localeCL = Locale(identifier: "es_CL")
    
    static let fechaLarga: DateFormatter = {
        let df = DateFormatter()
        df.locale = localeCL
        df.dateFormat = "EEEE d 'de' MMMM"
        return df
    }()
    
    static let fechaCompacta: DateFormatter = {
        let df = DateFormatter()
        df.locale = localeCL
        df.dateFormat = "EEE d MMM"
        return df
    }()

    static let mesAno: DateFormatter = {
        let df = DateFormatter()
        df.locale = localeCL
        df.dateFormat = "MMMM yyyy"
        return df
    }()
    
    static let hora: DateFormatter = {
        let df = DateFormatter()
        df.locale = localeCL
        df.dateFormat = "HH:mm"
        return df
    }()
    
    static let moneda: NumberFormatter = {
        let nf = NumberFormatter()
        nf.numberStyle = .currency
        nf.locale = localeCL
        nf.maximumFractionDigits = 0
        return nf
    }()
}

func formatearFechaEspanol(_ fecha: Date, formato: String? = nil) -> String {
    if let f = formato {
        let df = DateFormatter()
        df.locale = Formatters.localeCL
        df.dateFormat = f
        return df.string(from: fecha).capitalized
    }
    return Formatters.fechaLarga.string(from: fecha).capitalized
}

func formatearFechaCompactaEspanol(_ fecha: Date) -> String {
    Formatters.fechaCompacta.string(from: fecha).capitalized
}

func formatearMesAnoEspanol(_ fecha: Date) -> String {
    Formatters.mesAno.string(from: fecha).capitalized
}

func formatearHoraEspanol(_ fecha: Date) -> String {
    Formatters.hora.string(from: fecha) + " hrs"
}

func formatearPesos(_ valor: Int) -> String {
    Formatters.moneda.string(from: NSNumber(value: valor)) ?? "$\(valor)"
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
    case inicio = "Resumen"
    case agenda = "Agenda"
    case pacientes = "Pacientes"
    case pagos = "Cobros y SII"
    case perfil = "Mi Consulta"
    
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
            if !ProcessInfo.processInfo.arguments.contains("--demo-screenshots") {
                GestorNotificaciones.solicitarPermiso()
            }
            #else
            GestorNotificaciones.solicitarPermiso()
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
                            .minimumScaleFactor(0.7)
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

struct RegularizarCitasPasadasSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Cita.fecha, order: .forward) private var todasLasCitas: [Cita]
    @State private var citaParaEditar: Cita? = nil
    @State private var seleccionMultiple = false
    @State private var idsSeleccionados: Set<UUID> = []
    @State private var ultimoCambioDeshacer: SnapshotCambioCita? = nil

    private var pasadasSinConfirmar: [Cita] {
        let ahora = Date()
        return todasLasCitas.filter { $0.estado == .agendada && $0.fecha < ahora }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let snap = ultimoCambioDeshacer {
                    bannerDeshacerRegularizacion(snap)
                }

                if pasadasSinConfirmar.isEmpty {
                    ContentUnavailableView(
                        "Agenda regularizada",
                        systemImage: "checkmark.seal.fill",
                        description: Text("No quedan citas pasadas pendientes de confirmar.")
                    )
                } else {
                    List {
                        Section {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Las citas pasadas sin confirmar no se suman a tus Ingresos Proyectados futuros. Puedes actualizarlas una a una o activar la selección múltiple para regularizar varias a la vez.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)

                                HStack(spacing: 10) {
                                    Button {
                                        withAnimation(.snappy(duration: 0.2)) {
                                            seleccionMultiple.toggle()
                                            if !seleccionMultiple {
                                                idsSeleccionados.removeAll()
                                            }
                                        }
                                    } label: {
                                        Label(
                                            seleccionMultiple ? "Salir selección múltiple" : "Selección múltiple",
                                            systemImage: seleccionMultiple ? "checkmark.circle.fill" : "checklist"
                                        )
                                        .font(.footnote.bold())
                                    }
                                    .buttonStyle(.bordered)
                                    .tint(TemaSalud.primario)

                                    if seleccionMultiple {
                                        let todasSeleccionadas = !pasadasSinConfirmar.isEmpty && pasadasSinConfirmar.allSatisfy { idsSeleccionados.contains($0.id) }
                                        Button {
                                            if todasSeleccionadas {
                                                idsSeleccionados.removeAll()
                                            } else {
                                                idsSeleccionados = Set(pasadasSinConfirmar.map { $0.id })
                                            }
                                        } label: {
                                            Text(todasSeleccionadas ? "Ninguna" : "Todas (\(pasadasSinConfirmar.count))")
                                                .font(.footnote.bold())
                                        }
                                        .buttonStyle(.bordered)
                                        .tint(TemaSalud.indigo)
                                    }
                                }
                            }
                            .padding(.vertical, 2)
                        }

                        Section("Citas pasadas pendientes (\(pasadasSinConfirmar.count))") {
                            ForEach(pasadasSinConfirmar) { cita in
                                let marcada = idsSeleccionados.contains(cita.id)
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack(spacing: 10) {
                                        if seleccionMultiple {
                                            Button {
                                                if marcada {
                                                    idsSeleccionados.remove(cita.id)
                                                } else {
                                                    idsSeleccionados.insert(cita.id)
                                                }
                                            } label: {
                                                Image(systemName: marcada ? "checkmark.square.fill" : "square")
                                                    .font(.title3)
                                                    .foregroundStyle(marcada ? TemaSalud.primario : .secondary)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(cita.nombrePaciente)
                                                .font(.headline)
                                            Text("\(formatearFechaCompactaEspanol(cita.fecha)) • \(formatearHoraEspanol(cita.fecha)) hrs • \(cita.modalidad.rawValue.capitalized)")
                                                .font(.footnote)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        SincroniaPillBadge(
                                            texto: "Sin confirmar",
                                            icono: "clock.badge.exclamationmark.fill",
                                            color: TemaSalud.advertencia
                                        )
                                    }
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        if seleccionMultiple {
                                            if marcada {
                                                idsSeleccionados.remove(cita.id)
                                            } else {
                                                idsSeleccionados.insert(cita.id)
                                            }
                                        }
                                    }

                                    if !seleccionMultiple {
                                        LazyVGrid(
                                            columns: [
                                                GridItem(.flexible(), spacing: 10),
                                                GridItem(.flexible(), spacing: 10)
                                            ],
                                            spacing: 10
                                        ) {
                                            Button {
                                                aplicarEstado([cita], estado: .realizada, cobrarInasistencia: false)
                                            } label: {
                                                HStack(spacing: 5) {
                                                    Image(systemName: "checkmark.circle.fill")
                                                    Text("Realizada")
                                                }
                                                .font(.footnote.bold())
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.8)
                                                .frame(maxWidth: .infinity, minHeight: 40)
                                            }
                                            .buttonStyle(.borderedProminent)
                                            .tint(TemaSalud.exito)

                                            Menu {
                                                Button {
                                                    aplicarEstado([cita], estado: .inasistencia, cobrarInasistencia: false)
                                                } label: {
                                                    Label("Inasistencia (sin cobro)", systemImage: "person.fill.xmark")
                                                }
                                                Button {
                                                    aplicarEstado([cita], estado: .inasistencia, cobrarInasistencia: true)
                                                } label: {
                                                    Label("Inasistencia (cobro acordado)", systemImage: "dollarsign.circle.fill")
                                                }
                                            } label: {
                                                HStack(spacing: 5) {
                                                    Image(systemName: "person.fill.xmark")
                                                    Text("Inasistencia")
                                                }
                                                .font(.footnote.bold())
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.8)
                                                .frame(maxWidth: .infinity, minHeight: 40)
                                            }
                                            .buttonStyle(.bordered)
                                            .tint(TemaSalud.advertencia)

                                            Button {
                                                aplicarEstado([cita], estado: .cancelada, cobrarInasistencia: false)
                                            } label: {
                                                HStack(spacing: 5) {
                                                    Image(systemName: "xmark.circle")
                                                    Text("Cancelada")
                                                }
                                                .font(.footnote.bold())
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.8)
                                                .frame(maxWidth: .infinity, minHeight: 40)
                                            }
                                            .buttonStyle(.bordered)
                                            .tint(TemaSalud.alerta)

                                            Button {
                                                citaParaEditar = cita
                                            } label: {
                                                HStack(spacing: 5) {
                                                    Image(systemName: "calendar")
                                                    Text("Detalle / Fecha")
                                                }
                                                .font(.footnote.bold())
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.8)
                                                .frame(maxWidth: .infinity, minHeight: 40)
                                            }
                                            .buttonStyle(.bordered)
                                            .tint(TemaSalud.primario)
                                        }
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                    .listStyle(.insetGrouped)

                    if seleccionMultiple && !idsSeleccionados.isEmpty {
                        barraAccionesMasivas
                    }
                }
            }
            .navigationTitle("Regularizar Citas")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Listo") { dismiss() }.bold()
                }
            }
            .sheet(item: $citaParaEditar) { c in
                DetalleCitaView(cita: c)
            }
        }
    }

    private var barraAccionesMasivas: some View {
        let elegidas = pasadasSinConfirmar.filter { idsSeleccionados.contains($0.id) }
        return VStack(alignment: .leading, spacing: 8) {
            Text("\(elegidas.count) sesión(es) seleccionada(s)")
                .font(.footnote.bold())
                .foregroundStyle(.secondary)
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8)
                ],
                spacing: 8
            ) {
                Button {
                    aplicarEstado(elegidas, estado: .realizada, cobrarInasistencia: false)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Realizadas")
                    }
                    .font(.footnote.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(.borderedProminent)
                .tint(TemaSalud.exito)

                Menu {
                    Button("Inasistencia sin cobro") {
                        aplicarEstado(elegidas, estado: .inasistencia, cobrarInasistencia: false)
                    }
                    Button("Inasistencia con cobro acordado") {
                        aplicarEstado(elegidas, estado: .inasistencia, cobrarInasistencia: true)
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "person.fill.xmark")
                        Text("Inasistencia")
                    }
                    .font(.footnote.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(.borderedProminent)
                .tint(TemaSalud.advertencia)

                Button {
                    aplicarEstado(elegidas, estado: .cancelada, cobrarInasistencia: false)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "xmark.circle.fill")
                        Text("Canceladas")
                    }
                    .font(.footnote.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(.bordered)
                .tint(TemaSalud.alerta)

                Button {
                    idsSeleccionados.removeAll()
                } label: {
                    Text("Limpiar selección")
                        .font(.footnote.bold())
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(12)
        .background(TemaSalud.tarjeta)
        .overlay(Divider(), alignment: .top)
    }

    private func bannerDeshacerRegularizacion(_ snap: SnapshotCambioCita) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "arrow.uturn.backward.circle.fill")
                .foregroundStyle(TemaSalud.primario)
            Text(snap.resumen)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(2)
            Spacer()
            Button("Deshacer") {
                deshacerUltimoCambio(snap)
            }
            .font(.footnote.bold())
            .buttonStyle(.borderedProminent)
            .tint(TemaSalud.primario)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(TemaSalud.primario.opacity(0.10))
        .overlay(Divider(), alignment: .bottom)
    }

    private func aplicarEstado(_ lista: [Cita], estado: EstadoCita, cobrarInasistencia: Bool) {
        guard !lista.isEmpty else { return }
        let snapItems = lista.map { ($0.id, $0.estado, $0.cobrarInasistencia) }
        for c in lista {
            c.estado = estado
            c.cobrarInasistencia = (estado == .inasistencia) ? cobrarInasistencia : false
            GestorNotificaciones.cancelar(citaID: c.id)
        }
        try? context.save()
        idsSeleccionados.removeAll()
        let sufijo = estado == .inasistencia ? (cobrarInasistencia ? " (cobro acordado)" : " (sin cobro)") : ""
        let etiqueta = lista.count == 1
            ? "1 cita marcada como \(estado.rawValue)\(sufijo)"
            : "\(lista.count) citas marcadas como \(estado.rawValue)\(sufijo)"
        withAnimation(.snappy(duration: 0.2)) {
            ultimoCambioDeshacer = SnapshotCambioCita(cambios: snapItems, resumen: etiqueta)
        }
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
    }

    private func deshacerUltimoCambio(_ snap: SnapshotCambioCita) {
        let mapa = Dictionary(todasLasCitas.map { ($0.id, $0) }, uniquingKeysWith: { actual, _ in actual })
        for item in snap.cambios {
            if let c = mapa[item.citaID] {
                c.estado = item.estadoAnterior
                c.cobrarInasistencia = item.cobrarAnterior
                if item.estadoAnterior == .agendada {
                    GestorNotificaciones.programar(cita: c)
                }
            }
        }
        try? context.save()
        withAnimation(.snappy(duration: 0.2)) {
            ultimoCambioDeshacer = nil
        }
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
    }
}

// MARK: - Pestaña 1: Inicio (Panel Ejecutivo Clínico)
struct InicioView: View {
    var irAPestaña: (PestañaApp) -> Void = { _ in }
    
    @ObservedObject private var storeManager = SincroniaStoreManager.shared
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared
    @ObservedObject private var bookingCache = SincroniaBookingCache.shared
    @ObservedObject private var demoManager = SincroniaDemoManager.shared
    @Query private var citas: [Cita]
    @Query private var pacientes: [Paciente]
    @Query private var pagos: [Pago]
    @Query private var bloqueos: [BloqueoAgenda]
    
    @AppStorage("prof_nombre") private var nombreProfesional = ""
    @AppStorage("prof_profesion") private var profesion = ""
    @AppStorage("preferirGmail") private var preferirGmail = true
    @Environment(\.openURL) private var openURL
    
    @State private var mostrarNuevaCita: Bool = {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("--demo-modal=cita")
        #else
        return false
        #endif
    }()
    @State private var mostrarNuevoPaciente = false
    @State private var mostrarNuevoPago: Bool = {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("--demo-modal=pago")
        #else
        return false
        #endif
    }()
    @State private var mostrarRecordatoriosHoy = false
    @State private var mostrarConfigBooking = false
    @State private var mostrarRegularizarPasadas = false
    @State private var citaSeleccionada: Cita?
    @State private var mostrarPaywall: Bool = {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("--demo-modal=paywall")
        #else
        return false
        #endif
    }()
    
    private let calendario = Calendar.current
    
    private var citasHoy: [Cita] {
        citas.filter { calendario.isDateInToday($0.fecha) }.sorted { $0.fecha < $1.fecha }
    }

    private var proximaCitaHoy: Cita? {
        citasHoy.first { $0.estado == .agendada }
    }
    
    private var mapaPagosPorCita: [UUID: Pago] {
        Dictionary(
            pagos.compactMap { p in
                guard let cid = p.citaID else { return nil }
                return (cid, p)
            },
            uniquingKeysWith: { primero, _ in primero }
        )
    }

    private var idsCitasPagadas: Set<UUID> {
        Set(mapaPagosPorCita.keys)
    }
    
    private var totalActivos: Int {
        pacientes.filter { $0.esActivo }.count
    }

    private var citasDeudaEfectiva: [Cita] {
        citas.filter { ($0.estado == .realizada || ($0.estado == .inasistencia && $0.cobrarInasistencia)) && !idsCitasPagadas.contains($0.id) }
    }

    private var citasPasadasSinConfirmar: [Cita] {
        let ahora = Date()
        return citas.filter { $0.estado == .agendada && $0.fecha < ahora }.sorted { $0.fecha < $1.fecha }
    }

    private var boletasSinEnviarCount: Int {
        pagos.filter { $0.boletaEmitida && !$0.documentoEnviado }.count
    }

    private var pagosListosBoletaCount: Int {
        let mapaCitas = Dictionary(citas.map { ($0.id, $0) }, uniquingKeysWith: { actual, _ in actual })
        return pagos.filter { pago in
            guard !pago.boletaEmitida, let cid = pago.citaID else { return false }
            guard let cita = mapaCitas[cid] else { return false }
            return cita.estado == .realizada || (cita.estado == .inasistencia && cita.cobrarInasistencia)
        }.count
    }
    
    private var citasMesActual: [Cita] {
        citas.filter {
            calendario.isDate($0.fecha, equalTo: Date(), toGranularity: .month) &&
            calendario.isDate($0.fecha, equalTo: Date(), toGranularity: .year)
        }
    }
    
    private var realizadasMes: Int {
        citasMesActual.filter { $0.estado == .realizada }.count
    }
    
    private var totalIngresosMes: Int {
        pagos.filter {
            calendario.isDate($0.fecha, equalTo: Date(), toGranularity: .month) &&
            calendario.isDate($0.fecha, equalTo: Date(), toGranularity: .year)
        }.reduce(0) { $0 + $1.monto }
    }
    
    private var montoDeudaEfectiva: Int {
        let mapaPac = Dictionary(pacientes.map { ($0.id, $0) }, uniquingKeysWith: { actual, _ in actual })
        return citasDeudaEfectiva.reduce(0) { total, cita in
            total + (mapaPac[cita.pacienteID]?.valorSesion ?? 35000)
        }
    }

    private var resumenMesAnalitica: ResumenAnaliticaClinica {
        let ahora = Date()
        let iniMes = calendario.date(from: calendario.dateComponents([.year, .month], from: ahora)) ?? ahora
        let finMes = calendario.date(byAdding: .month, value: 1, to: iniMes) ?? ahora
        return AnaliticaClinicaCalculator.calcular(
            citas: citas,
            pagos: pagos,
            pacientes: pacientes,
            bloqueos: bloqueos,
            inicioPeriodo: iniMes,
            finExclusivoPeriodo: finMes,
            horarioSemanalAgendaPublica: bookingCache.weeklyScheduleParaAnalitica,
            metaSemanalManual: AnaliticaConfigStorage.metaHorasSemanales,
            ahora: ahora
        )
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    cabeceraBienvenida
                    bloqueAccionesUrgentesYAtajos
                    seccionCitasDeHoy
                    bloqueAlertasDirectasInicio
                    TarjetaDestacadaAgendaPublicaView(compacto: true) {
                        mostrarConfigBooking = true
                    }
                    tarjetaResumenMensualConsolidado
                    tarjetaPromocionPremium
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            }
            .background(TemaSalud.fondoSuave)
            .navigationTitle("Resumen")
            .sheet(isPresented: $mostrarNuevaCita) {
                FormularioCitaView()
            }
            .sheet(isPresented: $mostrarNuevoPaciente) {
                FormularioPacienteView()
            }
            .sheet(isPresented: $mostrarNuevoPago) {
                FormularioPagoView()
            }
            .sheet(isPresented: $mostrarRecordatoriosHoy) {
                AsistenteRecordatoriosDiaView(
                    fecha: Date(),
                    citas: citasHoy.filter { $0.estado == .agendada },
                    pacientes: pacientes,
                    preferirGmail: preferirGmail
                )
            }
            .sheet(isPresented: $mostrarConfigBooking) {
                NavigationStack {
                    SincroniaBookingConfigView()
                        .toolbar {
                            ToolbarItem(placement: .topBarLeading) {
                                Button("Cerrar") { mostrarConfigBooking = false }
                            }
                        }
                }
            }
            .sheet(isPresented: $mostrarRegularizarPasadas) {
                RegularizarCitasPasadasSheet()
            }
            .sheet(item: $citaSeleccionada) { cita in
                DetalleCitaView(cita: cita)
            }
            .sheet(isPresented: $mostrarPaywall) {
                PantallaPaywallView()
            }
            .task {
                await SincroniaBHEService.shared.sincronizarCupoDesdeServidor()
            }
        }
    }
    
    private var cabeceraBienvenida: some View {
        HStack(spacing: 12) {
            if let data = PerfilStorage.fotoData, let uiImg = UIImage(data: data) {
                Image(uiImage: uiImg)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 52, height: 52)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.white.opacity(0.6), lineWidth: 2))
            } else {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.2))
                        .frame(width: 52, height: 52)
                    Image(systemName: "stethoscope")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.white)
                }
            }
            
            VStack(alignment: .leading, spacing: 3) {
                Text(nombreProfesional.isEmpty ? "¡Hola! Bienvenida a Sincronía" : "Hola, \(nombreProfesional)")
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                    .lineLimit(2)
                if !profesion.isEmpty {
                    Text(profesion)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.92))
                }
                Text("\(totalActivos) pacientes activos • \(citasHoy.count) sesiones hoy")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.88))
            }
            
            Spacer(minLength: 4)
        }
        .padding(14)
        .background(TemaSalud.gradienteSalud)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var bloqueAccionesUrgentesYAtajos: some View {
        ViewThatFits(in: .horizontal) {
            Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                GridRow {
                    botonAccionRapida(titulo: "Agendar Cita", icono: "calendar.badge.plus", color: TemaSalud.primario) {
                        mostrarNuevaCita = true
                    }
                    botonAccionRapida(titulo: "Registrar Pago", icono: "creditcard.fill", color: TemaSalud.exito) {
                        mostrarNuevoPago = true
                    }
                    botonAccionRapida(titulo: "Nuevo Paciente", icono: "person.badge.plus", color: TemaSalud.indigo) {
                        mostrarNuevoPaciente = true
                    }
                }
            }
            VStack(spacing: 8) {
                botonAccionRapida(titulo: "Agendar Cita", icono: "calendar.badge.plus", color: TemaSalud.primario) {
                    mostrarNuevaCita = true
                }
                botonAccionRapida(titulo: "Registrar Pago", icono: "creditcard.fill", color: TemaSalud.exito) {
                    mostrarNuevoPago = true
                }
                botonAccionRapida(titulo: "Nuevo Paciente", icono: "person.badge.plus", color: TemaSalud.indigo) {
                    mostrarNuevoPaciente = true
                }
            }
        }
    }

    @ViewBuilder
    private var bloqueAlertasDirectasInicio: some View {
        let pasadas = citasPasadasSinConfirmar.count
        let deudas = citasDeudaEfectiva.count
        let boletasPend = pagosListosBoletaCount
        let sinEnviar = boletasSinEnviarCount
        let rutInvalido = !PerfilStorage.rutSII.isEmpty && !ValidadorRUT.esValido(PerfilStorage.rutSII)

        if pasadas > 0 || deudas > 0 || boletasPend > 0 || sinEnviar > 0 || rutInvalido {
            VStack(spacing: 10) {
                if pasadas > 0 {
                    filaAlertaDirecta(
                        titulo: "\(pasadas) cita(s) pasada(s) sin confirmar",
                        detalle: "No se suman a tus proyecciones hasta marcar si se realizaron o cancelaron.",
                        icono: "clock.badge.questionmark",
                        color: TemaSalud.advertencia,
                        etiquetaBoton: "Regularizar"
                    ) {
                        mostrarRegularizarPasadas = true
                    }
                }
                if deudas > 0 {
                    filaAlertaDirecta(
                        titulo: "Deuda efectiva: \(formatearPesos(montoDeudaEfectiva))",
                        detalle: "\(deudas) atención(es) realizada(s) aún pendientes de pago.",
                        icono: "creditcard.trianglebadge.exclamationmark",
                        color: TemaSalud.advertencia,
                        etiquetaBoton: "Cobrar"
                    ) {
                        irAPestaña(.pagos)
                    }
                }
                if boletasPend > 0 {
                    filaAlertaDirecta(
                        titulo: "\(boletasPend) boleta(s) SII pendiente(s) de emitir",
                        detalle: "Atenciones ya pagadas listas para emitir boleta y enviar por correo.",
                        icono: "doc.badge.gearshape.fill",
                        color: TemaSalud.advertencia,
                        etiquetaBoton: "Emitir SII"
                    ) {
                        irAPestaña(.pagos)
                    }
                }
                if sinEnviar > 0 {
                    filaAlertaDirecta(
                        titulo: "\(sinEnviar) boleta(s) emitida(s) sin enviar al paciente",
                        detalle: "Completa el envío por Correo o WhatsApp para cerrar el ciclo administrativo.",
                        icono: "paperplane.circle.fill",
                        color: TemaSalud.advertencia,
                        etiquetaBoton: "Enviar"
                    ) {
                        irAPestaña(.pagos)
                    }
                }
                if rutInvalido {
                    filaAlertaDirecta(
                        titulo: "RUT SII inválido en Mi Consulta",
                        detalle: "Corrige tu RUT emisor para evitar rechazos al emitir boletas.",
                        icono: "exclamationmark.triangle.fill",
                        color: TemaSalud.alerta,
                        etiquetaBoton: "Corregir"
                    ) {
                        irAPestaña(.perfil)
                    }
                }
            }
        }
    }

    private func filaAlertaDirecta(
        titulo: String,
        detalle: String,
        icono: String,
        color: Color,
        etiquetaBoton: String,
        accion: @escaping () -> Void
    ) -> some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: icono)
                .font(.title3.weight(.semibold))
                .foregroundStyle(color)

            VStack(alignment: .leading, spacing: 3) {
                Text(titulo)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                Text(detalle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 6)

            Button(action: accion) {
                Text(etiquetaBoton)
                    .font(.footnote.bold())
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(color)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .fixedSize(horizontal: true, vertical: false)
        }
        .padding(13)
        .background(TemaSalud.tarjeta)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(color.opacity(0.28), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
    
    private func botonAccionRapida(titulo: String, icono: String, color: Color, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(color.opacity(0.14))
                        .frame(width: 40, height: 40)
                    Image(systemName: icono)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(color)
                }
                Text(titulo)
                    .font(.footnote.bold())
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity, minHeight: 92, maxHeight: .infinity)
            .padding(.vertical, 12)
            .padding(.horizontal, 8)
            .background(TemaSalud.tarjeta)
            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .stroke(color.opacity(0.16), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.04), radius: 6, y: 2)
        }
        .buttonStyle(.plain)
    }

    private var tarjetaResumenMensualConsolidado: some View {
        Button {
            irAPestaña(.pagos)
        } label: {
            SincroniaSeccionCard {
                HStack {
                    Text("Resumen de \(formatearMesAnoEspanol(Date()))")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Spacer()
                    Label("Ver Analítica", systemImage: "chart.bar.xaxis")
                        .font(.footnote.bold())
                        .foregroundStyle(TemaSalud.primario)
                }

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        itemResumenMensual(
                            titulo: "Ingresos del mes",
                            valor: formatearPesos(totalIngresosMes),
                            detalle: "Cobros registrados",
                            color: TemaSalud.exito
                        )
                        Divider()
                        itemResumenMensual(
                            titulo: "Actividad clínica",
                            valor: "\(realizadasMes) realizadas",
                            detalle: "Ocupación \(AnaliticaClinicaCalculator.formatearPorcentaje(resumenMesAnalitica.ocupacionEfectivaPct))",
                            color: TemaSalud.primario
                        )
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        itemResumenMensual(
                            titulo: "Ingresos del mes",
                            valor: formatearPesos(totalIngresosMes),
                            detalle: "Cobros registrados",
                            color: TemaSalud.exito
                        )
                        Divider()
                        itemResumenMensual(
                            titulo: "Actividad clínica",
                            valor: "\(realizadasMes) realizadas",
                            detalle: "Ocupación \(AnaliticaClinicaCalculator.formatearPorcentaje(resumenMesAnalitica.ocupacionEfectivaPct))",
                            color: TemaSalud.primario
                        )
                    }
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func itemResumenMensual(titulo: String, valor: String, detalle: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(titulo)
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
            Text(valor)
                .font(.title3.bold())
                .foregroundStyle(color)
                .minimumScaleFactor(0.8)
            Text(detalle)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var etiquetaEstadoProTarjeta: some View {
        let enPrueba = cloudManager.esEnPruebaGratuita
        let dias = cloudManager.diasRestantesPruebaGratuita
        return SincroniaPillBadge(
            texto: enPrueba ? "Prueba \(dias)d" : (GestorBoletas.esUsuarioPro ? "PRO" : "Plan Esencial"),
            icono: GestorBoletas.esUsuarioPro ? "crown.fill" : nil,
            color: GestorBoletas.esUsuarioPro ? TemaSalud.indigo : TemaSalud.primario,
            rellenoSolido: GestorBoletas.esUsuarioPro
        )
    }
    
    private var tarjetaPromocionPremium: some View {
        Group {
            if demoManager.modoDemoActivo {
                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: "crown.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(TemaSalud.indigo)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Sincronía PRO")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text("30 días restantes (Demo)")
                            .font(.footnote)
                            .foregroundStyle(TemaSalud.exito)
                    }
                    Spacer(minLength: 6)
                    Button("Salir") {
                        demoManager.desactivarModoDemo()
                    }
                    .font(.footnote.bold())
                    .buttonStyle(.bordered)
                    .tint(TemaSalud.indigo)
                }
                .padding(14)
                .background(TemaSalud.tarjeta.opacity(0.92))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else if cloudManager.esEnPruebaGratuita {
                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: "crown.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(TemaSalud.indigo)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Sincronía PRO · Prueba gratuita")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(cloudManager.textoTiempoRestantePrueba)
                            .font(.footnote.bold())
                            .foregroundStyle(TemaSalud.exito)
                    }

                    Spacer(minLength: 6)

                    Button("Planes") {
                        mostrarPaywall = true
                    }
                    .font(.footnote.bold())
                    .buttonStyle(.bordered)
                    .tint(TemaSalud.primario)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(TemaSalud.tarjeta.opacity(0.88))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else if GestorBoletas.esUsuarioPro {
                let textoDiasSub = cloudManager.textoDiasRestantesSuscripcion(
                    renovacionApple: SincroniaStoreManager.shared.fechaRenovacionActual
                )
                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: "crown.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(TemaSalud.indigo)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Sincronía PRO")
                            .font(.footnote.weight(.semibold))
                        Text(textoDiasSub.isEmpty ? "Suscripción activa" : "\(textoDiasSub) de suscripción")
                            .font(.footnote.bold())
                            .foregroundStyle(TemaSalud.exito)
                    }
                    Spacer()
                    etiquetaEstadoProTarjeta
                }
                .padding(14)
                .background(TemaSalud.tarjeta.opacity(0.92))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Plan Esencial ($0)")
                            .font(.subheadline.bold())
                            .foregroundStyle(.primary)
                        Text(
                            cloudManager.trialBloqueadoPorRut
                                ? "Prueba gratuita finalizada (0 días)"
                                : "30 días gratis disponibles ($0 hoy)"
                        )
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Ver PRO") {
                        mostrarPaywall = true
                    }
                    .font(.footnote.bold())
                    .buttonStyle(.bordered)
                    .tint(TemaSalud.primario)
                }
                .padding(14)
                .background(TemaSalud.tarjeta.opacity(0.92))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
    }
    
    private var seccionCitasDeHoy: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Sesiones de Hoy • \(formatearFechaEspanol(Date()))")
                    .font(.headline)
                Spacer(minLength: 4)
                if citasHoy.contains(where: { $0.estado == .agendada }) {
                    Button {
                        mostrarRecordatoriosHoy = true
                    } label: {
                        Label("Avisar hoy", systemImage: "bell.badge.fill")
                            .font(.footnote.bold())
                    }
                    .buttonStyle(.bordered)
                    .tint(TemaSalud.indigo)
                } else if !citasHoy.isEmpty {
                    Text("Toca para gestionar")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            
            if citasHoy.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "sparkles")
                        .font(.largeTitle)
                        .foregroundStyle(TemaSalud.primario)
                    Text("No tienes sesiones programadas para hoy.")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                    Button {
                        mostrarNuevaCita = true
                    } label: {
                        Label("Agendar una sesión", systemImage: "plus.circle.fill")
                            .font(.subheadline.bold())
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(TemaSalud.primario)
                    .padding(.top, 4)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 22)
                .background(TemaSalud.tarjeta)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                VStack(spacing: 8) {
                    ForEach(citasHoy) { cita in
                        let pago = mapaPagosPorCita[cita.id]
                        Button {
                            citaSeleccionada = cita
                        } label: {
                            HStack(spacing: 10) {
                                ColumnaHoraDuracionView(fecha: cita.fecha, duracionMinutos: cita.duracion)
                                
                                Divider()
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(cita.nombrePaciente)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.primary)
                                        .lineLimit(2)
                                    detallesCitaStacked(
                                        modalidad: cita.modalidad,
                                        pago: pago,
                                        estado: cita.estado,
                                        fechaCita: cita.fecha
                                    )
                                }
                                
                                Spacer(minLength: 4)
                                
                                badgeEstadoCita(cita.estado, fechaCita: cita.fecha)
                            }
                            .padding(12)
                            .background(TemaSalud.tarjeta)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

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
        case .pendientePago: return "Deuda efectiva · Por cobrar"
        case .pasadoSinConfirmar: return "Pendiente regularizar"
        case .proyectadoFuturo: return "Ingreso proyectado"
        case .pagadoAnticipado: return "Pagado · Sesión futura"
        case .pagadoCancelada: return "Cobro acordado · Cancelada"
        case .pagadoInasistencia: return "Cobro acordado · Inasistencia"
        case .inasistenciaSinCobro: return "Inasistencia · Sin cobro"
        case .pagadoSinBoleta: return "Boleta pendiente · Emitir SII"
        case .boletaEmitida(let folio, let enviado):
            let base = folio.map { "Boleta SII N° \($0)" } ?? "Boleta emitida"
            return enviado ? "\(base) · Enviada" : base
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

// MARK: - Pestaña 2: Agenda
enum ModoAgendaCalendario: String, CaseIterable, Identifiable {
    case mes = "Mes"
    case dia = "Día"

    var id: String { rawValue }
}

private enum ItemAgendaDia: Identifiable {
    case cita(Cita)
    case bloqueo(BloqueoAgenda)
    case externo(SincroniaExternalBusyEvent)

    var id: String {
        switch self {
        case .cita(let c): return "cita_\(c.id.uuidString)"
        case .bloqueo(let b): return "bloqueo_\(b.id.uuidString)"
        case .externo(let ev): return "ext_\(ev.id)"
        }
    }

    var fechaOrden: Date {
        switch self {
        case .cita(let c): return c.fecha
        case .bloqueo(let b): return b.fechaInicio
        case .externo(let ev): return ev.start
        }
    }
}

private struct BorradorNuevaCitaAgenda: Identifiable {
    let id = UUID()
    let fecha: Date
    let hora: String?
}

private struct ContextoBloqueoAgendaSheet: Identifiable {
    let id = UUID()
    let fechaInicial: Date
    let horaInicial: String?
    let bloqueoExistente: BloqueoAgenda?
}

struct AgendaView: View {
    @Query private var citas: [Cita]
    @Query(sort: \BloqueoAgenda.fechaInicio) private var bloqueos: [BloqueoAgenda]
    @Query(sort: \Paciente.nombre) private var pacientes: [Paciente]
    @Query private var pagos: [Pago]
    @Environment(\.modelContext) private var context
    @ObservedObject private var calendarManager = SincroniaCalendarManager.shared
    @AppStorage("preferirGmail") private var preferirGmail = true
    
    @State private var modoAgenda: ModoAgendaCalendario = {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("--demo-agenda-dia") ? .dia : .mes
        #else
        return .mes
        #endif
    }()
    @State private var fechaSeleccionada = Date()
    @State private var mesVisible = Date()
    @State private var borradorNuevaCita: BorradorNuevaCitaAgenda? = {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--demo-modal=cita-tope") {
            return BorradorNuevaCitaAgenda(fecha: Date(), hora: "12:00")
        }
        #endif
        return nil
    }()
    @State private var contextoBloqueoSheet: ContextoBloqueoAgendaSheet? = {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--demo-modal=bloqueo") {
            return ContextoBloqueoAgendaSheet(fechaInicial: Date(), horaInicial: "14:00", bloqueoExistente: nil)
        }
        #endif
        return nil
    }()
    @State private var citaSeleccionada: Cita?
    @State private var citaParaReagendar: Cita?
    @State private var mostrarRecordatoriosDelDia = false
    @State private var mostrarCalendariosExternos: Bool = {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("--demo-modal=calendarios")
        #else
        return false
        #endif
    }()
    
    private var citasDelDia: [Cita] {
        citas
            .filter { Calendar.current.isDate($0.fecha, inSameDayAs: fechaSeleccionada) }
            .sorted { $0.fecha < $1.fecha }
    }

    private var bloqueosDelDia: [BloqueoAgenda] {
        bloqueos
            .filter { Calendar.current.isDate($0.fechaInicio, inSameDayAs: fechaSeleccionada) }
            .sorted { $0.fechaInicio < $1.fechaInicio }
    }

    private var externosTimedDelDia: [SincroniaExternalBusyEvent] {
        calendarManager.externalBusyEvents
            .filter { !$0.allDay && $0.ocupaDia(fechaSeleccionada) }
            .sorted { $0.start < $1.start }
    }

    private var externosTodoElDia: [SincroniaExternalBusyEvent] {
        calendarManager.externalBusyEvents
            .filter { $0.allDay && $0.ocupaDia(fechaSeleccionada) }
    }

    private var itemsDelDiaOrdenados: [ItemAgendaDia] {
        let itemsCitas = citasDelDia.map { ItemAgendaDia.cita($0) }
        let itemsBloqueos = bloqueosDelDia.map { ItemAgendaDia.bloqueo($0) }
        let itemsExternos = externosTimedDelDia.map { ItemAgendaDia.externo($0) }
        return (itemsCitas + itemsBloqueos + itemsExternos).sorted { $0.fechaOrden < $1.fechaOrden }
    }
    
    private var mapaPagosPorCita: [UUID: Pago] {
        Dictionary(
            pagos.compactMap { p in
                guard let cid = p.citaID else { return nil }
                return (cid, p)
            },
            uniquingKeysWith: { primero, _ in primero }
        )
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                Picker("Vista de agenda", selection: $modoAgenda) {
                    ForEach(ModoAgendaCalendario.allCases) { modo in
                        Text(modo.rawValue).tag(modo)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.top, 4)

                if modoAgenda == .mes {
                    CalendarioMensualView(
                        mesVisible: $mesVisible,
                        fechaSeleccionada: $fechaSeleccionada,
                        citas: citas,
                        bloqueos: bloqueos,
                        externos: calendarManager.externalBusyEvents
                    )
                    .padding(.horizontal)
                    
                    encabezadoDia
                    listaCitas
                    barraAccionesAgendaMes
                } else {
                    AgendaDiaTimelineView(
                        fechaSeleccionada: $fechaSeleccionada,
                        citasDelDia: citasDelDia,
                        bloqueosDelDia: bloqueosDelDia,
                        externosTimedDelDia: externosTimedDelDia,
                        externosTodoElDia: externosTodoElDia,
                        mapaPagosPorCita: mapaPagosPorCita,
                        onCambiarDia: { delta in
                            desplazarDia(delta)
                        },
                        onIrAHoy: {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                fechaSeleccionada = Date()
                                mesVisible = Date()
                            }
                        },
                        onSeleccionarCita: { cita in
                            citaSeleccionada = cita
                        },
                        onSeleccionarBloqueo: { bloqueo in
                            contextoBloqueoSheet = ContextoBloqueoAgendaSheet(
                                fechaInicial: bloqueo.fechaInicio,
                                horaInicial: nil,
                                bloqueoExistente: bloqueo
                            )
                        },
                        onSolicitarAgendar: { fecha, hora in
                            borradorNuevaCita = BorradorNuevaCitaAgenda(fecha: fecha, hora: hora)
                        },
                        onSolicitarBloquear: { fecha, hora in
                            contextoBloqueoSheet = ContextoBloqueoAgendaSheet(
                                fechaInicial: fecha,
                                horaInicial: hora,
                                bloqueoExistente: nil
                            )
                        }
                    )
                }
            }
            .background(TemaSalud.fondoSuave)
            .navigationTitle("Agenda Clínica")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        mostrarCalendariosExternos = true
                    } label: {
                        Image(systemName: (calendarManager.appleCalendarEnabled || calendarManager.cloudStatus?.googleConnected == true)
                              ? "calendar.badge.checkmark"
                              : "calendar.badge.plus")
                    }
                    .tint(TemaSalud.indigo)
                }

                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        contextoBloqueoSheet = ContextoBloqueoAgendaSheet(
                            fechaInicial: fechaSeleccionada,
                            horaInicial: "13:00",
                            bloqueoExistente: nil
                        )
                    } label: {
                        Label("Bloquear", systemImage: "lock.fill")
                    }
                    .tint(TemaSalud.advertencia)

                    if modoAgenda == .dia && !citasDelDia.isEmpty {
                        Button {
                            mostrarRecordatoriosDelDia = true
                        } label: {
                            Label("Avisar", systemImage: "bell.badge.fill")
                        }
                    }
                }
            }
            .sheet(item: $borradorNuevaCita) { borrador in
                FormularioCitaView(fechaInicial: borrador.fecha, horaInicial: borrador.hora)
            }
            .sheet(item: $contextoBloqueoSheet) { ctx in
                FormularioBloqueoAgendaView(
                    fechaInicial: ctx.fechaInicial,
                    horaInicial: ctx.horaInicial,
                    bloqueoExistente: ctx.bloqueoExistente
                )
            }
            .sheet(item: $citaSeleccionada) { cita in
                DetalleCitaView(cita: cita)
            }
            .sheet(item: $citaParaReagendar) { cita in
                ReagendarCitaModalView(cita: cita) { nuevaFecha in
                    withAnimation {
                        fechaSeleccionada = nuevaFecha
                        mesVisible = nuevaFecha
                    }
                }
            }
            .sheet(isPresented: $mostrarRecordatoriosDelDia) {
                AsistenteRecordatoriosDiaView(
                    fecha: fechaSeleccionada,
                    citas: citasDelDia,
                    pacientes: pacientes,
                    preferirGmail: preferirGmail
                )
            }
            .sheet(isPresented: $mostrarCalendariosExternos) {
                NavigationStack {
                    SincroniaConfiguracionCalendariosView()
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Cerrar") { mostrarCalendariosExternos = false }
                            }
                        }
                }
            }
        }
    }

    private func desplazarDia(_ delta: Int) {
        if let nueva = Calendar.current.date(byAdding: .day, value: delta, to: fechaSeleccionada) {
            withAnimation(.easeInOut(duration: 0.2)) {
                fechaSeleccionada = nueva
                mesVisible = nueva
            }
        }
    }
    
    private var encabezadoDia: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(formatearFechaEspanol(fechaSeleccionada))
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                let textoBloqueos = bloqueosDelDia.isEmpty ? "" : " • \(bloqueosDelDia.count) bloq."
                let textoExternos = externosTimedDelDia.isEmpty ? "" : " • \(externosTimedDelDia.count) ext."
                Text("\(citasDelDia.count) cita(s)\(textoBloqueos)\(textoExternos)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
            
            Spacer(minLength: 6)
            
            if !citasDelDia.isEmpty {
                Button {
                    mostrarRecordatoriosDelDia = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "bell.badge.fill")
                        Text("Avisar")
                    }
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(TemaSalud.primario.opacity(0.12))
                    .foregroundStyle(TemaSalud.primario)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .fixedSize(horizontal: true, vertical: false)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 4)
    }

    private var barraAccionesAgendaMes: some View {
        HStack(spacing: 10) {
            Button {
                borradorNuevaCita = BorradorNuevaCitaAgenda(fecha: fechaSeleccionada, hora: nil)
            } label: {
                Label("Agendar", systemImage: "plus.circle.fill")
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .tint(TemaSalud.primario)

            Button {
                contextoBloqueoSheet = ContextoBloqueoAgendaSheet(
                    fechaInicial: fechaSeleccionada,
                    horaInicial: "13:00",
                    bloqueoExistente: nil
                )
            } label: {
                Label("Bloquear espacio", systemImage: "lock.fill")
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.bordered)
            .tint(TemaSalud.advertencia)
        }
        .padding(.horizontal)
        .padding(.bottom, 8)
    }
    
    @ViewBuilder
    private var listaCitas: some View {
        if !externosTodoElDia.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(externosTodoElDia) { ev in
                        Text("\(ev.fuenteEtiqueta): \(ev.title)")
                            .font(.caption2.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color(red: 0.01, green: 0.52, blue: 0.78).opacity(0.12))
                            .foregroundStyle(Color(red: 0.01, green: 0.52, blue: 0.78))
                            .clipShape(Capsule())
                    }
                }
                .padding(.horizontal)
            }
        }
        if itemsDelDiaOrdenados.isEmpty {
            ContentUnavailableView {
                Label("Día despejado", systemImage: "calendar.badge.clock")
            } description: {
                Text("No hay sesiones ni bloqueos para esta fecha. Toca \"Agendar\" o \"Bloquear espacio\" abajo, o cambia a \"Día\" para ver tus horas libres.")
            }
        } else {
            List {
                ForEach(itemsDelDiaOrdenados) { item in
                    switch item {
                    case .cita(let cita):
                        Button {
                            citaSeleccionada = cita
                        } label: {
                            tarjetaCita(cita)
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .leading, allowsFullSwipe: true) {
                            Button {
                                cita.estado = .realizada
                                GestorNotificaciones.cancelar(citaID: cita.id)
                                try? context.save()
                            } label: {
                                Label("Realizada", systemImage: "checkmark.circle.fill")
                            }
                            .tint(TemaSalud.exito)

                            Button {
                                citaParaReagendar = cita
                            } label: {
                                Label("Reagendar", systemImage: "calendar.badge.clock")
                            }
                            .tint(TemaSalud.primario)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                eliminarCita(cita)
                            } label: {
                                Label("Eliminar", systemImage: "trash.fill")
                            }
                        }
                        .contextMenu {
                            Button {
                                citaParaReagendar = cita
                            } label: {
                                Label("Reagendar cita", systemImage: "calendar.badge.clock")
                            }

                            if cita.estado != .realizada {
                                Button {
                                    cita.estado = .realizada
                                    GestorNotificaciones.cancelar(citaID: cita.id)
                                    try? context.save()
                                } label: {
                                    Label("Marcar como realizada", systemImage: "checkmark.circle.fill")
                                }
                            }

                            Button(role: .destructive) {
                                eliminarCita(cita)
                            } label: {
                                Label("Eliminar cita", systemImage: "trash")
                            }
                        }

                    case .bloqueo(let bloqueo):
                        Button {
                            contextoBloqueoSheet = ContextoBloqueoAgendaSheet(
                                fechaInicial: bloqueo.fechaInicio,
                                horaInicial: nil,
                                bloqueoExistente: bloqueo
                            )
                        } label: {
                            tarjetaBloqueo(bloqueo)
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                eliminarBloqueo(bloqueo)
                            } label: {
                                Label("Desbloquear", systemImage: "lock.open.fill")
                            }
                        }
                        .contextMenu {
                            Button {
                                contextoBloqueoSheet = ContextoBloqueoAgendaSheet(
                                    fechaInicial: bloqueo.fechaInicio,
                                    horaInicial: nil,
                                    bloqueoExistente: bloqueo
                                )
                            } label: {
                                Label("Editar bloqueo", systemImage: "pencil")
                            }

                            Button(role: .destructive) {
                                eliminarBloqueo(bloqueo)
                            } label: {
                                Label("Desbloquear espacio", systemImage: "lock.open.fill")
                            }
                        }

                    case .externo(let ev):
                        tarjetaExterno(ev)
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }
    
    private func eliminarCita(_ cita: Cita) {
        GestorNotificaciones.cancelar(citaID: cita.id)
        context.delete(cita)
        try? context.save()
    }

    private func eliminarBloqueo(_ bloqueo: BloqueoAgenda) {
        context.delete(bloqueo)
        try? context.save()
    }
    
    private func tarjetaCita(_ cita: Cita) -> some View {
        let pago = mapaPagosPorCita[cita.id]
        return HStack(spacing: 10) {
            ColumnaHoraDuracionView(fecha: cita.fecha, duracionMinutos: cita.duracion)
            
            Divider().frame(minHeight: 40, maxHeight: 56)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(cita.nombrePaciente)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                
                detallesCitaStacked(
                    modalidad: cita.modalidad,
                    pago: pago,
                    estado: cita.estado
                )
            }
            
            Spacer(minLength: 4)
            
            badgeEstadoCita(cita.estado)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private func tarjetaBloqueo(_ bloqueo: BloqueoAgenda) -> some View {
        HStack(spacing: 10) {
            ColumnaHoraDuracionView(
                fecha: bloqueo.fechaInicio,
                duracionMinutos: bloqueo.duracionMinutos,
                colorAcento: TemaSalud.advertencia
            )

            Divider().frame(minHeight: 40, maxHeight: 56)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Image(systemName: "lock.fill")
                        .font(.caption.bold())
                        .foregroundStyle(TemaSalud.advertencia)
                    Text(bloqueo.motivo)
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                }

                Text("Espacio reservado • No disponible")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 4)

            Text("Bloqueado")
                .font(.caption.bold())
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(TemaSalud.advertencia.opacity(0.15))
                .foregroundStyle(TemaSalud.advertencia)
                .clipShape(Capsule())
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private func tarjetaExterno(_ ev: SincroniaExternalBusyEvent) -> some View {
        HStack(spacing: 10) {
            ColumnaHoraDuracionView(
                fecha: ev.start,
                duracionMinutos: ev.duracionMinutos,
                colorAcento: Color(red: 0.01, green: 0.52, blue: 0.78)
            )

            Divider().frame(minHeight: 40, maxHeight: 56)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Image(systemName: "calendar")
                        .font(.caption.bold())
                        .foregroundStyle(Color(red: 0.01, green: 0.52, blue: 0.78))
                    Text(ev.title)
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                }

                Text("Ocupado • \(ev.calendarName.isEmpty ? ev.fuenteEtiqueta : ev.calendarName)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 4)

            Text(ev.source == "apple" ? "Apple" : "Google")
                .font(.caption.bold())
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color(red: 0.01, green: 0.52, blue: 0.78).opacity(0.14))
                .foregroundStyle(Color(red: 0.01, green: 0.52, blue: 0.78))
                .clipShape(Capsule())
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Vista por Día Deslizable + Horarios Disponibles y Bloqueos
private struct EventoTimelinePosicion: Identifiable {
    let item: ItemAgendaDia
    let inicioMinutos: CGFloat
    let duracionMinutos: CGFloat
    let laneIndex: Int
    let totalLanes: Int

    var id: String { item.id }
}

private struct AgendaDiaTimelineView: View {
    @Binding var fechaSeleccionada: Date
    let citasDelDia: [Cita]
    let bloqueosDelDia: [BloqueoAgenda]
    let externosTimedDelDia: [SincroniaExternalBusyEvent]
    let externosTodoElDia: [SincroniaExternalBusyEvent]
    let mapaPagosPorCita: [UUID: Pago]

    let onCambiarDia: (Int) -> Void
    let onIrAHoy: () -> Void
    let onSeleccionarCita: (Cita) -> Void
    let onSeleccionarBloqueo: (BloqueoAgenda) -> Void
    let onSolicitarAgendar: (Date, String?) -> Void
    let onSolicitarBloquear: (Date, String?) -> Void

    @State private var horaSlotSeleccionado: Int? = nil
    @State private var mostrarDialogoSlotLibre = false

    private let horaInicioDia = 7
    private let horaFinDia = 22
    private let alturaHora: CGFloat = 74
    private let anchoColumnaHoras: CGFloat = 54

    private var esHoy: Bool {
        Calendar.current.isDateInToday(fechaSeleccionada)
    }

    private var rangoHoras: [Int] {
        Array(horaInicioDia..<horaFinDia)
    }

    private var eventosPosicionados: [EventoTimelinePosicion] {
        let cal = Calendar.current
        let baseMin = horaInicioDia * 60
        let finDiaMin = horaFinDia * 60

        struct Bruto {
            let item: ItemAgendaDia
            let startMin: Int
            let endMin: Int
        }

        let todosItems: [ItemAgendaDia] = (
            citasDelDia.map { ItemAgendaDia.cita($0) }
            + bloqueosDelDia.map { ItemAgendaDia.bloqueo($0) }
            + externosTimedDelDia.map { ItemAgendaDia.externo($0) }
        ).sorted { $0.fechaOrden < $1.fechaOrden }

        let brutos: [Bruto] = todosItems.compactMap { item in
            let inicio: Date
            let duracion: Int
            switch item {
            case .cita(let c):
                inicio = c.fecha
                duracion = max(15, c.duracion)
            case .bloqueo(let b):
                inicio = b.fechaInicio
                duracion = max(15, b.duracionMinutos)
            case .externo(let ev):
                inicio = ev.start
                duracion = max(15, ev.duracionMinutos)
            }
            let h = cal.component(.hour, from: inicio)
            let m = cal.component(.minute, from: inicio)
            let startMin = max(baseMin, h * 60 + m)
            let endMin = min(finDiaMin, max(startMin + 25, h * 60 + m + duracion))
            guard endMin > baseMin && startMin < finDiaMin else { return nil }
            return Bruto(item: item, startMin: startMin, endMin: endMin)
        }

        var resultado: [EventoTimelinePosicion] = []
        var i = 0
        while i < brutos.count {
            var grupo = [brutos[i]]
            var maxEndGrupo = brutos[i].endMin
            var j = i + 1
            while j < brutos.count && brutos[j].startMin < maxEndGrupo {
                grupo.append(brutos[j])
                maxEndGrupo = max(maxEndGrupo, brutos[j].endMin)
                j += 1
            }

            var lanesFin: [Int] = []
            var asignados: [(Bruto, Int)] = []
            for ev in grupo {
                if let laneLibre = lanesFin.firstIndex(where: { $0 <= ev.startMin }) {
                    lanesFin[laneLibre] = ev.endMin
                    asignados.append((ev, laneLibre))
                } else {
                    lanesFin.append(ev.endMin)
                    asignados.append((ev, lanesFin.count - 1))
                }
            }
            let totalLanes = max(1, lanesFin.count)
            for (ev, lane) in asignados {
                resultado.append(
                    EventoTimelinePosicion(
                        item: ev.item,
                        inicioMinutos: CGFloat(ev.startMin - baseMin),
                        duracionMinutos: CGFloat(ev.endMin - ev.startMin),
                        laneIndex: lane,
                        totalLanes: totalLanes
                    )
                )
            }
            i = j
        }
        return resultado
    }

    private func horaTieneEvento(_ hora: Int) -> Bool {
        let slotStart = (hora - horaInicioDia) * 60
        let slotEnd = slotStart + 60
        return eventosPosicionados.contains { ev in
            let s = Int(ev.inicioMinutos)
            let e = s + Int(ev.duracionMinutos)
            return s < slotEnd && e > slotStart
        }
    }

    private var scrollInicialID: String {
        let cal = Calendar.current
        let primerasHoras = [
            citasDelDia.map { cal.component(.hour, from: $0.fecha) }.min(),
            bloqueosDelDia.map { cal.component(.hour, from: $0.fechaInicio) }.min()
        ].compactMap { $0 }
        let objetivo = max(horaInicioDia, min(14, (primerasHoras.min() ?? 9) - 1))
        return "hora_\(objetivo)"
    }

    var body: some View {
        VStack(spacing: 8) {
            barraNavegacionDia
            barraResumenYAcciones

            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: true) {
                    ZStack(alignment: .topLeading) {
                        VStack(spacing: 0) {
                            ForEach(rangoHoras, id: \.self) { hora in
                                filaHoraFondo(hora: hora)
                                    .id("hora_\(hora)")
                            }
                            HStack(spacing: 0) {
                                Text(String(format: "%02d:00", horaFinDia))
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.secondary)
                                    .frame(width: anchoColumnaHoras, alignment: .trailing)
                                    .padding(.trailing, 8)
                                Rectangle()
                                    .fill(Color.secondary.opacity(0.18))
                                    .frame(height: 1)
                            }
                            .frame(height: 18)
                        }

                        GeometryReader { geo in
                            let inicioX = anchoColumnaHoras + 8
                            let anchoDisponible = max(120, geo.size.width - inicioX - 12)

                            ForEach(eventosPosicionados) { ev in
                                let anchoColumna = anchoDisponible / CGFloat(ev.totalLanes)
                                let xPos = inicioX + CGFloat(ev.laneIndex) * anchoColumna
                                let yPos = (ev.inicioMinutos / 60.0) * alturaHora
                                let alturaBloque = max(44, (ev.duracionMinutos / 60.0) * alturaHora - 3)

                                tarjetaTimeline(ev.item, compacta: alturaBloque < 56)
                                    .frame(width: max(80, anchoColumna - 4), height: alturaBloque)
                                    .offset(x: xPos, y: yPos + 1)
                            }

                            if esHoy, let yActual = offsetHoraActual {
                                HStack(spacing: 0) {
                                    Circle()
                                        .fill(TemaSalud.secundario)
                                        .frame(width: 8, height: 8)
                                    Rectangle()
                                        .fill(TemaSalud.secundario)
                                        .frame(height: 1.5)
                                }
                                .frame(width: anchoDisponible + 6)
                                .offset(x: inicioX - 4, y: yActual - 4)
                                .allowsHitTesting(false)
                            }
                        }
                        .frame(height: CGFloat(rangoHoras.count) * alturaHora + 18)
                    }
                    .padding(.vertical, 6)
                }
                .background(TemaSalud.tarjeta)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .padding(.horizontal)
                .padding(.bottom, 6)
                .simultaneousGesture(
                    DragGesture(minimumDistance: 35)
                        .onEnded { value in
                            let dx = value.translation.width
                            let dy = value.translation.height
                            if abs(dx) > 65 && abs(dx) > abs(dy) * 2.2 {
                                onCambiarDia(dx < 0 ? 1 : -1)
                            }
                        }
                )
                .onAppear {
                    DispatchQueue.main.async {
                        proxy.scrollTo(scrollInicialID, anchor: .top)
                    }
                }
            }
        }
        .confirmationDialog(
            "Espacio libre — \(String(format: "%02d:00", horaSlotSeleccionado ?? 9)) hrs",
            isPresented: $mostrarDialogoSlotLibre,
            titleVisibility: .visible
        ) {
            if let hora = horaSlotSeleccionado {
                let horaTxt = String(format: "%02d:00", hora)
                Button("Agendar cita a las \(horaTxt)") {
                    onSolicitarAgendar(fechaSeleccionada, horaTxt)
                }
                Button("Reservar / Bloquear horario") {
                    onSolicitarBloquear(fechaSeleccionada, horaTxt)
                }
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Elige si deseas agendar a un paciente o marcar este bloque como no disponible.")
        }
    }

    private var barraNavegacionDia: some View {
        HStack(spacing: 10) {
            Button {
                onCambiarDia(-1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.subheadline.bold())
                    .padding(8)
                    .background(Color.secondary.opacity(0.12))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)

            VStack(spacing: 2) {
                Text(formatearFechaEspanol(fechaSeleccionada).capitalized)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                HStack(spacing: 6) {
                    if esHoy {
                        Text("Hoy")
                            .font(.caption2.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(TemaSalud.primario.opacity(0.15))
                            .foregroundStyle(TemaSalud.primario)
                            .clipShape(Capsule())
                    } else {
                        Button("Volver a Hoy") {
                            onIrAHoy()
                        }
                        .font(.caption2.bold())
                        .foregroundStyle(TemaSalud.primario)
                    }
                    Text("• Desliza para ver horas o cambiar de día")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity)

            Button {
                onCambiarDia(1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.subheadline.bold())
                    .padding(8)
                    .background(Color.secondary.opacity(0.12))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .padding(.horizontal)
    }

    private var barraResumenYAcciones: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                let txtBloqueos = bloqueosDelDia.isEmpty ? "" : " • \(bloqueosDelDia.count) bloq."
                let txtExternos = externosTimedDelDia.isEmpty ? "" : " • \(externosTimedDelDia.count) ext."
                Text("\(citasDelDia.count) cita(s)\(txtBloqueos)\(txtExternos)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: 4)

                Button {
                    onSolicitarBloquear(fechaSeleccionada, "13:00")
                } label: {
                    Label("Bloquear", systemImage: "lock.fill")
                        .font(.caption.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(TemaSalud.advertencia.opacity(0.14))
                        .foregroundStyle(TemaSalud.advertencia)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)

                Button {
                    onSolicitarAgendar(fechaSeleccionada, nil)
                } label: {
                    Label("Agendar", systemImage: "plus")
                        .font(.caption.bold())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(TemaSalud.primario)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }

            if !externosTodoElDia.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(externosTodoElDia) { ev in
                            Text("\(ev.fuenteEtiqueta): \(ev.title)")
                                .font(.caption2.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color(red: 0.01, green: 0.52, blue: 0.78).opacity(0.12))
                                .foregroundStyle(Color(red: 0.01, green: 0.52, blue: 0.78))
                                .clipShape(Capsule())
                        }
                    }
                }
            }
        }
        .padding(.horizontal)
    }

    private func filaHoraFondo(hora: Int) -> some View {
        let ocupado = horaTieneEvento(hora)
        let horaTxt = String(format: "%02d:00", hora)
        return Button {
            horaSlotSeleccionado = hora
            mostrarDialogoSlotLibre = true
        } label: {
            ZStack(alignment: .topLeading) {
                HStack(alignment: .top, spacing: 0) {
                    Text(horaTxt)
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(width: anchoColumnaHoras, alignment: .trailing)
                        .padding(.trailing, 8)
                        .padding(.top, 3)

                    VStack(spacing: 0) {
                        Rectangle()
                            .fill(Color.secondary.opacity(0.18))
                            .frame(height: 1)

                        ZStack {
                            Rectangle()
                                .fill(Color.secondary.opacity(0.08))
                                .frame(height: 1)

                            if !ocupado {
                                HStack {
                                    Spacer()
                                    Label("Disponible", systemImage: "plus.circle")
                                        .font(.caption2.weight(.medium))
                                        .foregroundStyle(TemaSalud.exito.opacity(0.85))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(TemaSalud.exito.opacity(0.08))
                                        .clipShape(Capsule())
                                        .padding(.trailing, 14)
                                }
                            }
                        }
                        .frame(maxHeight: .infinity)
                    }
                }
            }
            .frame(height: alturaHora)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func tarjetaTimeline(_ item: ItemAgendaDia, compacta: Bool) -> some View {
        switch item {
        case .cita(let cita):
            let pago = mapaPagosPorCita[cita.id]
            let colorAcento: Color = cita.estado == .realizada
                ? TemaSalud.exito
                : (cita.estado == .inasistencia ? TemaSalud.advertencia : (cita.estado == .cancelada ? .gray : TemaSalud.primario))
            Button {
                onSeleccionarCita(cita)
            } label: {
                HStack(spacing: 8) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(colorAcento)
                        .frame(width: 4)

                    VStack(alignment: .leading, spacing: compacta ? 1 : 3) {
                        HStack(spacing: 6) {
                            Text(cita.nombrePaciente)
                                .font(.subheadline.bold())
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            if pago != nil {
                                Text("Pagada")
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(TemaSalud.exito.opacity(0.15))
                                    .foregroundStyle(TemaSalud.exito)
                                    .clipShape(Capsule())
                            } else {
                                Text(cita.estado.rawValue)
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(colorAcento.opacity(0.14))
                                    .foregroundStyle(colorAcento)
                                    .clipShape(Capsule())
                            }
                        }

                        HStack(spacing: 6) {
                            Text("\(Formatters.hora.string(from: cita.fecha)) - \(Formatters.hora.string(from: cita.fecha.addingTimeInterval(TimeInterval(cita.duracion * 60)))) hrs")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(colorAcento)
                            Text("• \(cita.duracion) min • \(cita.modalidad.rawValue)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .padding(.vertical, 6)
                    .padding(.trailing, 8)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .background(colorAcento.opacity(0.11))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(colorAcento.opacity(0.28), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)

        case .bloqueo(let bloqueo):
            Button {
                onSeleccionarBloqueo(bloqueo)
            } label: {
                HStack(spacing: 8) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(TemaSalud.advertencia)
                        .frame(width: 4)

                    VStack(alignment: .leading, spacing: compacta ? 1 : 3) {
                        HStack(spacing: 5) {
                            Image(systemName: "lock.fill")
                                .font(.caption2.bold())
                                .foregroundStyle(TemaSalud.advertencia)
                            Text(bloqueo.motivo)
                                .font(.subheadline.bold())
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            Text("No disponible")
                                .font(.caption2.bold())
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(TemaSalud.advertencia.opacity(0.18))
                                .foregroundStyle(TemaSalud.advertencia)
                                .clipShape(Capsule())
                        }

                        Text("\(Formatters.hora.string(from: bloqueo.fechaInicio)) - \(Formatters.hora.string(from: bloqueo.fechaFin)) hrs • \(bloqueo.duracionMinutos) min")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .padding(.vertical, 6)
                    .padding(.trailing, 8)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .background(TemaSalud.advertencia.opacity(0.09))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(
                            TemaSalud.advertencia.opacity(0.5),
                            style: StrokeStyle(lineWidth: 1.2, dash: [5, 4])
                        )
                )
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)

        case .externo(let ev):
            let colorExt = Color(red: 0.01, green: 0.52, blue: 0.78)
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(colorExt)
                    .frame(width: 4)

                VStack(alignment: .leading, spacing: compacta ? 1 : 3) {
                    HStack(spacing: 5) {
                        Image(systemName: "calendar")
                            .font(.caption2.bold())
                            .foregroundStyle(colorExt)
                        Text(ev.title)
                            .font(.subheadline.bold())
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text(ev.source == "apple" ? "Apple" : "Google")
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(colorExt.opacity(0.14))
                            .foregroundStyle(colorExt)
                            .clipShape(Capsule())
                    }

                    Text("\(Formatters.hora.string(from: ev.start)) - \(Formatters.hora.string(from: ev.end)) hrs • \(ev.calendarName)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .padding(.vertical, 6)
                .padding(.trailing, 8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(colorExt.opacity(0.08))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(
                        colorExt.opacity(0.45),
                        style: StrokeStyle(lineWidth: 1.2, dash: [5, 4])
                    )
            )
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }

    private var offsetHoraActual: CGFloat? {
        let cal = Calendar.current
        let ahora = Date()
        let h = cal.component(.hour, from: ahora)
        let m = cal.component(.minute, from: ahora)
        let mins = h * 60 + m - (horaInicioDia * 60)
        guard mins >= 0 && mins <= (horaFinDia - horaInicioDia) * 60 else { return nil }
        return (CGFloat(mins) / 60.0) * alturaHora
    }
}

struct FormularioBloqueoAgendaView: View {
    var fechaInicial: Date = Date()
    var horaInicial: String? = "13:00"
    var bloqueoExistente: BloqueoAgenda? = nil

    @Query private var citas: [Cita]
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var dia: Date = Date()
    @State private var horaInicio: String = "13:00"
    @State private var duracionMinutos: Int = 60
    @State private var motivo: String = "Almuerzo"
    @State private var nota: String = ""
    @State private var mostrarAlertaTopeCita = false
    @State private var citaTopeDetectada: Cita? = nil

    private let motivosRapidos = [
        "Almuerzo",
        "Trámite personal",
        "Gestión administrativa",
        "Supervisión / Capacitación",
        "No disponible"
    ]

    private let duracionesBloqueo: [(String, Int)] = [
        ("30 min", 30),
        ("45 min", 45),
        ("60 min", 60),
        ("90 min", 90),
        ("2 horas", 120),
        ("3 horas", 180),
        ("4 horas", 240),
        ("Jornada completa (08:00 - 21:00)", 780)
    ]

    init(fechaInicial: Date = Date(), horaInicial: String? = "13:00", bloqueoExistente: BloqueoAgenda? = nil) {
        self.fechaInicial = fechaInicial
        self.horaInicial = horaInicial
        self.bloqueoExistente = bloqueoExistente

        if let existente = bloqueoExistente {
            let f = existente.fechaInicio
            let hTxt = Formatters.hora.string(from: f)
            _dia = State(initialValue: f)
            _horaInicio = State(initialValue: horasAgendaCatalogo.contains(hTxt) ? hTxt : "13:00")
            _duracionMinutos = State(initialValue: existente.duracionMinutos)
            _motivo = State(initialValue: existente.motivo)
            _nota = State(initialValue: existente.nota)
        } else {
            let hValid = horaInicial.flatMap { horasAgendaCatalogo.contains($0) ? $0 : nil } ?? "13:00"
            _dia = State(initialValue: fechaInicial)
            _horaInicio = State(initialValue: hValid)
        }
    }

    private var fechaExactaInicio: Date {
        let cal = Calendar.current
        let partes = horaInicio.split(separator: ":")
        let h = Int(partes.first ?? "13") ?? 13
        let m = Int(partes.last ?? "0") ?? 0
        return cal.date(bySettingHour: h, minute: m, second: 0, of: dia) ?? dia
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Motivo de la Reserva / Bloqueo") {
                    TextField("Ej. Almuerzo, Trámite, Día libre", text: $motivo)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(motivosRapidos, id: \.self) { opcion in
                                Button(opcion) {
                                    motivo = opcion
                                }
                                .font(.caption.bold())
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(motivo == opcion ? TemaSalud.advertencia : Color.secondary.opacity(0.12))
                                .foregroundStyle(motivo == opcion ? .white : .primary)
                                .clipShape(Capsule())
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }

                Section("Horario No Disponible") {
                    DatePicker("Fecha", selection: $dia, displayedComponents: .date)
                        .datePickerStyle(.compact)

                    Picker("Hora de inicio", selection: $horaInicio) {
                        ForEach(horasAgendaCatalogo, id: \.self) { hora in
                            Text(hora).tag(hora)
                        }
                    }

                    Picker("Duración del bloqueo", selection: $duracionMinutos) {
                        ForEach(duracionesBloqueo, id: \.1) { item in
                            Text(item.0).tag(item.1)
                        }
                    }
                    .onChange(of: duracionMinutos) { _, nuevo in
                        if nuevo == 780 {
                            horaInicio = "08:00"
                        }
                    }

                    let fin = fechaExactaInicio.addingTimeInterval(TimeInterval(duracionMinutos * 60))
                    LabeledContent(
                        "Horario bloqueado",
                        value: "\(Formatters.hora.string(from: fechaExactaInicio)) – \(Formatters.hora.string(from: fin)) hrs"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                Section("Nota (opcional)") {
                    TextField("Observación interna...", text: $nota, axis: .vertical)
                }

                Section {
                    Button {
                        intentarGuardar()
                    } label: {
                        Text(bloqueoExistente == nil ? "Bloquear Espacio en Agenda" : "Guardar Cambios del Bloqueo")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(TemaSalud.advertencia)

                    if let existente = bloqueoExistente {
                        Button(role: .destructive) {
                            context.delete(existente)
                            try? context.save()
                            dismiss()
                        } label: {
                            Label("Desbloquear / Dejar Disponible", systemImage: "lock.open.fill")
                                .frame(maxWidth: .infinity, alignment: .center)
                        }
                    }
                }
            }
            .navigationTitle(bloqueoExistente == nil ? "Bloquear Espacio" : "Editar Espacio Bloqueado")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
            .alert("Tope con Cita Agendada", isPresented: $mostrarAlertaTopeCita) {
                Button("Cambiar horario", role: .cancel) {}
                Button("Bloquear de todos modos") {
                    guardarBloqueo()
                }
            } message: {
                if let c = citaTopeDetectada {
                    Text("Ya tienes una sesión con \(c.nombrePaciente) a las \(formatearHoraEspanol(c.fecha)) (\(c.duracion) min). ¿Deseas bloquear ese espacio igualmente?")
                }
            }
        }
    }

    private func intentarGuardar() {
        if let citaTope = Cita.encontrarTopeHorario(en: citas, inicio: fechaExactaInicio, duracionMinutos: duracionMinutos) {
            citaTopeDetectada = citaTope
            mostrarAlertaTopeCita = true
        } else {
            guardarBloqueo()
        }
    }

    private func guardarBloqueo() {
        let motivoLimpio = motivo.trimmingCharacters(in: .whitespacesAndNewlines)
        if let existente = bloqueoExistente {
            existente.fechaInicio = fechaExactaInicio
            existente.duracionMinutos = duracionMinutos
            existente.motivo = motivoLimpio.isEmpty ? "Espacio no disponible" : motivoLimpio
            existente.nota = nota
        } else {
            let nuevo = BloqueoAgenda(
                fechaInicio: fechaExactaInicio,
                duracionMinutos: duracionMinutos,
                motivo: motivoLimpio.isEmpty ? "Espacio no disponible" : motivoLimpio,
                nota: nota
            )
            context.insert(nuevo)
        }
        try? context.save()
        dismiss()
    }
}

// MARK: - Modal Compartido para Reagendar Cita
private enum CanalAvisoReagendamiento: String, CaseIterable, Identifiable {
    case ninguno = "Sin aviso"
    case whatsapp = "WhatsApp"
    case correo = "Correo"

    var id: String { rawValue }
}

struct ReagendarCitaModalView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var todasLasCitas: [Cita]
    @Query private var bloqueos: [BloqueoAgenda]
    @Query private var pacientes: [Paciente]
    @AppStorage("preferirGmail") private var preferirGmail = true

    @Bindable var cita: Cita
    var alReagendar: ((Date) -> Void)? = nil

    @State private var nuevaFecha: Date
    @State private var nuevaDuracion: Int
    @State private var nuevaModalidad: ModalidadAtencion
    @State private var nuevoLink: String
    @State private var canalAviso: CanalAvisoReagendamiento = .ninguno
    @State private var mostrarAlertaConflicto = false

    private let duracionesDisponibles = [30, 45, 50, 60, 90]

    init(cita: Cita, alReagendar: ((Date) -> Void)? = nil) {
        self.cita = cita
        self.alReagendar = alReagendar
        _nuevaFecha = State(initialValue: cita.fecha)
        _nuevaDuracion = State(initialValue: cita.duracion)
        _nuevaModalidad = State(initialValue: cita.modalidad)
        _nuevoLink = State(initialValue: cita.linkReunion)
    }

    private var pacienteAsociado: Paciente? {
        pacientes.first { $0.id == cita.pacienteID }
    }

    private var conflictoHorario: TopeHorarioAgenda? {
        encontrarTopeHorarioAgenda(
            en: todasLasCitas,
            bloqueos: bloqueos,
            externos: SincroniaCalendarManager.shared.externalBusyEvents,
            inicio: nuevaFecha,
            duracionMinutos: nuevaDuracion,
            excluyendoCitaID: cita.id
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Sesión Actual") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(cita.nombrePaciente)
                            .font(.headline)
                        HStack(spacing: 12) {
                            Label(formatearFechaEspanol(cita.fecha), systemImage: "calendar")
                            Label(formatearHoraEspanol(cita.fecha), systemImage: "clock")
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }

                Section("Atajos Rápidos") {
                    HStack(spacing: 8) {
                        botonDesplazarDias("+1 día", dias: 1)
                        botonDesplazarDias("+1 semana", dias: 7)
                        botonDesplazarDias("+2 semanas", dias: 14)
                    }
                    .padding(.vertical, 2)
                }

                Section("Nuevo Horario y Modalidad") {
                    DatePicker(
                        "Fecha y hora",
                        selection: $nuevaFecha,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .tint(TemaSalud.primario)

                    Picker("Duración", selection: $nuevaDuracion) {
                        ForEach(duracionesDisponibles, id: \.self) { min in
                            Text("\(min) minutos").tag(min)
                        }
                    }

                    Picker("Modalidad", selection: $nuevaModalidad) {
                        ForEach(ModalidadAtencion.allCases, id: \.self) { m in
                            Label(m.rawValue.capitalized, systemImage: m.icono).tag(m)
                        }
                    }

                    if nuevaModalidad == .online {
                        TextField("Link videollamada (Meet / Zoom)", text: $nuevoLink)
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }

                    if let conflicto = conflictoHorario {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(TemaSalud.advertencia)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(conflicto.tituloBanner)
                                    .font(.caption.bold())
                                    .foregroundStyle(TemaSalud.advertencia)
                                Text(conflicto.mensajeCorto)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Avisar al Paciente tras Guardar") {
                    Picker("Canal de aviso", selection: $canalAviso) {
                        ForEach(CanalAvisoReagendamiento.allCases) { canal in
                            Text(canal.rawValue).tag(canal)
                        }
                    }

                    if canalAviso == .whatsapp {
                        let fono = pacienteAsociado?.telefonoContacto ?? ""
                        Label(
                            fono.isEmpty ? "Paciente sin teléfono registrado" : "Se abrirá WhatsApp hacia \(fono)",
                            systemImage: "message.fill"
                        )
                        .font(.caption)
                        .foregroundStyle(fono.isEmpty ? TemaSalud.advertencia : TemaSalud.exito)
                    } else if canalAviso == .correo {
                        let correo = pacienteAsociado?.correoContacto ?? ""
                        Label(
                            correo.isEmpty ? "Paciente sin correo registrado" : "Se preparará correo hacia \(correo)",
                            systemImage: "envelope.fill"
                        )
                        .font(.caption)
                        .foregroundStyle(correo.isEmpty ? TemaSalud.advertencia : TemaSalud.primario)
                    }
                }

                Section {
                    Button {
                        intentarGuardar()
                    } label: {
                        Label("Confirmar Nuevo Horario", systemImage: "calendar.badge.checkmark")
                            .font(.headline)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(TemaSalud.primario)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("Reagendar Cita")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { intentarGuardar() }
                        .bold()
                }
            }
            .alert("Tope de Horario Detectado", isPresented: $mostrarAlertaConflicto) {
                Button("Cambiar hora", role: .cancel) {}
                Button("Guardar de todos modos") {
                    aplicarReagendamiento()
                }
            } message: {
                if let conflicto = conflictoHorario {
                    Text(conflicto.mensajeAlertaSobrecupo)
                } else {
                    Text("Existe otra sesión o bloqueo en ese rango horario. ¿Deseas guardar igual?")
                }
            }
        }
    }

    private func botonDesplazarDias(_ titulo: String, dias: Int) -> some View {
        Button {
            if let desplazada = Calendar.current.date(byAdding: .day, value: dias, to: nuevaFecha) {
                nuevaFecha = desplazada
            }
        } label: {
            Text(titulo)
                .font(.caption.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(TemaSalud.primario.opacity(0.11))
                .foregroundStyle(TemaSalud.primario)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }

    private func intentarGuardar() {
        if conflictoHorario != nil {
            mostrarAlertaConflicto = true
        } else {
            aplicarReagendamiento()
        }
    }

    private func aplicarReagendamiento() {
        cita.fecha = nuevaFecha
        cita.duracion = nuevaDuracion
        cita.modalidad = nuevaModalidad
        cita.linkReunion = nuevaModalidad == .online
            ? nuevoLink.trimmingCharacters(in: .whitespacesAndNewlines)
            : ""
        if cita.estado == .cancelada || cita.estado == .inasistencia {
            cita.estado = .agendada
            cita.cobrarInasistencia = false
        }

        GestorNotificaciones.cancelar(citaID: cita.id)
        if cita.estado == .agendada {
            GestorNotificaciones.programar(cita: cita)
        }

        try? context.save()
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
        alReagendar?(nuevaFecha)

        let fechaTexto = formatearFechaEspanol(nuevaFecha)
        let horaTexto = formatearHoraEspanol(nuevaFecha)
        let cuerpoAviso = "Hola \(cita.nombrePaciente), te confirmamos que tu sesión de atención fue reagendada para el \(fechaTexto) a las \(horaTexto) (\(nuevaModalidad.rawValue.capitalized))."

        if canalAviso == .whatsapp, let fono = pacienteAsociado?.telefonoContacto, !fono.isEmpty {
            GestorWhatsApp.enviarMensaje(telefono: fono, mensaje: cuerpoAviso)
        } else if canalAviso == .correo, let correo = pacienteAsociado?.correoContacto, !correo.isEmpty {
            GestorCorreo.enviar(
                a: correo,
                asunto: "Cambio de horario de sesión - \(fechaTexto)",
                cuerpo: cuerpoAviso,
                preferirGmail: preferirGmail
            )
        }

        dismiss()
    }
}

private struct BotonReagendarCitaInlineView: View {
    @Bindable var cita: Cita
    @State private var mostrarReagendar = false

    var body: some View {
        Button {
            mostrarReagendar = true
        } label: {
            Label("Reagendar fecha u hora", systemImage: "calendar.badge.clock")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(TemaSalud.primario)
        }
        .sheet(isPresented: $mostrarReagendar) {
            ReagendarCitaModalView(cita: cita)
        }
    }
}
struct CalendarioMensualView: View {
    @Binding var mesVisible: Date
    @Binding var fechaSeleccionada: Date
    let citas: [Cita]
    var bloqueos: [BloqueoAgenda] = []
    var externos: [SincroniaExternalBusyEvent] = []
    
    private let diasSemana = ["Lun", "Mar", "Mié", "Jue", "Vie", "Sáb", "Dom"]
    private let calendario = Calendar.current
    
    private var diasDelMes: [Date?] {
        guard let intervalo = calendario.dateInterval(of: .month, for: mesVisible),
              let primerDiaMes = calendario.date(from: calendario.dateComponents([.year, .month], from: intervalo.start)) else {
            return []
        }
        
        let diaSemanaOrdinal = (calendario.component(.weekday, from: primerDiaMes) + 5) % 7
        let totalDias = calendario.range(of: .day, in: .month, for: mesVisible)?.count ?? 30
        
        var dias: [Date?] = Array(repeating: nil, count: diaSemanaOrdinal)
        for d in 0..<totalDias {
            if let f = calendario.date(byAdding: .day, value: d, to: primerDiaMes) {
                dias.append(f)
            }
        }
        return dias
    }
    
    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Text(formatearMesAnoEspanol(mesVisible))
                    .font(.title3.bold())
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                
                Spacer(minLength: 4)
                
                Button("Hoy") {
                    mesVisible = Date()
                    fechaSeleccionada = Date()
                }
                .font(.caption.bold())
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(TemaSalud.primario.opacity(0.12))
                .foregroundStyle(TemaSalud.primario)
                .clipShape(Capsule())
                .fixedSize()
                
                Button {
                    cambiarMes(por: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.subheadline.bold())
                        .padding(7)
                        .background(Color.secondary.opacity(0.1))
                        .clipShape(Circle())
                }
                .fixedSize()
                
                Button {
                    cambiarMes(por: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.subheadline.bold())
                        .padding(7)
                        .background(Color.secondary.opacity(0.1))
                        .clipShape(Circle())
                }
                .fixedSize()
            }
            .padding(.horizontal, 4)
            
            HStack {
                ForEach(diasSemana, id: \.self) { dia in
                    Text(dia)
                        .font(.caption2.bold())
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 4) {
                ForEach(0..<diasDelMes.count, id: \.self) { idx in
                    if let fecha = diasDelMes[idx] {
                        let esSeleccionado = calendario.isDate(fecha, inSameDayAs: fechaSeleccionada)
                        let esHoy = calendario.isDateInToday(fecha)
                        let citasDia = citas.filter { calendario.isDate($0.fecha, inSameDayAs: fecha) && $0.estado != .cancelada }
                        let bloqueosDia = bloqueos.filter { calendario.isDate($0.fechaInicio, inSameDayAs: fecha) }
                        let externosDia = externos.filter { !$0.allDay && $0.ocupaDia(fecha) }
                        
                        Button {
                            fechaSeleccionada = fecha
                        } label: {
                            VStack(spacing: 2) {
                                Text("\(calendario.component(.day, from: fecha))")
                                    .font(.subheadline.weight(esSeleccionado || esHoy ? .bold : .medium))
                                    .foregroundStyle(esSeleccionado ? .white : (esHoy ? TemaSalud.primario : .primary))
                                
                                HStack(spacing: 2) {
                                    ForEach(0..<min(citasDia.count, 3), id: \.self) { _ in
                                        Circle()
                                            .fill(esSeleccionado ? .white : TemaSalud.primario)
                                            .frame(width: 5, height: 5)
                                    }
                                    if !bloqueosDia.isEmpty {
                                        Image(systemName: "lock.fill")
                                            .font(.system(size: 6, weight: .bold))
                                            .foregroundStyle(esSeleccionado ? .white : TemaSalud.advertencia)
                                    }
                                    if !externosDia.isEmpty {
                                        Circle()
                                            .fill(esSeleccionado ? .white.opacity(0.85) : Color(red: 0.01, green: 0.52, blue: 0.78))
                                            .frame(width: 4, height: 4)
                                    }
                                }
                                .frame(height: 5)
                            }
                            .frame(height: 36)
                            .frame(maxWidth: .infinity)
                            .background(
                                esSeleccionado ? TemaSalud.primario : (esHoy ? TemaSalud.primario.opacity(0.14) : Color.clear)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 9))
                        }
                        .buttonStyle(.plain)
                    } else {
                        Color.clear.frame(height: 36)
                    }
                }
            }
        }
        .padding(10)
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(0.03), radius: 4, y: 2)
    }
    
    private func cambiarMes(por meses: Int) {
        if let nuevo = calendario.date(byAdding: .month, value: meses, to: mesVisible) {
            mesVisible = nuevo
        }
    }
}

// MARK: - Asistente de Recordatorios del Día
struct AsistenteRecordatoriosDiaView: View {
    let fecha: Date
    let citas: [Cita]
    let pacientes: [Paciente]
    let preferirGmail: Bool
    
    @Environment(\.dismiss) private var dismiss
    @State private var enviadosWA: Set<UUID> = []
    @State private var enviadosCorreo: Set<UUID> = []
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Envía recordatorios rápidos por **WhatsApp** o **Correo** a los pacientes del \(formatearFechaEspanol(fecha)).")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                Section("Sesiones del día") {
                    ForEach(citas) { cita in
                        let paciente = pacientes.first(where: { $0.id == cita.pacienteID })
                        let tieneTel = !(paciente?.telefono.isEmpty ?? true)
                        let tieneCorreo = !(paciente?.correo.isEmpty ?? true)
                        let yaWA = enviadosWA.contains(cita.id)
                        let yaCorreo = enviadosCorreo.contains(cita.id)
                        
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(cita.nombrePaciente)
                                        .font(.headline)
                                    Text("\(formatearHoraEspanol(cita.fecha)) • \(cita.modalidad.rawValue)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                            
                            HStack(spacing: 10) {
                                Button {
                                    enviarWhatsAppCita(cita: cita, paciente: paciente)
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: yaWA ? "checkmark.circle.fill" : "message.fill")
                                        Text(yaWA ? "WA Enviado" : "WhatsApp")
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.85)
                                    }
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .padding(.horizontal, 8)
                                    .background(!tieneTel ? Color.gray.opacity(0.4) : (yaWA ? Color.gray : TemaSalud.exito))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                                .buttonStyle(.borderless)
                                .disabled(!tieneTel)
                                
                                Button {
                                    enviarCorreoCita(cita: cita, paciente: paciente)
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: yaCorreo ? "checkmark.circle.fill" : "envelope.fill")
                                        Text(yaCorreo ? "Correo OK" : "Correo")
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.85)
                                    }
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .padding(.horizontal, 8)
                                    .background(!tieneCorreo ? Color.gray.opacity(0.4) : (yaCorreo ? Color.gray : TemaSalud.primario))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                                .buttonStyle(.borderless)
                                .disabled(!tieneCorreo)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Recordatorios del Día")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }
    
    private func enviarWhatsAppCita(cita: Cita, paciente: Paciente?) {
        guard let p = paciente, !p.telefono.isEmpty else { return }
        let mensaje = PlantillasMensajesStorage.generarRecordatorioSesion(cita: cita, paciente: p)
        GestorWhatsApp.enviarMensaje(telefono: p.telefono, mensaje: mensaje)
        enviadosWA.insert(cita.id)
    }
    
    private func enviarCorreoCita(cita: Cita, paciente: Paciente?) {
        guard let p = paciente, !p.correo.isEmpty else { return }
        let asunto = "Recordatorio de Sesión - \(formatearFechaEspanol(cita.fecha)) (\(cita.modalidad.rawValue))"
        let cuerpo = PlantillasMensajesStorage.generarRecordatorioSesion(cita: cita, paciente: p)
        GestorCorreo.enviar(a: p.correo, asunto: asunto, cuerpo: cuerpo, preferirGmail: preferirGmail)
        enviadosCorreo.insert(cita.id)
    }
}

// MARK: - Formulario de Cita (Con Creación Rápida de Paciente In-Situ)
struct FormularioCitaView: View {
    var fechaInicial: Date = Date()
    var horaInicial: String? = nil
    var pacientePreseleccionadoID: UUID? = nil
    
    @Query(sort: \Paciente.nombre) private var pacientes: [Paciente]
    @Query private var citas: [Cita]
    @Query private var bloqueos: [BloqueoAgenda]
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("preferirGmail") private var preferirGmail = true
    
    @State private var pacienteID: UUID?
    @State private var diaCita: Date = Date()
    @State private var horaCita = "11:00"
    @State private var duracion = 60
    @State private var modalidad: ModalidadAtencion = .presencial
    @State private var linkReunion: String = ""
    @State private var notas = ""
    
    @State private var esPeriodica = false
    @State private var semanasRecurrencia = 4
    @State private var notificarAlPaciente = true
    @State private var error = ""
    
    @State private var mostrarCrearPacienteRapido = false
    @State private var mostrarAlertaConflicto = false
    @State private var conflictoDetectado: TopeHorarioAgenda?
    @State private var fechasPendientesDeGuardar: [Date] = []
    
    init(fechaInicial: Date = Date(), horaInicial: String? = nil, pacientePreseleccionadoID: UUID? = nil) {
        self.fechaInicial = fechaInicial
        self.horaInicial = horaInicial
        self.pacientePreseleccionadoID = pacientePreseleccionadoID
        _diaCita = State(initialValue: fechaInicial)
        let horaElegida = horaInicial.flatMap { horasAgendaCatalogo.contains($0) ? $0 : nil } ?? "11:00"
        _horaCita = State(initialValue: horaElegida)
        _pacienteID = State(initialValue: pacientePreseleccionadoID)
        _linkReunion = State(initialValue: PerfilStorage.linkReunionVirtual)
    }
    
    private let horasDisponibles: [String] = horasAgendaCatalogo
    
    private var fechaExacta: Date {
        let calendario = Calendar.current
        let partes = horaCita.split(separator: ":")
        let hora = Int(partes.first ?? "0") ?? 0
        let minuto = Int(partes.last ?? "0") ?? 0
        return calendario.date(bySettingHour: hora, minute: minuto, second: 0, of: diaCita) ?? diaCita
    }

    private var conflictoHorarioActual: TopeHorarioAgenda? {
        let total = esPeriodica ? semanasRecurrencia : 1
        let calendario = Calendar.current
        for i in 0..<total {
            if let f = calendario.date(byAdding: .weekOfYear, value: i, to: fechaExacta),
               let tope = encontrarTopeHorarioAgenda(
                   en: citas,
                   bloqueos: bloqueos,
                   externos: SincroniaCalendarManager.shared.externalBusyEvents,
                   inicio: f,
                   duracionMinutos: duracion
               ) {
                return tope
            }
        }
        return nil
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Paciente") {
                    if pacientes.isEmpty {
                        Text("Aún no tienes pacientes registrados.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        Picker("Seleccionar Paciente", selection: $pacienteID) {
                            Text("Seleccionar...").tag(UUID?.none)
                            ForEach(pacientes.filter { $0.esActivo }) { paciente in
                                Text(paciente.esMenorDeEdad ? "\(paciente.nombre) (👶 Menor)" : paciente.nombre).tag(Optional(paciente.id))
                            }
                        }
                        .onChange(of: pacienteID) { _, nuevoID in
                            if let p = pacientes.first(where: { $0.id == nuevoID }) {
                                modalidad = p.modalidad
                            }
                        }
                    }
                    
                    Button {
                        mostrarCrearPacienteRapido = true
                    } label: {
                        Label("Crear Nuevo Paciente", systemImage: "person.badge.plus")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(TemaSalud.primario)
                    }
                }
                
                Section("Fecha y Hora") {
                    DatePicker("Día de la cita", selection: $diaCita, displayedComponents: .date)
                        .datePickerStyle(.compact)
                    
                    Picker("Hora de inicio", selection: $horaCita) {
                        ForEach(horasDisponibles, id: \.self) { hora in
                            Text(hora).tag(hora)
                        }
                    }
                    
                    Picker("Duración", selection: $duracion) {
                        Text("30 minutos").tag(30)
                        Text("45 minutos").tag(45)
                        Text("50 minutos").tag(50)
                        Text("60 minutos").tag(60)
                    }
                    
                    Picker("Modalidad", selection: $modalidad) {
                        ForEach(ModalidadAtencion.allCases) { opcion in
                            Text(opcion.rawValue).tag(opcion)
                        }
                    }
                    .onChange(of: modalidad) { _, nueva in
                        if nueva == .online && linkReunion.isEmpty {
                            linkReunion = PerfilStorage.linkReunionVirtual
                        }
                    }

                    if let conflicto = conflictoHorarioActual {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(TemaSalud.advertencia)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(conflicto.tituloBanner)
                                    .font(.caption.bold())
                                    .foregroundStyle(TemaSalud.advertencia)
                                Text(conflicto.mensajeCorto)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                
                if modalidad == .online {
                    Section("Conexión Virtual (Telemedicina)") {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Image(systemName: "video.fill")
                                    .foregroundStyle(TemaSalud.primario)
                                TextField("Link de reunión (Google Meet, Zoom, etc.)", text: $linkReunion)
                                    .keyboardType(.URL)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                            }
                            if linkReunion.isEmpty {
                                Text("Tip: Si lo dejas vacío, se usará el link de Mi Consulta.")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                
                Section("Agendamiento Periódico") {
                    Toggle("Repetir cita semanalmente", isOn: $esPeriodica)
                    
                    if esPeriodica {
                        Picker("Extensión", selection: $semanasRecurrencia) {
                            Text("4 semanas (1 mes)").tag(4)
                            Text("8 semanas (2 meses)").tag(8)
                            Text("12 semanas (3 meses)").tag(12)
                        }
                        
                        HStack {
                            Image(systemName: "repeat.circle.fill").foregroundStyle(TemaSalud.primario)
                            Text("Se programarán \(semanasRecurrencia) sesiones consecutivas.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                
                Section("Avisos y Confirmaciones") {
                    Toggle("Enviar comprobante por correo al guardar", isOn: $notificarAlPaciente)
                    HStack {
                        Image(systemName: "bell.fill").foregroundStyle(TemaSalud.primario)
                        Text("Se programará una alarma local 15 min antes.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                
                Section("Notas Clínicas / Administrativas") {
                    TextField("Notas opcionales", text: $notas, axis: .vertical)
                }
                
                if !error.isEmpty {
                    Text(error).foregroundStyle(TemaSalud.alerta)
                }
                
                Section {
                    Button(action: intentarGuardar) {
                        Text(esPeriodica ? "Guardar \(semanasRecurrencia) Citas Periódicas" : "Guardar Cita")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(TemaSalud.primario)
                    .disabled(pacienteID == nil)
                }
            }
            .navigationTitle("Agendar Cita")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .sheet(isPresented: $mostrarCrearPacienteRapido) {
                FormularioPacienteView { nuevoPaciente in
                    pacienteID = nuevoPaciente.id
                    modalidad = nuevoPaciente.modalidad
                }
            }
            .alert("Tope de Horario Detectado", isPresented: $mostrarAlertaConflicto) {
                Button("Guardar como sobrecupo", role: .none) {
                    ejecutarGuardado(fechas: fechasPendientesDeGuardar)
                }
                Button("Modificar horario", role: .cancel) { }
            } message: {
                if let c = conflictoDetectado {
                    Text(c.mensajeAlertaSobrecupo)
                }
            }
            #if DEBUG
            .onAppear {
                if ProcessInfo.processInfo.arguments.contains("--demo-modal=cita-tope"), pacienteID == nil {
                    pacienteID = pacientes.first(where: { $0.esActivo })?.id
                }
            }
            #endif
        }
    }
    
    private func intentarGuardar() {
        guard let id = pacienteID, let _ = pacientes.first(where: { $0.id == id }) else {
            error = "Selecciona un paciente."
            return
        }
        
        let total = esPeriodica ? semanasRecurrencia : 1
        let calendario = Calendar.current
        var fechasPropuestas: [Date] = []
        
        for i in 0..<total {
            if let f = calendario.date(byAdding: .weekOfYear, value: i, to: fechaExacta) {
                fechasPropuestas.append(f)
            }
        }
        
        var conflictoEncontrado: TopeHorarioAgenda? = nil
        for f in fechasPropuestas {
            if let tope = encontrarTopeHorarioAgenda(
                en: citas,
                bloqueos: bloqueos,
                externos: SincroniaCalendarManager.shared.externalBusyEvents,
                inicio: f,
                duracionMinutos: duracion
            ) {
                conflictoEncontrado = tope
                break
            }
        }
        
        if let conflicto = conflictoEncontrado {
            conflictoDetectado = conflicto
            fechasPendientesDeGuardar = fechasPropuestas
            mostrarAlertaConflicto = true
        } else {
            ejecutarGuardado(fechas: fechasPropuestas)
        }
    }
    
    private func ejecutarGuardado(fechas: [Date]) {
        guard let id = pacienteID, let paciente = pacientes.first(where: { $0.id == id }) else { return }
        
        let linkFinal = modalidad == .online ? (linkReunion.isEmpty ? PerfilStorage.linkReunionVirtual : linkReunion) : ""
        
        for fechaSesion in fechas {
            let nuevaCita = Cita(
                pacienteID: paciente.id,
                nombrePaciente: paciente.nombre,
                fecha: fechaSesion,
                duracion: duracion,
                modalidad: modalidad,
                estado: .agendada,
                notas: notas,
                linkReunion: linkFinal
            )
            context.insert(nuevaCita)
            GestorNotificaciones.programar(cita: nuevaCita)
        }
        
        try? context.save()
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
        
        if notificarAlPaciente, !paciente.correo.isEmpty {
            if fechas.count > 1 {
                let detalleFechas = fechas.map { "• \(formatearFechaEspanol($0)) a las \(formatearHoraEspanol($0))" }.joined(separator: "\n")
                let asunto = "Confirmación de Citas Periódicas - \(paciente.nombre)"
                let cuerpo = PlantillasMensajesStorage.aplicarVariables(
                    plantilla: PlantillasMensajesStorage.obtenerTexto(para: .confirmacionCita),
                    paciente: paciente.nombre,
                    receptor: paciente.receptorFiscal.nombre,
                    fecha: "\n\(detalleFechas)\n",
                    hora: "Según detalle de cada sesión",
                    modalidad: modalidad.rawValue,
                    linkVirtual: linkFinal
                )
                GestorCorreo.enviar(a: paciente.correo, asunto: asunto, cuerpo: cuerpo, preferirGmail: preferirGmail)
            } else if let primera = fechas.first {
                let asunto = "Confirmación de Cita - \(formatearFechaEspanol(primera)) (\(modalidad.rawValue))"
                let cuerpo = PlantillasMensajesStorage.generarConfirmacionCita(
                    paciente: paciente,
                    fecha: primera,
                    modalidad: modalidad,
                    linkVirtual: linkFinal
                )
                GestorCorreo.enviar(a: paciente.correo, asunto: asunto, cuerpo: cuerpo, preferirGmail: preferirGmail)
            }
        }
        
        dismiss()
    }
}

// MARK: - Detalle de Cita (Conectado con Cobro y Boleta Directa)
struct DetalleCitaView: View {
    @Bindable var cita: Cita
    @ObservedObject private var storeManager = SincroniaStoreManager.shared
    @Query private var pacientes: [Paciente]
    @Query private var pagos: [Pago]
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("preferirGmail") private var preferirGmail = true
    
    @State private var procesandoBoleta = false
    @State private var mensajeAlerta = ""
    @State private var mostrarAlerta = false
    @State private var visorBoletaItem: VisorBoletaModalItem? = nil
    @State private var estadoEnvioCorreoPDF: String? = nil
    @State private var correoAutomaticoExitoso = true
    @State private var solicitudCorreoBoleta: DatosCorreoBoleta? = nil
    @State private var datosEmisionSII: DatosEmisionSIILocal?
    @State private var pagoParaEmitir: Pago?
    @State private var pagoParaAnular: Pago?
    @State private var pagoAEditar: Pago? = nil
    @State private var mostrarPaywall = false
    @State private var estadoPendienteConfirmacion: EstadoCita? = nil
    @State private var mostrarConfirmacionCambioEstado = false
    @State private var ultimoCambioDeshacer: SnapshotCambioCita? = nil
    
    private var pacienteAsociado: Paciente? {
        pacientes.first(where: { $0.id == cita.pacienteID })
    }
    
    private var pagoAsociado: Pago? {
        pagos.first(where: { $0.citaID == cita.id })
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Información de la Sesión") {
                    LabeledContent("Paciente", value: cita.nombrePaciente)
                    if let p = pacienteAsociado {
                        if p.esMenorDeEdad {
                            LabeledContent("Rango de Edad", value: "👶 Menor de edad")
                            LabeledContent("Apoderado/a Responsable", value: p.receptorFiscal.nombre)
                        } else {
                            LabeledContent("Rango de Edad", value: "👤 Mayor de edad")
                        }
                    }
                    LabeledContent("Fecha", value: formatearFechaEspanol(cita.fecha))
                    LabeledContent("Hora", value: formatearHoraEspanol(cita.fecha))
                    BotonReagendarCitaInlineView(cita: cita)
                    Picker("Modalidad", selection: $cita.modalidad) {
                        ForEach(ModalidadAtencion.allCases) { opcion in
                            Text(opcion.rawValue).tag(opcion)
                        }
                    }
                    .onChange(of: cita.modalidad) { _, nueva in
                        if nueva == .online && cita.linkReunion.isEmpty {
                            cita.linkReunion = PerfilStorage.linkReunionVirtual
                        }
                        try? context.save()
                    }
                    LabeledContent("Valor Sesión", value: formatearPesos(pacienteAsociado?.valorSesion ?? 35000))
                }
                
                if cita.modalidad == .online {
                    Section("Conexión Virtual (Telemedicina)") {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "video.fill")
                                    .foregroundStyle(TemaSalud.primario)
                                TextField("Link de reunión", text: $cita.linkReunion)
                                    .keyboardType(.URL)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                            }
                            
                            let linkActual = cita.linkReunion.isEmpty ? PerfilStorage.linkReunionVirtual : cita.linkReunion
                            if !linkActual.isEmpty {
                                HStack(spacing: 12) {
                                    Button {
                                        UIPasteboard.general.string = linkActual
                                        mensajeAlerta = "¡Enlace copiado al portapapeles!"
                                        mostrarAlerta = true
                                    } label: {
                                        Label("Copiar Link", systemImage: "doc.on.doc")
                                            .font(.caption.bold())
                                    }
                                    
                                    if let url = URL(string: linkActual), UIApplication.shared.canOpenURL(url) {
                                        Link(destination: url) {
                                            Label("Unirse / Probar Link", systemImage: "arrow.up.right.video.fill")
                                                .font(.caption.bold())
                                        }
                                    }
                                }
                                .padding(.top, 2)
                            } else {
                                Text("No hay link configurado. Puedes escribirlo aquí o guardarlo fijo en tu perfil de Mi Consulta.")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                
                Section("Estado de la Cita") {
                    if let snap = ultimoCambioDeshacer {
                        HStack(spacing: 10) {
                            Image(systemName: "arrow.uturn.backward.circle.fill")
                                .foregroundStyle(TemaSalud.primario)
                            Text(snap.resumen)
                                .font(.footnote.weight(.semibold))
                                .lineLimit(2)
                            Spacer()
                            Button("Deshacer") {
                                deshacerUltimoCambioCita(snap)
                            }
                            .font(.footnote.bold())
                            .buttonStyle(.borderedProminent)
                            .tint(TemaSalud.primario)
                        }
                        .padding(8)
                        .background(TemaSalud.primario.opacity(0.09))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }

                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 12),
                            GridItem(.flexible(), spacing: 12)
                        ],
                        spacing: 12
                    ) {
                        ForEach(EstadoCita.allCases) { opcion in
                            botonEstadoCita(opcion)
                        }
                    }
                    .padding(.vertical, 4)

                    if cita.estado == .inasistencia {
                        Toggle(isOn: $cita.cobrarInasistencia) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Cobrar inasistencia acordada")
                                    .font(.subheadline.weight(.semibold))
                                Text("Si está activo, pasa a Por Cobrar y permite emitir Boleta SII al pagarse.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .tint(TemaSalud.advertencia)
                        .onChange(of: cita.cobrarInasistencia) { _, _ in
                            try? context.save()
                            SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
                        }
                    }
                }
                
                // MARK: - Conexión Directa de Cobro y Boleta desde la Cita
                Section("Cobro y Boleta de Honorarios SII") {
                    if let pago = pagoAsociado {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(alignment: .center, spacing: 10) {
                                Image(systemName: pago.boletaEmitida ? "checkmark.seal.fill" : (cita.habilitaCobroYBoleta ? "checkmark.circle.fill" : "clock.badge.checkmark.fill"))
                                    .font(.title3)
                                    .foregroundStyle(pago.boletaEmitida ? TemaSalud.exito : (cita.habilitaCobroYBoleta ? TemaSalud.pagadoSinBoleta : TemaSalud.indigo))
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Sesión Pagada: \(formatearPesos(pago.monto))")
                                        .font(.subheadline.bold())
                                    Text("Fecha registrada: \(formatearFechaCompactaEspanol(pago.fecha))")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                    badgeEstadoFinanciero(pago: pago, estadoCita: cita.estado, fechaCita: cita.fecha, cobrarInasistencia: cita.cobrarInasistencia, compacto: true)
                                }
                                Spacer(minLength: 4)
                                Button {
                                    pagoAEditar = pago
                                } label: {
                                    Text("Editar")
                                        .font(.caption.bold())
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Color.secondary.opacity(0.12))
                                        .foregroundStyle(.primary)
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.borderless)
                            }
                            
                            if !pago.boletaEmitida {
                                if cita.habilitaCobroYBoleta {
                                    Button {
                                        emitirBoletaYEnviarCorreo(para: pago)
                                    } label: {
                                        HStack(spacing: 6) {
                                            if procesandoBoleta {
                                                ProgressView().tint(.white)
                                                Text("Emitiendo y Enviando...")
                                            } else {
                                                Image(systemName: "paperplane.fill")
                                                Text("Emitir Boleta SII y Enviar Correo")
                                            }
                                        }
                                        .font(.subheadline.bold())
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.82)
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .padding(.horizontal, 10)
                                        .background(procesandoBoleta ? Color.gray : TemaSalud.primario)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                    }
                                    .buttonStyle(.borderless)
                                    .disabled(procesandoBoleta)
                                } else {
                                    VStack(alignment: .leading, spacing: 8) {
                                        HStack(alignment: .top, spacing: 8) {
                                            Image(systemName: (cita.estado == .cancelada || cita.estado == .inasistencia) ? "exclamationmark.triangle.fill" : "clock.badge.checkmark.fill")
                                                .foregroundStyle((cita.estado == .cancelada || cita.estado == .inasistencia) ? TemaSalud.advertencia : TemaSalud.indigo)
                                            Text(
                                                cita.estado == .inasistencia
                                                    ? "La sesión figura como Inasistencia sin cobro. Activa 'Cobrar inasistencia acordada' o márcala como Realizada arriba si deseas emitir Boleta SII."
                                                    : (cita.estado == .cancelada
                                                        ? "La sesión figura como Cancelada. Márcala como Realizada arriba si deseas habilitar la emisión de Boleta SII."
                                                        : "Pago anticipado registrado. Marca la sesión como Realizada arriba para habilitar la emisión de Boleta SII y su envío por correo.")
                                            )
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        }
                                        .padding(10)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(((cita.estado == .cancelada || cita.estado == .inasistencia) ? TemaSalud.advertencia : TemaSalud.indigo).opacity(0.10))
                                        .clipShape(RoundedRectangle(cornerRadius: 10))

                                        Button { } label: {
                                            HStack(spacing: 6) {
                                                Image(systemName: "lock.fill")
                                                Text("Emitir Boleta SII y Enviar Correo")
                                            }
                                            .font(.subheadline.bold())
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.82)
                                            .foregroundStyle(.white.opacity(0.88))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 12)
                                            .padding(.horizontal, 10)
                                            .background(Color.gray.opacity(0.45))
                                            .clipShape(RoundedRectangle(cornerRadius: 12))
                                        }
                                        .buttonStyle(.borderless)
                                        .disabled(true)
                                    }
                                }
                            } else {
                                VStack(spacing: 8) {
                                    Button {
                                        abrirBoletaFormatoSII(pago: pago)
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: "doc.richtext.fill")
                                            Text("Ver Boleta PDF")
                                        }
                                        .font(.subheadline.bold())
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.85)
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 11)
                                        .background(TemaSalud.primario)
                                        .clipShape(RoundedRectangle(cornerRadius: 11))
                                    }
                                    .buttonStyle(.borderless)
                                    
                                    HStack(spacing: 8) {
                                        Button {
                                            reenviarBoletaPorCorreo(pago: pago)
                                        } label: {
                                            HStack(spacing: 5) {
                                                Image(systemName: "envelope.badge.fill")
                                                Text("Reenviar Correo")
                                            }
                                            .font(.caption.bold())
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.82)
                                            .foregroundStyle(TemaSalud.indigo)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 10)
                                            .padding(.horizontal, 8)
                                            .background(TemaSalud.indigo.opacity(0.12))
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                        }
                                        .buttonStyle(.borderless)
                                        
                                        Button(role: .destructive) {
                                            if GestorBoletas.puedeAnularBoleta {
                                                pagoParaAnular = pago
                                            } else {
                                                mostrarPaywall = true
                                            }
                                        } label: {
                                            HStack(spacing: 5) {
                                                Image(systemName: GestorBoletas.puedeAnularBoleta ? "xmark.shield.fill" : "lock.fill")
                                                Text(GestorBoletas.puedeAnularBoleta ? "Anular Boleta" : "Anular · PRO")
                                            }
                                            .font(.caption.bold())
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.82)
                                            .foregroundStyle(GestorBoletas.puedeAnularBoleta ? TemaSalud.alerta : TemaSalud.indigo)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 10)
                                            .padding(.horizontal, 8)
                                            .background((GestorBoletas.puedeAnularBoleta ? TemaSalud.alerta : TemaSalud.indigo).opacity(0.12))
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                        }
                                        .buttonStyle(.borderless)
                                    }
                                }
                            }
                        }
                    } else {
                        if cita.estado != .cancelada {
                            HStack(spacing: 8) {
                                badgeEstadoFinanciero(pago: nil, estadoCita: cita.estado, fechaCita: cita.fecha, cobrarInasistencia: cita.cobrarInasistencia)
                                Spacer()
                            }
                        }

                        Button {
                            registrarSoloPagoDirecto()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "creditcard.fill")
                                Text("Registrar Pago de la Sesión (\(formatearPesos(pacienteAsociado?.valorSesion ?? 35000)))")
                            }
                            .font(.subheadline.bold())
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .padding(.horizontal, 10)
                            .background(TemaSalud.exito)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.borderless)
                        
                        Text(
                            cita.habilitaCobroYBoleta
                                ? "La sesión habilita cobro y emisión. Al registrar el pago se habilitará la emisión de Boleta SII y su envío por correo."
                                : "Registrar el pago no marcará automáticamente la sesión como Realizada. La Boleta SII se habilitará cuando la sesión esté Realizada y Pagada."
                        )
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                
                Section("Recordatorios y Cobro al Paciente") {
                    Button {
                        if let p = pacienteAsociado, !p.telefonoContacto.isEmpty {
                            let mensaje = PlantillasMensajesStorage.generarRecordatorioSesion(cita: cita, paciente: p)
                            GestorWhatsApp.enviarMensaje(telefono: p.telefonoContacto, mensaje: mensaje)
                        }
                    } label: {
                        Label("Enviar recordatorio por WhatsApp", systemImage: "message.fill")
                    }
                    .tint(TemaSalud.exito)
                    .disabled((pacienteAsociado?.telefonoContacto ?? "").isEmpty)
                    
                    Button {
                        if let p = pacienteAsociado, !p.telefonoContacto.isEmpty {
                            let mensaje = PlantillasMensajesStorage.generarCobroWhatsApp(cita: cita, paciente: p, monto: p.valorSesion)
                            GestorWhatsApp.enviarMensaje(telefono: p.telefonoContacto, mensaje: mensaje)
                        }
                    } label: {
                        Label("Cobrar por WhatsApp (Datos de Transferencia)", systemImage: "creditcard.fill")
                    }
                    .tint(TemaSalud.info)
                    .disabled((pacienteAsociado?.telefonoContacto ?? "").isEmpty)
                    
                    Button {
                        if let p = pacienteAsociado, let correo = Optional(p.correo), !correo.isEmpty {
                            let asunto = "Recordatorio de Sesión - \(formatearFechaEspanol(cita.fecha)) (\(cita.modalidad.rawValue))"
                            let cuerpo = PlantillasMensajesStorage.generarRecordatorioSesion(cita: cita, paciente: p)
                            GestorCorreo.enviar(a: correo, asunto: asunto, cuerpo: cuerpo, preferirGmail: preferirGmail)
                        }
                    } label: {
                        Label("Enviar recordatorio por Correo", systemImage: "envelope.fill")
                    }
                    .disabled(pacienteAsociado?.correo.isEmpty ?? true)
                    
                    Button {
                        if let p = pacienteAsociado {
                            let receptor = p.receptorFiscal
                            if !receptor.correo.isEmpty {
                                let asunto = "Cobro de Sesión de Salud - \(formatearFechaEspanol(cita.fecha))"
                                let cuerpo = PlantillasMensajesStorage.generarCobroCorreo(cita: cita, paciente: p, monto: p.valorSesion)
                                GestorCorreo.enviar(a: receptor.correo, cc: PerfilStorage.correo, asunto: asunto, cuerpo: cuerpo, preferirGmail: preferirGmail)
                            }
                        }
                    } label: {
                        Label("Cobrar por correo (Datos de Transferencia)", systemImage: "envelope.badge.fill")
                    }
                    .disabled(pacienteAsociado?.receptorFiscal.correo.isEmpty ?? true)
                }
                
                Section("Notas de la Sesión") {
                    TextField("Observaciones...", text: $cita.notas, axis: .vertical)
                }
                
                Section {
                    Button("Eliminar cita", role: .destructive) {
                        GestorNotificaciones.cancelar(citaID: cita.id)
                        context.delete(cita)
                        try? context.save()
                        dismiss()
                    }
                }
            }
            .navigationTitle("Detalle de Cita")
            .onDisappear {
                if context.hasChanges {
                    try? context.save()
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .alert("Gestión de Boleta", isPresented: $mostrarAlerta) {
                Button("Aceptar", role: .cancel) { }
            } message: {
                Text(mensajeAlerta)
            }
            .sheet(item: $visorBoletaItem) { item in
                VisorBoletaSIIView(
                    pagoID: item.pagoID,
                    urlPDF: item.urlPDF,
                    folio: item.folio,
                    estadoEnvioCorreo: item.estadoEnvioCorreo,
                    correoExitoso: item.correoExitoso,
                    datosCorreo: item.datosCorreo
                )
            }
            .modifier(CorreoBoletaPresenterModifier(datosCorreo: $solicitudCorreoBoleta))
            .sheet(item: $pagoParaAnular) { pago in
                ModalAnularBoletaView(pago: pago, paciente: pacienteAsociado) { resultado in
                    mensajeAlerta = resultado.mensaje
                    mostrarAlerta = true
                }
            }
            .sheet(item: $pagoAEditar) { pago in
                DetallePagoView(pago: pago)
            }
            .sheet(isPresented: $mostrarPaywall) {
                PantallaPaywallView()
            }
            .sheet(item: $datosEmisionSII) { datos in
                EmisionBoletaSIILocalModal(datos: datos) { folioOficial, urlPDFOficial in
                    if let p = pagoParaEmitir ?? pagoAsociado {
                        p.boletaEmitida = true
                        p.folioBoleta = folioOficial
                        p.urlPdfBoleta = urlPDFOficial.path
                        let desglose = p.desgloseTributario
                        p.montoBruto = desglose.bruto
                        p.retencionSII = desglose.retencion
                        _ = GestorBoletas.registrarEmision()
                        try? context.save()
                        
                        if let pac = pacienteAsociado {
                            enviarBoletaPorCorreo(pago: p, paciente: pac, receptor: pac.receptorFiscal, folio: folioOficial, urlBoleta: urlPDFOficial.path, modalidad: cita.modalidad.rawValue)
                        }
                        
                        visorBoletaItem = VisorBoletaModalItem.crearConArchivo(
                            urlPDF: urlPDFOficial,
                            folio: folioOficial,
                            pago: p,
                            paciente: pacienteAsociado,
                            modalidad: cita.modalidad.rawValue
                        )
                    }
                }
            }
        }
        .alert("¿Cambiar estado de la cita?", isPresented: $mostrarConfirmacionCambioEstado, presenting: estadoPendienteConfirmacion) { nuevoEstado in
            Button("Mantener como Realizada", role: .cancel) {
                estadoPendienteConfirmacion = nil
            }
            Button("Confirmar cambio", role: .destructive) {
                aplicarCambioEstadoCita(nuevoEstado)
                estadoPendienteConfirmacion = nil
            }
        } message: { nuevoEstado in
            if nuevoEstado == .cancelada {
                Text("Esta cita figura actualmente como Realizada. Al cambiarla a Cancelada, también cambiará su estado en Cobros y Boletas SII y dejará de mostrarse como pendiente de cobro. ¿Deseas confirmar el cambio?")
            } else {
                Text("Esta cita figura actualmente como Realizada. Al cambiarla a \(nuevoEstado.rawValue), también cambiará su estado en Cobros y Boletas SII. ¿Deseas confirmar el cambio?")
            }
        }
    }
    
    @ViewBuilder
    private func botonEstadoCita(_ opcion: EstadoCita) -> some View {
        let seleccionada = (cita.estado == opcion)
        let color: Color = {
            switch opcion {
            case .agendada: return TemaSalud.info
            case .realizada: return TemaSalud.exito
            case .inasistencia: return TemaSalud.advertencia
            case .cancelada: return TemaSalud.alerta
            }
        }()
        let icono: String = {
            switch opcion {
            case .agendada: return "calendar.badge.clock"
            case .realizada: return "checkmark.circle.fill"
            case .inasistencia: return "person.fill.xmark"
            case .cancelada: return "xmark.circle.fill"
            }
        }()

        Button {
            guard opcion != cita.estado else { return }
            if cita.estado == .realizada && opcion != .realizada {
                estadoPendienteConfirmacion = opcion
                mostrarConfirmacionCambioEstado = true
            } else {
                withAnimation(.snappy(duration: 0.2)) {
                    aplicarCambioEstadoCita(opcion)
                }
            }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: icono)
                    .font(.title2.weight(.bold))
                Text(opcion.rawValue)
                    .font(.subheadline.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, 6)
            .background(seleccionada ? color : color.opacity(0.11))
            .foregroundStyle(seleccionada ? .white : color)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(seleccionada ? color : color.opacity(0.38), lineWidth: seleccionada ? 2 : 1.2)
            )
            .shadow(color: seleccionada ? color.opacity(0.28) : .clear, radius: 6, y: 3)
        }
        .buttonStyle(.borderless)
    }

    private func aplicarCambioEstadoCita(_ nuevo: EstadoCita) {
        let anterior = cita.estado
        let cobrarAnterior = cita.cobrarInasistencia
        cita.estado = nuevo
        if nuevo != .inasistencia {
            cita.cobrarInasistencia = false
        }
        if nuevo != .agendada {
            GestorNotificaciones.cancelar(citaID: cita.id)
        } else {
            GestorNotificaciones.programar(cita: cita)
        }
        try? context.save()
        withAnimation(.snappy(duration: 0.2)) {
            ultimoCambioDeshacer = SnapshotCambioCita(
                cambios: [(cita.id, anterior, cobrarAnterior)],
                resumen: "Estado cambiado a \(nuevo.rawValue)"
            )
        }
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
    }

    private func deshacerUltimoCambioCita(_ snap: SnapshotCambioCita) {
        guard let primero = snap.cambios.first else { return }
        cita.estado = primero.estadoAnterior
        cita.cobrarInasistencia = primero.cobrarAnterior
        if primero.estadoAnterior == .agendada {
            GestorNotificaciones.programar(cita: cita)
        } else {
            GestorNotificaciones.cancelar(citaID: cita.id)
        }
        try? context.save()
        withAnimation(.snappy(duration: 0.2)) {
            ultimoCambioDeshacer = nil
        }
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
    }
    
    private func registrarSoloPagoDirecto() {
        guard let p = pacienteAsociado else { return }
        let nuevoPago = Pago(
            pacienteID: p.id,
            nombrePaciente: p.nombre,
            citaID: cita.id,
            fecha: cita.fecha,
            monto: p.valorSesion,
            medio: "Transferencia bancaria",
            observacion: "Pago registrado desde la cita",
            boletaEmitida: false
        )
        context.insert(nuevoPago)
        try? context.save()
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
    }
    
    private func emitirBoletaYEnviarCorreo(para pago: Pago) {
        guard cita.habilitaCobroYBoleta else {
            mensajeAlerta = "Para emitir la Boleta SII, primero marca la sesión como Realizada (o Inasistencia con cobro acordado)."
            mostrarAlerta = true
            return
        }

        guard GestorBoletas.puedeEmitirBoleta else {
            mostrarPaywall = true
            return
        }
        
        guard let paciente = pacienteAsociado else {
            mensajeAlerta = "No se encontró la ficha del paciente."
            mostrarAlerta = true
            return
        }
        
        let receptor = paciente.receptorFiscal
        if !PerfilStorage.regimenActivo.esEBoleta {
            guard ValidadorRUT.esValido(receptor.rut) else {
                let quien = receptor.esApoderado ? "del apoderado" : "del paciente"
                mensajeAlerta = "El RUT \(quien) ('\(receptor.rut)') no es válido o está vacío. Agrégalo en su ficha antes de emitir en el SII."
                mostrarAlerta = true
                return
            }
        } else if !receptor.rut.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !ValidadorRUT.esValido(receptor.rut) {
            let quien = receptor.esApoderado ? "del apoderado" : "del paciente"
            mensajeAlerta = "El RUT \(quien) ('\(receptor.rut)') no es válido. Corrígelo o déjalo vacío para e-Boleta."
            mostrarAlerta = true
            return
        }
        
        guard !receptor.correo.isEmpty else {
            mensajeAlerta = "El paciente o receptor no tiene un correo registrado en su ficha. Por favor agrégalo para poder enviarle su boleta."
            mostrarAlerta = true
            return
        }
        
        let glosaCompleta = GlosasBoletaStorage.construirGlosa(
            modalidad: cita.modalidad.rawValue,
            fecha: cita.fecha
        )
        
        // 1. MODO NUBE DIRECTO (O MODO DEMO): emite boleta real o ficticia en Modo Demo
        if SincroniaDemoManager.shared.modoDemoActivo || !PerfilStorage.claveTributaria.isEmpty {
            procesandoBoleta = true
            SincroniaBHEService.shared.ejecutarEmisionDesdeVista(
                pago: pago,
                pacienteNombre: paciente.nombre,
                receptor: receptor,
                glosa: glosaCompleta,
                context: context,
                alCompletar: { correoExitoso, mensajeEstado in
                    procesandoBoleta = false
                    correoAutomaticoExitoso = correoExitoso
                    estadoEnvioCorreoPDF = mensajeEstado
                    abrirBoletaFormatoSII(pago: pago, limpiarEstadoCorreo: false)
                },
                alFallar: { errorMsg in
                    procesandoBoleta = false
                    mensajeAlerta = errorMsg
                    mostrarAlerta = true
                },
                alRequerirPro: {
                    procesandoBoleta = false
                    mostrarPaywall = true
                }
            )
            return
        }
        
        // Requiere RUT y Clave Tributaria SII configurados (o Modo Demo) para emitir directamente ante el SII
        mensajeAlerta = "Ingresa tu RUT y Clave Tributaria SII en la pestaña Mi Consulta para emitir Boletas de Honorarios Electrónicas directamente."
        mostrarAlerta = true
    }
    
    private func enviarBoletaPorCorreo(pago: Pago, paciente: Paciente, receptor: ReceptorFiscal, folio: Int, urlBoleta: String, modalidad: String) {
        let nombreProf = PerfilStorage.nombre.isEmpty ? "Profesional de la Salud" : PerfilStorage.nombre
        let rutProf = PerfilStorage.rutBanco
        let correoProf = PerfilStorage.correo
        
        let asunto = "Boleta de Honorarios N° \(folio) - \(nombreProf) (\(modalidad))"
        let fechaSesion = formatearFechaEspanol(pago.fecha)
        
        let cuerpo = """
        Estimado(a) \(receptor.nombre),
        
        Junto con saludar, te compartimos tu Boleta de Honorarios Electrónica N° \(folio) emitida ante el Servicio de Impuestos Internos (SII), correspondiente a la sesión de salud (\(modalidad)) de \(paciente.nombre) realizada el \(fechaSesion).
        
        --- DETALLE DEL DOCUMENTO ---
        • Profesional emisor: \(nombreProf)
        • RUT Profesional: \(rutProf.isEmpty ? "N/A" : rutProf)
        • Especialidad: \(PerfilStorage.profesion)
        • Paciente atendido: \(paciente.nombre)
        • Receptor de la boleta: \(receptor.nombre) (RUT: \(receptor.rut))
        • Total Honorarios (Bruto): \(formatearPesos(pago.desgloseTributario.bruto))
        -----------------------------
        
        Puedes visualizar y descargar el documento oficial haciendo clic en el siguiente enlace:
        \(urlBoleta)
        
        Este documento es oficial y válido para reembolso en Isapre, Fonasa o Seguro Complementario de Salud.
        
        Atentamente,
        
        \(PerfilStorage.generarFirma())
        """
        
        GestorCorreo.enviar(
            a: receptor.correo,
            cc: correoProf,
            asunto: asunto,
            cuerpo: cuerpo
        )
    }
    
    private func reenviarBoletaPorCorreo(pago: Pago) {
        guard let paciente = pacienteAsociado else { return }
        let receptor = paciente.receptorFiscal
        guard !receptor.correo.isEmpty else {
            mensajeAlerta = "No hay correo registrado para el paciente o apoderado."
            mostrarAlerta = true
            return
        }
        guard let pdfURL = SincroniaBHEService.obtenerOGenerarPDF(
            para: pago,
            paciente: paciente,
            receptor: receptor,
            fechaReferencia: cita.fecha,
            modalidad: cita.modalidad.rawValue
        ) else {
            mensajeAlerta = "No se pudo preparar el archivo PDF de la boleta para adjuntar."
            mostrarAlerta = true
            return
        }
        solicitudCorreoBoleta = SincroniaBHEService.construirDatosCorreoBoleta(
            pago: pago,
            paciente: paciente,
            receptor: receptor,
            modalidad: cita.modalidad.rawValue,
            archivoURL: pdfURL
        )
    }
    
    private func abrirBoletaFormatoSII(pago: Pago, limpiarEstadoCorreo: Bool = true) {
        if limpiarEstadoCorreo {
            estadoEnvioCorreoPDF = nil
            correoAutomaticoExitoso = true
        }
        visorBoletaItem = VisorBoletaModalItem.crearDesdePago(
            pago,
            paciente: pacienteAsociado,
            fechaReferencia: cita.fecha,
            modalidad: cita.modalidad.rawValue,
            estadoEnvioCorreo: estadoEnvioCorreoPDF,
            correoExitoso: correoAutomaticoExitoso
        )
    }
}

// MARK: - Pestaña 3: Pacientes
struct PacientesView: View {
    @Query private var pacientes: [Paciente]
    @Query private var citas: [Cita]
    @Query private var pagos: [Pago]
    @Environment(\.modelContext) private var context
    
    @State private var busqueda = ""
    @State private var mostrarBuscador = false
    @FocusState private var buscadorEnfocado: Bool
    @State private var ordenSeleccionado: CriterioOrdenPaciente = .alfabetico
    @State private var filtroEstado: FiltroEstadoPaciente = .activos
    
    @State private var mostrarFormulario = false
    @State private var mostrarPegarExcel = false
    @State private var mostrarInstruccionesImportacion: Bool = {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("--demo-modal=instrucciones")
        #else
        return false
        #endif
    }()
    @State private var mostrarSelectorArchivo = false
    @State private var pacienteSeleccionado: Paciente?
    
    @State private var idsUltimaCarga: [UUID] = []
    @State private var mensajeAlerta = ""
    @State private var mostrarAlerta = false
    @State private var archivoCompartir: ArchivoCompartirSincronia?
    @State private var mostrarFusionDuplicados = false
    @AppStorage("pac_duplicados_descartados_v1") private var clavesDuplicadosDescartadasJSON = "[]"

    private var clavesDuplicadosDescartadas: Set<String> {
        guard let data = clavesDuplicadosDescartadasJSON.data(using: .utf8),
              let arr = try? JSONDecoder().decode([String].self, from: data) else {
            return []
        }
        return Set(arr)
    }

    private var gruposDuplicadosPorRut: [(clave: String, rutVisual: String, pacientes: [Paciente])] {
        let agrupado = Dictionary(grouping: pacientes) { ValidadorRUT.claveCanonica($0.rut) }
        return agrupado.compactMap { clave, lista -> (clave: String, rutVisual: String, pacientes: [Paciente])? in
            guard !clave.isEmpty,
                  lista.count > 1,
                  !clavesDuplicadosDescartadas.contains(clave) else {
                return nil
            }
            let ordenados = lista.sorted { $0.fechaRegistro < $1.fechaRegistro }
            let rutVisual = ValidadorRUT.formatear(ordenados.first?.rut ?? clave)
            return (clave: clave, rutVisual: rutVisual, pacientes: ordenados)
        }
        .sorted { $0.rutVisual < $1.rutVisual }
    }
    
    private var pacientesFiltradosYOrdenados: [Paciente] {
        var base = pacientes
        
        switch filtroEstado {
        case .activos: base = base.filter { $0.esActivo }
        case .deAlta: base = base.filter { !$0.esActivo }
        case .todos: break
        }
        
        if !busqueda.isEmpty {
            base = base.filter {
                $0.nombre.localizedCaseInsensitiveContains(busqueda) ||
                $0.rut.localizedCaseInsensitiveContains(busqueda) ||
                $0.telefono.localizedCaseInsensitiveContains(busqueda) ||
                $0.correo.localizedCaseInsensitiveContains(busqueda) ||
                $0.adultoResponsable.localizedCaseInsensitiveContains(busqueda)
            }
        }
        
        switch ordenSeleccionado {
        case .alfabetico:
            return base.sorted { $0.nombre.localizedCaseInsensitiveCompare($1.nombre) == .orderedAscending }
        case .fechaRegistro:
            return base.sorted { $0.fechaRegistro > $1.fechaRegistro }
        case .fechaPrimeraSesion:
            return base.sorted { $0.fechaPrimeraSesion < $1.fechaPrimeraSesion }
        }
    }
    
    private var resumenConteoPacientes: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(pacientes.filter { $0.esActivo }.count) activos • \(pacientes.count) total")
                .font(.headline)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Text("Toca un paciente para ver su ficha, agendar o cobrar")
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
    }

    private func menuImportarPacientesToolbar() -> some View {
        Menu {
            Section("Instrucciones y Plantilla") {
                Button {
                    mostrarInstruccionesImportacion = true
                } label: {
                    Label("Ver columnas e instrucciones", systemImage: "info.circle")
                }

                Button {
                    descargarPlantilla(excel: true)
                } label: {
                    Label("Descargar plantilla Excel (.xlsx)", systemImage: "doc.fill.badge.plus")
                }

                Button {
                    descargarPlantilla(excel: false)
                } label: {
                    Label("Descargar plantilla CSV (.csv)", systemImage: "doc.plaintext")
                }
            }

            Section("Importar Pacientes") {
                Button {
                    mostrarSelectorArchivo = true
                } label: {
                    Label("Subir archivo Excel (.xlsx) o CSV", systemImage: "doc.badge.plus")
                }

                Button {
                    mostrarPegarExcel = true
                } label: {
                    Label("Pegar filas desde Excel", systemImage: "doc.on.clipboard")
                }
            }

            Section("Exportar y Respaldar") {
                Button {
                    exportarDatos(.pacientesCSV)
                } label: {
                    Label("Exportar Pacientes (.csv)", systemImage: "tablecells")
                }

                Button {
                    exportarDatos(.contactosYPagosExcel)
                } label: {
                    Label("Exportar Pacientes y Pagos (Excel .xlsx)", systemImage: "tablecells.fill")
                }

                Button {
                    exportarDatos(.contactosYPagosPDF)
                } label: {
                    Label("Exportar Pacientes y Pagos (PDF)", systemImage: "doc.richtext")
                }

                Button {
                    exportarDatos(.paqueteCompleto)
                } label: {
                    Label("Respaldo Completo (JSON + CSV)", systemImage: "square.and.arrow.up")
                }
            }
            
            if !idsUltimaCarga.isEmpty {
                Section("Corrección") {
                    Button(role: .destructive) {
                        deshacerUltimaImportacion()
                    } label: {
                        Label("Deshacer última importación (\(idsUltimaCarga.count))", systemImage: "arrow.uturn.backward")
                    }
                }
            }
        } label: {
            Label("Importar / Exportar", systemImage: "arrow.up.arrow.down")
        }
        .tint(TemaSalud.primario)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                resumenConteoPacientes
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .padding(.bottom, 8)

                if mostrarBuscador || !busqueda.isEmpty {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(TemaSalud.primario)
                        TextField("Buscar por nombre, RUT o apoderado...", text: $busqueda)
                            .focused($buscadorEnfocado)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled(true)
                        if !busqueda.isEmpty {
                            Button {
                                busqueda = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                        Button("Cerrar") {
                            withAnimation(.snappy(duration: 0.2)) {
                                busqueda = ""
                                mostrarBuscador = false
                                buscadorEnfocado = false
                            }
                        }
                        .font(.footnote.bold())
                        .foregroundStyle(TemaSalud.primario)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(TemaSalud.tarjeta)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(TemaSalud.primario.opacity(0.28), lineWidth: 1)
                    )
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                }
                
                // Dos tarjetas de filtro del mismo ancho y alto
                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 10),
                        GridItem(.flexible(), spacing: 10)
                    ],
                    spacing: 10
                ) {
                    menuFiltroEstado
                    menuCriterioOrden
                }
                .padding(.horizontal)
                .padding(.bottom, 10)

                if !gruposDuplicadosPorRut.isEmpty {
                    bannerDuplicadosRut
                }
                
                contenidoPacientes
            }
            .background(TemaSalud.fondoSuave)
            .navigationTitle("Pacientes")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            if mostrarBuscador {
                                busqueda = ""
                                mostrarBuscador = false
                                buscadorEnfocado = false
                            } else {
                                mostrarBuscador = true
                                buscadorEnfocado = true
                            }
                        }
                    } label: {
                        Label("Buscar", systemImage: mostrarBuscador ? "xmark.circle.fill" : "magnifyingglass")
                    }
                    .tint(TemaSalud.primario)

                    menuImportarPacientesToolbar()
                    Button {
                        mostrarFormulario = true
                    } label: {
                        Label("Nuevo", systemImage: "plus")
                    }
                    .tint(TemaSalud.primario)
                }
            }
            .sheet(isPresented: $mostrarFormulario) {
                FormularioPacienteView()
            }
            .sheet(isPresented: $mostrarPegarExcel) {
                PegarExcelView(idsGenerados: $idsUltimaCarga)
            }
            .sheet(isPresented: $mostrarInstruccionesImportacion) {
                InstruccionesImportacionPacientesView()
            }
            .sheet(item: $pacienteSeleccionado) { paciente in
                DetallePacienteView(paciente: paciente)
            }
            .sheet(item: $archivoCompartir) { paquete in
                ActivityShareSheet(items: paquete.urls)
            }
            .sheet(isPresented: $mostrarFusionDuplicados) {
                DuplicatePatientsSheetView(
                    grupos: gruposDuplicadosPorRut,
                    citas: citas,
                    pagos: pagos,
                    clavesDescartadasJSON: $clavesDuplicadosDescartadasJSON
                )
            }
            .fileImporter(
                isPresented: $mostrarSelectorArchivo,
                allowedContentTypes: [
                    .commaSeparatedText,
                    .plainText,
                    .tabSeparatedText,
                    UTType(filenameExtension: "xlsx") ?? .data
                ],
                allowsMultipleSelection: false,
                onCompletion: manejarArchivoSeleccionado
            )
            .alert("Información", isPresented: $mostrarAlerta) {
                Button("Aceptar", role: .cancel) { }
            } message: {
                Text(mensajeAlerta)
            }
        }
    }
    
    private var bannerDuplicadosRut: some View {
        Button {
            mostrarFusionDuplicados = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "person.2.badge.gearshape.fill")
                    .font(.title3)
                    .foregroundStyle(TemaSalud.advertencia)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(gruposDuplicadosPorRut.count) RUT duplicado(s) detectado(s)")
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)
                    Text("Revisa y fusiona fichas repetidas conservando citas, pagos y boletas SII.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                Spacer()
                Text("Revisar")
                    .font(.footnote.bold())
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(TemaSalud.advertencia)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
            }
            .padding(12)
            .background(TemaSalud.advertencia.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(TemaSalud.advertencia.opacity(0.35), lineWidth: 1)
            )
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
        .buttonStyle(.plain)
    }

    private var menuFiltroEstado: some View {
        Menu {
            ForEach(FiltroEstadoPaciente.allCases) { f in
                Button {
                    filtroEstado = f
                } label: {
                    if filtroEstado == f {
                        Label(f.rawValue, systemImage: "checkmark")
                    } else {
                        Text(f.rawValue)
                    }
                }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "line.3.horizontal.decrease.circle")
                    .foregroundStyle(TemaSalud.primario)
                Text("Estado: \(filtroEstado.rawValue)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
                Spacer(minLength: 4)
                Image(systemName: "chevron.down")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 46, maxHeight: 46, alignment: .leading)
            .background(TemaSalud.tarjeta)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .frame(maxWidth: .infinity)
        .buttonStyle(.plain)
    }

    private var menuCriterioOrden: some View {
        Menu {
            ForEach(CriterioOrdenPaciente.allCases) { crit in
                Button {
                    ordenSeleccionado = crit
                } label: {
                    if ordenSeleccionado == crit {
                        Label(crit.rawValue, systemImage: "checkmark")
                    } else {
                        Text(crit.rawValue)
                    }
                }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "arrow.up.arrow.down")
                    .foregroundStyle(TemaSalud.indigo)
                Text("Orden: \(ordenSeleccionado.rawValue)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
                Spacer(minLength: 4)
                Image(systemName: "chevron.down")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 46, maxHeight: 46, alignment: .leading)
            .background(TemaSalud.tarjeta)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .frame(maxWidth: .infinity)
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var contenidoPacientes: some View {
        if pacientesFiltradosYOrdenados.isEmpty {
            ContentUnavailableView(
                "Sin pacientes",
                systemImage: "person.2",
                description: Text("No hay pacientes para el filtro seleccionado.")
            )
        } else {
            List {
                ForEach(pacientesFiltradosYOrdenados) { paciente in
                    Button {
                        pacienteSeleccionado = paciente
                    } label: {
                        tarjetaPaciente(paciente)
                    }
                    .buttonStyle(.plain)
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            eliminarPaciente(paciente)
                        } label: {
                            Label("Eliminar", systemImage: "trash.fill")
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }
    
    private func tarjetaPaciente(_ paciente: Paciente) -> some View {
        let idsPagados = Set(pagos.compactMap { $0.citaID })
        let sesionesConDeuda = citas.filter {
            $0.pacienteID == paciente.id && $0.habilitaCobroYBoleta && !idsPagados.contains($0.id)
        }.count

        return HStack(alignment: .center, spacing: 12) {
            ZStack {
                Circle()
                    .fill(paciente.esActivo ? TemaSalud.primario.opacity(0.14) : Color.secondary.opacity(0.12))
                    .frame(width: 44, height: 44)
                Text(String(paciente.nombre.prefix(1)).uppercased())
                    .font(.subheadline.bold())
                    .foregroundStyle(paciente.esActivo ? TemaSalud.primario : Color.secondary)
            }
            
            VStack(alignment: .leading, spacing: 5) {
                Text(paciente.nombre)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                
                HStack(spacing: 6) {
                    Text(paciente.esMenorDeEdad ? "Menor" : "Adulto")
                        .font(.caption.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(paciente.esMenorDeEdad ? TemaSalud.advertencia.opacity(0.15) : TemaSalud.primario.opacity(0.12))
                        .foregroundStyle(paciente.esMenorDeEdad ? TemaSalud.advertencia : TemaSalud.primario)
                        .clipShape(Capsule())

                    if !paciente.esActivo {
                        Text("Alta")
                            .font(.caption.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.secondary.opacity(0.15))
                            .foregroundStyle(.secondary)
                            .clipShape(Capsule())
                    }

                    if sesionesConDeuda > 0 {
                        Text("\(sesionesConDeuda) deuda")
                            .font(.caption.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(TemaSalud.alerta.opacity(0.14))
                            .foregroundStyle(TemaSalud.alerta)
                            .clipShape(Capsule())
                    }
                }
                
                if paciente.esMenorDeEdad {
                    Label("Apoderado/a: \(paciente.receptorFiscal.nombre) (\(paciente.receptorFiscal.rut.isEmpty ? "Sin RUT" : paciente.receptorFiscal.rut))", systemImage: "person.2.fill")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                } else if !paciente.rut.isEmpty {
                    Label("RUT: \(paciente.rut)", systemImage: "person.text.rectangle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                } else {
                    Label("Sin RUT (requerido para SII)", systemImage: "exclamationmark.circle")
                        .font(.footnote)
                        .foregroundStyle(TemaSalud.advertencia)
                        .lineLimit(2)
                }
            }
            
            Spacer(minLength: 4)
            
            VStack(alignment: .trailing, spacing: 6) {
                Text(formatearPesos(paciente.valorSesion))
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                
                Text(paciente.modalidad.rawValue.capitalized)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(TemaSalud.primario.opacity(0.12))
                    .foregroundStyle(TemaSalud.primario)
                    .clipShape(Capsule())
            }
        }
        .padding(.vertical, 4)
    }

    private func exportarDatos(_ formato: FormatoExportacionSincronia) {
        do {
            let urls = try GestorExportacionSincronia.generarArchivos(
                formato: formato,
                pacientes: pacientes,
                citas: citas,
                pagos: pagos
            )
            archivoCompartir = ArchivoCompartirSincronia(urls: urls)
        } catch {
            mensajeAlerta = "No se pudo preparar la exportación: \(error.localizedDescription)"
            mostrarAlerta = true
        }
    }

    private func descargarPlantilla(excel: Bool) {
        do {
            let urls = excel
                ? try GestorExportacionSincronia.generarPlantillaImportacionPacientesExcel()
                : try GestorExportacionSincronia.generarPlantillaImportacionPacientesCSV()
            archivoCompartir = ArchivoCompartirSincronia(urls: urls)
        } catch {
            mensajeAlerta = "No se pudo generar la plantilla: \(error.localizedDescription)"
            mostrarAlerta = true
        }
    }
    
    private func eliminarPaciente(_ paciente: Paciente) {
        context.delete(paciente)
        try? context.save()
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
    }
    
    private func deshacerUltimaImportacion() {
        guard !idsUltimaCarga.isEmpty else { return }
        let idsSet = Set(idsUltimaCarga)
        let aEliminar = pacientes.filter { idsSet.contains($0.id) }
        for p in aEliminar { context.delete(p) }
        try? context.save()
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
        let total = aEliminar.count
        idsUltimaCarga.removeAll()
        mensajeAlerta = "Se deshizo la carga y se eliminaron \(total) paciente(s)."
        mostrarAlerta = true
    }
    
    private func manejarArchivoSeleccionado(_ resultado: Result<[URL], Error>) {
        do {
            guard let url = try resultado.get().first else { return }
            let tieneAcceso = url.startAccessingSecurityScopedResource()
            defer { if tieneAcceso { url.stopAccessingSecurityScopedResource() } }
            
            let datos = try Data(contentsOf: url)
            let resultadoImportacion: (Int, [UUID])

            if url.pathExtension.lowercased() == "xlsx" {
                let filas = try SincroniaExcelReader.extraerFilasPrimeraHoja(desde: datos)
                resultadoImportacion = ProcesadorPacientes.procesarFilas(filas, en: context, existentes: pacientes)
            } else {
                guard let texto = String(data: datos, encoding: .utf8) ??
                                  String(data: datos, encoding: .isoLatin1) ??
                                  String(data: datos, encoding: .windowsCP1252) else {
                    mensajeAlerta = "No se pudo leer la codificación del archivo seleccionado."
                    mostrarAlerta = true
                    return
                }
                resultadoImportacion = ProcesadorPacientes.procesar(texto: texto, en: context, existentes: pacientes)
            }

            let (nuevos, ids) = resultadoImportacion
            idsUltimaCarga = ids
            if nuevos > 0 {
                mensajeAlerta = "¡Éxito! Se importaron \(nuevos) paciente(s) nuevo(s)."
            } else {
                mensajeAlerta = "No se agregaron pacientes nuevos. Verifica que la planilla incluya la columna Nombre y que no estén repetidos."
            }
            mostrarAlerta = true
        } catch {
            mensajeAlerta = "Error al abrir el archivo: \(error.localizedDescription)"
            mostrarAlerta = true
        }
    }
}

// MARK: - Formulario de Paciente
struct FormularioPacienteView: View {
    var alGuardar: ((Paciente) -> Void)? = nil
    
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var pacientesExistentes: [Paciente]
    
    @State private var nombre = ""
    @State private var rut = ""
    @State private var direccion = ""
    
    // Diferenciación Menor / Mayor de Edad
    @State private var esMenorDeEdad = false
    @State private var adultoResponsable = ""
    @State private var rutBoleta = ""
    @State private var parentescoApoderado = "Madre"
    @State private var correoBoleta = ""
    @State private var telefonoApoderado = ""
    
    // Contacto propio del paciente
    @State private var telefono = ""
    @State private var correo = ""
    @State private var valorSesionTexto = "35000"
    @State private var modalidad: ModalidadAtencion = .presencial
    @State private var fechaPrimeraSesion = Date()
    @State private var esActivo = true
    
    @State private var boletaAOtro = false
    @State private var nombreBoleta = ""
    @State private var error = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Datos del Paciente") {
                    TextField("Nombre completo (*)", text: $nombre)
                    TextField("RUT (ej: 12.345.678-9)", text: $rut)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.characters)
                        .onChange(of: rut) { _, nuevo in rut = ValidadorRUT.formatear(nuevo) }
                    TextField("Dirección / Comuna", text: $direccion)
                }
                
                Section("Rango de Edad y Emisión Boleta SII") {
                    Picker("Tipo de Paciente", selection: $esMenorDeEdad) {
                        Text("👤 Mayor de Edad (Adulto)").tag(false)
                        Text("👶 Menor de Edad").tag(true)
                    }
                    .pickerStyle(.segmented)
                    
                    if esMenorDeEdad {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Al ser menor de edad, ingresa los datos de la persona a su cargo (apoderado/a). La Boleta de Honorarios del SII se emitirá legalmente a su nombre, indicando al menor como paciente atendido.")
                                .font(.caption)
                                .foregroundStyle(TemaSalud.advertencia)
                        }
                    } else {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundStyle(TemaSalud.exito)
                            Text("Al ser mayor de edad, no se solicita apoderado. La boleta SII se emitirá directamente a nombre del paciente con su propio RUT y correo.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                
                if esMenorDeEdad {
                    Section("Datos de la Persona a Cargo / Apoderado (Receptor Boleta SII)") {
                        TextField("Nombre completo del adulto a cargo (*)", text: $adultoResponsable)
                        TextField("RUT del adulto a cargo (*)", text: $rutBoleta)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.characters)
                            .onChange(of: rutBoleta) { _, nuevo in rutBoleta = ValidadorRUT.formatear(nuevo) }
                        Picker("Parentesco / Relación", selection: $parentescoApoderado) {
                            Text("Madre").tag("Madre")
                            Text("Padre").tag("Padre")
                            Text("Tutor/a Legal").tag("Tutor/a Legal")
                            Text("Abuelo/a").tag("Abuelo/a")
                            Text("Otro familiar").tag("Otro familiar")
                        }
                        TextField("Correo electrónico para boletas y avisos (*)", text: $correoBoleta)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                        TextField("Teléfono / WhatsApp del apoderado", text: $telefonoApoderado)
                            .keyboardType(.phonePad)
                    }
                }
                
                Section(esMenorDeEdad ? "Contacto Directo del Paciente (Opcional)" : "Contacto Clínico del Paciente") {
                    TextField("Teléfono o WhatsApp", text: $telefono).keyboardType(.phonePad)
                    TextField("Correo electrónico", text: $correo)
                        .keyboardType(.emailAddress).textInputAutocapitalization(.never)
                }
                
                Section("Honorarios y Modalidad") {
                    HStack {
                        Text("Valor sesión ($)")
                        Spacer()
                        TextField("Monto", text: $valorSesionTexto)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .font(.headline)
                    }
                    Picker("Modalidad habitual", selection: $modalidad) {
                        ForEach(ModalidadAtencion.allCases) { op in Text(op.rawValue.capitalized).tag(op) }
                    }
                }
                
                Section("Estado de Tratamiento") {
                    Toggle("Paciente en tratamiento activo", isOn: $esActivo)
                    DatePicker("Fecha de 1ª sesión", selection: $fechaPrimeraSesion, displayedComponents: [.date])
                        .datePickerStyle(.compact)
                }
                
                if !error.isEmpty {
                    Text(error).foregroundStyle(TemaSalud.alerta).font(.footnote)
                }
                
                Section {
                    Button {
                        guardar()
                    } label: {
                        Text("Guardar Paciente")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(TemaSalud.primario)
                }
            }
            .navigationTitle("Nuevo Paciente")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancelar") { dismiss() }
                }
            }
        }
    }
    
    private func guardar() {
        let limpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpio.isEmpty else { error = "El nombre del paciente es obligatorio."; return }
        
        let rutLimpio = ValidadorRUT.limpiar(rut)
        if !rutLimpio.isEmpty && !ValidadorRUT.esValido(rutLimpio) {
            error = "El RUT del paciente no es válido (verifica el dígito verificador)."
            return
        }
        let rutCanonico = ValidadorRUT.claveCanonica(rut)
        if !rutCanonico.isEmpty,
           let duplicado = pacientesExistentes.first(where: { ValidadorRUT.claveCanonica($0.rut) == rutCanonico }) {
            error = "Ya existe un paciente registrado con este RUT: \(duplicado.nombre)."
            return
        }
        
        if esMenorDeEdad {
            let nombreAdultoLimpio = adultoResponsable.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !nombreAdultoLimpio.isEmpty else {
                error = "Ingresa el nombre del adulto a cargo / apoderado."
                return
            }
            let rutAdultoLimpio = ValidadorRUT.limpiar(rutBoleta)
            if !rutAdultoLimpio.isEmpty && !ValidadorRUT.esValido(rutAdultoLimpio) {
                error = "El RUT del adulto a cargo no es válido."
                return
            }
            nombreBoleta = nombreAdultoLimpio
            boletaAOtro = true
        } else {
            boletaAOtro = false
            nombreBoleta = ""
            rutBoleta = ""
            correoBoleta = ""
        }
        
        let monto = Int(valorSesionTexto.filter(\.isNumber)) ?? 35000
        let nuevo = Paciente(
            nombre: limpio,
            rut: ValidadorRUT.formatear(rut),
            direccion: direccion.trimmingCharacters(in: .whitespacesAndNewlines),
            adultoResponsable: adultoResponsable.trimmingCharacters(in: .whitespacesAndNewlines),
            telefono: telefono.trimmingCharacters(in: .whitespacesAndNewlines),
            correo: correo.trimmingCharacters(in: .whitespacesAndNewlines),
            valorSesion: monto,
            modalidad: modalidad,
            fechaRegistro: Date(),
            fechaPrimeraSesion: fechaPrimeraSesion,
            esActivo: esActivo,
            esMenorDeEdad: esMenorDeEdad,
            parentescoApoderado: parentescoApoderado,
            telefonoApoderado: telefonoApoderado.trimmingCharacters(in: .whitespacesAndNewlines),
            boletaAOtro: boletaAOtro,
            nombreBoleta: nombreBoleta.trimmingCharacters(in: .whitespacesAndNewlines),
            rutBoleta: ValidadorRUT.formatear(rutBoleta),
            correoBoleta: correoBoleta.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        context.insert(nuevo)
        try? context.save()
        alGuardar?(nuevo)
        dismiss()
    }
}

// MARK: - Ficha del Paciente (4 Subsecciones: Perfil, Sesiones, Finanzas y Atención)
private enum SubseccionFichaPaciente: String, CaseIterable, Identifiable {
    case personal = "Perfil"
    case sesiones = "Sesiones"
    case financiero = "Finanzas"
    case atencion = "Atención"

    var id: String { rawValue }

    var tituloCompleto: String {
        switch self {
        case .personal: return "Información personal"
        case .sesiones: return "Historial de sesiones"
        case .financiero: return "Historial financiero"
        case .atencion: return "Configuración de atención"
        }
    }

    var icono: String {
        switch self {
        case .personal: return "person.text.rectangle"
        case .sesiones: return "calendar.badge.clock"
        case .financiero: return "creditcard"
        case .atencion: return "slider.horizontal.3"
        }
    }
}

struct DuplicatePatientsSheetView: View {
    let grupos: [(clave: String, rutVisual: String, pacientes: [Paciente])]
    let citas: [Cita]
    let pagos: [Pago]
    @Binding var clavesDescartadasJSON: String

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var seleccionPrincipalPorClave: [String: UUID] = [:]
    @State private var resumenAccion: String = ""

    var body: some View {
        NavigationStack {
            Group {
                if grupos.isEmpty {
                    ContentUnavailableView(
                        "Sin duplicados pendientes",
                        systemImage: "checkmark.seal.fill",
                        description: Text(resumenAccion.isEmpty ? "Todos los RUT del directorio están unificados." : resumenAccion)
                    )
                } else {
                    List {
                        Section {
                            Text("Detectamos pacientes registrados con el mismo RUT normalizado. Selecciona la ficha principal para fusionar todo su historial de citas, pagos y boletas SII sin perder datos, o marca 'Conservar separados'.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }

                        if !resumenAccion.isEmpty {
                            Section {
                                Label(resumenAccion, systemImage: "checkmark.circle.fill")
                                    .font(.footnote.bold())
                                    .foregroundStyle(TemaSalud.exito)
                            }
                        }

                        ForEach(grupos, id: \.clave) { grupo in
                            let primaryID = seleccionPrincipalPorClave[grupo.clave] ?? grupo.pacientes.first?.id
                            Section("RUT \(grupo.rutVisual) (\(grupo.pacientes.count) registros)") {
                                ForEach(grupo.pacientes) { pac in
                                    let esPrincipal = pac.id == primaryID
                                    let cntCitas = citas.filter { $0.pacienteID == pac.id }.count
                                    let pagosPac = pagos.filter { $0.pacienteID == pac.id }
                                    let cntBoletas = pagosPac.filter { $0.boletaEmitida }.count
                                    Button {
                                        seleccionPrincipalPorClave[grupo.clave] = pac.id
                                    } label: {
                                        HStack(spacing: 10) {
                                            Image(systemName: esPrincipal ? "checkmark.circle.fill" : "circle")
                                                .font(.title3)
                                                .foregroundStyle(esPrincipal ? TemaSalud.primario : .secondary)
                                            VStack(alignment: .leading, spacing: 3) {
                                                HStack(spacing: 6) {
                                                    Text(pac.nombre)
                                                        .font(.subheadline.bold())
                                                        .foregroundStyle(.primary)
                                                    if esPrincipal {
                                                        SincroniaPillBadge(texto: "Principal", color: TemaSalud.primario)
                                                    }
                                                }
                                                Text("\(cntCitas) cita(s) • \(pagosPac.count) pago(s) • \(cntBoletas) boleta(s) SII")
                                                    .font(.footnote)
                                                    .foregroundStyle(.secondary)
                                                if !pac.correo.isEmpty || !pac.telefono.isEmpty {
                                                    Text([pac.correo, pac.telefono].filter { !$0.isEmpty }.joined(separator: " • "))
                                                        .font(.caption)
                                                        .foregroundStyle(.secondary)
                                                        .lineLimit(1)
                                                }
                                            }
                                            Spacer()
                                        }
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                }

                                VStack(spacing: 10) {
                                    Button {
                                        if let pID = primaryID {
                                            fusionarGrupo(grupo, primaryID: pID)
                                        }
                                    } label: {
                                        HStack(spacing: 8) {
                                            Image(systemName: "arrow.triangle.merge")
                                                .font(.subheadline.bold())
                                            Text("Fusionar conservando historial")
                                                .font(.subheadline.bold())
                                                .multilineTextAlignment(.center)
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.85)
                                        }
                                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .center)
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(TemaSalud.primario)

                                    Button {
                                        descartarGrupo(clave: grupo.clave)
                                    } label: {
                                        HStack(spacing: 8) {
                                            Image(systemName: "rectangle.split.2x1")
                                                .font(.subheadline.bold())
                                            Text("Conservar separados")
                                                .font(.subheadline.bold())
                                                .multilineTextAlignment(.center)
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.85)
                                        }
                                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .center)
                                    }
                                    .buttonStyle(.bordered)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Pacientes Duplicados")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Listo") { dismiss() }.bold()
                }
            }
        }
    }

    private func fusionarGrupo(_ grupo: (clave: String, rutVisual: String, pacientes: [Paciente]), primaryID: UUID) {
        guard let principal = grupo.pacientes.first(where: { $0.id == primaryID }) else { return }
        let secundarios = grupo.pacientes.filter { $0.id != primaryID }
        guard !secundarios.isEmpty else { return }

        if ValidadorRUT.limpiar(principal.rut).count >= 7 {
            principal.rut = ValidadorRUT.formatear(principal.rut)
        }

        let secondaryUUIDs = Set(secundarios.map { $0.id })
        for sec in secundarios {
            if principal.telefono.isEmpty && !sec.telefono.isEmpty { principal.telefono = sec.telefono }
            if principal.correo.isEmpty && !sec.correo.isEmpty { principal.correo = sec.correo }
            if principal.direccion.isEmpty && !sec.direccion.isEmpty { principal.direccion = sec.direccion }
            if principal.adultoResponsable.isEmpty && !sec.adultoResponsable.isEmpty { principal.adultoResponsable = sec.adultoResponsable }
            if principal.telefonoApoderado.isEmpty && !sec.telefonoApoderado.isEmpty { principal.telefonoApoderado = sec.telefonoApoderado }
            if !principal.boletaAOtro && sec.boletaAOtro {
                principal.boletaAOtro = true
                principal.nombreBoleta = sec.nombreBoleta
                principal.rutBoleta = sec.rutBoleta
                principal.correoBoleta = sec.correoBoleta
            }
            if sec.fechaPrimeraSesion < principal.fechaPrimeraSesion {
                principal.fechaPrimeraSesion = sec.fechaPrimeraSesion
            }
        }

        for cita in citas where secondaryUUIDs.contains(cita.pacienteID) {
            cita.pacienteID = principal.id
            cita.nombrePaciente = principal.nombre
        }
        for pago in pagos where secondaryUUIDs.contains(pago.pacienteID) {
            pago.pacienteID = principal.id
            pago.nombrePaciente = principal.nombre
        }
        for sec in secundarios {
            context.delete(sec)
        }

        try? context.save()
        resumenAccion = "Fichas unificadas en \(principal.nombre). Historial de citas, pagos y boletas conservado."

        let secIdsStr = secundarios.map { $0.id.uuidString.uppercased() }
        let primIdStr = principal.id.uuidString.uppercased()
        Task {
            try? await SincroniaCloudManager.shared.sincronizarAhora(context: context, silencioso: true)
            await SincroniaCloudManager.shared.sincronizarFusionPacientesRemota(primaryId: primIdStr, secondaryIds: secIdsStr)
            try? await SincroniaCloudManager.shared.sincronizarAhora(context: context, silencioso: true)
        }
    }

    private func descartarGrupo(clave: String) {
        var actuales: [String] = []
        if let data = clavesDescartadasJSON.data(using: .utf8),
           let arr = try? JSONDecoder().decode([String].self, from: data) {
            actuales = arr
        }
        if !actuales.contains(clave) {
            actuales.append(clave)
        }
        if let data = try? JSONEncoder().encode(actuales),
           let raw = String(data: data, encoding: .utf8) {
            clavesDescartadasJSON = raw
        }
        resumenAccion = "Registros conservados por separado."
    }
}

struct DetallePacienteView: View {
    @Bindable var paciente: Paciente
    @Query private var todosPacientes: [Paciente]
    @Query private var citas: [Cita]
    @Query private var pagos: [Pago]
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("preferirGmail") private var preferirGmail = true
    @State private var ultimoCambioDeshacer: SnapshotCambioCita? = nil
    
    @State private var subseccion: SubseccionFichaPaciente = .personal
    @State private var nombre = ""
    @State private var rut = ""
    @State private var direccion = ""
    
    // Diferenciación Menor / Mayor de Edad
    @State private var esMenorDeEdad = false
    @State private var adultoResponsable = ""
    @State private var rutBoleta = ""
    @State private var parentescoApoderado = "Madre"
    @State private var correoBoleta = ""
    @State private var telefonoApoderado = ""
    
    // Contacto propio del paciente
    @State private var telefono = ""
    @State private var correo = ""
    @State private var valorSesionTexto = ""
    @State private var modalidad: ModalidadAtencion = .presencial
    @State private var fechaPrimeraSesion = Date()
    @State private var esActivo = true
    
    @State private var boletaAOtro = false
    @State private var nombreBoleta = ""
    
    @State private var mostrarAgendarCita = false
    @State private var mostrarRegistrarPago = false
    @State private var citaParaPagoDirecto: Cita? = nil
    @State private var citaSeleccionada: Cita? = nil
    @State private var pagoSeleccionado: Pago? = nil
    @State private var confirmarEliminarPaciente = false
    @State private var error = ""
    
    private var citasDelPaciente: [Cita] {
        citas.filter { $0.pacienteID == paciente.id }.sorted { $0.fecha > $1.fecha }
    }
    
    private var pagosDelPaciente: [Pago] {
        pagos.filter { $0.pacienteID == paciente.id }.sorted { $0.fecha > $1.fecha }
    }

    private var idsCitasPagadas: Set<UUID> {
        Set(pagosDelPaciente.compactMap { $0.citaID })
    }

    private var citasDeudaEfectiva: [Cita] {
        citasDelPaciente.filter { $0.habilitaCobroYBoleta && !idsCitasPagadas.contains($0.id) }
    }

    private var citasProyectadasSinPago: [Cita] {
        let ahora = Date()
        return citasDelPaciente.filter { $0.estado == .agendada && $0.fecha >= ahora && !idsCitasPagadas.contains($0.id) }
    }

    private var citasPasadasSinConfirmar: [Cita] {
        let ahora = Date()
        return citasDelPaciente.filter { $0.estado == .agendada && $0.fecha < ahora && !idsCitasPagadas.contains($0.id) }
    }
    
    private var sesionesPendientesPago: Int {
        citasDeudaEfectiva.count
    }

    private var boletasPendientesCount: Int {
        pagosDelPaciente.filter { pago in
            guard let cid = pago.citaID, !pago.boletaEmitida else { return false }
            return citasDelPaciente.first(where: { $0.id == cid })?.habilitaCobroYBoleta == true
        }.count
    }

    private var totalPagadoPaciente: Int {
        pagosDelPaciente.reduce(0) { $0 + $1.monto }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                cabeceraResumenPaciente
                selectorSubsecciones

                Form {
                    if !error.isEmpty {
                        Section {
                            Text(error)
                                .foregroundStyle(TemaSalud.alerta)
                                .font(.footnote.bold())
                        }
                    }

                    if let snap = ultimoCambioDeshacer {
                        Section {
                            HStack(spacing: 10) {
                                Image(systemName: "arrow.uturn.backward.circle.fill")
                                    .foregroundStyle(TemaSalud.primario)
                                Text(snap.resumen)
                                    .font(.footnote.weight(.semibold))
                                    .lineLimit(2)
                                Spacer()
                                Button("Deshacer") {
                                    deshacerCambioPaciente(snap)
                                }
                                .font(.footnote.bold())
                                .buttonStyle(.borderedProminent)
                                .tint(TemaSalud.primario)
                            }
                        }
                    }

                    switch subseccion {
                    case .personal:
                        subseccionInformacionPersonal
                    case .sesiones:
                        subseccionHistorialSesiones
                    case .financiero:
                        subseccionHistorialFinanciero
                    case .atencion:
                        subseccionConfiguracionAtencion
                    }
                }
            }
            .background(TemaSalud.fondoSuave)
            .navigationTitle("Ficha del Paciente")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cerrar") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Guardar") { guardarCambios() }.bold()
                }
            }
            .sheet(isPresented: $mostrarAgendarCita) {
                FormularioCitaView(pacientePreseleccionadoID: paciente.id)
            }
            .sheet(isPresented: $mostrarRegistrarPago) {
                FormularioPagoView(pacientePreseleccionadoID: paciente.id)
            }
            .sheet(item: $citaParaPagoDirecto) { cita in
                FormularioPagoView(citaPreseleccionada: cita)
            }
            .sheet(item: $citaSeleccionada) { cita in
                DetalleCitaView(cita: cita)
            }
            .sheet(item: $pagoSeleccionado) { pago in
                DetallePagoView(pago: pago)
            }
            .alert("¿Eliminar paciente?", isPresented: $confirmarEliminarPaciente) {
                Button("Cancelar", role: .cancel) { }
                Button("Eliminar", role: .destructive) {
                    context.delete(paciente)
                    try? context.save()
                    dismiss()
                }
            } message: {
                Text("Se eliminará la ficha de \(paciente.nombre). Esta acción no se puede deshacer.")
            }
            .onAppear {
                nombre = paciente.nombre; rut = paciente.rut; direccion = paciente.direccion
                esMenorDeEdad = paciente.esMenorDeEdad
                parentescoApoderado = paciente.parentescoApoderado
                telefonoApoderado = paciente.telefonoApoderado
                adultoResponsable = paciente.adultoResponsable; telefono = paciente.telefono; correo = paciente.correo
                valorSesionTexto = String(paciente.valorSesion); modalidad = paciente.modalidad
                fechaPrimeraSesion = paciente.fechaPrimeraSesion; esActivo = paciente.esActivo
                boletaAOtro = paciente.boletaAOtro; nombreBoleta = paciente.nombreBoleta
                rutBoleta = paciente.rutBoleta; correoBoleta = paciente.correoBoleta
            }
        }
    }

    private var cabeceraResumenPaciente: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(esActivo ? TemaSalud.primario.opacity(0.14) : Color.secondary.opacity(0.15))
                        .frame(width: 46, height: 46)
                    Text(String((nombre.isEmpty ? paciente.nombre : nombre).prefix(1)).uppercased())
                        .font(.headline.bold())
                        .foregroundStyle(esActivo ? TemaSalud.primario : .secondary)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(nombre.isEmpty ? paciente.nombre : nombre)
                        .font(.headline)
                        .lineLimit(2)
                    HStack(spacing: 6) {
                        SincroniaPillBadge(
                            texto: esActivo ? "Activo" : "Pausa / Alta",
                            color: esActivo ? TemaSalud.exito : .secondary
                        )
                        if sesionesPendientesPago > 0 {
                            SincroniaPillBadge(
                                texto: "\(sesionesPendientesPago) deuda",
                                color: TemaSalud.advertencia
                            )
                        } else if boletasPendientesCount > 0 {
                            SincroniaPillBadge(
                                texto: "\(boletasPendientesCount) boleta pend.",
                                color: TemaSalud.advertencia
                            )
                        }
                    }
                }
                Spacer(minLength: 4)
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    botonRapidoAgendarPaciente
                    botonRapidoPagoPaciente
                    botonRapidoWhatsAppPaciente
                }
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        botonRapidoAgendarPaciente
                        botonRapidoPagoPaciente
                    }
                    botonRapidoWhatsAppPaciente
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(TemaSalud.tarjeta)
    }

    private var botonRapidoAgendarPaciente: some View {
        Button {
            mostrarAgendarCita = true
        } label: {
            Label("Agendar", systemImage: "calendar.badge.plus")
                .font(.footnote.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(TemaSalud.primario)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var botonRapidoPagoPaciente: some View {
        Button {
            mostrarRegistrarPago = true
        } label: {
            Label("Registrar Pago", systemImage: "creditcard.fill")
                .font(.footnote.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(TemaSalud.exito)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var botonRapidoWhatsAppPaciente: some View {
        let tel = esMenorDeEdad && !telefonoApoderado.isEmpty ? telefonoApoderado : telefono
        return Button {
            guard !tel.isEmpty else { return }
            let saludo = esMenorDeEdad && !adultoResponsable.isEmpty ? adultoResponsable : (nombre.isEmpty ? paciente.nombre : nombre)
            GestorWhatsApp.enviarMensaje(telefono: tel, mensaje: "Hola \(saludo), ")
        } label: {
            Label("WhatsApp", systemImage: "message.fill")
                .font(.footnote.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(TemaSalud.exito.opacity(0.14))
                .foregroundStyle(TemaSalud.exito)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(tel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        .opacity(tel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1.0)
    }

    private var selectorSubsecciones: some View {
        HStack(spacing: 6) {
            ForEach(SubseccionFichaPaciente.allCases) { item in
                let activa = subseccion == item
                Button {
                    withAnimation(.snappy(duration: 0.2)) {
                        subseccion = item
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: item.icono)
                            .font(.caption.bold())
                        Text(item.rawValue)
                            .font(.footnote.bold())
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity, minHeight: 36)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 6)
                    .background(activa ? TemaSalud.primario : TemaSalud.tarjeta)
                    .foregroundStyle(activa ? Color.white : Color.primary)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(TemaSalud.fondoSuave)
    }

    // MARK: - Subsección 1: Información personal
    @ViewBuilder
    private var subseccionInformacionPersonal: some View {
        Section("Datos Personales") {
            TextField("Nombre completo", text: $nombre)
            TextField("RUT (ej: 12.345.678-9)", text: $rut)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.characters)
                .onChange(of: rut) { _, nuevo in rut = ValidadorRUT.formatear(nuevo) }
            TextField("Dirección / Comuna", text: $direccion)
        }

        Section("Rango de Edad") {
            Picker("Tipo de Paciente", selection: $esMenorDeEdad) {
                Text("Mayor de Edad (Adulto)").tag(false)
                Text("Menor de Edad").tag(true)
            }
            .pickerStyle(.segmented)

            Text(
                esMenorDeEdad
                    ? "Ingresa los datos del apoderado/a para contacto y emisión de Boleta de Honorarios SII."
                    : "Paciente adulto: sus notificaciones y boletas SII se asocian directamente a sus datos."
            )
            .font(.footnote)
            .foregroundStyle(esMenorDeEdad ? TemaSalud.advertencia : .secondary)
        }

        if esMenorDeEdad {
            Section("Apoderado / Adulto Responsable") {
                TextField("Nombre completo del adulto a cargo (*)", text: $adultoResponsable)
                TextField("RUT del adulto a cargo (*)", text: $rutBoleta)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.characters)
                    .onChange(of: rutBoleta) { _, nuevo in rutBoleta = ValidadorRUT.formatear(nuevo) }
                Picker("Parentesco", selection: $parentescoApoderado) {
                    Text("Madre").tag("Madre")
                    Text("Padre").tag("Padre")
                    Text("Tutor/a Legal").tag("Tutor/a Legal")
                    Text("Abuelo/a").tag("Abuelo/a")
                    Text("Otro familiar").tag("Otro familiar")
                }
                TextField("Correo del apoderado (*)", text: $correoBoleta)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                TextField("Teléfono / WhatsApp apoderado", text: $telefonoApoderado)
                    .keyboardType(.phonePad)
            }
        }

        Section(esMenorDeEdad ? "Contacto Directo del Paciente (Opcional)" : "Contacto del Paciente") {
            TextField("Teléfono / WhatsApp", text: $telefono)
                .keyboardType(.phonePad)
            TextField("Correo electrónico", text: $correo)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)

            if !correo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Button {
                    GestorCorreo.enviar(
                        a: correo,
                        asunto: "Contacto Consulta Clínica",
                        cuerpo: "Hola \(nombre.isEmpty ? paciente.nombre : nombre),\n\n",
                        preferirGmail: preferirGmail
                    )
                } label: {
                    Label("Escribir correo", systemImage: "envelope.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(TemaSalud.primario)
                }
            }
        }
    }

    // MARK: - Subsección 2: Historial de sesiones
    @ViewBuilder
    private var subseccionHistorialSesiones: some View {
        let realizadas = citasDelPaciente.filter { $0.estado == .realizada }
        let agendadas = citasDelPaciente.filter { $0.estado == .agendada }.sorted { $0.fecha < $1.fecha }
        let inasistencias = citasDelPaciente.filter { $0.estado == .inasistencia }
        let canceladas = citasDelPaciente.filter { $0.estado == .cancelada }

        Section("Resumen Clínico de Asistencia") {
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10)
                ],
                spacing: 10
            ) {
                statMini("Realizadas", valor: "\(realizadas.count)", color: TemaSalud.exito)
                statMini("Agendadas", valor: "\(agendadas.count)", color: TemaSalud.indigo)
                statMini("Inasistencias", valor: "\(inasistencias.count)", color: TemaSalud.advertencia)
                statMini("Canceladas", valor: "\(canceladas.count)", color: TemaSalud.alerta)
            }
            .padding(.vertical, 4)

            Button {
                mostrarAgendarCita = true
            } label: {
                Label("Agendar nueva sesión", systemImage: "calendar.badge.plus")
                    .font(.subheadline.bold())
                    .foregroundStyle(TemaSalud.primario)
            }
        }

        Section("Próximas / Agendadas (\(agendadas.count))") {
            if agendadas.isEmpty {
                Text("Sin citas agendadas actualmente.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(agendadas) { cita in
                    filaCitaHistorial(cita)
                }
            }
        }

        Section("Historial Anterior (\(realizadas.count + inasistencias.count + canceladas.count))") {
            let pasadas = citasDelPaciente.filter { $0.estado != .agendada }
            if pasadas.isEmpty {
                Text("Aún no hay sesiones realizadas, inasistencias ni canceladas registradas.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(pasadas) { cita in
                    filaCitaHistorial(cita)
                }
            }
        }
    }

    private func filaCitaHistorial(_ cita: Cita) -> some View {
        let pago = pagosDelPaciente.first(where: { $0.citaID == cita.id })
        return HStack(spacing: 8) {
            Button {
                citaSeleccionada = cita
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(formatearFechaCompactaEspanol(cita.fecha)) • \(formatearHoraEspanol(cita.fecha))")
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)
                    HStack(spacing: 6) {
                        Text("\(cita.modalidad.rawValue) • \(cita.duracion) min")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        badgeEstadoFinanciero(pago: pago, estadoCita: cita.estado, fechaCita: cita.fecha, cobrarInasistencia: cita.cobrarInasistencia, compacto: true)
                    }
                    if !cita.notas.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(cita.notas)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Menu {
                Button {
                    cambiarEstadoCitaDesdePaciente(cita, estado: .agendada, cobrarInasistencia: false)
                } label: {
                    Label("Agendada", systemImage: "calendar.badge.clock")
                }
                Button {
                    cambiarEstadoCitaDesdePaciente(cita, estado: .realizada, cobrarInasistencia: false)
                } label: {
                    Label("Realizada", systemImage: "checkmark.circle.fill")
                }
                Button {
                    cambiarEstadoCitaDesdePaciente(cita, estado: .inasistencia, cobrarInasistencia: false)
                } label: {
                    Label("Inasistencia (sin cobro)", systemImage: "person.fill.xmark")
                }
                Button {
                    cambiarEstadoCitaDesdePaciente(cita, estado: .inasistencia, cobrarInasistencia: true)
                } label: {
                    Label("Inasistencia (cobro acordado)", systemImage: "dollarsign.circle.fill")
                }
                Button(role: .destructive) {
                    cambiarEstadoCitaDesdePaciente(cita, estado: .cancelada, cobrarInasistencia: false)
                } label: {
                    Label("Cancelada", systemImage: "xmark.circle.fill")
                }
            } label: {
                HStack(spacing: 4) {
                    badgeEstadoCita(cita.estado, fechaCita: cita.fecha)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption2.bold())
                        .foregroundStyle(.secondary)
                }
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 2)
    }

    private func cambiarEstadoCitaDesdePaciente(_ cita: Cita, estado: EstadoCita, cobrarInasistencia: Bool) {
        let anterior = cita.estado
        let cobrarAnterior = cita.cobrarInasistencia
        cita.estado = estado
        cita.cobrarInasistencia = (estado == .inasistencia) ? cobrarInasistencia : false
        if estado != .agendada {
            GestorNotificaciones.cancelar(citaID: cita.id)
        } else {
            GestorNotificaciones.programar(cita: cita)
        }
        try? context.save()
        let sufijo = estado == .inasistencia ? (cobrarInasistencia ? " (cobro acordado)" : " (sin cobro)") : ""
        withAnimation(.snappy(duration: 0.2)) {
            ultimoCambioDeshacer = SnapshotCambioCita(
                cambios: [(cita.id, anterior, cobrarAnterior)],
                resumen: "Sesión actualizada a \(estado.rawValue)\(sufijo)"
            )
        }
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
    }

    private func deshacerCambioPaciente(_ snap: SnapshotCambioCita) {
        let mapa = Dictionary(citas.map { ($0.id, $0) }, uniquingKeysWith: { actual, _ in actual })
        for item in snap.cambios {
            if let c = mapa[item.citaID] {
                c.estado = item.estadoAnterior
                c.cobrarInasistencia = item.cobrarAnterior
                if item.estadoAnterior == .agendada {
                    GestorNotificaciones.programar(cita: c)
                } else {
                    GestorNotificaciones.cancelar(citaID: c.id)
                }
            }
        }
        try? context.save()
        withAnimation(.snappy(duration: 0.2)) {
            ultimoCambioDeshacer = nil
        }
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
    }

    // MARK: - Subsección 3: Historial financiero
    @ViewBuilder
    private var subseccionHistorialFinanciero: some View {
        let valorUnitario = Int(valorSesionTexto.filter(\.isNumber)) ?? paciente.valorSesion
        let montoDeudaEfectiva = citasDeudaEfectiva.count * valorUnitario
        let montoProyectado = citasProyectadasSinPago.count * valorUnitario

        Section("Balance del Paciente") {
            HStack(spacing: 10) {
                statMini(
                    "Deuda Efectiva",
                    valor: formatearPesos(montoDeudaEfectiva),
                    color: montoDeudaEfectiva > 0 ? TemaSalud.advertencia : TemaSalud.exito
                )
                statMini(
                    "Proyectado",
                    valor: formatearPesos(montoProyectado),
                    color: TemaSalud.primario
                )
                statMini(
                    "Total Pagado",
                    valor: formatearPesos(totalPagadoPaciente),
                    color: TemaSalud.exito
                )
            }
            .padding(.vertical, 4)

            Button {
                mostrarRegistrarPago = true
            } label: {
                Label("Registrar pago nuevo", systemImage: "plus.circle.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(TemaSalud.primario)
            }
        }

        if !citasPasadasSinConfirmar.isEmpty {
            Section("Atención Pendiente de Regularizar (\(citasPasadasSinConfirmar.count))") {
                ForEach(citasPasadasSinConfirmar) { cita in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(formatearFechaCompactaEspanol(cita.fecha)) • \(formatearHoraEspanol(cita.fecha))")
                                    .font(.subheadline.bold())
                                Text("Fecha pasada sin confirmar • \(formatearPesos(valorUnitario))")
                                    .font(.footnote)
                                    .foregroundStyle(TemaSalud.advertencia)
                            }
                            Spacer()
                        }
                        LazyVGrid(
                            columns: [
                                GridItem(.flexible(), spacing: 10),
                                GridItem(.flexible(), spacing: 10),
                                GridItem(.flexible(), spacing: 10)
                            ],
                            spacing: 8
                        ) {
                            Button {
                                cambiarEstadoCitaDesdePaciente(cita, estado: .realizada, cobrarInasistencia: false)
                            } label: {
                                Text("Realizada")
                                    .font(.footnote.bold())
                                    .frame(maxWidth: .infinity, minHeight: 38)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(TemaSalud.exito)

                            Menu {
                                Button("Sin cobro") {
                                    cambiarEstadoCitaDesdePaciente(cita, estado: .inasistencia, cobrarInasistencia: false)
                                }
                                Button("Cobro acordado") {
                                    cambiarEstadoCitaDesdePaciente(cita, estado: .inasistencia, cobrarInasistencia: true)
                                }
                            } label: {
                                Text("Inasistencia")
                                    .font(.footnote.bold())
                                    .frame(maxWidth: .infinity, minHeight: 38)
                            }
                            .buttonStyle(.bordered)
                            .tint(TemaSalud.advertencia)

                            Button {
                                cambiarEstadoCitaDesdePaciente(cita, estado: .cancelada, cobrarInasistencia: false)
                            } label: {
                                Text("Cancelada")
                                    .font(.footnote.bold())
                                    .frame(maxWidth: .infinity, minHeight: 38)
                            }
                            .buttonStyle(.bordered)
                            .tint(TemaSalud.alerta)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }

        Section("Deuda Efectiva • Realizadas sin Pago (\(citasDeudaEfectiva.count))") {
            if citasDeudaEfectiva.isEmpty {
                Label("Sin deuda pendiente por sesiones realizadas", systemImage: "checkmark.seal.fill")
                    .font(.footnote)
                    .foregroundStyle(TemaSalud.exito)
            } else {
                ForEach(citasDeudaEfectiva) { cita in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(formatearFechaCompactaEspanol(cita.fecha)) • \(formatearHoraEspanol(cita.fecha))")
                                .font(.subheadline.bold())
                            Text("Sesión Realizada • \(formatearPesos(valorUnitario))")
                                .font(.footnote)
                                .foregroundStyle(TemaSalud.advertencia)
                        }
                        Spacer()
                        Button("Cobrar") {
                            citaParaPagoDirecto = cita
                        }
                        .font(.footnote.bold())
                        .frame(minHeight: 38)
                        .buttonStyle(.borderedProminent)
                        .tint(TemaSalud.primario)
                    }
                    .padding(.vertical, 3)
                }
            }
        }

        if !citasProyectadasSinPago.isEmpty {
            Section("Ingresos Proyectados • Agendadas Futuras (\(citasProyectadasSinPago.count))") {
                ForEach(citasProyectadasSinPago.sorted { $0.fecha < $1.fecha }) { cita in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(formatearFechaCompactaEspanol(cita.fecha)) • \(formatearHoraEspanol(cita.fecha))")
                                .font(.subheadline.weight(.semibold))
                            Text("No cuenta como deuda hasta realizarse")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(formatearPesos(valorUnitario))
                            .font(.subheadline.bold())
                            .foregroundStyle(TemaSalud.primario)
                    }
                }
            }
        }

        Section("Pagos y Boletas SII (\(pagosDelPaciente.count))") {
            if pagosDelPaciente.isEmpty {
                Text("Aún no registra pagos.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(pagosDelPaciente) { pago in
                    let citaAsoc = citasDelPaciente.first(where: { $0.id == pago.citaID })
                    Button {
                        pagoSeleccionado = pago
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("\(formatearFechaCompactaEspanol(pago.fecha)) • \(pago.medio)")
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.primary)
                                    badgeEstadoFinanciero(pago: pago, estadoCita: citaAsoc?.estado ?? .realizada, fechaCita: citaAsoc?.fecha, compacto: true)
                                }
                                Spacer()
                                Text(formatearPesos(pago.monto))
                                    .font(.subheadline.bold())
                                    .foregroundStyle(pago.boletaEmitida ? TemaSalud.exito : TemaSalud.advertencia)
                            }
                            IndicadorPipelineTributarioView(pago: pago, cita: citaAsoc)
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Subsección 4: Configuración de atención
    @ViewBuilder
    private var subseccionConfiguracionAtencion: some View {
        Section("Honorarios y Modalidad Habitual") {
            HStack {
                Text("Valor sesión ($)")
                Spacer()
                TextField("Monto", text: $valorSesionTexto)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
            }
            Picker("Modalidad habitual", selection: $modalidad) {
                ForEach(ModalidadAtencion.allCases) { op in
                    Text(op.rawValue.capitalized).tag(op)
                }
            }
        }

        Section("Estado de Tratamiento") {
            Toggle("Paciente en tratamiento activo", isOn: $esActivo)
            DatePicker("Primera sesión", selection: $fechaPrimeraSesion, displayedComponents: [.date])
                .datePickerStyle(.compact)
        }

        if !esMenorDeEdad {
            Section("Receptor Tributario SII (Opcional)") {
                Toggle("Emitir boleta a un tercero distinto", isOn: $boletaAOtro)
                if boletaAOtro {
                    TextField("Nombre completo del receptor", text: $nombreBoleta)
                    TextField("RUT del receptor", text: $rutBoleta)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.characters)
                        .onChange(of: rutBoleta) { _, nuevo in rutBoleta = ValidadorRUT.formatear(nuevo) }
                    TextField("Correo para enviar boleta", text: $correoBoleta)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                }
            }
        }

        Section {
            Button(role: .destructive) {
                confirmarEliminarPaciente = true
            } label: {
                Label("Eliminar paciente", systemImage: "trash")
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private func statMini(_ titulo: String, valor: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(titulo)
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text(valor)
                .font(.subheadline.bold())
                .foregroundStyle(color)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(TemaSalud.fondoSuave)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
    
    private func guardarCambios() {
        let limpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpio.isEmpty else { error = "El nombre no puede quedar vacío."; return }
        
        let rutLimpio = ValidadorRUT.limpiar(rut)
        if !rutLimpio.isEmpty && !ValidadorRUT.esValido(rutLimpio) { error = "El RUT del paciente no es válido."; return }
        let rutCanonico = ValidadorRUT.claveCanonica(rut)
        if !rutCanonico.isEmpty,
           let duplicado = todosPacientes.first(where: { $0.id != paciente.id && ValidadorRUT.claveCanonica($0.rut) == rutCanonico }) {
            error = "Ya existe otro paciente con este RUT: \(duplicado.nombre). Usa 'Pacientes Duplicados' si deseas fusionarlos."
            return
        }
        
        if esMenorDeEdad {
            let nombreAdultoLimpio = adultoResponsable.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !nombreAdultoLimpio.isEmpty else {
                error = "Ingresa el nombre del adulto a cargo / apoderado."
                return
            }
            let rutAdultoLimpio = ValidadorRUT.limpiar(rutBoleta)
            if !rutAdultoLimpio.isEmpty && !ValidadorRUT.esValido(rutAdultoLimpio) {
                error = "El RUT del adulto a cargo no es válido."
                return
            }
            nombreBoleta = nombreAdultoLimpio
            boletaAOtro = true
        } else if boletaAOtro {
            let rutRec = ValidadorRUT.limpiar(rutBoleta)
            if !rutRec.isEmpty && !ValidadorRUT.esValido(rutRec) {
                error = "El RUT del receptor SII no es válido."
                return
            }
        } else {
            nombreBoleta = ""
            rutBoleta = ""
            correoBoleta = ""
            telefonoApoderado = ""
        }
        
        // Sincronizar cambio de nombre en citas y pagos asociados
        if paciente.nombre != limpio {
            for c in citasDelPaciente { c.nombrePaciente = limpio }
            for p in pagosDelPaciente { p.nombrePaciente = limpio }
        }
        
        paciente.nombre = limpio
        paciente.rut = ValidadorRUT.formatear(rut)
        paciente.direccion = direccion.trimmingCharacters(in: .whitespacesAndNewlines)
        paciente.esMenorDeEdad = esMenorDeEdad
        paciente.parentescoApoderado = parentescoApoderado
        paciente.telefonoApoderado = telefonoApoderado.trimmingCharacters(in: .whitespacesAndNewlines)
        paciente.adultoResponsable = adultoResponsable.trimmingCharacters(in: .whitespacesAndNewlines)
        paciente.telefono = telefono.trimmingCharacters(in: .whitespacesAndNewlines)
        paciente.correo = correo.trimmingCharacters(in: .whitespacesAndNewlines)
        if let monto = Int(valorSesionTexto.filter(\.isNumber)) { paciente.valorSesion = monto }
        paciente.modalidad = modalidad
        paciente.fechaPrimeraSesion = fechaPrimeraSesion
        paciente.esActivo = esActivo
        
        paciente.boletaAOtro = boletaAOtro
        paciente.nombreBoleta = nombreBoleta.trimmingCharacters(in: .whitespacesAndNewlines)
        paciente.rutBoleta = ValidadorRUT.formatear(rutBoleta)
        paciente.correoBoleta = correoBoleta.trimmingCharacters(in: .whitespacesAndNewlines)
        
        try? context.save()
        dismiss()
    }
}

struct InstruccionesImportacionPacientesView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var archivoCompartir: ArchivoCompartirSincronia?
    @State private var mensajeError = ""
    @State private var mostrarError = false

    var body: some View {
        NavigationStack {
            List {
                Section("Cómo importar tus pacientes") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Puedes importar desde un archivo **Excel (.xlsx)**, un archivo **CSV (.csv)** o copiando y pegando filas directamente.")
                            .font(.subheadline)
                        Text("Solo la columna **Nombre** es obligatoria; las demás columnas son opcionales y puedes completarlas ahora o editarlas después.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)

                    Button {
                        descargar(excel: true)
                    } label: {
                        Label("Descargar Plantilla Excel (.xlsx)", systemImage: "arrow.down.doc.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(TemaSalud.primario)
                    }

                    Button {
                        descargar(excel: false)
                    } label: {
                        Label("Descargar Plantilla CSV (.csv)", systemImage: "doc.plaintext")
                            .font(.subheadline.bold())
                            .foregroundStyle(TemaSalud.primario)
                    }
                }

                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Si copias y pegas filas **sin fila de títulos** desde Excel o Google Sheets, usa este orden:")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("Nombre  |  RUT  |  Teléfono  |  Valor Sesión")
                            .font(.caption.bold())
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(TemaSalud.primario.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .padding(.vertical, 2)
                } header: {
                    Text("Formato rápido (sin encabezados)")
                }

                Section {
                    ForEach(PlantillaImportacionPacientesCatalogo.columnas) { col in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 8) {
                                Text(col.nombreColumna)
                                    .font(.subheadline.bold())
                                Spacer()
                            Text(col.obligatorio ? "Obligatoria" : "Opcional")
                                    .font(.caption.bold())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background((col.obligatorio ? TemaSalud.advertencia : Color.secondary).opacity(0.14))
                                    .foregroundStyle(col.obligatorio ? TemaSalud.advertencia : .secondary)
                                    .clipShape(Capsule())
                            }
                            Text(col.descripcion)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            Text("Ej: \(col.ejemplo)")
                                .font(.footnote)
                                .foregroundStyle(TemaSalud.primario)
                        }
                        .padding(.vertical, 2)
                    }
                } header: {
                    Text("Columnas de la plantilla")
                } footer: {
                    Text("Si usas encabezados, Sincronía detecta las columnas automáticamente sin importar su orden y omite nombres o RUT duplicados.")
                        .font(.footnote)
                }
            }
            .navigationTitle("Instrucciones y Plantilla")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Listo") { dismiss() }.bold()
                }
            }
            .sheet(item: $archivoCompartir) { paquete in
                ActivityShareSheet(items: paquete.urls)
            }
            .alert("Error", isPresented: $mostrarError) {
                Button("Aceptar", role: .cancel) {}
            } message: {
                Text(mensajeError)
            }
        }
    }

    private func descargar(excel: Bool) {
        do {
            let urls = excel
                ? try GestorExportacionSincronia.generarPlantillaImportacionPacientesExcel()
                : try GestorExportacionSincronia.generarPlantillaImportacionPacientesCSV()
            archivoCompartir = ArchivoCompartirSincronia(urls: urls)
        } catch {
            mensajeError = "No se pudo generar la plantilla: \(error.localizedDescription)"
            mostrarError = true
        }
    }
}

struct PegarExcelView: View {
    @Binding var idsGenerados: [UUID]
    @Query private var pacientesExistentes: [Paciente]
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    
    @State private var textoPegado = ""
    @State private var resultadoMensaje = ""
    @State private var mostrarInstrucciones = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Columnas esperadas") {
                    Text("Pega filas copiadas de Excel/Sheets. Si incluyes los títulos de la plantilla, Sincronía detecta cada columna automáticamente. Si pegas **sin títulos**, usa el orden: **Nombre, RUT, Teléfono, Valor**.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Button {
                        mostrarInstrucciones = true
                    } label: {
                        Label("Ver columnas y descargar plantilla (.xlsx / .csv)", systemImage: "info.circle.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(TemaSalud.primario)
                    }
                }
                
                Section("Datos de Excel / CSV") {
                    TextEditor(text: $textoPegado).frame(minHeight: 150)
                    if !textoPegado.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Button("Procesar pacientes") {
                            let (total, ids) = ProcesadorPacientes.procesar(texto: textoPegado, en: context, existentes: pacientesExistentes)
                            idsGenerados = ids
                            if total > 0 {
                                resultadoMensaje = "¡Éxito! Se agregaron \(total) paciente(s)."
                                textoPegado = ""
                            } else {
                                resultadoMensaje = "No se agregaron pacientes nuevos (revisa que Nombre no esté vacío ni duplicado)."
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(TemaSalud.primario)
                    }
                }
                
                if !resultadoMensaje.isEmpty {
                    Section {
                        Label(resultadoMensaje, systemImage: idsGenerados.isEmpty ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                            .foregroundStyle(idsGenerados.isEmpty ? TemaSalud.advertencia : TemaSalud.exito)
                    }
                }
            }
            .navigationTitle("Pegar desde Excel")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .sheet(isPresented: $mostrarInstrucciones) {
                InstruccionesImportacionPacientesView()
            }
        }
    }
}

struct ProcesadorPacientes {
    @discardableResult
    static func procesar(texto: String, en context: ModelContext, existentes: [Paciente]) -> (Int, [UUID]) {
        if texto.contains("\0") || texto.prefix(100).contains("JFIF") || texto.prefix(100).contains("PNG") {
            return (0, [])
        }

        let limpio = texto.replacingOccurrences(of: "\u{FEFF}", with: "")
        let lineas = limpio
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let lineasValidas = Array(lineas.prefix(1000))
        guard !lineasValidas.isEmpty else { return (0, []) }

        let muestra = lineasValidas.prefix(5).joined(separator: "\n")
        let separador: Character = muestra.contains("\t") ? "\t" : (muestra.contains(";") ? ";" : ",")
        let matriz = lineasValidas.map { parsearLineaDelimitada($0, separador: separador) }
        return procesarFilas(matriz, en: context, existentes: existentes)
    }

    @discardableResult
    static func procesarFilas(_ matriz: [[String]], en context: ModelContext, existentes: [Paciente]) -> (Int, [UUID]) {
        let filasLimpias = matriz
            .map { fila in fila.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) } }
            .filter { fila in fila.contains(where: { !$0.isEmpty }) }
        guard !filasLimpias.isEmpty else { return (0, []) }

        var idxNombre = 0
        var idxRut: Int? = 1
        var idxTelefono: Int? = 2
        var idxValor: Int? = 3
        var idxCorreo: Int? = 4
        var idxModalidad: Int? = 5
        var idxDireccion: Int? = nil
        var idxEsMenor: Int? = nil
        var idxAdulto: Int? = nil
        var idxParentesco: Int? = nil
        var idxTelApoderado: Int? = nil
        var idxRutBoleta: Int? = nil
        var idxCorreoBoleta: Int? = nil

        var inicioDatos = 0
        if let idxCabecera = encontrarIndiceCabecera(en: filasLimpias) {
            let headers = filasLimpias[idxCabecera].map(normalizarCabecera)
            idxNombre = headers.firstIndex(where: { $0 == "nombre" || $0.contains("nombre completo") || ($0.contains("nombre") && !$0.contains("receptor")) || $0 == "paciente" }) ?? 0
            idxRut = headers.firstIndex(where: { ($0 == "rut" || $0.contains("rut paciente")) && !$0.contains("receptor") && !$0.contains("bhe") && !$0.contains("boleta") })
                ?? headers.firstIndex(where: { $0.contains("rut") && !$0.contains("receptor") && !$0.contains("bhe") && !$0.contains("boleta") })
            idxTelefono = headers.firstIndex(where: { ($0.contains("telefono") || $0.contains("fono") || $0.contains("celular")) && !$0.contains("apoderado") })
            idxCorreo = headers.firstIndex(where: { ($0.contains("correo") || $0.contains("email") || $0.contains("mail")) && !$0.contains("receptor") && !$0.contains("bhe") && !$0.contains("boleta") })
            idxValor = headers.firstIndex(where: { $0.contains("valor") || $0.contains("precio") || $0.contains("arancel") || $0.contains("monto") })
            idxModalidad = headers.firstIndex(where: { $0.contains("modalidad") || $0.contains("atencion") })
            idxDireccion = headers.firstIndex(where: { $0.contains("direccion") || $0.contains("comuna") || $0.contains("domicilio") })
            idxEsMenor = headers.firstIndex(where: { $0.contains("menor") })
            idxAdulto = headers.firstIndex(where: { $0.contains("adulto") || $0.contains("apoderado") || $0.contains("responsable") || $0.contains("tutor") })
            idxParentesco = headers.firstIndex(where: { $0.contains("parentesco") })
            idxTelApoderado = headers.firstIndex(where: { ($0.contains("telefono") || $0.contains("fono") || $0.contains("celular")) && $0.contains("apoderado") })
            idxRutBoleta = headers.firstIndex(where: { $0.contains("rut") && ($0.contains("receptor") || $0.contains("bhe") || $0.contains("boleta")) })
            idxCorreoBoleta = headers.firstIndex(where: { ($0.contains("correo") || $0.contains("email")) && ($0.contains("receptor") || $0.contains("bhe") || $0.contains("boleta")) })
            inicioDatos = idxCabecera + 1
        }

        var nombresRegistrados = Set(existentes.map { $0.nombre.lowercased() })
        var rutsRegistrados = Set(existentes.map { ValidadorRUT.claveCanonica($0.rut) }.filter { !$0.isEmpty })
        var nuevos = 0
        var idsCreados: [UUID] = []

        for fila in filasLimpias.dropFirst(inicioDatos).prefix(1000) {
            let nombre = valorCelda(fila, indice: idxNombre)
            guard !nombre.isEmpty, nombre.count >= 2, nombre.count < 80 else { continue }
            let nombreLower = nombre.lowercased()
            let rutRaw = valorCelda(fila, indice: idxRut)
            let rutNorm = ValidadorRUT.claveCanonica(rutRaw)
            if nombreLower == "nombre" ||
               nombreLower.hasPrefix("ejemplo") ||
               nombresRegistrados.contains(nombreLower) ||
               (!rutNorm.isEmpty && rutsRegistrados.contains(rutNorm)) {
                continue
            }

            let rut = ValidadorRUT.formatear(rutRaw)
            let telefono = valorCelda(fila, indice: idxTelefono)
            let correo = valorCelda(fila, indice: idxCorreo)
            let direccion = valorCelda(fila, indice: idxDireccion)

            let valorTexto = valorCelda(fila, indice: idxValor)
            let valorParsed = extraerMontoPesos(valorTexto) ?? 0
            let valorSesion = valorParsed > 0 ? valorParsed : 35000

            var modalidad: ModalidadAtencion = .presencial
            let modTexto = normalizarCabecera(valorCelda(fila, indice: idxModalidad))
            if modTexto.contains("online") || modTexto.contains("tele") || modTexto.contains("video") || modTexto.contains("virtual") {
                modalidad = .online
            }

            let adulto = valorCelda(fila, indice: idxAdulto)
            let esMenorTexto = normalizarCabecera(valorCelda(fila, indice: idxEsMenor))
            let esMenor = esMenorTexto == "si" || esMenorTexto == "true" || esMenorTexto == "1" || esMenorTexto.contains("menor") || !adulto.isEmpty
            let parentesco = valorCelda(fila, indice: idxParentesco)
            let telApoderado = valorCelda(fila, indice: idxTelApoderado)
            let rutBoleta = ValidadorRUT.formatear(valorCelda(fila, indice: idxRutBoleta))
            let correoBoleta = valorCelda(fila, indice: idxCorreoBoleta)
            let boletaAOtro = !esMenor && (!rutBoleta.isEmpty || !correoBoleta.isEmpty)

            let p = Paciente(
                nombre: nombre,
                rut: rut,
                direccion: direccion,
                adultoResponsable: adulto,
                telefono: telefono,
                correo: correo,
                valorSesion: valorSesion,
                modalidad: modalidad,
                esMenorDeEdad: esMenor,
                parentescoApoderado: parentesco.isEmpty ? "Madre / Padre" : parentesco,
                telefonoApoderado: telApoderado,
                boletaAOtro: boletaAOtro,
                nombreBoleta: boletaAOtro || esMenor ? adulto : "",
                rutBoleta: rutBoleta,
                correoBoleta: correoBoleta
            )
            context.insert(p)
            nombresRegistrados.insert(nombreLower)
            if !rutNorm.isEmpty {
                rutsRegistrados.insert(rutNorm)
            }
            idsCreados.append(p.id)
            nuevos += 1
        }
        if nuevos > 0 {
            try? context.save()
        }
        return (nuevos, idsCreados)
    }

    private static func valorCelda(_ fila: [String], indice: Int?) -> String {
        guard let idx = indice, idx >= 0, idx < fila.count else { return "" }
        return fila[idx].trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func normalizarCabecera(_ texto: String) -> String {
        texto
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            .lowercased()
            .replacingOccurrences(of: "*", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func encontrarIndiceCabecera(en filas: [[String]]) -> Int? {
        for idx in 0..<min(10, filas.count) {
            let norm = filas[idx].map(normalizarCabecera)
            let tieneNombre = norm.contains(where: { $0 == "nombre" || $0.contains("nombre") || $0 == "paciente" })
            let tieneOtroCampo = norm.contains(where: {
                $0.contains("rut") || $0.contains("telefono") || $0.contains("fono") ||
                $0.contains("correo") || $0.contains("valor") || $0.contains("modalidad") ||
                $0.contains("apoderado") || $0.contains("direccion")
            })
            if tieneNombre && (tieneOtroCampo || norm.count == 1) {
                return idx
            }
        }
        return nil
    }

    private static func parsearLineaDelimitada(_ linea: String, separador: Character) -> [String] {
        var campos: [String] = []
        var actual = ""
        var dentroComillas = false
        let chars = Array(linea)
        var i = 0
        while i < chars.count {
            let ch = chars[i]
            if ch == "\"" {
                if dentroComillas && i + 1 < chars.count && chars[i + 1] == "\"" {
                    actual.append("\"")
                    i += 1
                } else {
                    dentroComillas.toggle()
                }
            } else if ch == separador && !dentroComillas {
                campos.append(actual.trimmingCharacters(in: .whitespaces))
                actual = ""
            } else {
                actual.append(ch)
            }
            i += 1
        }
        campos.append(actual.trimmingCharacters(in: .whitespaces))
        return campos
    }
}

// MARK: - Pestaña 4: Cobros, Boleta SII Formato Oficial y Analíticas
struct PagosView: View {
    @ObservedObject private var storeManager = SincroniaStoreManager.shared
    @Query(sort: \Pago.fecha, order: .reverse) private var pagos: [Pago]
    @Query(sort: \Cita.fecha, order: .reverse) private var citas: [Cita]
    @Query private var pacientes: [Paciente]
    @Environment(\.modelContext) private var context
    
    @State private var pestañaFinanzas: Int = {
        #if DEBUG
        for arg in ProcessInfo.processInfo.arguments {
            if arg == "--demo-subtab=0" { return 0 }
            if arg == "--demo-subtab=1" { return 1 }
            if arg == "--demo-subtab=2" { return 2 }
        }
        #endif
        return 0
    }()
    @State private var idPagoProcesando: UUID? = nil
    @State private var mostrarNuevoPagoGenerico = false
    @State private var citaParaRegistrarPago: Cita? = nil
    @State private var pagoSeleccionado: Pago?
    @State private var pagoParaAnular: Pago?
    @State private var mostrarPaywall = false
    @State private var mostrarRegularizarPasadas = false
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared
    
    // Emisión Oficial Directa en el SII
    @State private var datosEmisionSII: DatosEmisionSIILocal?
    @State private var pagoParaEmitir: Pago?
    
    // Visor PDF Formato SII Sobrio
    @State private var visorBoletaItem: VisorBoletaModalItem? = nil
    @State private var estadoEnvioCorreoPDF: String? = nil
    @State private var correoAutomaticoExitoso = true
    @State private var solicitudCorreoBoleta: DatosCorreoBoleta? = nil
    
    @State private var mensajeAlerta: String = ""
    @State private var mostrarAlerta: Bool = false
    @State private var seleccionMultiplePendientes = false
    @State private var idsSeleccionadosPendientes: Set<UUID> = []
    @State private var ultimoCambioDeshacer: SnapshotCambioCita? = nil
    @State private var compartirPDFWhatsAppItem: ShareFileItem? = nil
    @State private var mostrarDeudasEfectivas = false
    @State private var mostrarIngresosProyectados = false
    
    private var idsCitasConPago: Set<UUID> {
        Set(pagos.compactMap { $0.citaID })
    }

    /// Solo sesiones ya realizadas (o inasistencias con cobro acordado) sin pago registrado constituyen deuda efectiva exigible.
    private var citasDeudaEfectiva: [Cita] {
        citas.filter { cita in
            cita.habilitaCobroYBoleta && !idsCitasConPago.contains(cita.id)
        }.sorted { $0.fecha < $1.fecha }
    }

    /// Citas pasadas que siguen Agendadas sin pago: atención pendiente de regularizar (NO distorsiona proyección futura).
    private var citasPasadasSinConfirmar: [Cita] {
        let ahora = Date()
        return citas.filter { cita in
            cita.estado == .agendada && cita.fecha < ahora && !idsCitasConPago.contains(cita.id)
        }.sorted { $0.fecha < $1.fecha }
    }

    /// Solo citas agendadas FUTURAS sin pago representan ingresos proyectados.
    private var citasIngresosProyectados: [Cita] {
        let ahora = Date()
        return citas.filter { cita in
            cita.estado == .agendada && cita.fecha >= ahora && !idsCitasConPago.contains(cita.id)
        }.sorted { $0.fecha < $1.fecha }
    }

    private var montoDeudaEfectivaTotal: Int {
        let mapPac = Dictionary(pacientes.map { ($0.id, $0) }, uniquingKeysWith: { actual, _ in actual })
        return citasDeudaEfectiva.reduce(0) { $0 + (mapPac[$1.pacienteID]?.valorSesion ?? 35000) }
    }

    private var montoIngresosProyectadosTotal: Int {
        let mapPac = Dictionary(pacientes.map { ($0.id, $0) }, uniquingKeysWith: { actual, _ in actual })
        return citasIngresosProyectados.reduce(0) { $0 + (mapPac[$1.pacienteID]?.valorSesion ?? 35000) }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Fila 1: Por Cobrar + Boletas SII sin abreviar textos; Fila 2: tarjeta completa Analítica
                VStack(spacing: 8) {
                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 8),
                            GridItem(.flexible(), spacing: 8)
                        ],
                        spacing: 8
                    ) {
                        tarjetaSelectorCobros(
                            titulo: "Por Cobrar",
                            subtitulo: citasDeudaEfectiva.count == 1
                                ? "1 sesión pendiente"
                                : "\(citasDeudaEfectiva.count) sesiones pendientes",
                            icono: "dollarsign.circle.fill",
                            tag: 0
                        )
                        tarjetaSelectorCobros(
                            titulo: "Boletas SII",
                            subtitulo: pagos.count == 1
                                ? "1 boleta o pago"
                                : "\(pagos.count) boletas o pagos",
                            icono: "doc.text.fill",
                            tag: 1
                        )
                    }

                    tarjetaSelectorCobros(
                        titulo: "Analítica",
                        subtitulo: "Ingresos, deudas, ocupación y rendimiento clínico",
                        icono: "chart.bar.xaxis",
                        tag: 2
                    )
                }
                .padding(.horizontal)
                .padding(.vertical, 10)
                
                switch pestañaFinanzas {
                case 0: vistaPorCobrar
                case 1: vistaHistorial
                default:
                    VistaGraficosIngresos(
                        alAbrirPorCobrar: { pestañaFinanzas = 0 },
                        alRegularizarPasadas: { mostrarRegularizarPasadas = true }
                    )
                }
            }
            .background(TemaSalud.fondoSuave)
            .navigationTitle("Cobros y Boletas SII")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        mostrarNuevoPagoGenerico = true
                    } label: {
                        Image(systemName: "dollarsign.circle.fill")
                            .font(.title3)
                            .foregroundStyle(TemaSalud.primario)
                    }
                    .accessibilityLabel("Registrar pago")
                }
            }
            .sheet(item: $citaParaRegistrarPago) { cita in
                FormularioPagoView(citaPreseleccionada: cita)
            }
            .sheet(isPresented: $mostrarNuevoPagoGenerico) {
                FormularioPagoView()
            }
            .sheet(item: $pagoSeleccionado) { pago in
                DetallePagoView(pago: pago)
            }
            .sheet(item: $pagoParaAnular) { pago in
                let paciente = pacientes.first(where: { $0.id == pago.pacienteID })
                ModalAnularBoletaView(pago: pago, paciente: paciente) { resultado in
                    mensajeAlerta = resultado.mensaje
                    mostrarAlerta = true
                }
            }
            .sheet(isPresented: $mostrarPaywall) {
                PantallaPaywallView()
            }
            .sheet(item: $visorBoletaItem) { item in
                VisorBoletaSIIView(
                    pagoID: item.pagoID,
                    urlPDF: item.urlPDF,
                    folio: item.folio,
                    estadoEnvioCorreo: item.estadoEnvioCorreo,
                    correoExitoso: item.correoExitoso,
                    datosCorreo: item.datosCorreo
                )
            }
            .sheet(isPresented: $mostrarRegularizarPasadas) {
                RegularizarCitasPasadasSheet()
            }
            .sheet(item: $compartirPDFWhatsAppItem) { item in
                ShareSheetModal(items: [item.url]) { activityType in
                    guard let targetID = item.pagoID else { return }
                    let canal = (activityType?.rawValue.localizedCaseInsensitiveContains("whatsapp") == true)
                        ? "WhatsApp (PDF)"
                        : "Compartir PDF"
                    if let pago = pagos.first(where: { $0.id == targetID }) {
                        pago.registrarEnvioDocumento(canal: canal)
                        try? context.save()
                        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
                    }
                }
            }
            .modifier(CorreoBoletaPresenterModifier(datosCorreo: $solicitudCorreoBoleta))
            .sheet(item: $datosEmisionSII) { datos in
                EmisionBoletaSIILocalModal(datos: datos) { folioOficial, urlPDFOficial in
                    if let p = pagoParaEmitir {
                        p.boletaEmitida = true
                        p.folioBoleta = folioOficial
                        p.urlPdfBoleta = urlPDFOficial.path
                        let desglose = p.desgloseTributario
                        p.montoBruto = desglose.bruto
                        p.retencionSII = desglose.retencion
                        _ = GestorBoletas.registrarEmision()
                        try? context.save()
                        
                        let pac = pacientes.first(where: { $0.id == p.pacienteID })
                        let citaAsociada = citas.first(where: { $0.id == p.citaID })
                        let mod = citaAsociada?.modalidad.rawValue ?? pac?.modalidad.rawValue ?? "Atención profesional"
                        if let pac {
                            enviarBoletaPorCorreo(pago: p, paciente: pac, receptor: pac.receptorFiscal, folio: folioOficial, urlBoleta: urlPDFOficial.path, modalidad: mod)
                        }
                        
                        visorBoletaItem = VisorBoletaModalItem.crearConArchivo(
                            urlPDF: urlPDFOficial,
                            folio: folioOficial,
                            pago: p,
                            paciente: pac,
                            modalidad: mod
                        )
                    }
                }
            }
            .alert("Gestión Tributaria SII", isPresented: $mostrarAlerta) {
                Button("Entendido", role: .cancel) { }
            } message: { Text(mensajeAlerta) }
            .task {
                await SincroniaBHEService.shared.sincronizarCupoDesdeServidor()
            }
        }
    }
    
    // MARK: - Tarjetas Selector Cobros / Boletas / Analítica
    private func tarjetaSelectorCobros(titulo: String, subtitulo: String, icono: String, tag: Int) -> some View {
        let activo = pestañaFinanzas == tag
        return Button {
            withAnimation(.snappy(duration: 0.2)) {
                pestañaFinanzas = tag
            }
        } label: {
            VStack(spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: icono)
                        .font(.footnote.weight(.bold))
                    Text(titulo)
                        .font(.subheadline.bold())
                }
                .lineLimit(1)
                .minimumScaleFactor(0.8)

                Text(subtitulo)
                    .font(.footnote)
                    .opacity(activo ? 0.92 : 0.72)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 58, maxHeight: 58)
            .padding(.horizontal, 6)
            .background(activo ? AnyShapeStyle(TemaSalud.gradienteSalud) : AnyShapeStyle(TemaSalud.tarjeta))
            .foregroundStyle(activo ? Color.white : Color.primary)
            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(activo ? Color.clear : TemaSalud.primario.opacity(0.18), lineWidth: 1)
            )
            .shadow(color: activo ? TemaSalud.primario.opacity(0.22) : Color.clear, radius: 6, y: 2)
        }
        .frame(maxWidth: .infinity)
        .buttonStyle(.plain)
    }

    // MARK: - Barra Superior de Plan y Boletas SII
    private var barraEstadoBoletas: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Image(systemName: GestorBoletas.esUsuarioPro ? "infinity.circle.fill" : "doc.text.fill")
                        .foregroundStyle(GestorBoletas.esUsuarioPro ? TemaSalud.indigo : TemaSalud.primario)
                    Text(
                        SincroniaDemoManager.shared.modoDemoActivo
                            ? "Prueba PRO · 30 días restantes (Demo)"
                            : (GestorBoletas.esUsuarioPro
                                ? (cloudManager.esEnPruebaGratuita
                                    ? "Prueba PRO · \(cloudManager.textoTiempoRestantePrueba)"
                                    : "Sincronía PRO · Boletas ilimitadas")
                                : (cloudManager.trialBloqueadoPorRut
                                    ? "Plan Esencial ($0)"
                                    : "30 días gratis de PRO disponibles"))
                    )
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    
                    Text(
                        SincroniaDemoManager.shared.modoDemoActivo
                            ? "DEMO · 30D"
                            : (GestorBoletas.esUsuarioPro
                                ? (cloudManager.esEnPruebaGratuita
                                    ? "\(cloudManager.diasRestantesPruebaGratuita)D GRATIS"
                                    : "PRO")
                                : "ESENCIAL")
                    )
                        .font(.caption.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(GestorBoletas.esUsuarioPro ? AnyShapeStyle(TemaSalud.indigo.opacity(0.14)) : AnyShapeStyle(TemaSalud.primario.opacity(0.12)))
                        .foregroundStyle(GestorBoletas.esUsuarioPro ? TemaSalud.indigo : TemaSalud.primario)
                        .clipShape(Capsule())
                        .fixedSize(horizontal: true, vertical: false)
                }
                
                Text(GestorBoletas.textoEstadoResumen)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            
            Spacer(minLength: 6)
            
            if !GestorBoletas.esUsuarioPro || cloudManager.esEnPruebaGratuita {
                Button {
                    mostrarPaywall = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "crown.fill")
                        Text(cloudManager.esEnPruebaGratuita ? "Planes" : "Ver PRO")
                    }
                    .font(.footnote.bold())
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .background(TemaSalud.primario.opacity(0.14))
                    .foregroundStyle(TemaSalud.primario)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .fixedSize(horizontal: true, vertical: false)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .padding(.horizontal)
        .padding(.top, 4)
    }
    
    // MARK: - Vista Por Cobrar (Deuda Efectiva vs Ingresos Proyectados)
    private struct GrupoCobroPendiente: Identifiable {
        let id: UUID
        let nombrePaciente: String
        let paciente: Paciente?
        let citas: [Cita]
        var fechaMasAntigua: Date { citas.map(\.fecha).min() ?? .distantPast }
    }
    
    private func agruparCitasPorPaciente(_ lista: [Cita]) -> [GrupoCobroPendiente] {
        let agrupado = Dictionary(grouping: lista, by: \.pacienteID)
        return agrupado.map { (pacienteID, citasGrupo) in
            let p = pacientes.first(where: { $0.id == pacienteID })
            let ordenadas = citasGrupo.sorted { $0.fecha < $1.fecha }
            return GrupoCobroPendiente(
                id: pacienteID,
                nombrePaciente: p?.nombre ?? ordenadas.first?.nombrePaciente ?? "Paciente",
                paciente: p,
                citas: ordenadas
            )
        }.sorted { $0.fechaMasAntigua < $1.fechaMasAntigua }
    }

    private var gruposDeudaEfectiva: [GrupoCobroPendiente] {
        agruparCitasPorPaciente(citasDeudaEfectiva)
    }

    private var gruposIngresosProyectados: [GrupoCobroPendiente] {
        agruparCitasPorPaciente(citasIngresosProyectados)
    }
    
    private var vistaPorCobrar: some View {
        Group {
            if citasDeudaEfectiva.isEmpty && citasIngresosProyectados.isEmpty && citasPasadasSinConfirmar.isEmpty {
                ContentUnavailableView(
                    "Todo al día",
                    systemImage: "checkmark.seal.fill",
                    description: Text("No tienes deudas pendientes, citas pasadas por confirmar ni sesiones futuras sin pago.")
                )
            } else {
                List {
                    Section {
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 10) {
                                tarjetaResumenDeudaVsProyeccion(
                                    titulo: "Deuda Efectiva",
                                    monto: montoDeudaEfectivaTotal,
                                    detalle: "\(citasDeudaEfectiva.count) realizada(s) sin pago",
                                    color: citasDeudaEfectiva.isEmpty ? TemaSalud.exito : TemaSalud.advertencia,
                                    icono: "exclamationmark.circle.fill"
                                )
                                tarjetaResumenDeudaVsProyeccion(
                                    titulo: "Ingresos Proyectados",
                                    monto: montoIngresosProyectadosTotal,
                                    detalle: "\(citasIngresosProyectados.count) agendada(s) futuras",
                                    color: TemaSalud.primario,
                                    icono: "calendar.badge.clock"
                                )
                            }
                            VStack(spacing: 10) {
                                tarjetaResumenDeudaVsProyeccion(
                                    titulo: "Deuda Efectiva",
                                    monto: montoDeudaEfectivaTotal,
                                    detalle: "\(citasDeudaEfectiva.count) realizada(s) sin pago",
                                    color: citasDeudaEfectiva.isEmpty ? TemaSalud.exito : TemaSalud.advertencia,
                                    icono: "exclamationmark.circle.fill"
                                )
                                tarjetaResumenDeudaVsProyeccion(
                                    titulo: "Ingresos Proyectados",
                                    monto: montoIngresosProyectadosTotal,
                                    detalle: "\(citasIngresosProyectados.count) agendada(s) futuras",
                                    color: TemaSalud.primario,
                                    icono: "calendar.badge.clock"
                                )
                            }
                        }
                        .listRowInsets(EdgeInsets(top: 6, leading: 6, bottom: 6, trailing: 6))
                        .listRowBackground(Color.clear)
                    }

                    if let snap = ultimoCambioDeshacer {
                        Section {
                            HStack(spacing: 10) {
                                Image(systemName: "arrow.uturn.backward.circle.fill")
                                    .foregroundStyle(TemaSalud.primario)
                                Text(snap.resumen)
                                    .font(.footnote.weight(.semibold))
                                    .lineLimit(2)
                                Spacer()
                                Button("Deshacer") {
                                    deshacerUltimoCambioCitas(snap)
                                }
                                .font(.footnote.bold())
                                .buttonStyle(.borderedProminent)
                                .tint(TemaSalud.primario)
                            }
                            .padding(.vertical, 2)
                        }
                    }

                    if !citasPasadasSinConfirmar.isEmpty {
                        Section {
                            Button {
                                mostrarRegularizarPasadas = true
                            } label: {
                                HStack(spacing: 12) {
                                    ZStack {
                                        Circle()
                                            .fill(TemaSalud.advertencia.opacity(0.15))
                                            .frame(width: 40, height: 40)
                                        Image(systemName: "clock.badge.questionmark")
                                            .font(.headline)
                                            .foregroundStyle(TemaSalud.advertencia)
                                    }
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("Atención pendiente (\(citasPasadasSinConfirmar.count))")
                                            .font(.subheadline.bold())
                                            .foregroundStyle(.primary)
                                        Text("Citas pasadas sin confirmar. Toca 'Ver todas' para regularizarlas sin distorsionar proyecciones.")
                                            .font(.footnote)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                    }
                                    Spacer(minLength: 4)
                                    Text("Ver todas")
                                        .font(.footnote.bold())
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(TemaSalud.advertencia)
                                        .foregroundStyle(.white)
                                        .clipShape(Capsule())
                                }
                                .padding(.vertical, 4)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        } header: {
                            Text("Atención Pendiente de Regularizar")
                        }
                    }

                    Section {
                        Button {
                            withAnimation(.snappy(duration: 0.2)) {
                                mostrarDeudasEfectivas.toggle()
                            }
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: citasDeudaEfectiva.isEmpty ? "checkmark.seal.fill" : "exclamationmark.circle.fill")
                                    .foregroundStyle(citasDeudaEfectiva.isEmpty ? TemaSalud.exito : TemaSalud.advertencia)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Deudas Efectivas (\(citasDeudaEfectiva.count))")
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.primary)
                                    Text(
                                        citasDeudaEfectiva.isEmpty
                                            ? "Sin deudas por sesiones realizadas"
                                            : "Total pendiente: \(formatearPesos(montoDeudaEfectivaTotal))"
                                    )
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: mostrarDeudasEfectivas ? "chevron.up" : "chevron.down")
                                    .font(.footnote.bold())
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 3)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if mostrarDeudasEfectivas {
                            if gruposDeudaEfectiva.isEmpty {
                                Label("Sin deudas efectivas por sesiones realizadas.", systemImage: "checkmark.seal.fill")
                                    .font(.subheadline)
                                    .foregroundStyle(TemaSalud.exito)
                                    .padding(.vertical, 4)
                            } else {
                                ForEach(gruposDeudaEfectiva) { grupo in
                                    tarjetaGrupoCobroPendiente(grupo: grupo)
                                }
                            }
                        }
                    } header: {
                        Text("Deudas Efectivas • Atenciones Realizadas")
                    }

                    if !gruposIngresosProyectados.isEmpty {
                        Section {
                            Button {
                                withAnimation(.snappy(duration: 0.2)) {
                                    mostrarIngresosProyectados.toggle()
                                }
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: "calendar.badge.clock")
                                        .foregroundStyle(TemaSalud.primario)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Ingresos Proyectados (\(citasIngresosProyectados.count))")
                                            .font(.subheadline.bold())
                                            .foregroundStyle(.primary)
                                        Text("Total agendado futuro: \(formatearPesos(montoIngresosProyectadosTotal))")
                                            .font(.footnote)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: mostrarIngresosProyectados ? "chevron.up" : "chevron.down")
                                        .font(.footnote.bold())
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 3)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            if mostrarIngresosProyectados {
                                ForEach(gruposIngresosProyectados) { grupo in
                                    tarjetaGrupoIngresoProyectado(grupo: grupo)
                                }
                            }
                        } header: {
                            Text("Ingresos Proyectados • Citas Agendadas Futuras")
                        } footer: {
                            Text("Solo considera citas futuras agendadas. No constituye deuda mientras no marques la atención como Realizada.")
                                .font(.footnote)
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
    }

    private func tarjetaResumenDeudaVsProyeccion(
        titulo: String,
        monto: Int,
        detalle: String,
        color: Color,
        icono: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 5) {
                Image(systemName: icono)
                    .foregroundStyle(color)
                Text(titulo)
                    .font(.footnote.bold())
                    .foregroundStyle(.secondary)
            }
            Text(formatearPesos(monto))
                .font(.title3.bold())
                .foregroundStyle(color)
                .minimumScaleFactor(0.8)
            Text(detalle)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func tarjetaGrupoIngresoProyectado(grupo: GrupoCobroPendiente) -> some View {
        let paciente = grupo.paciente
        let montoUnitario = paciente?.valorSesion ?? 35000
        let totalProyectado = montoUnitario * grupo.citas.count
        let ahora = Date()

        return VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(grupo.nombrePaciente)
                        .font(.headline)
                        .lineLimit(2)
                    SincroniaPillBadge(
                        texto: "\(grupo.citas.count) sesión(es) futura(s)",
                        icono: "calendar.badge.clock",
                        color: TemaSalud.primario
                    )
                }
                Spacer(minLength: 6)
                Text(formatearPesos(totalProyectado))
                    .font(.title3.bold())
                    .foregroundStyle(TemaSalud.primario)
            }

            Divider()

            VStack(spacing: 7) {
                ForEach(grupo.citas) { cita in
                    let yaPaso = cita.fecha < ahora
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("\(formatearFechaCompactaEspanol(cita.fecha)) • \(formatearHoraEspanol(cita.fecha))")
                                    .font(.subheadline.weight(.semibold))
                                Text(yaPaso ? "Fecha transcurrida • Por confirmar atención" : "Próxima sesión programada")
                                    .font(.footnote)
                                    .foregroundStyle(yaPaso ? TemaSalud.advertencia : .secondary)
                            }
                            Spacer()
                            Text(formatearPesos(montoUnitario))
                                .font(.footnote.bold())
                                .foregroundStyle(.secondary)
                        }

                        if yaPaso {
                            LazyVGrid(
                                columns: [
                                    GridItem(.flexible(), spacing: 10),
                                    GridItem(.flexible(), spacing: 10),
                                    GridItem(.flexible(), spacing: 10)
                                ],
                                spacing: 8
                            ) {
                                Button {
                                    aplicarEstadoCitas([cita], estado: .realizada, cobrarInasistencia: false)
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "checkmark.circle.fill")
                                        Text("Realizada")
                                    }
                                    .font(.footnote.bold())
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.78)
                                    .frame(maxWidth: .infinity, minHeight: 36)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(TemaSalud.exito)

                                Menu {
                                    Button("Sin cobro") {
                                        aplicarEstadoCitas([cita], estado: .inasistencia, cobrarInasistencia: false)
                                    }
                                    Button("Cobro acordado") {
                                        aplicarEstadoCitas([cita], estado: .inasistencia, cobrarInasistencia: true)
                                    }
                                } label: {
                                    Text("Inasistencia")
                                        .font(.footnote.bold())
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.78)
                                        .frame(maxWidth: .infinity, minHeight: 36)
                                }
                                .buttonStyle(.bordered)
                                .tint(TemaSalud.advertencia)

                                Button {
                                    aplicarEstadoCitas([cita], estado: .cancelada, cobrarInasistencia: false)
                                } label: {
                                    Text("Cancelada")
                                        .font(.footnote.bold())
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.78)
                                        .frame(maxWidth: .infinity, minHeight: 36)
                                }
                                .buttonStyle(.bordered)
                                .tint(TemaSalud.alerta)
                            }
                        } else {
                            Button {
                                citaParaRegistrarPago = cita
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "creditcard")
                                    Text("Pago anticipado")
                                }
                                .font(.footnote.bold())
                                .lineLimit(1)
                                .frame(maxWidth: .infinity, minHeight: 36)
                            }
                            .buttonStyle(.bordered)
                            .tint(TemaSalud.indigo)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                    .padding(10)
                    .background(TemaSalud.fondoSuave)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
        }
        .padding(.vertical, 4)
    }
    
    private func tarjetaGrupoCobroPendiente(grupo: GrupoCobroPendiente) -> some View {
        let paciente = grupo.paciente
        let montoUnitario = paciente?.valorSesion ?? 35000
        let totalPendiente = montoUnitario * grupo.citas.count
        let rutValido = ValidadorRUT.esValido(paciente?.receptorFiscal.rut ?? "")
        
        return VStack(alignment: .leading, spacing: 9) {
            // Cabecera única por paciente
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(grupo.nombrePaciente)
                        .font(.headline)
                        .lineLimit(2)
                    
                    HStack(spacing: 6) {
                        SincroniaPillBadge(
                            texto: "Deuda efectiva",
                            icono: "exclamationmark.circle.fill",
                            color: TemaSalud.advertencia
                        )
                        if grupo.citas.count > 1 {
                            SincroniaPillBadge(
                                texto: "\(grupo.citas.count) sesiones",
                                color: TemaSalud.advertencia
                            )
                        }
                    }
                }
                Spacer(minLength: 6)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(formatearPesos(totalPendiente))
                        .font(.title3.bold())
                        .foregroundStyle(TemaSalud.advertencia)
                    if grupo.citas.count > 1 {
                        Text("\(formatearPesos(montoUnitario)) c/u")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            
            // Datos fiscales resumidos una sola vez para todas las sesiones del paciente
            if let p = paciente {
                if p.esMenorDeEdad || p.boletaAOtro {
                    HStack(spacing: 5) {
                        Image(systemName: "person.2.fill")
                        Text("Receptor SII: \(p.receptorFiscal.nombre) (\(p.receptorFiscal.rut.isEmpty ? "Sin RUT" : p.receptorFiscal.rut))")
                            .lineLimit(2)
                    }
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(rutValido ? .secondary : TemaSalud.advertencia)
                } else {
                    HStack(spacing: 5) {
                        Image(systemName: "person.text.rectangle")
                        Text("RUT SII: \(p.rut.isEmpty ? "Sin RUT registrado" : p.rut)")
                    }
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(rutValido ? .secondary : TemaSalud.advertencia)
                }
            }
            
            Divider()
            
            // Sesiones realizadas pendientes del paciente
            VStack(spacing: 7) {
                ForEach(grupo.citas) { cita in
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(formatearFechaCompactaEspanol(cita.fecha)) • \(formatearHoraEspanol(cita.fecha))")
                                .font(.subheadline.weight(.semibold))
                            HStack(spacing: 6) {
                                badgeEstadoCita(cita.estado)
                                if grupo.citas.count > 1 {
                                    Text(formatearPesos(montoUnitario))
                                        .font(.footnote.weight(.medium))
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        Spacer(minLength: 4)
                        Button {
                            citaParaRegistrarPago = cita
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "creditcard.fill")
                                Text("Registrar Pago")
                            }
                            .font(.footnote.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .frame(minHeight: 40)
                            .background(TemaSalud.primario)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.borderless)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 9)
                    .background(TemaSalud.fondoSuave)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
            
            // Acciones de cobro agrupadas para todo el saldo pendiente del paciente
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    Button {
                        enviarCobroGrupalWhatsApp(citas: grupo.citas, paciente: paciente, valorSesion: montoUnitario)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "message.fill")
                            Text("WhatsApp")
                                .fixedSize(horizontal: true, vertical: false)
                        }
                        .font(.footnote.bold())
                        .frame(maxWidth: .infinity, minHeight: 42)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 10)
                        .background(TemaSalud.exito.opacity(0.14))
                        .foregroundStyle(TemaSalud.exito)
                        .clipShape(RoundedRectangle(cornerRadius: 11))
                    }
                    .buttonStyle(.borderless)
                    .disabled((paciente?.telefonoContacto ?? "").isEmpty)
                    .opacity((paciente?.telefonoContacto ?? "").isEmpty ? 0.45 : 1.0)
                    
                    Button {
                        enviarCobroGrupalCorreo(citas: grupo.citas, paciente: paciente, valorSesion: montoUnitario)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "envelope.fill")
                            Text("Cobrar por correo")
                                .fixedSize(horizontal: true, vertical: false)
                        }
                        .font(.footnote.bold())
                        .frame(maxWidth: .infinity, minHeight: 42)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 10)
                        .background(TemaSalud.primario.opacity(0.14))
                        .foregroundStyle(TemaSalud.primario)
                        .clipShape(RoundedRectangle(cornerRadius: 11))
                    }
                    .buttonStyle(.borderless)
                    .disabled((paciente?.receptorFiscal.correo ?? "").isEmpty)
                    .opacity((paciente?.receptorFiscal.correo ?? "").isEmpty ? 0.45 : 1.0)
                }
                
                VStack(spacing: 8) {
                    Button {
                        enviarCobroGrupalWhatsApp(citas: grupo.citas, paciente: paciente, valorSesion: montoUnitario)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "message.fill")
                            Text("Cobrar por WhatsApp")
                        }
                        .font(.footnote.bold())
                        .frame(maxWidth: .infinity, minHeight: 42)
                        .padding(.vertical, 8)
                        .background(TemaSalud.exito.opacity(0.14))
                        .foregroundStyle(TemaSalud.exito)
                        .clipShape(RoundedRectangle(cornerRadius: 11))
                    }
                    .buttonStyle(.borderless)
                    .disabled((paciente?.telefonoContacto ?? "").isEmpty)
                    .opacity((paciente?.telefonoContacto ?? "").isEmpty ? 0.45 : 1.0)
                    
                    Button {
                        enviarCobroGrupalCorreo(citas: grupo.citas, paciente: paciente, valorSesion: montoUnitario)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "envelope.fill")
                            Text("Cobrar por correo")
                        }
                        .font(.footnote.bold())
                        .frame(maxWidth: .infinity, minHeight: 42)
                        .padding(.vertical, 8)
                        .background(TemaSalud.primario.opacity(0.14))
                        .foregroundStyle(TemaSalud.primario)
                        .clipShape(RoundedRectangle(cornerRadius: 11))
                    }
                    .buttonStyle(.borderless)
                    .disabled((paciente?.receptorFiscal.correo ?? "").isEmpty)
                    .opacity((paciente?.receptorFiscal.correo ?? "").isEmpty ? 0.45 : 1.0)
                }
            }
        }
        .padding(.vertical, 4)
    }
    
    private func citaAsociada(para pago: Pago) -> Cita? {
        guard let cid = pago.citaID else { return nil }
        return citas.first(where: { $0.id == cid })
    }

    private func puedeEmitirBoleta(para pago: Pago) -> Bool {
        !pago.boletaEmitida && citaAsociada(para: pago)?.estado == .realizada
    }

    // MARK: - Vista Boletas y Envíos (Emisión de Boleta en SII y despacho por correo)
    private var vistaHistorial: some View {
        Group {
            if pagos.isEmpty {
                ContentUnavailableView(
                    "Sin pagos registrados",
                    systemImage: "banknote",
                    description: Text("Aquí se listan los pagos recibidos. Las sesiones realizadas y pagadas quedan listas para emitir su Boleta de Honorarios SII y enviarla por correo.")
                )
            } else {
                List {
                    Section {
                        HStack(spacing: 12) {
                            iconoFilaAjuste("paperplane.fill")
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Emisión y Envío de Boletas SII")
                                    .font(.subheadline.bold())
                                Text("La emisión de Boleta de Honorarios SII se habilita cuando la sesión está marcada como Realizada y tiene su pago registrado.")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)

                        NavigationLink {
                            ConfigurarGlosasBoletaView()
                        } label: {
                            LinkConfigurarGlosasRowView(titulo: "Personalizar Glosa de Boletas", estiloCompacto: true)
                        }
                    }
                    
                    // Sección 1: Pagos con cita realizada pendientes de emisión de Boleta (agrupados por paciente)
                    let listosParaFacturar = pagos.filter { puedeEmitirBoleta(para: $0) }
                    let gruposPorFacturar = agruparPagosPendientesBoleta(listosParaFacturar)
                    if !gruposPorFacturar.isEmpty {
                        Section("Realizados y Pagados • Listos para Boleta SII (\(listosParaFacturar.count))") {
                            ForEach(gruposPorFacturar) { grupo in
                                tarjetaGrupoBoletaPendiente(grupo: grupo)
                            }
                        }
                    }

                    // Sección 2: Pagos anticipados cuya sesión aún no ha sido marcada como Realizada
                    let pagosAnticipados = pagos.filter { pago in
                        guard !pago.boletaEmitida, let cita = citaAsociada(para: pago) else { return false }
                        return cita.estado != .realizada
                    }
                    if !pagosAnticipados.isEmpty {
                        Section("Pagos Anticipados • Esperando Sesión Realizada (\(pagosAnticipados.count))") {
                            ForEach(pagosAnticipados) { pago in
                                tarjetaHistorialPago(pago: pago)
                            }
                        }
                    }
                    
                    // Sección 3: Boletas ya emitidas en el SII
                    let yaEmitidos = pagos.filter { $0.boletaEmitida }
                    if !yaEmitidos.isEmpty {
                        Section("Boletas SII Emitidas (\(yaEmitidos.count))") {
                            ForEach(yaEmitidos) { pago in
                                tarjetaHistorialPago(pago: pago)
                            }
                        }
                    }
                    
                    // Sección 4: Otros pagos sin cita asociada
                    let sinCita = pagos.filter { !$0.boletaEmitida && citaAsociada(para: $0) == nil }
                    if !sinCita.isEmpty {
                        Section("Pagos sin Cita Asociada (\(sinCita.count))") {
                            ForEach(sinCita) { pago in
                                tarjetaHistorialPago(pago: pago)
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
    }
    
    private struct GrupoBoletaPendiente: Identifiable {
        let id: UUID
        let nombrePaciente: String
        let paciente: Paciente?
        let pagos: [Pago]
        var totalPagado: Int { pagos.reduce(0) { $0 + $1.monto } }
        var fechaMasReciente: Date { pagos.map(\.fecha).max() ?? .distantPast }
    }
    
    private func agruparPagosPendientesBoleta(_ lista: [Pago]) -> [GrupoBoletaPendiente] {
        let agrupado = Dictionary(grouping: lista, by: \.pacienteID)
        return agrupado.map { (pacienteID, pagosGrupo) in
            let p = pacientes.first(where: { $0.id == pacienteID })
            let ordenados = pagosGrupo.sorted { $0.fecha > $1.fecha }
            return GrupoBoletaPendiente(
                id: pacienteID,
                nombrePaciente: p?.nombre ?? ordenados.first?.nombrePaciente ?? "Paciente",
                paciente: p,
                pagos: ordenados
            )
        }.sorted { $0.fechaMasReciente > $1.fechaMasReciente }
    }
    
    private func tarjetaGrupoBoletaPendiente(grupo: GrupoBoletaPendiente) -> some View {
        let paciente = grupo.paciente
        let rutValido = ValidadorRUT.esValido(paciente?.receptorFiscal.rut ?? "")
        
        return VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(grupo.nombrePaciente)
                        .font(.headline)
                        .lineLimit(2)
                    HStack(spacing: 6) {
                        badgeEstadoFinanciero(pago: grupo.pagos.first, compacto: true)
                        if grupo.pagos.count > 1 {
                            Text("\(grupo.pagos.count) pagos")
                                .font(.footnote.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(TemaSalud.advertencia.opacity(0.14))
                                .foregroundStyle(TemaSalud.advertencia)
                                .clipShape(Capsule())
                                .fixedSize(horizontal: true, vertical: false)
                        }
                    }
                }
                Spacer(minLength: 6)
                Text(formatearPesos(grupo.totalPagado))
                    .font(.headline)
                    .foregroundStyle(TemaSalud.advertencia)
                    .fixedSize(horizontal: true, vertical: false)
            }
            
            // Receptor BHE mostrado una sola vez para todos los pagos pendientes del mismo paciente
            if let p = paciente {
                if p.esMenorDeEdad || p.boletaAOtro {
                    HStack(spacing: 5) {
                        Image(systemName: "person.2.fill")
                        Text("Receptor SII: \(p.receptorFiscal.nombre) (\(p.receptorFiscal.rut.isEmpty ? "Sin RUT" : p.receptorFiscal.rut))")
                            .lineLimit(2)
                    }
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(rutValido ? .secondary : TemaSalud.advertencia)
                } else {
                    HStack(spacing: 5) {
                        Image(systemName: "person.text.rectangle")
                        Text("RUT SII: \(p.rut.isEmpty ? "Sin RUT registrado" : p.rut)")
                    }
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(rutValido ? .secondary : TemaSalud.advertencia)
                }
            }
            
            Divider()
            
            VStack(spacing: 8) {
                ForEach(grupo.pagos) { pago in
                    VStack(alignment: .leading, spacing: 8) {
                        Button {
                            pagoSeleccionado = pago
                        } label: {
                            HStack(alignment: .center, spacing: 8) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("\(formatearFechaCompactaEspanol(pago.fecha)) • \(formatearHoraEspanol(pago.fecha))")
                                        .font(.subheadline.weight(.semibold))
                                        .lineLimit(1)
                                    Text(pago.observacion.isEmpty ? pago.medio : "\(pago.medio) • \(pago.observacion)")
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 4)
                                if grupo.pagos.count > 1 {
                                    Text(formatearPesos(pago.monto))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(TemaSalud.advertencia)
                                        .fixedSize(horizontal: true, vertical: false)
                                }
                                Image(systemName: "chevron.right")
                                    .font(.footnote)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                        .buttonStyle(.plain)
                        
                        Button {
                            emitirBoletaYEnviarCorreo(para: pago)
                        } label: {
                            HStack(spacing: 6) {
                                if idPagoProcesando == pago.id {
                                    ProgressView().tint(.white).scaleEffect(0.85)
                                    Text("Emitiendo y Enviando Correo...")
                                } else {
                                    Image(systemName: "paperplane.fill")
                                    Text("Emitir Boleta y Enviar Correo")
                                }
                            }
                            .font(.subheadline.bold())
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 42)
                            .padding(.horizontal, 12)
                            .background(idPagoProcesando == pago.id ? Color.gray : TemaSalud.primario)
                            .clipShape(RoundedRectangle(cornerRadius: 11))
                        }
                        .buttonStyle(.borderless)
                        .disabled(idPagoProcesando != nil)
                    }
                    .padding(10)
                    .background(TemaSalud.fondoSuave)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
        }
        .padding(.vertical, 4)
    }
    
    private func tarjetaHistorialPago(pago: Pago) -> some View {
        let paciente = pacientes.first(where: { $0.id == pago.pacienteID })
        let cita = citaAsociada(para: pago)
        let puedeEmitir = puedeEmitirBoleta(para: pago)
        
        return VStack(alignment: .leading, spacing: 9) {
            Button {
                pagoSeleccionado = pago
            } label: {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .top, spacing: 8) {
                        Text(pago.nombrePaciente)
                            .font(.headline)
                            .lineLimit(2)
                        Spacer(minLength: 6)
                        Text(formatearPesos(pago.monto))
                            .font(.headline)
                            .foregroundStyle(pago.boletaEmitida ? TemaSalud.exito : (puedeEmitir ? TemaSalud.advertencia : TemaSalud.primario))
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    
                    Text("\(formatearFechaCompactaEspanol(pago.fecha)) • \(formatearHoraEspanol(pago.fecha))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    
                    HStack(spacing: 6) {
                        badgeEstadoFinanciero(pago: pago, estadoCita: cita?.estado ?? .realizada, fechaCita: cita?.fecha, compacto: true)
                        if !pago.boletaEmitida && cita == nil {
                            Text("Sin cita vinculada")
                                .font(.footnote.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(TemaSalud.advertencia.opacity(0.15))
                                .foregroundStyle(TemaSalud.advertencia)
                                .clipShape(Capsule())
                                .fixedSize(horizontal: true, vertical: false)
                        }
                    }

                    IndicadorPipelineTributarioView(pago: pago, cita: cita)
                    
                    if let p = paciente {
                        if p.esMenorDeEdad || p.boletaAOtro {
                            Text("Receptor BHE: \(p.receptorFiscal.nombre) (\(p.receptorFiscal.rut.isEmpty ? "Sin RUT" : p.receptorFiscal.rut))")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        } else if !p.rut.isEmpty {
                            Text("RUT: \(p.rut)")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
            }
            .buttonStyle(.plain)
            
            Divider()
            
            VStack(alignment: .leading, spacing: 9) {
                Text(pago.observacion.isEmpty ? pago.medio : "\(pago.medio) • \(pago.observacion)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                
                if !pago.boletaEmitida {
                    if let cita {
                        if cita.habilitaCobroYBoleta {
                            Button {
                                emitirBoletaYEnviarCorreo(para: pago)
                            } label: {
                                HStack(spacing: 6) {
                                    if idPagoProcesando == pago.id {
                                        ProgressView().tint(.white).scaleEffect(0.85)
                                        Text("Emitiendo y Enviando Correo...")
                                    } else {
                                        Image(systemName: "paperplane.fill")
                                        Text("Emitir Boleta y Enviar Correo")
                                    }
                                }
                                .font(.subheadline.bold())
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .padding(.horizontal, 12)
                                .background(idPagoProcesando == pago.id ? Color.gray : TemaSalud.primario)
                                .clipShape(RoundedRectangle(cornerRadius: 11))
                            }
                            .buttonStyle(.borderless)
                            .disabled(idPagoProcesando != nil)
                        } else {
                            HStack(alignment: .top, spacing: 6) {
                                Image(systemName: (cita.estado == .cancelada || cita.estado == .inasistencia) ? "exclamationmark.triangle.fill" : "clock.badge.checkmark.fill")
                                    .foregroundStyle((cita.estado == .cancelada || cita.estado == .inasistencia) ? TemaSalud.advertencia : TemaSalud.primario)
                                Text(
                                    cita.estado == .inasistencia
                                        ? "La sesión del \(formatearFechaCompactaEspanol(cita.fecha)) figura Inasistencia sin cobro. Cámbiala a Realizada o activa cobro acordado para emitir su boleta SII."
                                        : (cita.estado == .cancelada
                                            ? "La sesión del \(formatearFechaCompactaEspanol(cita.fecha)) figura Cancelada. Cámbiala a Realizada en Agenda para emitir su boleta SII."
                                            : "Pago anticipado: la Boleta SII se habilitará cuando marques la sesión del \(formatearFechaCompactaEspanol(cita.fecha)) como Realizada.")
                                )
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(((cita.estado == .cancelada || cita.estado == .inasistencia) ? TemaSalud.advertencia : TemaSalud.primario).opacity(0.09))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    } else {
                        Text("Requiere vincular una cita para emitir boleta SII")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    VStack(spacing: 7) {
                        HStack(spacing: 8) {
                            Button {
                                generarYMostrarBoletaSII(para: pago)
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "doc.richtext.fill")
                                    Text("Ver PDF")
                                }
                                .font(.footnote.bold())
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)
                                .frame(maxWidth: .infinity, minHeight: 42)
                                .padding(.horizontal, 8)
                                .background(TemaSalud.primario.opacity(0.14))
                                .foregroundStyle(TemaSalud.primario)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.borderless)
                            
                            Button {
                                reenviarBoletaPorCorreo(pago: pago)
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "envelope.badge.fill")
                                    Text("Correo")
                                }
                                .font(.footnote.bold())
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)
                                .frame(maxWidth: .infinity, minHeight: 42)
                                .padding(.horizontal, 8)
                                .background(TemaSalud.indigo.opacity(0.14))
                                .foregroundStyle(TemaSalud.indigo)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.borderless)

                            if let pac = paciente {
                                Button {
                                    enviarAvisoBoletaWhatsApp(pago: pago, paciente: pac)
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: "message.fill")
                                        Text("WhatsApp PDF")
                                    }
                                    .font(.footnote.bold())
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.82)
                                    .frame(maxWidth: .infinity, minHeight: 42)
                                    .padding(.horizontal, 8)
                                    .background(TemaSalud.exito.opacity(0.14))
                                    .foregroundStyle(TemaSalud.exito)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                                .buttonStyle(.borderless)
                            }
                        }

                        Button {
                            if GestorBoletas.puedeAnularBoleta {
                                pagoParaAnular = pago
                            } else {
                                mostrarPaywall = true
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: GestorBoletas.puedeAnularBoleta ? "xmark.shield.fill" : "lock.fill")
                                Text(GestorBoletas.puedeAnularBoleta ? "Anular Boleta" : "Anular · PRO")
                            }
                            .font(.footnote.bold())
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .padding(.horizontal, 10)
                            .background((GestorBoletas.puedeAnularBoleta ? TemaSalud.alerta : TemaSalud.indigo).opacity(0.12))
                            .foregroundStyle(GestorBoletas.puedeAnularBoleta ? TemaSalud.alerta : TemaSalud.indigo)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
    
    // MARK: - Emisión de Boleta y Envío de Correo (Paciente + Respaldo Profesional)
    
    private func emitirBoletaYEnviarCorreo(para pago: Pago) {
        guard let citaID = pago.citaID else {
            mensajeAlerta = "Este pago no está asociado a una cita. Para emitir boleta debe vincularse a una sesión."
            mostrarAlerta = true
            return
        }

        let citaAsociada = citas.first(where: { $0.id == citaID })
        guard citaAsociada?.habilitaCobroYBoleta == true else {
            mensajeAlerta = "La sesión asociada aún no está marcada como Realizada (o Inasistencia con cobro acordado). Actualiza su estado antes de emitir su Boleta SII."
            mostrarAlerta = true
            return
        }
        
        guard GestorBoletas.puedeEmitirBoleta else {
            mostrarPaywall = true
            return
        }
        
        let paciente = pacientes.first(where: { $0.id == pago.pacienteID })
        guard let paciente = paciente else {
            mensajeAlerta = "No se encontraron los datos del paciente."
            mostrarAlerta = true
            return
        }
        
        let receptor = paciente.receptorFiscal
        if !PerfilStorage.regimenActivo.esEBoleta {
            guard ValidadorRUT.esValido(receptor.rut) else {
                let quien = receptor.esApoderado ? "del apoderado" : "del paciente"
                mensajeAlerta = "El RUT \(quien) ('\(receptor.rut)') no es válido o está vacío. Edítalo en su ficha antes de emitir ante el SII."
                mostrarAlerta = true
                return
            }
        } else if !receptor.rut.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !ValidadorRUT.esValido(receptor.rut) {
            let quien = receptor.esApoderado ? "del apoderado" : "del paciente"
            mensajeAlerta = "El RUT \(quien) ('\(receptor.rut)') no es válido. Corrígelo o déjalo vacío para e-Boleta."
            mostrarAlerta = true
            return
        }
        
        guard !receptor.correo.isEmpty else {
            mensajeAlerta = "El paciente o apoderado no tiene un correo registrado. Ingresa su correo en su ficha para poder enviarle la boleta."
            mostrarAlerta = true
            return
        }
        
        let modalidadTexto = citaAsociada?.modalidad.rawValue ?? paciente.modalidad.rawValue
        let glosaCompleta = GlosasBoletaStorage.construirGlosa(
            modalidad: modalidadTexto,
            fecha: citaAsociada?.fecha ?? pago.fecha
        )
        
        // 1. MODO NUBE DIRECTO (O MODO DEMO): emite boleta real o ficticia en Modo Demo
        if SincroniaDemoManager.shared.modoDemoActivo || !PerfilStorage.claveTributaria.isEmpty {
            idPagoProcesando = pago.id
            SincroniaBHEService.shared.ejecutarEmisionDesdeVista(
                pago: pago,
                pacienteNombre: paciente.nombre,
                receptor: receptor,
                glosa: glosaCompleta,
                context: context,
                alCompletar: { correoExitoso, mensajeEstado in
                    idPagoProcesando = nil
                    correoAutomaticoExitoso = correoExitoso
                    estadoEnvioCorreoPDF = mensajeEstado
                    generarYMostrarBoletaSII(para: pago, limpiarEstadoCorreo: false)
                },
                alFallar: { errorMsg in
                    idPagoProcesando = nil
                    mensajeAlerta = errorMsg
                    mostrarAlerta = true
                },
                alRequerirPro: {
                    idPagoProcesando = nil
                    mostrarPaywall = true
                }
            )
            return
        }
        
        // Requiere RUT y Clave Tributaria SII configurados (o Modo Demo) para emitir directamente ante el SII
        mensajeAlerta = "Ingresa tu RUT y Clave Tributaria SII en la pestaña Mi Consulta para emitir Boletas de Honorarios Electrónicas directamente."
        mostrarAlerta = true
    }

    private func aplicarEstadoCitas(_ lista: [Cita], estado: EstadoCita, cobrarInasistencia: Bool) {
        guard !lista.isEmpty else { return }
        let snapItems = lista.map { ($0.id, $0.estado, $0.cobrarInasistencia) }
        for c in lista {
            c.estado = estado
            c.cobrarInasistencia = (estado == .inasistencia) ? cobrarInasistencia : false
            if estado != .agendada {
                GestorNotificaciones.cancelar(citaID: c.id)
            } else {
                GestorNotificaciones.programar(cita: c)
            }
        }
        try? context.save()
        idsSeleccionadosPendientes.removeAll()
        let sufijo = estado == .inasistencia ? (cobrarInasistencia ? " (cobro acordado)" : " (sin cobro)") : ""
        let resumen = lista.count == 1
            ? "1 cita marcada como \(estado.rawValue)\(sufijo)"
            : "\(lista.count) citas marcadas como \(estado.rawValue)\(sufijo)"
        withAnimation(.snappy(duration: 0.2)) {
            ultimoCambioDeshacer = SnapshotCambioCita(cambios: snapItems, resumen: resumen)
        }
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
    }

    private func deshacerUltimoCambioCitas(_ snap: SnapshotCambioCita) {
        let mapa = Dictionary(citas.map { ($0.id, $0) }, uniquingKeysWith: { actual, _ in actual })
        for item in snap.cambios {
            if let c = mapa[item.citaID] {
                c.estado = item.estadoAnterior
                c.cobrarInasistencia = item.cobrarAnterior
                if item.estadoAnterior == .agendada {
                    GestorNotificaciones.programar(cita: c)
                } else {
                    GestorNotificaciones.cancelar(citaID: c.id)
                }
            }
        }
        try? context.save()
        withAnimation(.snappy(duration: 0.2)) {
            ultimoCambioDeshacer = nil
        }
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
    }
    
    private func enviarBoletaPorCorreo(pago: Pago, paciente: Paciente, receptor: ReceptorFiscal, folio: Int, urlBoleta: String, modalidad: String) {
        let nombreProf = PerfilStorage.nombre.isEmpty ? "Profesional de la Salud" : PerfilStorage.nombre
        let correoProf = PerfilStorage.correo
        
        let asunto = "Boleta de Honorarios N° \(folio) - \(nombreProf) (\(modalidad))"
        let cuerpo = PlantillasMensajesStorage.generarEnvioBoleta(
            pago: pago,
            paciente: paciente,
            receptor: receptor,
            folio: folio,
            urlBoleta: urlBoleta,
            modalidad: modalidad
        )
        
        GestorCorreo.enviar(
            a: receptor.correo,
            cc: correoProf,
            asunto: asunto,
            cuerpo: cuerpo
        )
    }
    
    private func reenviarBoletaPorCorreo(pago: Pago) {
        guard let paciente = pacientes.first(where: { $0.id == pago.pacienteID }) else { return }
        let receptor = paciente.receptorFiscal
        guard !receptor.correo.isEmpty else {
            mensajeAlerta = "No hay correo registrado para el paciente o apoderado."
            mostrarAlerta = true
            return
        }
        let citaAsociada = citas.first(where: { $0.id == pago.citaID })
        let mod = citaAsociada?.modalidad.rawValue ?? paciente.modalidad.rawValue
        guard let pdfURL = SincroniaBHEService.obtenerOGenerarPDF(
            para: pago,
            paciente: paciente,
            receptor: receptor,
            fechaReferencia: pago.fecha,
            modalidad: mod
        ) else {
            mensajeAlerta = "No se pudo preparar el archivo PDF de la boleta para adjuntar."
            mostrarAlerta = true
            return
        }
        solicitudCorreoBoleta = SincroniaBHEService.construirDatosCorreoBoleta(
            pago: pago,
            paciente: paciente,
            receptor: receptor,
            modalidad: mod,
            archivoURL: pdfURL
        )
    }

    private func enviarAvisoBoletaWhatsApp(pago: Pago, paciente: Paciente) {
        let citaAsociada = citas.first(where: { $0.id == pago.citaID })
        let mod = citaAsociada?.modalidad.rawValue ?? paciente.modalidad.rawValue
        guard let pdfURL = SincroniaBHEService.obtenerOGenerarPDF(
            para: pago,
            paciente: paciente,
            receptor: paciente.receptorFiscal,
            fechaReferencia: pago.fecha,
            modalidad: mod
        ) else {
            mensajeAlerta = "No se pudo generar el PDF oficial de la Boleta SII para enviar."
            mostrarAlerta = true
            return
        }
        compartirPDFWhatsAppItem = ShareFileItem(pagoID: pago.id, url: pdfURL)
    }
    
    private func enviarCobroGrupalWhatsApp(citas: [Cita], paciente: Paciente?, valorSesion: Int) {
        guard let p = paciente else { return }
        let tel = p.telefonoContacto
        guard !tel.isEmpty else { return }
        
        let mensaje = PlantillasMensajesStorage.generarCobroMultipleWhatsApp(
            citas: citas,
            paciente: p,
            valorSesion: valorSesion
        )
        GestorWhatsApp.enviarMensaje(telefono: tel, mensaje: mensaje)
    }
    
    private func enviarCobroGrupalCorreo(citas: [Cita], paciente: Paciente?, valorSesion: Int) {
        guard let p = paciente else { return }
        let receptor = p.receptorFiscal
        guard !receptor.correo.isEmpty else {
            mensajeAlerta = "El paciente o apoderado no tiene un correo electrónico registrado en su ficha."
            mostrarAlerta = true
            return
        }
        
        let total = citas.count * valorSesion
        let asunto: String
        if citas.count == 1, let unica = citas.first {
            asunto = "Cobro de Sesión de Salud (\(formatearFechaEspanol(unica.fecha))) - \(formatearPesos(total))"
        } else {
            asunto = "Cobro de \(citas.count) Sesiones de Salud (\(p.nombre)) - \(formatearPesos(total))"
        }
        let cuerpo = PlantillasMensajesStorage.generarCobroMultipleCorreo(
            citas: citas,
            paciente: p,
            valorSesion: valorSesion
        )
        GestorCorreo.enviar(
            a: receptor.correo,
            cc: PerfilStorage.correo,
            asunto: asunto,
            cuerpo: cuerpo
        )
    }
    
    private func generarYMostrarBoletaSII(para pago: Pago, limpiarEstadoCorreo: Bool = true) {
        if limpiarEstadoCorreo {
            estadoEnvioCorreoPDF = nil
            correoAutomaticoExitoso = true
        }
        let paciente = pacientes.first(where: { $0.id == pago.pacienteID })
        let citaAsociada = citas.first(where: { $0.id == pago.citaID })
        let mod = citaAsociada?.modalidad.rawValue ?? paciente?.modalidad.rawValue
        visorBoletaItem = VisorBoletaModalItem.crearDesdePago(
            pago,
            paciente: paciente,
            fechaReferencia: pago.fecha,
            modalidad: mod,
            estadoEnvioCorreo: estadoEnvioCorreoPDF,
            correoExitoso: correoAutomaticoExitoso
        )
    }
}

// MARK: - Módulo de Gráficos de Ingresos y Pendientes (Selección por Semana, Mes y Año)
struct VistaGraficosIngresos: View {
    var alAbrirPorCobrar: () -> Void = {}
    var alRegularizarPasadas: () -> Void = {}

    @ObservedObject private var storeManager = SincroniaStoreManager.shared
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared
    @ObservedObject private var bookingCache = SincroniaBookingCache.shared
    @Query(sort: \Pago.fecha, order: .reverse) private var pagos: [Pago]
    @Query(sort: \Cita.fecha, order: .reverse) private var citas: [Cita]
    @Query private var pacientes: [Paciente]
    @Query private var bloqueos: [BloqueoAgenda]
    @AppStorage(AnaliticaConfigStorage.keyMetaHorasSemanales) private var metaHorasSemanales: Double = AnaliticaConfigStorage.defaultMetaHorasSemanales

    enum GranularidadAnalitica: String, CaseIterable, Identifiable {
        case porSemana = "Por Semana"
        case porMes = "Por Mes"
        var id: String { rawValue }
    }

    struct OpcionSemana: Identifiable, Hashable {
        let id: Int // 1...N dentro del mes o semana del año
        let etiqueta: String
        let etiquetaCorta: String
        let inicio: Date
        let finExclusivo: Date
    }

    struct DatoMesGrafico: Identifiable {
        var id: Int { mesNumero }
        let mesNumero: Int
        let mesNombre: String
        let total: Int
        let esSeleccionado: Bool
    }

    struct DatoBarraGrafico: Identifiable {
        let id: String
        let etiqueta: String
        let total: Int
        let destacado: Bool
    }

    struct ResumenPendientePaciente: Identifiable {
        let id: UUID
        let nombre: String
        let cantidadRealizadas: Int
        let montoRealizadas: Int
        let cantidadAgendadas: Int
        let montoAgendadas: Int

        var totalPendiente: Int { montoRealizadas + montoAgendadas }
        var totalSesiones: Int { cantidadRealizadas + cantidadAgendadas }
    }

    @State private var granularidad: GranularidadAnalitica = .porMes
    @State private var anioSeleccionado: Int = Calendar.current.component(.year, from: Date())
    @State private var mesSeleccionado: Int = Calendar.current.component(.month, from: Date()) // 0 = Todo el año, 1..12 = Ene..Dic
    @State private var semanaSeleccionada: Int = 0 // 0 = Todas las semanas del periodo
    @State private var reporteAnaliticaModal: ContextoReporteAnalitica? = nil
    @State private var mostrarPaywall = false
    @State private var mostrarAjusteCapacidad = false
    @State private var mostrarConfigBookingAnalitica = false
    @State private var mostrarPuntosAtencion = false
    @State private var mostrarRendimiento = false

    private let nombresMesesCompletos = [
        "Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio",
        "Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"
    ]
    private let nombresMesesCortos = ["Ene", "Feb", "Mar", "Abr", "May", "Jun", "Jul", "Ago", "Sep", "Oct", "Nov", "Dic"]
    private let nombresDiasSemana = ["Lun", "Mar", "Mié", "Jue", "Vie", "Sáb", "Dom"]

    private func nombreMesCompleto(_ mes: Int) -> String {
        guard mes >= 1, mes <= nombresMesesCompletos.count else { return "Mes \(mes)" }
        return nombresMesesCompletos[mes - 1]
    }

    private func nombreMesCorto(_ mes: Int) -> String {
        guard mes >= 1, mes <= nombresMesesCortos.count else { return "M\(mes)" }
        return nombresMesesCortos[mes - 1]
    }

    private var calendarioChileno: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.locale = Locale(identifier: "es_CL")
        cal.firstWeekday = 2 // Lunes
        cal.minimumDaysInFirstWeek = 4
        return cal
    }

    private var aniosDisponibles: [Int] {
        let anioActual = calendarioChileno.component(.year, from: Date())
        var anios = Set(pagos.map { calendarioChileno.component(.year, from: $0.fecha) })
        anios.formUnion(citas.map { calendarioChileno.component(.year, from: $0.fecha) })
        anios.insert(anioActual)
        return Array(anios).sorted(by: >)
    }

    private var semanasDisponibles: [OpcionSemana] {
        let cal = calendarioChileno
        let df = DateFormatter()
        df.locale = Locale(identifier: "es_CL")
        df.dateFormat = "d MMM"

        if mesSeleccionado == 0 {
            guard let inicioAnio = cal.date(from: DateComponents(year: anioSeleccionado, month: 1, day: 1)),
                  let finAnio = cal.date(byAdding: .year, value: 1, to: inicioAnio) else { return [] }

            var semanas: [OpcionSemana] = []
            var cursor = inicioDeSemanaLunes(para: inicioAnio)
            var indice = 1
            while cursor < finAnio {
                guard let siguiente = cal.date(byAdding: .day, value: 7, to: cursor) else { break }
                let finVisible = cal.date(byAdding: .day, value: 6, to: cursor) ?? cursor
                if siguiente > inicioAnio {
                    let rangoTxt = "\(df.string(from: cursor)) - \(df.string(from: finVisible))"
                    semanas.append(
                        OpcionSemana(
                            id: indice,
                            etiqueta: "Sem \(indice) (\(rangoTxt))",
                            etiquetaCorta: "S\(indice)",
                            inicio: cursor,
                            finExclusivo: siguiente
                        )
                    )
                    indice += 1
                }
                cursor = siguiente
            }
            return semanas
        }

        guard let inicioMes = cal.date(from: DateComponents(year: anioSeleccionado, month: mesSeleccionado, day: 1)),
              let finMes = cal.date(byAdding: .month, value: 1, to: inicioMes) else { return [] }

        var semanas: [OpcionSemana] = []
        var cursor = inicioDeSemanaLunes(para: inicioMes)
        var indice = 1
        while cursor < finMes {
            guard let siguiente = cal.date(byAdding: .day, value: 7, to: cursor) else { break }
            let inicioRecorte = max(cursor, inicioMes)
            let finDiaCalendario = cal.date(byAdding: .day, value: 6, to: cursor) ?? cursor
            let ultimoDiaMes = cal.date(byAdding: .day, value: -1, to: finMes) ?? finDiaCalendario
            let finRecorte = min(finDiaCalendario, ultimoDiaMes)
            let inicioPeriodo = inicioRecorte
            let finExclusivoPeriodo = min(siguiente, finMes)
            if inicioPeriodo < finExclusivoPeriodo {
                let dInicio = cal.component(.day, from: inicioRecorte)
                let dFin = cal.component(.day, from: finRecorte)
                let etiquetaDias = dInicio == dFin ? "\(dInicio)" : "\(dInicio)-\(dFin)"
                let nombreCortoMes = nombreMesCorto(mesSeleccionado)
                semanas.append(
                    OpcionSemana(
                        id: indice,
                        etiqueta: "Sem \(indice) (\(etiquetaDias) \(nombreCortoMes))",
                        etiquetaCorta: "S\(indice)",
                        inicio: inicioPeriodo,
                        finExclusivo: finExclusivoPeriodo
                    )
                )
                indice += 1
            }
            cursor = siguiente
        }
        return semanas
    }

    private func inicioDeSemanaLunes(para fecha: Date) -> Date {
        let cal = calendarioChileno
        let inicioDia = cal.startOfDay(for: fecha)
        let weekday = cal.component(.weekday, from: inicioDia) // 1=Dom, 2=Lun ... 7=Sab
        let diasARestar = (weekday - 2 + 7) % 7
        return cal.date(byAdding: .day, value: -diasARestar, to: inicioDia) ?? inicioDia
    }

    private var semanaActiva: OpcionSemana? {
        guard granularidad == .porSemana, semanaSeleccionada > 0 else { return nil }
        return semanasDisponibles.first(where: { $0.id == semanaSeleccionada })
    }

    private var rangoPeriodoActual: (inicio: Date, finExclusivo: Date) {
        let cal = calendarioChileno
        if let sem = semanaActiva {
            return (sem.inicio, sem.finExclusivo)
        }
        if mesSeleccionado > 0,
           let ini = cal.date(from: DateComponents(year: anioSeleccionado, month: mesSeleccionado, day: 1)),
           let fin = cal.date(byAdding: .month, value: 1, to: ini) {
            return (ini, fin)
        }
        let iniAnio = cal.date(from: DateComponents(year: anioSeleccionado, month: 1, day: 1)) ?? Date()
        let finAnio = cal.date(byAdding: .year, value: 1, to: iniAnio) ?? Date()
        return (iniAnio, finAnio)
    }

    private var resumenClinico: ResumenAnaliticaClinica {
        let rango = rangoPeriodoActual
        return AnaliticaClinicaCalculator.calcular(
            citas: citas,
            pagos: pagos,
            pacientes: pacientes,
            bloqueos: bloqueos,
            inicioPeriodo: rango.inicio,
            finExclusivoPeriodo: rango.finExclusivo,
            horarioSemanalAgendaPublica: bookingCache.weeklyScheduleParaAnalitica,
            metaSemanalManual: metaHorasSemanales
        )
    }

    private var datosPorMesAnual: [DatoMesGrafico] {
        let cal = calendarioChileno
        let pagosDelAnio = pagos.filter { cal.component(.year, from: $0.fecha) == anioSeleccionado }

        return (1...12).map { mes in
            let total = pagosDelAnio
                .filter { cal.component(.month, from: $0.fecha) == mes }
                .reduce(0) { $0 + $1.desgloseTributario.bruto }
            let esSel = (mesSeleccionado == mes)
            return DatoMesGrafico(mesNumero: mes, mesNombre: nombreMesCorto(mes), total: total, esSeleccionado: esSel)
        }
    }

    private var datosBarrasSemanales: [DatoBarraGrafico] {
        let cal = calendarioChileno

        if let sem = semanaActiva {
            // Desglose Lun..Dom dentro de la semana seleccionada
            return (0..<7).compactMap { offset in
                guard let diaInicio = cal.date(byAdding: .day, value: offset, to: inicioDeSemanaLunes(para: sem.inicio)),
                      let diaFin = cal.date(byAdding: .day, value: 1, to: diaInicio) else { return nil }
                let totalDia = pagos
                    .filter { $0.fecha >= diaInicio && $0.fecha < diaFin }
                    .reduce(0) { $0 + $1.desgloseTributario.bruto }
                let weekdayIdx = (cal.component(.weekday, from: diaInicio) - 2 + 7) % 7
                let numDia = cal.component(.day, from: diaInicio)
                return DatoBarraGrafico(
                    id: "d-\(offset)",
                    etiqueta: "\(nombresDiasSemana[weekdayIdx]) \(numDia)",
                    total: totalDia,
                    destacado: totalDia > 0
                )
            }
        }

        return semanasDisponibles.map { sem in
            let total = pagos
                .filter { $0.fecha >= sem.inicio && $0.fecha < sem.finExclusivo }
                .reduce(0) { $0 + $1.desgloseTributario.bruto }
            return DatoBarraGrafico(
                id: "w-\(sem.id)",
                etiqueta: sem.etiquetaCorta,
                total: total,
                destacado: true
            )
        }
    }

    private var pagosFiltrados: [Pago] {
        if let sem = semanaActiva {
            return pagos.filter { $0.fecha >= sem.inicio && $0.fecha < sem.finExclusivo }
        }
        let cal = calendarioChileno
        return pagos.filter { pago in
            let anio = cal.component(.year, from: pago.fecha)
            guard anio == anioSeleccionado else { return false }
            if mesSeleccionado == 0 { return true }
            return cal.component(.month, from: pago.fecha) == mesSeleccionado
        }
    }

    private var totalLiquido: Int {
        pagosFiltrados.reduce(0) { $0 + $1.desgloseTributario.liquido }
    }

    private var totalRetencion: Int {
        pagosFiltrados.reduce(0) { $0 + $1.desgloseTributario.retencion }
    }

    private var totalBruto: Int {
        pagosFiltrados.reduce(0) { $0 + $1.desgloseTributario.bruto }
    }

    private var boletasTimbradasCount: Int {
        pagosFiltrados.filter { $0.boletaEmitida }.count
    }

    private var promedioPorSesion: Int {
        pagosFiltrados.isEmpty ? 0 : totalBruto / pagosFiltrados.count
    }

    private var promedioLiquidoPorSesion: Int {
        pagosFiltrados.isEmpty ? 0 : totalLiquido / pagosFiltrados.count
    }

    private var promedioSemanalPeriodo: Int {
        let numSemanas = max(1, semanasDisponibles.count)
        return totalBruto / numSemanas
    }

    // MARK: - Cálculo de Montos Pendientes de Pago
    private var datosPendientesPago: (realizadasMonto: Int, realizadasCount: Int, agendadasMonto: Int, agendadasCount: Int, porPaciente: [ResumenPendientePaciente]) {
        let idsPagados = Set(pagos.compactMap { $0.citaID })
        let mapaPacientes = Dictionary(pacientes.map { ($0.id, $0) }, uniquingKeysWith: { actual, _ in actual })

        let pendientes = citas.filter { cita in
            let esDeuda = cita.habilitaCobroYBoleta
            let esFuturo = cita.estado == .agendada && cita.fecha >= Date()
            return (esDeuda || esFuturo) && !idsPagados.contains(cita.id)
        }

        var realizadasMonto = 0
        var realizadasCount = 0
        var agendadasMonto = 0
        var agendadasCount = 0

        struct AcumuladorPaciente {
            var nombre: String
            var realizadasCount = 0
            var realizadasMonto = 0
            var agendadasCount = 0
            var agendadasMonto = 0
        }
        var agrupado: [UUID: AcumuladorPaciente] = [:]

        for cita in pendientes {
            let pac = mapaPacientes[cita.pacienteID]
            let valor = pac?.valorSesion ?? 35000
            var item = agrupado[cita.pacienteID] ?? AcumuladorPaciente(nombre: pac?.nombre ?? cita.nombrePaciente)

            if cita.habilitaCobroYBoleta {
                realizadasCount += 1
                realizadasMonto += valor
                item.realizadasCount += 1
                item.realizadasMonto += valor
            } else {
                agendadasCount += 1
                agendadasMonto += valor
                item.agendadasCount += 1
                item.agendadasMonto += valor
            }
            agrupado[cita.pacienteID] = item
        }

        let listaPacientes = agrupado.map { key, v in
            ResumenPendientePaciente(
                id: key,
                nombre: v.nombre,
                cantidadRealizadas: v.realizadasCount,
                montoRealizadas: v.realizadasMonto,
                cantidadAgendadas: v.agendadasCount,
                montoAgendadas: v.agendadasMonto
            )
        }.sorted {
            if $0.montoRealizadas != $1.montoRealizadas {
                return $0.montoRealizadas > $1.montoRealizadas
            }
            return $0.totalPendiente > $1.totalPendiente
        }

        return (realizadasMonto, realizadasCount, agendadasMonto, agendadasCount, listaPacientes)
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                selectorGranularidad
                filtrosPeriodo
            }
            .padding(.top, 4)
            .padding(.bottom, 10)
            .background(TemaSalud.fondoSuave)
            .overlay(Divider(), alignment: .bottom)

            ScrollView {
                VStack(spacing: 14) {
                    tarjetaPeriodoYExportacion
                    tarjetaKPIsSuperiores
                    tarjetaGraficoPrincipal
                    bloqueIndicadoresDecision
                    bloqueAnaliticaAvanzada
                }
                .padding(.vertical)
            }
        }
        .sheet(item: $reporteAnaliticaModal) { contexto in
            ExportarReporteAnaliticasView(contexto: contexto)
        }
        .sheet(isPresented: $mostrarPaywall) {
            PantallaPaywallView()
        }
        .sheet(isPresented: $mostrarAjusteCapacidad) {
            ModalCapacidadHorariaAnalitica(metaHorasSemanales: $metaHorasSemanales)
        }
        .sheet(isPresented: $mostrarConfigBookingAnalitica) {
            NavigationStack {
                SincroniaBookingConfigView()
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Cerrar") { mostrarConfigBookingAnalitica = false }
                        }
                    }
            }
        }
    }

    private var selectorGranularidad: some View {
        Picker("Vista Temporal", selection: $granularidad) {
            ForEach(GranularidadAnalitica.allCases) { opcion in
                Text(opcion.rawValue)
                    .tag(opcion)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal)
    }

    private var filtrosPeriodo: some View {
        VStack(spacing: 8) {
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10)
                ],
                spacing: 10
            ) {
                Menu {
                    ForEach(aniosDisponibles, id: \.self) { anio in
                        Button {
                            anioSeleccionado = anio
                        } label: {
                            if anioSeleccionado == anio {
                                Label(String(anio), systemImage: "checkmark")
                            } else {
                                Text(String(anio))
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "calendar")
                            .foregroundStyle(TemaSalud.primario)
                        Text("Año: \(String(anioSeleccionado))")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.76)
                        Spacer(minLength: 4)
                        Image(systemName: "chevron.down")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, minHeight: 46, maxHeight: 46, alignment: .leading)
                    .background(TemaSalud.tarjeta)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .frame(maxWidth: .infinity)
                .buttonStyle(.plain)

                Menu {
                    Button {
                        mesSeleccionado = 0
                    } label: {
                        if mesSeleccionado == 0 {
                            Label("Todo el Año", systemImage: "checkmark")
                        } else {
                            Text("Todo el Año")
                        }
                    }
                    ForEach(1...12, id: \.self) { m in
                        Button {
                            mesSeleccionado = m
                        } label: {
                            if mesSeleccionado == m {
                                Label(nombreMesCompleto(m), systemImage: "checkmark")
                            } else {
                                Text(nombreMesCompleto(m))
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "calendar.day.timeline.left")
                            .foregroundStyle(TemaSalud.indigo)
                        Text("Mes: \(mesSeleccionado == 0 ? "Todo el Año" : nombreMesCompleto(mesSeleccionado))")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.76)
                        Spacer(minLength: 4)
                        Image(systemName: "chevron.down")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, minHeight: 46, maxHeight: 46, alignment: .leading)
                    .background(TemaSalud.tarjeta)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .frame(maxWidth: .infinity)
                .buttonStyle(.plain)
            }

            if granularidad == .porSemana {
                Menu {
                    Button {
                        semanaSeleccionada = 0
                    } label: {
                        if semanaSeleccionada == 0 {
                            Label("Todas las semanas", systemImage: "checkmark")
                        } else {
                            Text("Todas las semanas")
                        }
                    }
                    ForEach(semanasDisponibles) { sem in
                        Button {
                            semanaSeleccionada = sem.id
                        } label: {
                            if semanaSeleccionada == sem.id {
                                Label(sem.etiqueta, systemImage: "checkmark")
                            } else {
                                Text(sem.etiqueta)
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "calendar.badge.clock")
                            .foregroundStyle(TemaSalud.indigo)
                        Text("Semana: \(semanaActiva?.etiqueta ?? "Todas las semanas")")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Spacer(minLength: 4)
                        Image(systemName: "chevron.down")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, minHeight: 46, maxHeight: 46, alignment: .leading)
                    .background(TemaSalud.indigo.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .frame(maxWidth: .infinity)
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal)
        .onChange(of: anioSeleccionado) { _, _ in
            semanaSeleccionada = 0
        }
        .onChange(of: mesSeleccionado) { _, _ in
            semanaSeleccionada = 0
        }
    }

    private var tarjetaPeriodoYExportacion: some View {
        VStack(alignment: .leading, spacing: 10) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    infoPeriodoAnalitica
                    Spacer(minLength: 6)
                    botonExportarReporte
                }
                VStack(alignment: .leading, spacing: 10) {
                    infoPeriodoAnalitica
                    botonExportarReporte
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .padding(.horizontal)
    }

    private var infoPeriodoAnalitica: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(tituloPeriodoAnalitica)
                .font(.subheadline.bold())
                .foregroundStyle(.primary)
            Text("\(pagosFiltrados.count) cobro(s) • \(resumenClinico.sesionesRealizadas) realizadas • Total \(formatearPesos(totalBruto))")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var botonExportarReporte: some View {
        Button {
            reporteAnaliticaModal = contextoReporteAnalitica
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "square.and.arrow.up")
                Text("Exportar reporte")
            }
            .font(.footnote.bold())
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(TemaSalud.primario)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.borderless)
    }

    private var tarjetaKPIsSuperiores: some View {
        let clin = resumenClinico
        let totalBrutoKpi = totalLiquido + totalRetencion
        let pctLiq = totalBrutoKpi > 0
            ? String(format: "%.1f", (Double(totalLiquido) / Double(totalBrutoKpi)) * 100.0).replacingOccurrences(of: ".", with: ",")
            : "100,0"

        return SincroniaSeccionCard {
            HStack {
                Text(tituloKpiTotalIngresos)
                    .font(.headline)
                Spacer()
                SincroniaPillBadge(
                    texto: "\(pagosFiltrados.count) cobro(s)",
                    color: TemaSalud.primario
                )
            }

            Text(formatearPesos(totalBruto))
                .font(.title.bold())
                .foregroundStyle(.primary)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10)
                ],
                spacing: 10
            ) {
                celdaKPIIntermedio(
                    titulo: "Ingresos líquidos",
                    valor: formatearPesos(totalLiquido),
                    subtitulo: "\(pctLiq)% líquido SII",
                    icono: "banknote.fill",
                    color: TemaSalud.exito
                )
                celdaKPIIntermedio(
                    titulo: "Retención SII",
                    valor: formatearPesos(totalRetencion),
                    subtitulo: "\(boletasTimbradasCount)/\(pagosFiltrados.count) boletas timbradas",
                    icono: "building.columns.fill",
                    color: TemaSalud.advertencia
                )
                celdaKPIIntermedio(
                    titulo: "Sesiones realizadas",
                    valor: "\(clin.sesionesRealizadas)",
                    subtitulo: "\(AnaliticaClinicaCalculator.formatearHoras(clin.horasRealizadas)) hrs atendidas",
                    icono: "checkmark.seal.fill",
                    color: TemaSalud.exito
                )
                celdaKPIIntermedio(
                    titulo: "Ocupación clínica",
                    valor: AnaliticaClinicaCalculator.formatearPorcentaje(clin.ocupacionEfectivaPct),
                    subtitulo: clin.esPeriodoFuturoSinRealizadas
                        ? "\(AnaliticaClinicaCalculator.formatearHoras(clin.horasAgendadas)) h reservadas"
                        : "\(AnaliticaClinicaCalculator.formatearHoras(clin.horasRealizadas)) h de \(AnaliticaClinicaCalculator.formatearHoras(clin.horasDisponiblesHastaHoy)) h",
                    icono: "gauge.with.needle.fill",
                    color: TemaSalud.primario
                )
            }
        }
        .padding(.horizontal)
    }

    private var bloqueIndicadoresDecision: some View {
        let clin = resumenClinico

        return VStack(spacing: 12) {
            // 1. Puntos de atención (minimizado por defecto)
            if !clin.insights.isEmpty {
                SincroniaSeccionCard {
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            mostrarPuntosAtencion.toggle()
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "bell.badge.fill")
                                .foregroundStyle(TemaSalud.advertencia)
                            Text("Puntos de atención (\(clin.insights.count))")
                                .font(.headline)
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: mostrarPuntosAtencion ? "chevron.up" : "chevron.down")
                                .font(.subheadline.bold())
                                .foregroundStyle(.secondary)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if mostrarPuntosAtencion {
                        VStack(spacing: 8) {
                            ForEach(clin.insights) { insight in
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(alignment: .top, spacing: 10) {
                                        Image(systemName: insight.icono)
                                            .font(.subheadline.bold())
                                            .foregroundStyle(insight.color)
                                            .padding(.top, 2)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(insight.titulo)
                                                .font(.subheadline.bold())
                                                .foregroundStyle(.primary)
                                            Text(insight.detalle)
                                                .font(.footnote)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    if let accion = insight.accion, let etiqueta = insight.etiquetaAccion {
                                        Button {
                                            switch accion {
                                            case .regularizarCitasPasadas:
                                                alRegularizarPasadas()
                                            case .verPorCobrar:
                                                alAbrirPorCobrar()
                                            case .configurarAgenda, .compartirBooking:
                                                mostrarConfigBookingAnalitica = true
                                            }
                                        } label: {
                                            Text(etiqueta)
                                                .font(.footnote.bold())
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 8)
                                                .background(insight.color)
                                                .foregroundStyle(.white)
                                                .clipShape(Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(11)
                                .background(insight.color.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                            }
                        }
                        .padding(.top, 6)
                    }
                }
            }

            // 2. Rendimiento y Capacidad Clínica (minimizado por defecto)
            SincroniaSeccionCard {
                Button {
                    withAnimation(.snappy(duration: 0.2)) {
                        mostrarRendimiento.toggle()
                    }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "chart.bar.doc.horizontal.fill")
                            .foregroundStyle(TemaSalud.primario)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Rendimiento y Capacidad Clínica")
                                .font(.headline)
                                .foregroundStyle(.primary)
                            if !mostrarRendimiento {
                                Text("Ocupación \(AnaliticaClinicaCalculator.formatearPorcentaje(clin.ocupacionEfectivaPct)) • Promedio \(formatearPesos(clin.promedioBrutoPorCobro))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Image(systemName: mostrarRendimiento ? "chevron.up" : "chevron.down")
                            .font(.subheadline.bold())
                            .foregroundStyle(.secondary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if mostrarRendimiento {
                    VStack(spacing: 10) {
                        HStack {
                            Spacer()
                            Button {
                                mostrarAjusteCapacidad = true
                            } label: {
                                Label("Ajustar capacidad semanal", systemImage: "slider.horizontal.3")
                                    .font(.footnote.bold())
                                    .foregroundStyle(TemaSalud.primario)
                            }
                            .buttonStyle(.plain)
                        }

                        // Tasa de Ocupación con barra visual clara
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(clin.esPeriodoFuturoSinRealizadas ? "Ocupación reservada" : "Tasa de ocupación disponible")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text(AnaliticaClinicaCalculator.formatearPorcentaje(clin.ocupacionEfectivaPct))
                                    .font(.title3.bold())
                                    .foregroundStyle(TemaSalud.primario)
                            }

                            ProgressView(value: min(max(clin.ocupacionEfectivaPct / 100.0, 0), 1.0))
                                .tint(clin.ocupacionEfectivaPct >= 85 ? TemaSalud.exito : TemaSalud.primario)

                            Text(
                                clin.esPeriodoFuturoSinRealizadas
                                    ? "\(AnaliticaClinicaCalculator.formatearHoras(clin.horasAgendadas)) h reservadas de \(AnaliticaClinicaCalculator.formatearHoras(clin.horasDisponiblesPeriodoTotal)) h disponibles • \(clin.fuenteHoras.descripcionCorta)"
                                    : "\(AnaliticaClinicaCalculator.formatearHoras(clin.horasRealizadas)) h realizadas de \(AnaliticaClinicaCalculator.formatearHoras(clin.horasDisponiblesHastaHoy)) h disponibles hasta hoy • \(clin.fuenteHoras.descripcionCorta)"
                            )
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        }
                        .padding(10)
                        .background(TemaSalud.fondoSuave)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                        ViewThatFits(in: .horizontal) {
                            Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                                GridRow {
                                    celdaKPIIntermedio(
                                        titulo: "Promedio / Sesión",
                                        valor: formatearPesos(clin.promedioBrutoPorCobro),
                                        subtitulo: "Líquido: \(formatearPesos(clin.promedioLiquidoPorCobro))",
                                        icono: "chart.line.uptrend.xyaxis",
                                        color: TemaSalud.indigo
                                    )
                                    celdaKPIIntermedio(
                                        titulo: "Sesiones Realizadas",
                                        valor: "\(clin.sesionesRealizadas)",
                                        subtitulo: "\(AnaliticaClinicaCalculator.formatearHoras(clin.horasRealizadas)) hrs atendidas",
                                        icono: "checkmark.seal.fill",
                                        color: TemaSalud.exito
                                    )
                                }
                                GridRow {
                                    celdaKPIIntermedio(
                                        titulo: "Cancelación / Inasist.",
                                        valor: AnaliticaClinicaCalculator.formatearPorcentaje(clin.tasaCancelacionPct),
                                        subtitulo: "\(clin.sesionesCanceladas + clin.sesionesInasistencia) de \(clin.sesionesRealizadas + clin.sesionesInasistencia + clin.sesionesCanceladas) cerradas",
                                        icono: "person.fill.xmark",
                                        color: clin.tasaCancelacionPct >= 15 ? TemaSalud.alerta : TemaSalud.advertencia
                                    )
                                    celdaKPIIntermedio(
                                        titulo: "Agenda comprometida",
                                        valor: "\(clin.sesionesAgendadas) próximas",
                                        subtitulo: "\(AnaliticaClinicaCalculator.formatearHoras(clin.horasAgendadas)) h • \(AnaliticaClinicaCalculator.formatearPorcentaje(clin.ocupacionComprometidaPct))",
                                        icono: "calendar.badge.clock",
                                        color: TemaSalud.primario
                                    )
                                }
                            }

                            VStack(spacing: 10) {
                                celdaKPIIntermedio(
                                    titulo: "Promedio / Sesión",
                                    valor: formatearPesos(clin.promedioBrutoPorCobro),
                                    subtitulo: "Líquido: \(formatearPesos(clin.promedioLiquidoPorCobro))",
                                    icono: "chart.line.uptrend.xyaxis",
                                    color: TemaSalud.indigo
                                )
                                celdaKPIIntermedio(
                                    titulo: "Sesiones Realizadas",
                                    valor: "\(clin.sesionesRealizadas)",
                                    subtitulo: "\(AnaliticaClinicaCalculator.formatearHoras(clin.horasRealizadas)) hrs atendidas",
                                    icono: "checkmark.seal.fill",
                                    color: TemaSalud.exito
                                )
                                celdaKPIIntermedio(
                                    titulo: "Cancelación / Inasist.",
                                    valor: AnaliticaClinicaCalculator.formatearPorcentaje(clin.tasaCancelacionPct),
                                    subtitulo: "\(clin.sesionesCanceladas + clin.sesionesInasistencia) de \(clin.sesionesRealizadas + clin.sesionesInasistencia + clin.sesionesCanceladas) cerradas",
                                    icono: "person.fill.xmark",
                                    color: clin.tasaCancelacionPct >= 15 ? TemaSalud.alerta : TemaSalud.advertencia
                                )
                                celdaKPIIntermedio(
                                    titulo: "Agenda comprometida",
                                    valor: "\(clin.sesionesAgendadas) próximas",
                                    subtitulo: "\(AnaliticaClinicaCalculator.formatearHoras(clin.horasAgendadas)) h • \(AnaliticaClinicaCalculator.formatearPorcentaje(clin.ocupacionComprometidaPct))",
                                    icono: "calendar.badge.clock",
                                    color: TemaSalud.primario
                                )
                            }
                        }
                    }
                    .padding(.top, 6)
                }
            }
        }
        .padding(.horizontal)
    }

    private func celdaKPIIntermedio(
        titulo: String,
        valor: String,
        subtitulo: String,
        icono: String,
        color: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 5) {
                Image(systemName: icono)
                    .font(.footnote.bold())
                    .foregroundStyle(color)
                    .padding(.top, 1)
                Text(titulo)
                    .font(.footnote.bold())
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }
            Spacer(minLength: 2)
            Text(valor)
                .font(.title3.bold())
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(subtitulo)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .padding(11)
        .frame(maxWidth: .infinity, minHeight: 104, maxHeight: .infinity, alignment: .topLeading)
        .background(TemaSalud.fondoSuave)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var tarjetaGraficoPrincipal: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(tituloGrafico)
                    .font(.headline)
                Spacer()
                if granularidad == .porSemana && semanaActiva != nil {
                    Button("Ver todas") {
                        semanaSeleccionada = 0
                    }
                    .font(.caption.bold())
                    .foregroundStyle(TemaSalud.indigo)
                }
            }

            if granularidad == .porMes {
                Chart(datosPorMesAnual) { d in
                    BarMark(x: .value("Mes", d.mesNombre), y: .value("Ingresos", d.total))
                        .foregroundStyle(
                            mesSeleccionado == 0
                                ? AnyShapeStyle(TemaSalud.gradienteSalud)
                                : (d.esSeleccionado ? AnyShapeStyle(TemaSalud.primario) : AnyShapeStyle(TemaSalud.primario.opacity(0.24)))
                        )
                        .cornerRadius(6)
                        .annotation(position: .top) {
                            if d.total > 0 {
                                Text(formatearPesosCompacto(d.total))
                                    .font(.caption2.bold())
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.72)
                                    .foregroundStyle(d.esSeleccionado ? TemaSalud.primario : .secondary)
                            }
                        }
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { valor in
                        if let intVal = valor.as(Int.self) {
                            AxisValueLabel { Text(formatearPesosCompacto(intVal)).font(.caption2) }
                        }
                    }
                }
                .frame(height: 230)
            } else {
                graficoSemanal
            }
        }
        .padding()
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .padding(.horizontal)
    }

    private var bloqueAnaliticaAvanzada: some View {
        VStack(spacing: 14) {
            seccionMontosPendientes
            desgloseModalidades
        }
    }

    @ViewBuilder
    private var graficoSemanal: some View {
        let datos = datosBarrasSemanales
        if mesSeleccionado == 0 && semanaActiva == nil {
            Chart(datos) { d in
                BarMark(x: .value("Semana", d.etiqueta), y: .value("Ingresos", d.total))
                    .foregroundStyle(TemaSalud.gradientePro)
                    .cornerRadius(6)
                    .annotation(position: .top) {
                        if d.total > 0 {
                            Text(formatearPesosCompacto(d.total))
                                .font(.caption2.bold())
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)
                                .foregroundStyle(TemaSalud.indigo)
                        }
                    }
            }
            .chartScrollableAxes(.horizontal)
            .chartXVisibleDomain(length: 10)
            .chartYAxis {
                AxisMarks(position: .leading) { valor in
                    if let intVal = valor.as(Int.self) {
                        AxisValueLabel { Text(formatearPesosCompacto(intVal)).font(.caption2) }
                    }
                }
            }
            .frame(height: 230)
        } else {
            Chart(datos) { d in
                BarMark(x: .value("Periodo", d.etiqueta), y: .value("Ingresos", d.total))
                    .foregroundStyle(TemaSalud.gradientePro)
                    .cornerRadius(6)
                    .annotation(position: .top) {
                        if d.total > 0 {
                            Text(formatearPesosCompacto(d.total))
                                .font(.caption2.bold())
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                                .foregroundStyle(TemaSalud.indigo)
                        }
                    }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { valor in
                    if let intVal = valor.as(Int.self) {
                        AxisValueLabel { Text(formatearPesosCompacto(intVal)).font(.caption2) }
                    }
                }
            }
            .frame(height: 230)
        }

        if semanaActiva == nil && !semanasDisponibles.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(semanasDisponibles) { sem in
                        Button {
                            semanaSeleccionada = sem.id
                        } label: {
                            Text(sem.etiqueta)
                                .font(.caption2.weight(.medium))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(TemaSalud.indigo.opacity(0.10))
                                .foregroundStyle(TemaSalud.indigo)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var tituloKpiTotalIngresos: String {
        if let sem = semanaActiva {
            return "Total Ingresos \(sem.etiquetaCorta)"
        }
        return mesSeleccionado == 0 ? "Total Ingresos \(anioSeleccionado)" : "Total Ingresos \(nombreMesCompleto(mesSeleccionado))"
    }

    private var tituloKpiLiquido: String {
        if let sem = semanaActiva {
            return "Líquido \(sem.etiquetaCorta)"
        }
        return mesSeleccionado == 0 ? "Líquido \(anioSeleccionado)" : "Líquido \(nombreMesCompleto(mesSeleccionado))"
    }

    private var tituloKpiPromedio: String {
        if granularidad == .porSemana && semanaActiva == nil {
            return "Promedio Semanal"
        }
        return mesSeleccionado == 0 && granularidad == .porMes ? "Promedio Mensual" : "Promedio por Sesión"
    }

    private var valorKpiPromedio: Int {
        if granularidad == .porSemana && semanaActiva == nil {
            return promedioSemanalPeriodo
        }
        return (mesSeleccionado == 0 && granularidad == .porMes) ? (totalBruto / 12) : promedioPorSesion
    }

    private var subtituloKpiPromedio: String {
        if granularidad == .porSemana && semanaActiva == nil {
            let numSem = max(1, semanasDisponibles.count)
            return "Base \(numSem) sem • Líq: \(formatearPesos(totalLiquido / numSem))"
        }
        if mesSeleccionado == 0 && granularidad == .porMes {
            return "Base 12m • Líq: \(formatearPesos(totalLiquido / 12))"
        }
        return "Líquido prom.: \(formatearPesos(promedioLiquidoPorSesion))"
    }

    private var tituloGrafico: String {
        if granularidad == .porMes {
            return mesSeleccionado == 0
                ? "Ingresos Mensuales \(anioSeleccionado)"
                : "Comparativa Anual (Mes: \(nombreMesCorto(mesSeleccionado)))"
        }
        if let sem = semanaActiva {
            return "Detalle Diario: \(sem.etiqueta)"
        }
        return mesSeleccionado == 0
            ? "Ingresos por Semana (\(anioSeleccionado))"
            : "Ingresos por Semana (\(nombreMesCompleto(mesSeleccionado)))"
    }

    private var seccionMontosPendientes: some View {
        let datos = datosPendientesPago
        let totalGeneral = datos.realizadasMonto + datos.agendadasMonto

        return VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Deudas vs Ingresos Proyectados")
                        .font(.headline)
                    Text("Separación estricta entre sesiones realizadas impagas y agendadas futuras")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 4)
                Text(formatearPesos(totalGeneral))
                    .font(.subheadline.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background((datos.realizadasMonto > 0 ? TemaSalud.advertencia : (totalGeneral > 0 ? TemaSalud.primario : TemaSalud.exito)).opacity(0.14))
                    .foregroundStyle(datos.realizadasMonto > 0 ? TemaSalud.advertencia : (totalGeneral > 0 ? TemaSalud.primario : TemaSalud.exito))
                    .clipShape(Capsule())
                    .fixedSize(horizontal: true, vertical: false)
            }

            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 5) {
                        Image(systemName: "exclamationmark.circle.fill")
                            .foregroundStyle(TemaSalud.advertencia)
                        Text("Deuda Efectiva")
                            .font(.footnote.bold())
                            .foregroundStyle(.secondary)
                    }
                    Text(formatearPesos(datos.realizadasMonto))
                        .font(.headline.bold())
                        .foregroundStyle(datos.realizadasMonto > 0 ? TemaSalud.advertencia : TemaSalud.exito)
                        .minimumScaleFactor(0.8)
                    Text("\(datos.realizadasCount) realizadas impagas")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 74, alignment: .leading)
                .padding(10)
                .background(TemaSalud.advertencia.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 5) {
                        Image(systemName: "calendar.badge.clock")
                            .foregroundStyle(TemaSalud.primario)
                        Text("Proyectado")
                            .font(.footnote.bold())
                            .foregroundStyle(.secondary)
                    }
                    Text(formatearPesos(datos.agendadasMonto))
                        .font(.headline.bold())
                        .foregroundStyle(datos.agendadasMonto > 0 ? TemaSalud.primario : .primary)
                        .minimumScaleFactor(0.8)
                    Text("\(datos.agendadasCount) agendadas futuras")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 74, alignment: .leading)
                .padding(10)
                .background(TemaSalud.primario.opacity(0.09))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            if datos.porPaciente.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(TemaSalud.exito)
                    Text("No hay cobros pendientes registrados entre tus pacientes.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 2)
            } else {
                Divider()
                Text("Detalle por Paciente (\(datos.porPaciente.count))")
                    .font(.footnote.bold())
                    .foregroundStyle(.secondary)

                VStack(spacing: 7) {
                    ForEach(datos.porPaciente) { pac in
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(pac.nombre)
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)

                                HStack(spacing: 6) {
                                    if pac.cantidadRealizadas > 0 {
                                        Text("\(pac.cantidadRealizadas) real. (\(formatearPesos(pac.montoRealizadas)))")
                                            .font(.footnote.bold())
                                            .foregroundStyle(TemaSalud.advertencia)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.8)
                                    }
                                    if pac.cantidadAgendadas > 0 {
                                        Text("\(pac.cantidadAgendadas) agend. (\(formatearPesos(pac.montoAgendadas)))")
                                            .font(.footnote)
                                            .foregroundStyle(TemaSalud.primario)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.8)
                                    }
                                }
                            }
                            Spacer(minLength: 4)
                            Text(formatearPesos(pac.totalPendiente))
                                .font(.subheadline.bold())
                                .foregroundStyle(pac.montoRealizadas > 0 ? TemaSalud.advertencia : TemaSalud.primario)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                        .padding(10)
                        .background(TemaSalud.fondoSuave)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
        }
        .padding(14)
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .padding(.horizontal)
    }

    private var tituloPeriodoAnalitica: String {
        if let sem = semanaActiva {
            return "\(sem.etiqueta) • \(anioSeleccionado)"
        }
        if mesSeleccionado == 0 {
            return "Año \(anioSeleccionado) Completo"
        }
        return "\(nombreMesCompleto(mesSeleccionado)) \(anioSeleccionado)"
    }

    private var conteoModalidadesPeriodo: (presenciales: Int, online: Int) {
        let idsCitas = Set(pagosFiltrados.compactMap { $0.citaID })
        let citasDelPeriodo = citas.filter { idsCitas.contains($0.id) }
        return (
            citasDelPeriodo.filter { $0.modalidad == .presencial }.count,
            citasDelPeriodo.filter { $0.modalidad == .online }.count
        )
    }

    private var evolucionPeriodoParaReporte: [EntradaEvolucionAnalitica] {
        let cal = calendarioChileno
        if granularidad == .porMes {
            let pagosDelAnio = pagos.filter { cal.component(.year, from: $0.fecha) == anioSeleccionado }
            return (1...12).map { mes in
                let delMes = pagosDelAnio.filter { cal.component(.month, from: $0.fecha) == mes }
                return EntradaEvolucionAnalitica(
                    etiqueta: nombreMesCompleto(mes),
                    montoLiquido: delMes.reduce(0) { $0 + $1.desgloseTributario.bruto },
                    cantidadPagos: delMes.count
                )
            }
        }

        if let sem = semanaActiva {
            let baseLunes = inicioDeSemanaLunes(para: sem.inicio)
            return (0..<7).compactMap { offset in
                guard let diaInicio = cal.date(byAdding: .day, value: offset, to: baseLunes),
                      let diaFin = cal.date(byAdding: .day, value: 1, to: diaInicio) else { return nil }
                let delDia = pagos.filter { $0.fecha >= diaInicio && $0.fecha < diaFin }
                let weekdayIdx = (cal.component(.weekday, from: diaInicio) - 2 + 7) % 7
                let numDia = cal.component(.day, from: diaInicio)
                return EntradaEvolucionAnalitica(
                    etiqueta: "\(nombresDiasSemana[weekdayIdx]) \(numDia)",
                    montoLiquido: delDia.reduce(0) { $0 + $1.desgloseTributario.bruto },
                    cantidadPagos: delDia.count
                )
            }
        }

        return semanasDisponibles.map { sem in
            let deSemana = pagos.filter { $0.fecha >= sem.inicio && $0.fecha < sem.finExclusivo }
            return EntradaEvolucionAnalitica(
                etiqueta: sem.etiqueta,
                montoLiquido: deSemana.reduce(0) { $0 + $1.desgloseTributario.bruto },
                cantidadPagos: deSemana.count
            )
        }
    }

    private var contextoReporteAnalitica: ContextoReporteAnalitica {
        let pendientes = datosPendientesPago
        let modalidades = conteoModalidadesPeriodo
        let clin = resumenClinico
        return ContextoReporteAnalitica(
            tituloPeriodo: tituloPeriodoAnalitica,
            granularidadTitulo: granularidad.rawValue,
            totalLiquido: totalLiquido,
            totalRetencion: totalRetencion,
            totalBruto: totalBruto,
            boletasEmitidas: boletasTimbradasCount,
            totalPagosPeriodo: pagosFiltrados.count,
            tituloPromedio: tituloKpiPromedio,
            valorPromedio: valorKpiPromedio,
            evolucion: evolucionPeriodoParaReporte,
            pendientes: pendientes.porPaciente.map {
                EntradaPendienteAnalitica(
                    nombrePaciente: $0.nombre,
                    sesionesRealizadas: $0.cantidadRealizadas,
                    montoRealizadas: $0.montoRealizadas,
                    sesionesAgendadas: $0.cantidadAgendadas,
                    montoAgendadas: $0.montoAgendadas
                )
            },
            montoPendienteRealizadas: pendientes.realizadasMonto,
            montoPendienteAgendadas: pendientes.agendadasMonto,
            sesionesPresenciales: modalidades.presenciales,
            sesionesOnline: modalidades.online,
            pagosPeriodo: pagosFiltrados,
            pacientes: pacientes,
            sesionesRealizadas: clin.sesionesRealizadas,
            horasRealizadas: clin.horasRealizadas,
            horasDisponibles: clin.esPeriodoFuturoSinRealizadas ? clin.horasDisponiblesPeriodoTotal : clin.horasDisponiblesHastaHoy,
            ocupacionPct: clin.ocupacionEfectivaPct,
            sesionesCanceladas: clin.sesionesCanceladas,
            tasaCancelacionPct: clin.tasaCancelacionPct,
            promedioBrutoPorSesion: clin.promedioBrutoPorCobro
        )
    }

    private var desgloseModalidades: some View {
        let conteo = conteoModalidadesPeriodo

        return VStack(alignment: .leading, spacing: 10) {
            Text("Distribución por Modalidad de Atención")
                .font(.headline)

            HStack(spacing: 12) {
                tarjetaItemModalidad(nombre: "Presencial", cantidad: conteo.presenciales, icono: "building.2.crop.circle.fill", color: TemaSalud.primario)
                tarjetaItemModalidad(nombre: "Online", cantidad: conteo.online, icono: "video.circle.fill", color: TemaSalud.indigo)
            }
        }
        .padding()
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .padding(.horizontal)
    }

    private func tarjetaItemModalidad(nombre: String, cantidad: Int, icono: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icono).font(.title3).foregroundStyle(color)
            Text("\(cantidad)").font(.headline.bold())
            Text(nombre).font(.footnote).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color.secondary.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct ModalCapacidadHorariaAnalitica: View {
    @Binding var metaHorasSemanales: Double
    @ObservedObject private var bookingCache = SincroniaBookingCache.shared
    @Environment(\.dismiss) private var dismiss

    @State private var horarioLocal: [String: [WebBookingTimeWindowDTO]] = SincroniaBookingCache.shared.localScheduleFallback
        ?? SincroniaBookingScheduleHelper.horarioEstandarSemana()

    var body: some View {
        NavigationStack {
            Form {
                if let remote = bookingCache.settings?.weeklySchedule,
                   bookingCache.minutosTotales(remote) > 0 {
                    Section("Fuente Activa: Sitio Personal de Reservas") {
                        let hrs = Double(bookingCache.minutosTotales(remote)) / 60.0
                        Text("Tu tasa de ocupación se calcula automáticamente usando tu horario semanal publicado (\(AnaliticaClinicaCalculator.formatearHoras(hrs)) h/sem), descontando los bloqueos de agenda.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)

                        NavigationLink {
                            SincroniaBookingConfigView()
                        } label: {
                            Label("Editar horario en Sitio Personal de Reservas", systemImage: "globe")
                                .font(.subheadline.bold())
                                .foregroundStyle(TemaSalud.primario)
                        }
                    }
                } else {
                    Section("Meta Semanal de Atención") {
                        Stepper(value: $metaHorasSemanales, in: 1...80, step: 1) {
                            HStack {
                                Text("Horas disponibles / sem")
                                Spacer()
                                Text("\(Int(metaHorasSemanales)) hrs")
                                    .font(.headline.bold())
                                    .foregroundStyle(TemaSalud.primario)
                            }
                        }
                        Text("Se descuenta automáticamente cualquier Bloqueo de Agenda registrado (feriados, vacaciones, ausencias).")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }

                    Section("Horario Semanal Detallado (Opcional)") {
                        Text("Si prefieres cálculo exacto por bloque diario, ajusta tus horarios abajo.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        HorarioSemanalAgendaEditor(schedule: $horarioLocal) {
                            bookingCache.guardarHorarioLocal(horarioLocal)
                        }
                        if bookingCache.minutosTotales(horarioLocal) > 0 {
                            Button("Usar solo meta manual simple", role: .destructive) {
                                bookingCache.guardarHorarioLocal([:])
                            }
                        }
                    }
                }
            }
            .navigationTitle("Capacidad Clínica")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Listo") { dismiss() }.bold()
                }
            }
        }
    }
}

// MARK: - Formulario de Registro de Pago (Asociación a Paciente y Cita)
struct FormularioPagoView: View {
    var pacientePreseleccionadoID: UUID? = nil
    var citaPreseleccionada: Cita? = nil
    
    @Query(sort: \Paciente.nombre) private var pacientes: [Paciente]
    @Query(sort: \Cita.fecha, order: .reverse) private var citas: [Cita]
    @Query private var pagos: [Pago]
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    
    @State private var pacienteID: UUID?
    @State private var citaID: UUID?
    @State private var fecha = Date()
    @State private var monto = "$35.000"
    @State private var medioPago = "Transferencia bancaria"
    @State private var observacion = ""
    @State private var enviarComprobanteCorreo = false
    @State private var error = ""
    
    init(pacientePreseleccionadoID: UUID? = nil, citaPreseleccionada: Cita? = nil) {
        self.pacientePreseleccionadoID = pacientePreseleccionadoID
        self.citaPreseleccionada = citaPreseleccionada
        _pacienteID = State(initialValue: citaPreseleccionada?.pacienteID ?? pacientePreseleccionadoID)
        _citaID = State(initialValue: citaPreseleccionada?.id)
        _fecha = State(initialValue: citaPreseleccionada?.fecha ?? Date())
    }
    
    private let mediosPagoDisponibles = [
        "Transferencia bancaria",
        "Tarjeta de Débito / Redcompra",
        "Tarjeta de Crédito",
        "Efectivo",
        "Mercado Pago / Webpay",
        "Otro"
    ]
    
    private var pacienteSeleccionado: Paciente? {
        if let cita = citaPreseleccionada {
            return pacientes.first(where: { $0.id == cita.pacienteID })
        }
        return pacientes.first(where: { $0.id == pacienteID })
    }

    private var citaSeleccionadaActual: Cita? {
        if let c = citaPreseleccionada { return c }
        guard let cid = citaID else { return nil }
        return citas.first(where: { $0.id == cid })
    }
    
    private var citasDisponiblesParaPaciente: [Cita] {
        guard let id = pacienteID else { return [] }
        let idsConPago = Set(pagos.compactMap { $0.citaID })
        return citas.filter { c in
            c.pacienteID == id && c.estado != .cancelada && (!idsConPago.contains(c.id) || c.id == citaID)
        }.sorted { $0.fecha > $1.fecha }
    }
    
    private var montoBruto: Int {
        extraerMontoPesos(monto) ?? 0
    }
    
    private var desgloseNuevoPago: (bruto: Int, retencion: Int, liquido: Int, neto: Int, iva: Int) {
        let reg = PerfilStorage.regimenActivo
        return CalculadoraHonorarios.calcularDesglose(
            desdeBruto: montoBruto,
            tipoDocumento: reg.tipoDocumentoAPI,
            tipoRetencion: reg.tipoRetencionAPI
        )
    }

    private var retencionCalculada: Int {
        desgloseNuevoPago.retencion
    }
    
    private var montoLiquidoCalculado: Int {
        desgloseNuevoPago.liquido
    }
    
    var body: some View {
        NavigationStack {
            Form {
                if pacientes.isEmpty {
                    Text("Primero debes registrar un paciente en la pestaña Pacientes.")
                } else {
                    seccionPaciente
                    seccionCita
                    seccionReceptorFiscal
                    seccionDetallePago
                    seccionDesgloseTributario
                    
                    Section("Comprobante de Pago") {
                        Toggle("Enviar comprobante por correo al registrar", isOn: $enviarComprobanteCorreo)
                        if enviarComprobanteCorreo {
                            if let p = pacienteSeleccionado, !p.receptorFiscal.correo.isEmpty {
                                Text("Se enviará comprobante a: \(p.receptorFiscal.correo)")
                                    .font(.footnote)
                                    .foregroundStyle(TemaSalud.primario)
                            } else {
                                Text("El paciente o apoderado no tiene un correo registrado en su ficha.")
                                    .font(.footnote)
                                    .foregroundStyle(TemaSalud.advertencia)
                            }
                        }
                    }
                    
                    if !error.isEmpty {
                        Text(error)
                            .foregroundStyle(TemaSalud.alerta)
                            .font(.footnote)
                    }
                    
                    Section {
                        Button {
                            guardarPago()
                        } label: {
                            Text("Registrar Pago")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(TemaSalud.primario)
                        .disabled(pacienteSeleccionado == nil)
                    }
                }
            }
            .navigationTitle("Registrar Pago")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .onAppear {
                configurarValoresIniciales()
            }
        }
    }
    
    @ViewBuilder
    private var seccionPaciente: some View {
        if let cita = citaPreseleccionada {
            Section("1. Paciente de la Sesión") {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(pacienteSeleccionado?.nombre ?? cita.nombrePaciente)
                            .font(.headline)
                        Spacer()
                        if let p = pacienteSeleccionado {
                            Text(p.esMenorDeEdad ? "👶 Menor de edad" : "👤 Mayor de edad")
                                .font(.caption2.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(p.esMenorDeEdad ? TemaSalud.advertencia.opacity(0.15) : TemaSalud.primario.opacity(0.12))
                                .foregroundStyle(p.esMenorDeEdad ? TemaSalud.advertencia : TemaSalud.primario)
                                .clipShape(Capsule())
                        }
                    }
                    
                    if let p = pacienteSeleccionado {
                        if p.esMenorDeEdad {
                            HStack(spacing: 4) {
                                Image(systemName: "person.2.fill")
                                Text("Persona a cargo / Apoderado: \(p.receptorFiscal.nombre)")
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        } else {
                            HStack(spacing: 4) {
                                Image(systemName: "person.text.rectangle")
                                Text("RUT: \(p.rut.isEmpty ? "Sin RUT registrado" : p.rut)")
                            }
                            .font(.caption)
                            .foregroundStyle(p.rut.isEmpty ? TemaSalud.advertencia : .secondary)
                        }
                    }
                }
                .padding(.vertical, 2)
            }
        } else {
            Section("1. Paciente") {
                Picker("Paciente", selection: $pacienteID) {
                    Text("Seleccionar paciente...").tag(UUID?.none)
                    ForEach(pacientes.filter { $0.esActivo }) { paciente in
                        Text(paciente.esMenorDeEdad ? "\(paciente.nombre) (👶 Menor)" : paciente.nombre).tag(Optional(paciente.id))
                    }
                }
                    .onChange(of: pacienteID) { _, nuevoID in
                        if let p = pacientes.first(where: { $0.id == nuevoID }) {
                            monto = formatearPesos(p.valorSesion)
                            let citaSugerida = citasDisponiblesParaPaciente.first
                            citaID = citaSugerida?.id
                            if let fechaCita = citaSugerida?.fecha {
                                fecha = fechaCita
                            }
                        } else {
                            citaID = nil
                        }
                    }
            }
        }
    }
    
    @ViewBuilder
    private var seccionCita: some View {
        if let cita = citaPreseleccionada {
            Section("2. Cita / Sesión Agendada") {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        let fechaTexto = formatearFechaEspanol(cita.fecha)
                        let horaTexto = formatearHoraEspanol(cita.fecha)
                        Text("\(fechaTexto) • \(horaTexto)")
                            .font(.subheadline.bold())
                        Spacer()
                        badgeEstadoCita(cita.estado)
                    }
                    Text("Modalidad: \(cita.modalidad.rawValue.capitalized) • Duración: \(cita.duracion) min")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)
            }
        } else {
            Section("2. Cita / Sesión Asociada (Requisito SII)") {
                if citasDisponiblesParaPaciente.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Este paciente no tiene citas pendientes en la agenda.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("Para emitir boleta de honorarios en el SII, el pago debe estar asociado a una sesión de la agenda.")
                            .font(.caption)
                            .foregroundStyle(TemaSalud.advertencia)
                    }
                    .padding(.vertical, 4)
                } else {
                    Picker("Seleccionar Sesión", selection: $citaID) {
                        Text("Seleccionar sesión...").tag(UUID?.none)
                        ForEach(citasDisponiblesParaPaciente) { c in
                            let f = formatearFechaEspanol(c.fecha)
                            let h = formatearHoraEspanol(c.fecha)
                            Text("\(f) - \(h) • \(c.estado.rawValue)")
                                .tag(Optional(c.id))
                        }
                    }
                    .onChange(of: citaID) { _, nuevaCitaID in
                        if let cID = nuevaCitaID, let c = citas.first(where: { $0.id == cID }) {
                            fecha = c.fecha
                        }
                    }
                }
            }
        }
    }
    
    private var seccionReceptorFiscal: some View {
        Section("Receptor Fiscal de la Boleta SII") {
            if let p = pacienteSeleccionado {
                let receptor = p.receptorFiscal
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Image(systemName: p.esMenorDeEdad ? "person.2.fill" : "person.crop.circle.badge.checkmark")
                            .foregroundStyle(p.esMenorDeEdad ? TemaSalud.secundario : TemaSalud.primario)
                        Text(p.esMenorDeEdad ? "Emisión legal a nombre del Apoderado/a" : "Emisión a nombre del Paciente")
                            .font(.caption.bold())
                    }
                    Text("• Nombre: \(receptor.nombre)")
                        .font(.caption)
                    Text("• RUT: \(receptor.rut.isEmpty ? (PerfilStorage.regimenActivo.esEBoleta ? "No informado (opcional e-Boleta)" : "Sin RUT registrado") : receptor.rut)")
                        .font(.caption)
                        .foregroundStyle(receptor.rut.isEmpty && !PerfilStorage.regimenActivo.esEBoleta ? TemaSalud.alerta : .primary)
                    Text("• Correo de destino: \(receptor.correo.isEmpty ? "Sin correo registrado" : receptor.correo)")
                        .font(.caption)
                    if p.esMenorDeEdad {
                        Text("• Paciente atendido registrado en la boleta: \(p.nombre)")
                            .font(.caption.italic())
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 2)
            } else {
                Text("Selecciona un paciente para previsualizar los datos tributarios de emisión.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
    
    private var seccionDetallePago: some View {
        Section("Detalle del Pago") {
            DatePicker("Fecha del pago", selection: $fecha, displayedComponents: [.date, .hourAndMinute])
            if citaSeleccionadaActual != nil {
                Text("Se asignó por defecto la fecha de la sesión para reflejarse en ese mes dentro de Analítica.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            
            HStack {
                Text("Monto cobrado al paciente")
                Spacer()
                TextField("$35.000", text: $monto)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .font(.headline.monospacedDigit())
                    .onChange(of: monto) { _, nuevo in
                        let formateado = formatearTextoPesosInput(nuevo)
                        if formateado != nuevo {
                            monto = formateado
                        }
                    }
            }
            
            Picker("Medio de pago", selection: $medioPago) {
                ForEach(mediosPagoDisponibles, id: \.self) { medio in
                    Text(medio).tag(medio)
                }
            }
            
            TextField("Observación (opcional)", text: $observacion, axis: .vertical)
        }
    }
    
    private var seccionDesgloseTributario: some View {
        let reg = PerfilStorage.regimenActivo
        let calc = desgloseNuevoPago
        return Section("Desglose Tributario (\(reg.titulo))") {
            VStack(alignment: .leading, spacing: 6) {
                if reg == .eboletaAfecta {
                    HStack {
                        Text("Monto Neto:")
                        Spacer()
                        Text(formatearPesos(calc.neto))
                    }
                    HStack {
                        Text("IVA (19% incluido):")
                        Spacer()
                        Text(formatearPesos(calc.iva)).foregroundStyle(TemaSalud.advertencia)
                    }
                    Divider()
                    HStack {
                        Text("Total e-Boleta:")
                        Spacer()
                        Text(formatearPesos(calc.bruto)).bold().foregroundStyle(TemaSalud.primario)
                    }
                } else if reg == .eboletaExenta {
                    HStack {
                        Text("Monto Exento de IVA:")
                        Spacer()
                        Text(formatearPesos(calc.bruto)).bold().foregroundStyle(TemaSalud.primario)
                    }
                    HStack {
                        Text("IVA (Exento):")
                        Spacer()
                        Text("$0").foregroundStyle(.secondary)
                    }
                } else {
                    HStack {
                        Text("Total Honorarios (Boleta / Bruto):")
                        Spacer()
                        Text(formatearPesos(calc.bruto)).bold().foregroundStyle(TemaSalud.primario)
                    }
                    HStack {
                        Text(reg == .sinRetencion ? "Retención SII (0% · Sociedad):" : "Retención SII legal (15,25%):")
                        Spacer()
                        Text(reg == .sinRetencion ? "$0" : "-\(formatearPesos(calc.retencion))")
                            .foregroundStyle(reg == .sinRetencion ? .secondary : TemaSalud.advertencia)
                    }
                    Divider()
                    HStack {
                        Text("Líquido percibido:")
                        Spacer()
                        Text(formatearPesos(calc.liquido)).bold()
                    }
                }
            }
            .font(.footnote)
            .padding(.vertical, 2)
            
            if let citaSel = citaSeleccionadaActual {
                if citaSel.estado == .realizada {
                    Label("Sesión realizada: al registrar este pago, se habilitará inmediatamente la emisión de la Boleta SII y su envío por correo.", systemImage: "checkmark.circle.fill")
                        .font(.footnote)
                        .foregroundStyle(TemaSalud.exito)
                } else {
                    Label("Sesión aún \(citaSel.estado.rawValue.lowercased()): registrar el pago NO marcará la sesión como Realizada. La Boleta SII se habilitará al marcarla Realizada.", systemImage: "clock.badge.checkmark.fill")
                        .font(.footnote)
                        .foregroundStyle(TemaSalud.primario)
                }
            } else {
                Label("Sin cita seleccionada: el pago quedará registrado pero no podrás timbrar la boleta en el SII.", systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote)
                    .foregroundStyle(TemaSalud.advertencia)
            }
        }
    }
    
    private func configurarValoresIniciales() {
        if let c = citaPreseleccionada {
            pacienteID = c.pacienteID
            citaID = c.id
            fecha = c.fecha
            if let p = pacientes.first(where: { $0.id == c.pacienteID }) {
                monto = formatearPesos(p.valorSesion)
            }
        } else if let pID = pacientePreseleccionadoID, let p = pacientes.first(where: { $0.id == pID }) {
            pacienteID = pID
            monto = formatearPesos(p.valorSesion)
            let citaSugerida = citasDisponiblesParaPaciente.first
            citaID = citaSugerida?.id
            if let fechaCita = citaSugerida?.fecha {
                fecha = fechaCita
            }
        }
    }

    private func guardarPago() {
        guard let pID = pacienteID, let paciente = pacientes.first(where: { $0.id == pID }) else {
            error = "Selecciona un paciente."
            return
        }
        let cantidad = extraerMontoPesos(monto) ?? 0
        guard cantidad > 0 else {
            error = "El monto debe ser mayor a cero."
            return
        }
        
        let reg = PerfilStorage.regimenActivo
        let brutoCalculado = cantidad
        let desgloseCalc = CalculadoraHonorarios.calcularDesglose(
            desdeBruto: cantidad,
            tipoDocumento: reg.tipoDocumentoAPI,
            tipoRetencion: reg.tipoRetencionAPI
        )
        
        let nuevoPago = Pago(
            pacienteID: paciente.id,
            nombrePaciente: paciente.nombre,
            citaID: citaID,
            fecha: fecha,
            monto: cantidad,
            medio: medioPago,
            observacion: observacion,
            boletaEmitida: false,
            folioBoleta: nil,
            urlPdfBoleta: "",
            retencionSII: desgloseCalc.retencion,
            montoBruto: brutoCalculado,
            tipoDocumento: reg.tipoDocumentoAPI,
            tipoRetencion: reg.tipoRetencionAPI
        )
        context.insert(nuevoPago)
        
        if enviarComprobanteCorreo, !paciente.receptorFiscal.correo.isEmpty {
            let citaAsociada = citas.first(where: { $0.id == citaID })
            let asunto = "Comprobante de Pago Recibido - \(paciente.nombre) (\(formatearPesos(cantidad)))"
            let cuerpo = PlantillasMensajesStorage.generarComprobantePago(
                pago: nuevoPago,
                paciente: paciente,
                cita: citaAsociada
            )
            GestorCorreo.enviar(
                a: paciente.receptorFiscal.correo,
                cc: PerfilStorage.correo,
                asunto: asunto,
                cuerpo: cuerpo
            )
        }
        
        try? context.save()
        dismiss()
    }
}

struct DetallePagoView: View {
    @Bindable var pago: Pago
    @ObservedObject private var storeManager = SincroniaStoreManager.shared
    @Query private var pacientes: [Paciente]
    @Query private var citas: [Cita]
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    
    @State private var folioTexto = ""
    @State private var montoTexto = ""
    @State private var mostrarAnularBoleta = false
    @State private var mostrarPaywall = false
    @State private var mensajeEstado = ""
    @State private var mostrarEstadoAlert = false
    @State private var sharePDFWhatsAppItem: ShareFileItem? = nil
    
    private let mediosPagoDisponibles = [
        "Transferencia bancaria",
        "Tarjeta de Débito / Redcompra",
        "Tarjeta de Crédito",
        "Efectivo",
        "Mercado Pago / Webpay",
        "Otro"
    ]
    
    private var pacienteAsociado: Paciente? {
        pacientes.first(where: { $0.id == pago.pacienteID })
    }

    private var citaAsociada: Cita? {
        guard let cid = pago.citaID else { return nil }
        return citas.first(where: { $0.id == cid })
    }

    private var puedeActivarBoletaManual: Bool {
        if pago.boletaEmitida { return true }
        guard let cita = citaAsociada else { return false }
        return cita.habilitaCobroYBoleta
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Detalle del Cobro") {
                    LabeledContent("Paciente Atendido", value: pago.nombrePaciente)

                    if let cita = citaAsociada {
                        HStack {
                            Text("Sesión Vinculada")
                            Spacer()
                            Text("\(formatearFechaCompactaEspanol(cita.fecha)) • \(formatearHoraEspanol(cita.fecha))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            badgeEstadoCita(cita.estado)
                        }
                    }
                    
                    if let p = pacienteAsociado {
                        if p.esMenorDeEdad {
                            LabeledContent("Rango de Edad", value: "👶 Menor de edad")
                            LabeledContent("Apoderado/a a Cargo", value: p.receptorFiscal.nombre)
                            if !p.receptorFiscal.rut.isEmpty {
                                LabeledContent("RUT Apoderado", value: p.receptorFiscal.rut)
                            }
                            if !p.receptorFiscal.correo.isEmpty {
                                LabeledContent("Correo Boleta", value: p.receptorFiscal.correo)
                            }
                        } else {
                            LabeledContent("Rango de Edad", value: "👤 Mayor de edad")
                            if !p.rut.isEmpty {
                                LabeledContent("RUT Paciente", value: p.rut)
                            }
                        }
                    } else if let rut = pacienteAsociado?.rut, !rut.isEmpty {
                        LabeledContent("RUT", value: rut)
                    }
                    
                    if pago.boletaEmitida {
                        LabeledContent("Monto Cobrado (Bruto)", value: formatearPesos(pago.monto))
                        LabeledContent("Medio de Pago", value: pago.medio)
                        LabeledContent("Fecha", value: formatearFechaEspanol(pago.fecha) + " " + formatearHoraEspanol(pago.fecha))
                        if !pago.observacion.isEmpty {
                            LabeledContent("Observación", value: pago.observacion)
                        }
                        Label("Anula la boleta en el SII si necesitas corregir el monto o datos de este cobro.", systemImage: "lock.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        HStack {
                            Text("Monto Cobrado")
                            Spacer()
                            TextField("$35.000", text: $montoTexto)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .font(.headline.monospacedDigit())
                                .onChange(of: montoTexto) { _, nuevo in
                                    let formateado = formatearTextoPesosInput(nuevo)
                                    if formateado != nuevo {
                                        montoTexto = formateado
                                    }
                                    if let limpio = extraerMontoPesos(formateado), limpio > 0 {
                                        pago.monto = limpio
                                        pago.montoBruto = limpio
                                        let reg = PerfilStorage.regimenActivo
                                        pago.retencionSII = CalculadoraHonorarios.calcularDesglose(
                                            desdeBruto: limpio,
                                            tipoDocumento: reg.tipoDocumentoAPI,
                                            tipoRetencion: reg.tipoRetencionAPI
                                        ).retencion
                                        try? context.save()
                                    }
                                }
                        }
                        
                        Picker("Medio de Pago", selection: $pago.medio) {
                            ForEach(mediosPagoDisponibles, id: \.self) { m in
                                Text(m).tag(m)
                            }
                        }
                        .onChange(of: pago.medio) { _, _ in try? context.save() }
                        
                        DatePicker("Fecha y Hora", selection: $pago.fecha)
                            .onChange(of: pago.fecha) { _, _ in try? context.save() }

                        if let cita = citaAsociada, !Calendar.current.isDate(pago.fecha, inSameDayAs: cita.fecha) {
                            Button {
                                pago.fecha = cita.fecha
                                try? context.save()
                            } label: {
                                Label("Usar fecha de la sesión (\(formatearFechaCompactaEspanol(cita.fecha)))", systemImage: "calendar.badge.checkmark")
                                    .font(.caption.bold())
                            }
                        }
                        
                        TextField("Observación (opcional)", text: $pago.observacion)
                            .onChange(of: pago.observacion) { _, _ in try? context.save() }
                    }
                }
                
                Section("Estado Tributario SII") {
                    let desglose = pago.desgloseTributario
                    let bruto = desglose.bruto
                    let retencion = desglose.retencion
                    let docAct = pago.boletaEmitida ? pago.tipoDocumento : PerfilStorage.regimenActivo.tipoDocumentoAPI
                    let retAct = pago.boletaEmitida ? pago.tipoRetencion : PerfilStorage.regimenActivo.tipoRetencionAPI
                    
                    if docAct == "eboleta_afecta" {
                        let cAfecta = CalculadoraHonorarios.calcularDesglose(desdeBruto: bruto, tipoDocumento: "eboleta_afecta", tipoRetencion: "sin_retencion")
                        LabeledContent("Monto Neto", value: formatearPesos(cAfecta.neto))
                        LabeledContent("IVA (19% incluido)", value: formatearPesos(cAfecta.iva))
                        LabeledContent("Total e-Boleta", value: formatearPesos(bruto))
                    } else if docAct == "eboleta_exenta" {
                        LabeledContent("Monto Exento", value: formatearPesos(bruto))
                        LabeledContent("IVA (Exento)", value: "$0")
                    } else {
                        LabeledContent("Monto Bruto (Boleta)", value: formatearPesos(bruto))
                        LabeledContent(
                            retAct == "sin_retencion" ? "Retención SII (0% · Sociedad)" : "Retención SII (15,25%)",
                            value: retAct == "sin_retencion" ? "$0" : "-\(formatearPesos(retencion))"
                        )
                        LabeledContent("Líquido Profesional", value: formatearPesos(desglose.liquido))
                    }
                    
                    Toggle("Boleta Emitida en SII", isOn: $pago.boletaEmitida)
                        .disabled(!puedeActivarBoletaManual || (pago.boletaEmitida && (pago.folioBoleta ?? 0) > 0))
                        .onChange(of: pago.boletaEmitida) { _, emitida in
                            if emitida {
                                pago.montoBruto = bruto
                                pago.retencionSII = retencion
                            }
                            try? context.save()
                        }

                    if !puedeActivarBoletaManual {
                        Text(
                            citaAsociada == nil
                                ? "Este pago no tiene sesión vinculada."
                                : "La sesión aún no está marcada como Realizada. Márcala como Realizada para habilitar la emisión SII."
                        )
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    }

                    IndicadorPipelineTributarioView(pago: pago, cita: citaAsociada)
                        .padding(.vertical, 4)

                    if pago.boletaEmitida {
                        HStack {
                            Text("N° Folio:")
                            Spacer()
                            TextField("Folio", text: $folioTexto)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .onChange(of: folioTexto) { _, nuevo in
                                    pago.folioBoleta = Int(nuevo.filter(\.isNumber))
                                    try? context.save()
                                }
                        }
                        
                        Button(role: .destructive) {
                            if GestorBoletas.puedeAnularBoleta {
                                mostrarAnularBoleta = true
                            } else {
                                mostrarPaywall = true
                            }
                        } label: {
                            Label(
                                GestorBoletas.puedeAnularBoleta ? "Anular Boleta en SII" : "Anular Boleta en SII · PRO",
                                systemImage: GestorBoletas.puedeAnularBoleta ? "xmark.shield.fill" : "lock.fill"
                            )
                            .font(.subheadline.bold())
                        }
                        .tint(GestorBoletas.puedeAnularBoleta ? TemaSalud.alerta : TemaSalud.indigo)
                    }
                }
                
                Section("Comunicaciones") {
                    Button {
                        if let p = pacienteAsociado, !p.receptorFiscal.correo.isEmpty {
                            let asunto = "Comprobante de Pago Recibido - \(p.nombre) (\(formatearPesos(pago.monto)))"
                            let cuerpo = PlantillasMensajesStorage.generarComprobantePago(
                                pago: pago,
                                paciente: p,
                                cita: citaAsociada
                            )
                            GestorCorreo.enviar(
                                a: p.receptorFiscal.correo,
                                cc: PerfilStorage.correo,
                                asunto: asunto,
                                cuerpo: cuerpo
                            )
                            if pago.boletaEmitida {
                                pago.registrarEnvioDocumento(canal: "Correo electrónico")
                                try? context.save()
                            }
                        }
                    } label: {
                        Label(
                            pago.boletaEmitida ? "Enviar Comprobante / Boleta por Correo" : "Enviar Comprobante de Pago por Correo",
                            systemImage: "paperplane.fill"
                        )
                        .font(.subheadline.weight(.semibold))
                    }
                    .tint(TemaSalud.primario)
                    .disabled((pacienteAsociado?.receptorFiscal.correo ?? "").isEmpty)

                    if let p = pacienteAsociado, (pago.boletaEmitida || !p.telefonoContacto.isEmpty) {
                        Button {
                            if pago.boletaEmitida {
                                let mod = citaAsociada?.modalidad.rawValue ?? p.modalidad.rawValue
                                if let pdfURL = SincroniaBHEService.obtenerOGenerarPDF(
                                    para: pago,
                                    paciente: p,
                                    receptor: p.receptorFiscal,
                                    fechaReferencia: pago.fecha,
                                    modalidad: mod
                                ) {
                                    sharePDFWhatsAppItem = ShareFileItem(pagoID: pago.id, url: pdfURL)
                                } else {
                                    mensajeEstado = "No se pudo preparar el archivo PDF oficial SII para compartir."
                                    mostrarEstadoAlert = true
                                }
                            } else {
                                let msg = PlantillasMensajesStorage.generarComprobantePago(pago: pago, paciente: p, cita: citaAsociada)
                                GestorWhatsApp.enviarMensaje(telefono: p.telefonoContacto, mensaje: msg)
                            }
                        } label: {
                            Label(
                                pago.boletaEmitida ? "Enviar Boleta PDF por WhatsApp" : "Enviar Comprobante por WhatsApp",
                                systemImage: "message.fill"
                            )
                            .font(.subheadline.weight(.semibold))
                        }
                        .tint(TemaSalud.exito)
                    }
                }
                
                Section {
                    Button("Eliminar pago", role: .destructive) {
                        context.delete(pago)
                        try? context.save()
                        dismiss()
                    }
                }
            }
            .navigationTitle("Detalle del Pago")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Listo") { dismiss() }.bold()
                }
            }
            .sheet(isPresented: $mostrarAnularBoleta) {
                ModalAnularBoletaView(pago: pago, paciente: pacienteAsociado) { resultado in
                    folioTexto = ""
                    montoTexto = formatearPesos(pago.monto)
                    mensajeEstado = resultado.mensaje
                    mostrarEstadoAlert = true
                }
            }
            .sheet(isPresented: $mostrarPaywall) {
                PantallaPaywallView()
            }
            .sheet(item: $sharePDFWhatsAppItem) { item in
                ShareSheetModal(items: [item.url]) { activityType in
                    let canal = (activityType?.rawValue.localizedCaseInsensitiveContains("whatsapp") == true)
                        ? "WhatsApp (PDF)"
                        : "Compartir PDF"
                    pago.registrarEnvioDocumento(canal: canal)
                    try? context.save()
                    SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
                }
            }
            .alert("Anulación de Boleta", isPresented: $mostrarEstadoAlert) {
                Button("Entendido", role: .cancel) { }
            } message: {
                Text(mensajeEstado)
            }
            .onAppear {
                montoTexto = formatearPesos(pago.monto)
                if let f = pago.folioBoleta {
                    folioTexto = String(f)
                }
            }
        }
    }
}

// MARK: - Pestaña 5: Mi Consulta / Perfil Profesional
struct PerfilProfesionalView: View {
    @ObservedObject private var storeManager = SincroniaStoreManager.shared
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared
    @ObservedObject private var calendarManager = SincroniaCalendarManager.shared
    @ObservedObject private var bookingCache = SincroniaBookingCache.shared
    @ObservedObject private var demoManager = SincroniaDemoManager.shared
    @Query private var pacientes: [Paciente]
    @Environment(\.modelContext) private var context
    
    @AppStorage("prof_nombre") private var nombre = ""
    @AppStorage("prof_profesion") private var profesion = ""
    @AppStorage("prof_correo") private var correo = ""
    @AppStorage("prof_telefono") private var telefono = ""
    @AppStorage("prof_direccion") private var direccionConsulta = ""
    
    @AppStorage("prof_instagram") private var instagram = ""
    @AppStorage("prof_tiktok") private var tiktok = ""
    @AppStorage("prof_facebook") private var facebook = ""
    @AppStorage("prof_x") private var redX = ""
    @AppStorage("prof_link_virtual") private var linkReunionVirtual = ""
    @AppStorage(AparienciaApp.defaultsKey) private var aparienciaRaw = AparienciaApp.system.rawValue
    
    @AppStorage("prof_banco_titular") private var titularCuenta = ""
    @AppStorage("prof_banco_rut") private var rutBanco = ""
    @AppStorage("prof_banco_nombre") private var nombreBanco = "Banco Estado"
    @AppStorage("prof_banco_tipo") private var tipoCuenta = "Cuenta Corriente"
    @AppStorage("prof_banco_numero") private var numeroCuenta = ""
    
    @State private var rutSII = PerfilStorage.rutSII
    @State private var tipoContribuyenteSII = PerfilStorage.tipoContribuyenteSII
    @State private var razonSocialSII = PerfilStorage.razonSocialSII
    @State private var rutRepresentanteSII = PerfilStorage.rutRepresentanteSII
    @State private var regimenBoletaSII = PerfilStorage.regimenBoletaSII
    @State private var claveTributaria = PerfilStorage.claveTributaria
    @State private var mostrarClave = false
    
    @AppStorage("alertas_proximas_sesiones") private var alertasSesiones = true
    @AppStorage("alertas_inactividad_48h") private var alertasInactividad = true
    
    @State private var itemSeleccionado: PhotosPickerItem?
    @State private var imagenPerfil: UIImage?
    
    @State private var mostrarDialogoEliminarTodo = false
    @State private var mostrarGestionSuscripcion = false
    @State private var mostrarCanjeCodigoPromocional = false
    @State private var textoConfirmacionEliminar = ""
    @State private var mensajeAlerta = ""
    @State private var mostrarAlerta = false
    @State private var mostrarPaywall = false
    @State private var mostrarAsistenteInicial = false

    @State private var mostrarAuthCuentaCloud = false
    @State private var mostrarDefinirContrasenaCloud = false
    @State private var confirmarCerrarSesionCloud = false
    @State private var confirmarEliminarCuentaCloud = false
    @State private var eliminandoCuentaCloud = false

    @State private var desplegarDatosProfesional = false
    @State private var desplegarDatosBancarios = false
    @State private var desplegarConexionSII: Bool = {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("--demo-sii-empresa") ||
            ProcessInfo.processInfo.arguments.contains("--demo-sii-sociedad")
        #else
        return false
        #endif
    }()
    @State private var desplegarCuentaSincronia = false
    
    private let bancosChile = [
        "Banco de Chile / Edwards",
        "Banco Santander",
        "Banco Estado",
        "Banco BCI",
        "Banco Scotiabank",
        "Banco Itaú",
        "Banco BICE",
        "Banco Security",
        "Banco Falabella",
        "Banco Ripley",
        "Banco Consorcio",
        "Tenpo / Prepago",
        "Mercado Pago",
        "Mach / BCI"
    ]
    
    private let tiposCuenta = [
        "Cuenta Corriente",
        "Cuenta Vista / RUT",
        "Cuenta de Ahorro",
        "Cuenta Pro"
    ]

    private func recargarEstadosPerfilSII() {
        rutSII = PerfilStorage.rutSII
        tipoContribuyenteSII = PerfilStorage.tipoContribuyenteSII
        razonSocialSII = PerfilStorage.razonSocialSII
        rutRepresentanteSII = PerfilStorage.rutRepresentanteSII
        regimenBoletaSII = PerfilStorage.regimenBoletaSII
        claveTributaria = PerfilStorage.claveTributaria
        if let data = PerfilStorage.fotoData {
            imagenPerfil = UIImage(data: data)
        }
    }

    private func cabeceraDesplegableSeccion(
        icono: String,
        color: Color = TemaSalud.primario,
        titulo: String,
        subtitulo: String
    ) -> some View {
        HStack(spacing: 12) {
            iconoFilaAjuste(icono, color: color)
            VStack(alignment: .leading, spacing: 2) {
                Text(titulo)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                Text(subtitulo)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 2)
    }

    private var resumenEstadoCalendarios: String {
        var activos: [String] = []
        if calendarManager.appleCalendarEnabled && calendarManager.tienePermisoApple {
            activos.append("Apple activo")
        }
        if calendarManager.cloudStatus?.googleConnected == true {
            activos.append("Google activo")
        }
        return activos.isEmpty ? "Conecta Apple Calendar, Google Calendar o .ics" : activos.joined(separator: " • ")
    }
    
    var body: some View {
        NavigationStack {
            ScrollViewReader { scrollProxy in
            Form {
                Section {
                    HStack(spacing: 18) {
                        PhotosPicker(selection: $itemSeleccionado, matching: .images) {
                            ZStack {
                                if let img = imagenPerfil {
                                    Image(uiImage: img)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 76, height: 76)
                                        .clipShape(Circle())
                                } else {
                                    Circle()
                                        .fill(TemaSalud.primario.opacity(0.14))
                                        .frame(width: 76, height: 76)
                                    Image(systemName: "camera.fill")
                                        .font(.title2)
                                        .foregroundStyle(TemaSalud.primario)
                                }
                            }
                            .overlay(
                                Circle().stroke(TemaSalud.primario.opacity(0.4), lineWidth: 2)
                            )
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(nombre.isEmpty ? "Configura tu Perfil" : nombre)
                                .font(.headline)
                            Text(profesion.isEmpty ? "Profesional de la Salud" : profesion)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Text("Toca la foto para personalizarla")
                                .font(.footnote)
                                .foregroundStyle(TemaSalud.primario)
                        }
                    }
                    .padding(.vertical, 4)

                    Button {
                        mostrarAsistenteInicial = true
                    } label: {
                        Label("Abrir asistente de configuración inicial", systemImage: "wand.and.stars")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(TemaSalud.primario)
                    }
                }

                // Destacado principal: Página de Agendamiento Pública
                Section {
                    NavigationLink {
                        SincroniaBookingConfigView()
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 10) {
                                iconoFilaAjuste("globe", color: bookingCache.enabled ? TemaSalud.exito : TemaSalud.primario)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Sitio Personal de Reservas")
                                        .font(.subheadline.bold())
                                    Text(
                                        cloudManager.estaAutenticado
                                            ? (bookingCache.enabled ? "Activo • \(bookingCache.publicUrl.replacingOccurrences(of: "https://", with: ""))" : "Comparte tu enlace para que pacientes reserven hora directo")
                                            : "Conecta tu cuenta para activar tu link de reservas"
                                    )
                                    .font(.footnote)
                                    .foregroundStyle(bookingCache.enabled ? TemaSalud.exito : .secondary)
                                }
                                Spacer(minLength: 4)
                                SincroniaPillBadge(
                                    texto: bookingCache.enabled ? "Activo" : "Configurar",
                                    color: bookingCache.enabled ? TemaSalud.exito : TemaSalud.primario
                                )
                            }

                            if bookingCache.pendingReviewsCount > 0 {
                                SincroniaPillBadge(
                                    texto: "\(bookingCache.pendingReviewsCount) evaluación(es) por aprobar",
                                    icono: "star.fill",
                                    color: TemaSalud.advertencia
                                )
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    if cloudManager.estaAutenticado && bookingCache.enabled && !bookingCache.publicUrl.isEmpty {
                        HStack(spacing: 12) {
                            Button {
                                UIPasteboard.general.string = bookingCache.publicUrl
                                mensajeAlerta = "Enlace copiado: \(bookingCache.publicUrl)"
                                mostrarAlerta = true
                            } label: {
                                Label("Copiar enlace", systemImage: "doc.on.doc")
                                    .font(.footnote.bold())
                                    .foregroundStyle(TemaSalud.primario)
                            }
                            .buttonStyle(.borderless)

                            if let url = URL(string: bookingCache.publicUrl) {
                                ShareLink(item: url) {
                                    Label("Compartir", systemImage: "square.and.arrow.up")
                                        .font(.footnote.bold())
                                        .foregroundStyle(TemaSalud.indigo)
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                } header: {
                    Text("Agenda Pública Online (Destacado)")
                }
                
                Section {
                    DisclosureGroup(isExpanded: $desplegarDatosProfesional) {
                        TextField("Nombre completo", text: $nombre)
                        TextField("Especialidad o Profesión (ej: Psicología, Fonoaudiología)", text: $profesion)
                        TextField("Dirección de consulta (ej: Providencia 1234, Of. 501)", text: $direccionConsulta)
                        TextField("Correo electrónico profesional", text: $correo)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        TextField("Teléfono / WhatsApp", text: $telefono)
                            .keyboardType(.phonePad)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Redes sociales (opcionales)")
                                .font(.footnote.bold())
                                .foregroundStyle(.secondary)
                        }
                        .padding(.top, 4)

                        HStack {
                            Image(systemName: "camera.fill").foregroundStyle(.pink).frame(width: 24)
                            TextField("Instagram (opcional, ej: @consulta.salud)", text: $instagram)
                        }
                        HStack {
                            Image(systemName: "play.rectangle.fill").foregroundStyle(.primary).frame(width: 24)
                            TextField("TikTok (opcional)", text: $tiktok)
                        }
                        HStack {
                            Image(systemName: "person.2.fill").foregroundStyle(.blue).frame(width: 24)
                            TextField("Facebook (opcional)", text: $facebook)
                        }
                    } label: {
                        cabeceraDesplegableSeccion(
                            icono: "person.text.rectangle.fill",
                            titulo: "Datos del Profesional y Membrete SII",
                            subtitulo: nombre.isEmpty ? "Nombre, especialidad, contacto y redes" : (profesion.isEmpty ? nombre : "\(nombre) • \(profesion)")
                        )
                    }
                    .tint(TemaSalud.primario)
                }
                
                Section {
                    DisclosureGroup(isExpanded: $desplegarDatosBancarios) {
                        TextField("Nombre del Titular", text: $titularCuenta)
                        TextField("RUT Profesional / Titular (ej: 12.345.678-9)", text: $rutBanco)
                            .onChange(of: rutBanco) { _, nuevo in
                                rutBanco = ValidadorRUT.formatear(nuevo)
                            }
                        
                        Picker("Banco", selection: $nombreBanco) {
                            ForEach(bancosChile, id: \.self) { b in
                                Text(b).tag(b)
                            }
                        }
                        
                        Picker("Tipo de Cuenta", selection: $tipoCuenta) {
                            ForEach(tiposCuenta, id: \.self) { t in
                                Text(t).tag(t)
                            }
                        }
                        
                        TextField("Número de Cuenta", text: $numeroCuenta)
                            .keyboardType(.numbersAndPunctuation)
                    } label: {
                        cabeceraDesplegableSeccion(
                            icono: "creditcard.fill",
                            color: TemaSalud.exito,
                            titulo: "Datos Tributarios y Bancarios",
                            subtitulo: numeroCuenta.isEmpty ? "Banco y cuenta para transferencias (TEF)" : "\(nombreBanco) • \(tipoCuenta)"
                        )
                    }
                    .tint(TemaSalud.exito)
                }
                
                Section {
                    DisclosureGroup(isExpanded: $desplegarConexionSII) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                Image(systemName: "building.columns.fill")
                                    .foregroundStyle(TemaSalud.primario)
                                Text("Emisión Automática en sii.cl")
                                    .font(.subheadline.bold())
                            }
                            Text("Configura tu Clave Tributaria para emitir tus boletas directamente en los servidores del SII y obtener el archivo PDF oficial con su folio registrado. Tus credenciales se almacenan cifradas en el Keychain de tu iPhone.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                        
                        Picker("Tipo de Contribuyente SII", selection: $tipoContribuyenteSII) {
                            ForEach(TipoContribuyenteSII.allCases) { tipo in
                                Text(tipo.titulo).tag(tipo.rawValue)
                            }
                        }
                        .onChange(of: tipoContribuyenteSII) { _, nuevo in
                            PerfilStorage.tipoContribuyenteSII = nuevo
                            if nuevo == TipoContribuyenteSII.empresaPrimeraCat.rawValue {
                                if regimenBoletaSII != RegimenBoletaSII.eboletaExenta.rawValue && regimenBoletaSII != RegimenBoletaSII.eboletaAfecta.rawValue {
                                    regimenBoletaSII = RegimenBoletaSII.eboletaExenta.rawValue
                                }
                            } else if regimenBoletaSII == RegimenBoletaSII.eboletaExenta.rawValue || regimenBoletaSII == RegimenBoletaSII.eboletaAfecta.rawValue {
                                regimenBoletaSII = nuevo == TipoContribuyenteSII.sociedadProfesionales.rawValue
                                    ? RegimenBoletaSII.sinRetencion.rawValue
                                    : RegimenBoletaSII.emisor.rawValue
                            }
                            PerfilStorage.regimenBoletaSII = regimenBoletaSII
                        }

                        Picker("Modalidad Tributaria", selection: $regimenBoletaSII) {
                            if tipoContribuyenteSII == TipoContribuyenteSII.empresaPrimeraCat.rawValue {
                                Text(RegimenBoletaSII.eboletaExenta.titulo).tag(RegimenBoletaSII.eboletaExenta.rawValue)
                                Text(RegimenBoletaSII.eboletaAfecta.titulo).tag(RegimenBoletaSII.eboletaAfecta.rawValue)
                            } else {
                                Text(RegimenBoletaSII.emisor.titulo).tag(RegimenBoletaSII.emisor.rawValue)
                                Text(RegimenBoletaSII.receptor.titulo).tag(RegimenBoletaSII.receptor.rawValue)
                                Text(RegimenBoletaSII.sinRetencion.titulo).tag(RegimenBoletaSII.sinRetencion.rawValue)
                            }
                        }
                        .onChange(of: regimenBoletaSII) { _, nuevo in
                            PerfilStorage.regimenBoletaSII = nuevo
                        }

                        TextField(
                            tipoContribuyenteSII == TipoContribuyenteSII.personaNatural.rawValue
                                ? "RUT Emisor SII (ej: 12.345.678-9)"
                                : "RUT Empresa / Sociedad SII (ej: 76.123.456-7)",
                            text: $rutSII
                        )
                        .onChange(of: rutSII) { _, nuevo in
                            rutSII = ValidadorRUT.formatear(nuevo)
                            PerfilStorage.rutSII = rutSII
                        }

                        if tipoContribuyenteSII != TipoContribuyenteSII.personaNatural.rawValue {
                            TextField("Razón Social Empresa / Sociedad", text: $razonSocialSII)
                                .onChange(of: razonSocialSII) { _, nueva in
                                    PerfilStorage.razonSocialSII = nueva
                                }

                            TextField("RUT Representante Legal SII (opcional)", text: $rutRepresentanteSII)
                                .onChange(of: rutRepresentanteSII) { _, nuevo in
                                    rutRepresentanteSII = ValidadorRUT.formatear(nuevo)
                                    PerfilStorage.rutRepresentanteSII = rutRepresentanteSII
                                }
                        }
                        
                        HStack {
                            if mostrarClave {
                                TextField("Clave Tributaria del SII", text: $claveTributaria)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                            } else {
                                SecureField("Clave Tributaria del SII", text: $claveTributaria)
                            }
                            Button {
                                mostrarClave.toggle()
                            } label: {
                                Image(systemName: mostrarClave ? "eye.slash" : "eye")
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .onChange(of: claveTributaria) { _, nueva in
                            PerfilStorage.claveTributaria = nueva
                        }
                        
                        HStack(spacing: 8) {
                            Image(systemName: claveTributaria.isEmpty ? "exclamationmark.triangle.fill" : "checkmark.seal.fill")
                                .foregroundStyle(claveTributaria.isEmpty ? .orange : .green)
                            Text(claveTributaria.isEmpty ? "Sin Clave Tributaria. Ingresa tu clave SII para emitir boletas oficiales." : "Conexión en vivo activa. Emisión 100% oficial.")
                                .font(.footnote)
                                .foregroundStyle(claveTributaria.isEmpty ? .secondary : .primary)
                        }
                        .padding(.vertical, 2)

                        NavigationLink {
                            ConfigurarGlosasBoletaView()
                        } label: {
                            LinkConfigurarGlosasRowView(titulo: "Glosa de las Boletas SII", estiloCompacto: false)
                        }
                    } label: {
                        cabeceraDesplegableSeccion(
                            icono: "building.columns.fill",
                            color: TemaSalud.primario,
                            titulo: "Conexión SII",
                            subtitulo: claveTributaria.isEmpty ? "Configura tu RUT y Clave Tributaria SII" : "Conexión activa • Boletas oficiales en vivo"
                        )
                    }
                    .tint(TemaSalud.primario)
                }
                .id("seccion-sii")

                // Cuenta Sincronía ubicada después de Conexión SII y colapsable por defecto
                Section {
                    DisclosureGroup(isExpanded: $desplegarCuentaSincronia) {
                        if cloudManager.estaAutenticado {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: 12) {
                                    iconoFilaAjuste("icloud.and.arrow.up.fill", color: TemaSalud.primario)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(cloudManager.nombreCompleto.isEmpty ? cloudManager.email : cloudManager.nombreCompleto)
                                            .font(.subheadline.bold())
                                        Text(cloudManager.email)
                                            .font(.footnote)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer(minLength: 4)
                                    let badgeCuenta: String = {
                                        if cloudManager.esProEnCuentaWeb {
                                            return cloudManager.esEnPruebaGratuita
                                                ? "PRO · \(cloudManager.diasRestantesPruebaGratuita)d prueba"
                                                : "PRO"
                                        }
                                        return cloudManager.trialBloqueadoPorRut ? "Esencial ($0)" : "Esencial"
                                    }()
                                    SincroniaPillBadge(
                                        texto: badgeCuenta,
                                        color: cloudManager.esProEnCuentaWeb ? TemaSalud.indigo : TemaSalud.primario
                                    )
                                }

                                if cloudManager.esProEnCuentaWeb {
                                    HStack(spacing: 6) {
                                        Image(systemName: "crown.fill")
                                            .font(.footnote)
                                            .foregroundStyle(TemaSalud.indigo)
                                        Text(
                                            cloudManager.esEnPruebaGratuita
                                                ? "PRO en prueba sin costo · \(cloudManager.textoTiempoRestantePrueba)"
                                                : "PRO activo vía \(etiquetaOrigenPlanNube)"
                                        )
                                            .font(.footnote)
                                            .foregroundStyle(.secondary)
                                    }
                                } else {
                                    HStack(spacing: 6) {
                                        Image(systemName: "checkmark.shield.fill")
                                            .font(.footnote)
                                            .foregroundStyle(TemaSalud.primario)
                                        Text("Plan Esencial · Consulta, agenda, pacientes y registro manual sin vencimiento.")
                                            .font(.footnote)
                                            .foregroundStyle(.secondary)
                                    }
                                }

                                if cloudManager.sincronizando {
                                    HStack(spacing: 8) {
                                        ProgressView().controlSize(.small)
                                        Text("Sincronizando cambios con Sincronía Web...")
                                            .font(.footnote)
                                            .foregroundStyle(.secondary)
                                    }
                                } else if let ultima = cloudManager.ultimaSincronizacion {
                                    Text("Última sincronización: \(ultima.formatted(date: .abbreviated, time: .shortened))")
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }

                                if let resumen = cloudManager.ultimoResumen, !resumen.isEmpty {
                                    Text(resumen)
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }

                                if let errorCloud = cloudManager.ultimoError, !errorCloud.isEmpty {
                                    Text(errorCloud)
                                        .font(.footnote)
                                        .foregroundStyle(TemaSalud.alerta)
                                }
                            }
                            .padding(.vertical, 4)

                            Button {
                                Task {
                                    do {
                                        try await cloudManager.sincronizarAhora(context: context, silencioso: false)
                                        recargarEstadosPerfilSII()
                                    } catch {
                                        mensajeAlerta = error.localizedDescription
                                        mostrarAlerta = true
                                    }
                                }
                            } label: {
                                HStack(spacing: 12) {
                                    iconoFilaAjuste("arrow.triangle.2.circlepath", color: TemaSalud.primario)
                                    Text(cloudManager.sincronizando ? "Sincronizando..." : "Sincronizar ahora")
                                        .font(.subheadline.bold())
                                }
                            }
                            .disabled(cloudManager.sincronizando || eliminandoCuentaCloud)

                            Button {
                                mostrarDefinirContrasenaCloud = true
                            } label: {
                                HStack(spacing: 12) {
                                    iconoFilaAjuste("key.fill", color: TemaSalud.indigo)
                                    Text(cloudManager.tieneContrasena ? "Cambiar contraseña de Sincronía" : "Definir contraseña fija (iPhone y Web)")
                                        .font(.subheadline)
                                }
                            }
                            .disabled(eliminandoCuentaCloud)

                            Button {
                                confirmarCerrarSesionCloud = true
                            } label: {
                                HStack(spacing: 12) {
                                    iconoFilaAjuste("rectangle.portrait.and.arrow.right", color: .orange)
                                    Text("Cerrar sesión en la nube")
                                        .font(.subheadline)
                                }
                            }
                            .disabled(eliminandoCuentaCloud)

                            Button(role: .destructive) {
                                confirmarEliminarCuentaCloud = true
                            } label: {
                                HStack(spacing: 12) {
                                    iconoFilaAjuste("trash.fill", color: TemaSalud.alerta)
                                    Text(eliminandoCuentaCloud ? "Eliminando cuenta..." : "Eliminar cuenta en la nube")
                                        .font(.subheadline)
                                }
                            }
                            .disabled(eliminandoCuentaCloud)
                        } else {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Inicia sesión con el mismo correo que usas en Sincronía Web para sincronizar pacientes, agenda, cobros y Agenda Pública.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                if let errorCloud = cloudManager.ultimoError, !errorCloud.isEmpty {
                                    Text(errorCloud)
                                        .font(.footnote)
                                        .foregroundStyle(TemaSalud.alerta)
                                }
                            }
                            .padding(.vertical, 2)

                            Button {
                                mostrarAuthCuentaCloud = true
                            } label: {
                                HStack(spacing: 12) {
                                    iconoFilaAjuste("person.crop.circle.badge.plus", color: TemaSalud.primario)
                                    Text("Iniciar Sesión o Crear Cuenta")
                                        .font(.subheadline.bold())
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    } label: {
                        cabeceraDesplegableSeccion(
                            icono: "icloud.fill",
                            color: TemaSalud.indigo,
                            titulo: "Cuenta Sincronía (iPhone y Web)",
                            subtitulo: cloudManager.estaAutenticado
                                ? "Conectada: \(cloudManager.email)"
                                : "Toca para iniciar sesión y sincronizar en la nube"
                        )
                    }
                    .tint(TemaSalud.indigo)
                }
                
                Section("Comunicaciones y Mensajería") {
                    NavigationLink {
                        PersonalizarPlantillasView()
                    } label: {
                        HStack(spacing: 12) {
                            iconoFilaAjuste("text.bubble.fill")
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Plantillas de Mensajes")
                                    .font(.subheadline.bold())
                                Text("Personaliza el texto de WhatsApp y correos")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }

                Section("Calendarios Externos (Apple & Google)") {
                    NavigationLink {
                        SincroniaConfiguracionCalendariosView()
                    } label: {
                        HStack(spacing: 12) {
                            iconoFilaAjuste("calendar.badge.plus", color: TemaSalud.indigo)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Sincronizar con Apple o Google Calendar")
                                    .font(.subheadline.bold())
                                Text(resumenEstadoCalendarios)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
                
                Section("Link de Atención Virtual") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Enlace fijo de atención online")
                            .font(.subheadline.bold())
                        Text("Pega aquí tu enlace de Google Meet, Zoom, Teams o WhatsApp Video. Se incluirá por defecto al agendar sesiones online.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        HStack {
                            Image(systemName: "video.fill")
                                .foregroundStyle(TemaSalud.primario)
                            TextField("https://meet.google.com/xxx-xxxx-xxx", text: $linkReunionVirtual)
                                .keyboardType(.URL)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        }
                    }
                    .padding(.vertical, 2)
                }
                
                Section("Notificaciones y Alarmas") {
                    Toggle("Avisarme 15 min antes de cada sesión", isOn: $alertasSesiones)
                        .onChange(of: alertasSesiones) { _, activa in
                            if activa {
                                GestorNotificaciones.solicitarPermiso()
                            }
                        }
                    Toggle("Recordarme si paso 48 h sin usar Sincronía", isOn: $alertasInactividad)
                        .onChange(of: alertasInactividad) { _, activa in
                            if activa {
                                GestorNotificaciones.solicitarPermiso()
                                GestorNotificaciones.reprogramarRecordatorioInactividad(context: context)
                            } else {
                                GestorNotificaciones.cancelarRecordatorioInactividad()
                            }
                        }
                }
                
                Section("Suscripción") {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Plan Actual:")
                                .font(.subheadline)
                            Spacer()
                            Text(
                                SincroniaDemoManager.shared.modoDemoActivo
                                    ? "Sincronía PRO · Modo Demo"
                                    : (cloudManager.esEnPruebaGratuita
                                        ? "Sincronía PRO · Prueba gratuita"
                                        : (storeManager.esUsuarioPro ? "Sincronía PRO" : "Plan Esencial ($0)"))
                            )
                                .font(.subheadline.bold())
                                .foregroundStyle(storeManager.esUsuarioPro ? TemaSalud.indigo : TemaSalud.primario)
                        }
                        if cloudManager.esEnPruebaGratuita {
                            HStack {
                                Text("Tiempo restante:")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text(cloudManager.textoTiempoRestantePrueba)
                                    .font(.footnote.bold())
                                    .foregroundStyle(TemaSalud.exito)
                            }
                        } else if SincroniaDemoManager.shared.modoDemoActivo {
                            HStack {
                                Text("Tiempo restante:")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("30 días restantes (Demo)")
                                    .font(.footnote.bold())
                                    .foregroundStyle(TemaSalud.exito)
                            }
                        } else if storeManager.esUsuarioPro {
                            let textoDias = cloudManager.textoDiasRestantesSuscripcion(
                                renovacionApple: storeManager.fechaRenovacionActual
                            )
                            if !textoDias.isEmpty {
                                HStack {
                                    Text("Tiempo restante:")
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Text(textoDias)
                                        .font(.footnote.bold())
                                        .foregroundStyle(TemaSalud.exito)
                                }
                            }
                            if let renovacion = storeManager.fechaRenovacionActual {
                                HStack {
                                    Text("Próxima renovación:")
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Text(formatearFechaEspanol(renovacion))
                                        .font(.footnote.bold())
                                }
                            }
                        } else {
                            HStack {
                                Text("Emisión SII:")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text(
                                    cloudManager.trialBloqueadoPorRut
                                        ? "Requiere Sincronía PRO"
                                        : "30 días gratis al crear tu cuenta"
                                )
                                    .font(.footnote.bold())
                            }
                        }
                    }
                    .padding(.vertical, 2)
                    
                    Button {
                        mostrarPaywall = true
                    } label: {
                        HStack(spacing: 12) {
                            iconoFilaAjuste("crown.fill", color: TemaSalud.indigo)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(
                                    cloudManager.esEnPruebaGratuita
                                        ? "Ver Planes Sincronía PRO"
                                        : (storeManager.esUsuarioPro ? "Gestionar Plan PRO" : "Conoce Sincronía PRO")
                                )
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.primary)
                                Text(
                                    cloudManager.esEnPruebaGratuita
                                        ? "Todos los módulos activos sin costo · luego 6m desde $9.990/mes o Plan Esencial $0"
                                        : (storeManager.esUsuarioPro
                                            ? "Boletas SII, PDF oficial, envío registrado y reportes Excel/PDF"
                                            : storeManager.textoSubtituloPreciosCorto)
                                )
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                            Spacer(minLength: 4)
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                    }

                    Button {
                        mostrarCanjeCodigoPromocional = true
                    } label: {
                        HStack(spacing: 12) {
                            iconoFilaAjuste("giftcard.fill", color: TemaSalud.secundario)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Canjear Código Promocional")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.primary)
                                Text("Activa un código de oferta oficial de Apple")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                            Spacer(minLength: 4)
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                    }

                    if storeManager.planActivoID != nil {
                        Button {
                            mostrarGestionSuscripcion = true
                        } label: {
                            Label("Administrar suscripción en Apple", systemImage: "person.badge.key.fill")
                                .font(.subheadline.weight(.medium))
                        }
                    }

                    #if DEBUG
                    Toggle(isOn: Binding(
                        get: { UserDefaults.standard.bool(forKey: SincroniaStoreManager.keyDebugSimularPro) },
                        set: { nuevo in
                            Task {
                                await storeManager.definirSimulacionDebug(nuevo)
                            }
                        }
                    )) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Simular PRO (Solo Debug)")
                                .font(.footnote.bold())
                            Text("Desbloquea UI local (no incluido en Release); emisión SII real en servidor requiere trial vigente o compra StoreKit local.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(TemaSalud.indigo)
                    #endif
                }

                Section("Modo Demo (Datos Ficticios Aislados)") {
                    if demoManager.modoDemoActivo {
                        Label("Modo Demo activo: explorando con datos ficticios separados de tus registros reales.", systemImage: "sparkles.rectangle.stack.fill")
                            .font(.footnote)
                            .foregroundStyle(TemaSalud.indigo)

                        Button {
                            demoManager.reiniciarDemo()
                            mensajeAlerta = "Datos ficticios de demostración reiniciados."
                            mostrarAlerta = true
                        } label: {
                            Label("Reiniciar datos ficticios del Demo", systemImage: "arrow.clockwise")
                                .font(.subheadline.bold())
                                .foregroundStyle(TemaSalud.primario)
                        }

                        Button(role: .destructive) {
                            demoManager.desactivarModoDemo()
                        } label: {
                            Label("Salir del Modo Demo y volver a mis datos", systemImage: "rectangle.portrait.and.arrow.right")
                                .font(.subheadline.bold())
                        }
                    } else {
                        Text("Explora agendas, cobranzas y boletas con pacientes ficticios sin tocar tus datos reales ni claves del SII.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Button {
                            demoManager.activarModoDemo()
                        } label: {
                            Label("Entrar a Modo Demo", systemImage: "play.circle.fill")
                                .font(.subheadline.bold())
                                .foregroundStyle(TemaSalud.primario)
                        }
                    }
                }
                
                Section("Respaldo, Portabilidad y Privacidad") {
                    NavigationLink {
                        ExportarRespaldoView()
                    } label: {
                        HStack(spacing: 12) {
                            iconoFilaAjuste("externaldrive.badge.checkmark", color: TemaSalud.exito)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Exportar y Respaldar Datos")
                                    .font(.subheadline.bold())
                                Text("Contactos, pagos y respaldo en CSV, Excel (.xlsx), PDF o JSON")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    
                    let iCloudDisponible = SincroniaEstadoDatos.cloudKitConfiguradoEnProyecto && FileManager.default.ubiquityIdentityToken != nil
                    HStack(spacing: 12) {
                        iconoFilaAjuste(
                            iCloudDisponible ? "icloud.and.arrow.up.fill" : "internaldrive.fill",
                            color: iCloudDisponible ? TemaSalud.exito : TemaSalud.advertencia
                        )
                        VStack(alignment: .leading, spacing: 3) {
                            Text(iCloudDisponible ? "Respaldo Automático en iCloud Activo" : "Almacenamiento Local en Dispositivo")
                                .font(.subheadline.bold())
                            Text(iCloudDisponible
                                 ? "Pacientes, citas, cobros y folios se sincronizan en tu iCloud privado (CloudKit). Tu Clave Tributaria SII permanece cifrada solo en este dispositivo (Keychain)."
                                 : (SincroniaEstadoDatos.cloudKitConfiguradoEnProyecto
                                    ? "Inicia sesión en iCloud en tu iPhone o iPad para activar el respaldo automático de tus pacientes, citas y cobros."
                                    : "Respaldo en iCloud disponible al activar iCloud Drive en este dispositivo. Tu Clave Tributaria SII siempre permanece cifrada en el Keychain local."))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.vertical, 2)
                }

                Section("Apariencia") {
                    Picker("Modo de color", selection: $aparienciaRaw) {
                        ForEach(AparienciaApp.allCases) { ap in
                            Label(ap.titulo, systemImage: ap.icono).tag(ap.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                    Text((AparienciaApp(rawValue: aparienciaRaw) ?? .system).descripcion)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Mantenimiento") {
                    Button(role: .destructive) {
                        textoConfirmacionEliminar = ""
                        mostrarDialogoEliminarTodo = true
                    } label: {
                        Label("Vaciar Directorio de Pacientes", systemImage: "trash.fill")
                    }
                }
            }
            .navigationTitle("Mi Consulta")
            .sheet(isPresented: $mostrarAsistenteInicial) {
                PantallaBienvenidaOnboardingView()
            }
            .sheet(isPresented: $mostrarPaywall) {
                PantallaPaywallView()
            }
            .manageSubscriptionsSheet(isPresented: $mostrarGestionSuscripcion)
            .offerCodeRedemption(isPresented: $mostrarCanjeCodigoPromocional) { resultado in
                Task {
                    switch resultado {
                    case .success:
                        let eraPro = storeManager.esUsuarioPro
                        await storeManager.actualizarEntitlements()
                        if !eraPro && storeManager.esUsuarioPro {
                            mensajeAlerta = "¡Código canjeado! Tu suscripción Sincronía PRO ya está activa."
                            mostrarAlerta = true
                        }
                    case .failure(let error):
                        let nsError = error as NSError
                        let cancelado = (error is CancellationError) ||
                            (nsError.domain == SKError.errorDomain && nsError.code == SKError.paymentCancelled.rawValue)
                        if !cancelado {
                            mensajeAlerta = "No se pudo canjear el código en App Store: \(error.localizedDescription)"
                            mostrarAlerta = true
                        }
                    }
                }
            }
            .onAppear {
                if profesion == "Psicóloga Clínica" { profesion = "" }
                if direccionConsulta == "Santiago, Chile" { direccionConsulta = "" }
                recargarEstadosPerfilSII()
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("--demo-sii-empresa") ||
                    ProcessInfo.processInfo.arguments.contains("--demo-sii-sociedad") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        scrollProxy.scrollTo("seccion-sii", anchor: .top)
                    }
                }
                #endif
            }
            .onReceive(cloudManager.$ultimaSincronizacion) { _ in
                recargarEstadosPerfilSII()
            }
            .sheet(isPresented: $mostrarAuthCuentaCloud) {
                SincroniaCuentaAuthSheetView {
                    recargarEstadosPerfilSII()
                }
            }
            .sheet(isPresented: $mostrarDefinirContrasenaCloud) {
                SincroniaDefinirContrasenaSheetView()
            }
            .alert("¿Cerrar sesión en la nube?", isPresented: $confirmarCerrarSesionCloud) {
                Button("Cancelar", role: .cancel) { }
                Button("Cerrar sesión", role: .destructive) {
                    cloudManager.cerrarSesion(conservarDatosLocales: true)
                }
            } message: {
                Text("Se cerrará tu sesión de Sincronía en la nube en este iPhone. Tus pacientes, agenda y cobros guardados en el dispositivo se mantendrán intactos.")
            }
            .alert("¿Eliminar cuenta en la nube?", isPresented: $confirmarEliminarCuentaCloud) {
                Button("Cancelar", role: .cancel) { }
                Button("Eliminar permanentemente", role: .destructive) {
                    eliminandoCuentaCloud = true
                    Task {
                        defer { eliminandoCuentaCloud = false }
                        do {
                            try await cloudManager.eliminarCuentaEnNube()
                            mensajeAlerta = "Tu cuenta en Sincronía en la nube fue eliminada. Tus datos locales en este iPhone se mantuvieron intactos."
                            mostrarAlerta = true
                        } catch {
                            mensajeAlerta = error.localizedDescription
                            mostrarAlerta = true
                        }
                    }
                }
            } message: {
                Text("Esto eliminará permanentemente tu cuenta de Sincronía y la copia de tus datos en Sincronía Web. Los registros locales en este iPhone no se borrarán.")
            }
            .onChange(of: itemSeleccionado) { _, nuevoItem in
                Task {
                    if let data = try? await nuevoItem?.loadTransferable(type: Data.self) {
                        PerfilStorage.fotoData = data
                        imagenPerfil = UIImage(data: data)
                    }
                }
            }
            .sheet(isPresented: $mostrarDialogoEliminarTodo) {
                NavigationStack {
                    Form {
                        Section {
                            Text("Esta acción eliminará de forma irreversible a todos los pacientes (\(pacientes.count)) del directorio.")
                                .font(.subheadline)
                                .foregroundStyle(TemaSalud.alerta)
                            
                            Text("Escribe **ELIMINAR** en mayúsculas para confirmar:")
                                .font(.footnote)
                            
                            TextField("Escribe ELIMINAR", text: $textoConfirmacionEliminar)
                                .textInputAutocapitalization(.characters)
                                .autocorrectionDisabled()
                        }
                        
                        Section {
                            Button("Confirmar y Borrar Directorio", role: .destructive) {
                                vaciarDirectorio()
                                mostrarDialogoEliminarTodo = false
                            }
                            .disabled(textoConfirmacionEliminar.trimmingCharacters(in: .whitespaces) != "ELIMINAR")
                        }
                    }
                    .navigationTitle("Confirmar Eliminación")
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Cancelar") { mostrarDialogoEliminarTodo = false }
                        }
                    }
                }
            }
            .alert("Información", isPresented: $mostrarAlerta) {
                Button("Aceptar", role: .cancel) { }
            } message: {
                Text(mensajeAlerta)
            }
            }
        }
    }
    
    private var etiquetaOrigenPlanNube: String {
        switch cloudManager.fuentePlan {
        case "apple_iap": return "App Store"
        case "mercadopago": return "Sincronía Web"
        case "google_play": return "Android"
        case "trial": return "Prueba gratuita (30 días)"
        case "promo": return "código promocional"
        case "review_demo": return "acceso demostrativo"
        default: return "Sincronía Web"
        }
    }

    private func vaciarDirectorio() {
        for p in pacientes {
            context.delete(p)
        }
        try? context.save()
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
        mensajeAlerta = "El directorio de pacientes ha sido vaciado exitosamente."
        mostrarAlerta = true
    }
}

// MARK: - Vista de Configuración de Glosas de Boletas SII
private struct LinkConfigurarGlosasRowView: View {
    let titulo: String
    let estiloCompacto: Bool
    @AppStorage(GlosasBoletaStorage.keyPrestacion) private var prestacionCustom = ""
    @AppStorage("prof_profesion") private var profesion = ""

    private var prestacionActiva: String {
        let limpia = prestacionCustom.trimmingCharacters(in: .whitespacesAndNewlines)
        return limpia.isEmpty ? GlosasBoletaStorage.prestacionSugerida(desdeProfesion: profesion) : limpia.uppercased()
    }

    var body: some View {
        HStack(spacing: 12) {
            iconoFilaAjuste("doc.text.magnifyingglass")
            VStack(alignment: .leading, spacing: 2) {
                Text(titulo)
                    .font(.subheadline.bold())
                Text("Prestación activa: \(prestacionActiva) • Presencial / Online")
                    .font(estiloCompacto ? .caption2 : .caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 2)
    }
}

struct ConfigurarGlosasBoletaView: View {
    @AppStorage(GlosasBoletaStorage.keyPrestacion) private var prestacionPersonalizada = ""
    @AppStorage(GlosasBoletaStorage.keyPlantillaPresencial) private var plantillaPresencial = GlosasBoletaStorage.plantillaPresencialPorDefecto
    @AppStorage(GlosasBoletaStorage.keyPlantillaOnline) private var plantillaOnline = GlosasBoletaStorage.plantillaOnlinePorDefecto
    @AppStorage(GlosasBoletaStorage.keyForzarModalidad) private var incluirModalidadAutomatica = true
    @State private var mostrarAlertaRestablecer = false

    private let sugerenciasPrestacion = [
        "Psicoterapia",
        "Atención Psicológica",
        "Evaluación Psicológica",
        "Kinesiología",
        "Fonoaudiología",
        "Nutrición",
        "Terapia Ocupacional",
        "Consulta Médica"
    ]

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Personaliza cómo se describe tu prestación ante el SII y las Isapres.")
                        .font(.subheadline.bold())
                    Text("Por ejemplo, si tu profesión es 'Psicólogo', aquí puedes definir 'Psicoterapia' y diferenciar entre atenciones presenciales u online.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)
            }

            Section("Prestación Clínica ({prestacion})") {
                TextField("Ej: Psicoterapia, Kinesiología, Nutrición", text: $prestacionPersonalizada)
                    .autocorrectionDisabled()

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(sugerenciasPrestacion, id: \.self) { opcion in
                            let seleccionada = prestacionPersonalizada.caseInsensitiveCompare(opcion) == .orderedSame
                            Button {
                                prestacionPersonalizada = opcion
                            } label: {
                                Text(opcion)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(seleccionada ? TemaSalud.primario : TemaSalud.primario.opacity(0.11))
                                    .foregroundStyle(seleccionada ? .white : TemaSalud.primario)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)
                }

                LabeledContent("Prestación activa en boletas") {
                    Text(GlosasBoletaStorage.prestacionEfectiva)
                        .font(.caption.bold())
                        .foregroundStyle(TemaSalud.primario)
                }
            }

            Section("Glosa por Modalidad de la Sesión") {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Sesión Presencial", systemImage: "person.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(TemaSalud.primario)
                    TextEditor(text: $plantillaPresencial)
                        .frame(minHeight: 68)
                        .font(.footnote)
                        .padding(6)
                        .background(TemaSalud.fondoSuave)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .padding(.vertical, 4)

                VStack(alignment: .leading, spacing: 6) {
                    Label("Sesión Online", systemImage: "video.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(TemaSalud.indigo)
                    TextEditor(text: $plantillaOnline)
                        .frame(minHeight: 68)
                        .font(.footnote)
                        .padding(6)
                        .background(TemaSalud.fondoSuave)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .padding(.vertical, 4)

                Toggle("Asegurar referencia a Presencial / Online si no aparece en el texto", isOn: $incluirModalidadAutomatica)
                    .font(.caption)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Variables automáticas disponibles:")
                        .font(.caption2.bold())
                        .foregroundStyle(.secondary)
                    Text("{prestacion} • {modalidad} • {profesional} • {rut} • {fecha}")
                        .font(.caption2.monospaced())
                        .foregroundStyle(TemaSalud.primario)
                }
                .padding(.vertical, 2)
            }

            Section("Vista Previa en Boleta SII") {
                tarjetaPreviewGlosa(
                    titulo: "Si la sesión es Presencial",
                    color: TemaSalud.primario,
                    texto: GlosasBoletaStorage.construirGlosa(modalidad: "Presencial", fecha: Date())
                )
                tarjetaPreviewGlosa(
                    titulo: "Si la sesión es Online",
                    color: TemaSalud.indigo,
                    texto: GlosasBoletaStorage.construirGlosa(modalidad: "Online", fecha: Date())
                )
            }

            Section("Formatos Rápidos") {
                Button("Usar Formato Completo Isapre / Fonasa") {
                    plantillaPresencial = "1x SESIÓN DE {prestacion} (PRESENCIAL) {profesional} RUT {rut} ({fecha})"
                    plantillaOnline = "1x SESIÓN DE {prestacion} (ONLINE) {profesional} RUT {rut} ({fecha})"
                }

                Button("Usar Formato Corto (Prestación + Modalidad)") {
                    plantillaPresencial = "SESIÓN DE {prestacion} - MODALIDAD PRESENCIAL ({fecha})"
                    plantillaOnline = "SESIÓN DE {prestacion} - MODALIDAD ONLINE ({fecha})"
                }

                Button("Restablecer valores sugeridos", role: .destructive) {
                    mostrarAlertaRestablecer = true
                }
            }
        }
        .navigationTitle("Glosa de Boletas")
        .navigationBarTitleDisplayMode(.inline)
        .alert("¿Restablecer Glosas?", isPresented: $mostrarAlertaRestablecer) {
            Button("Restablecer", role: .destructive) {
                GlosasBoletaStorage.restablecerPorDefecto()
                prestacionPersonalizada = ""
                plantillaPresencial = GlosasBoletaStorage.plantillaPresencialPorDefecto
                plantillaOnline = GlosasBoletaStorage.plantillaOnlinePorDefecto
                incluirModalidadAutomatica = true
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Volverás a las plantillas sugeridas por Sincronía manteniendo la referencia automática a la modalidad.")
        }
    }

    private func tarjetaPreviewGlosa(titulo: String, color: Color, texto: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(titulo)
                .font(.caption.bold())
                .foregroundStyle(color)
            Text(texto)
                .font(.caption.monospaced())
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Vistas de Personalización de Plantillas de Mensajes
struct PersonalizarPlantillasView: View {
    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Mensajes Automáticos Personalizables")
                        .font(.headline)
                        .foregroundStyle(TemaSalud.primario)
                    Text("Sincronía redacta tus mensajes con una propuesta profesional estándar. Puedes personalizar cualquier texto según tu estilo clínico y las variables como {paciente}, {fecha} o {monto} se completarán de forma automática.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
            
            Section("Plantillas Disponibles") {
                ForEach(TipoPlantillaMensaje.allCases) { tipo in
                    NavigationLink {
                        EditorPlantillaView(tipo: tipo)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: tipo.icono)
                                .font(.title2)
                                .foregroundStyle(TemaSalud.primario)
                                .frame(width: 36)
                            
                            VStack(alignment: .leading, spacing: 3) {
                                Text(tipo.titulo)
                                    .font(.subheadline.bold())
                                Text(tipo.descripcionCorta)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                            
                            Spacer()
                            
                            let esPersonalizada = PlantillasMensajesStorage.obtenerTexto(para: tipo) != tipo.textoPorDefecto
                            if esPersonalizada {
                                Text("Editada")
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(TemaSalud.primario.opacity(0.12))
                                    .foregroundStyle(TemaSalud.primario)
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle("Plantillas de Mensajes")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct EditorPlantillaView: View {
    let tipo: TipoPlantillaMensaje
    @Environment(\.dismiss) private var dismiss
    
    @State private var textoActual: String = ""
    @State private var mostrarAlertaRestablecer = false
    @State private var mostrarToastGuardado = false
    @State private var mostrarVistaPrevia = false
    @State private var modalidadVistaPrevia: ModalidadAtencion = .presencial
    
    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(tipo.titulo)
                        .font(.headline)
                    Text(tipo.descripcionCorta)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)
            }
            
            Section("Variables Rápidas (Toca para insertar)") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(tipo.variablesDisponibles, id: \.self) { variable in
                            Button {
                                textoActual.append(" \(variable)")
                            } label: {
                                Text(variable)
                                    .font(.caption.bold())
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(TemaSalud.primario.opacity(0.12))
                                    .foregroundStyle(TemaSalud.primario)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            
            Section("Contenido del Mensaje") {
                TextEditor(text: $textoActual)
                    .frame(minHeight: 220)
                    .font(.callout)
            }
            
            Section("Vista Previa con Datos de Ejemplo") {
                Toggle("Ver cómo lo recibirá el paciente", isOn: $mostrarVistaPrevia)
                if mostrarVistaPrevia {
                    if tipo == .confirmacionCita || tipo == .recordatorioSesion {
                        Picker("Modalidad de prueba", selection: $modalidadVistaPrevia) {
                            Text("Presencial").tag(ModalidadAtencion.presencial)
                            Text("Online").tag(ModalidadAtencion.online)
                        }
                        .pickerStyle(.segmented)
                        if modalidadVistaPrevia == .presencial {
                            Text("En citas presenciales el enlace virtual se omite automáticamente.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Text(textoVistaPrevia)
                        .font(.footnote)
                        .foregroundStyle(.primary)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(TemaSalud.fondoSuave)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
            
            Section {
                Button("Guardar Cambios") {
                    PlantillasMensajesStorage.guardarTexto(textoActual, para: tipo)
                    mostrarToastGuardado = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                        dismiss()
                    }
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .foregroundStyle(.white)
                .padding(.vertical, 6)
                .listRowBackground(TemaSalud.primario)
                
                Button("Restablecer a Propuesta Estándar", role: .destructive) {
                    mostrarAlertaRestablecer = true
                }
            }
        }
        .navigationTitle("Editar Plantilla")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            textoActual = PlantillasMensajesStorage.obtenerTexto(para: tipo)
        }
        .alert("¿Restablecer Plantilla?", isPresented: $mostrarAlertaRestablecer) {
            Button("Restablecer", role: .destructive) {
                PlantillasMensajesStorage.restablecer(tipo: tipo)
                textoActual = tipo.textoPorDefecto
            }
            Button("Cancelar", role: .cancel) { }
        } message: {
            Text("El texto volverá a la redacción oficial recomendada por Sincronía.")
        }
        .overlay(alignment: .bottom) {
            if mostrarToastGuardado {
                Text("✅ Plantilla guardada exitosamente")
                    .font(.subheadline.bold())
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .shadow(radius: 8)
                    .padding(.bottom, 20)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut, value: mostrarToastGuardado)
    }
    
    private var textoVistaPrevia: String {
        let linkEjemplo = modalidadVistaPrevia == .online
            ? (PerfilStorage.linkReunionVirtual.isEmpty ? "https://meet.google.com/abc-defg-hij" : PerfilStorage.linkReunionVirtual)
            : ""
        return PlantillasMensajesStorage.aplicarVariables(
            plantilla: textoActual,
            paciente: "Camila Rojas",
            receptor: "Camila Rojas",
            rutReceptor: "18.765.432-1",
            fecha: "miércoles 18 de noviembre",
            hora: "16:00",
            modalidad: modalidadVistaPrevia.rawValue,
            linkVirtual: linkEjemplo,
            monto: "$35.000",
            medioPago: "Transferencia bancaria",
            observacion: "Sesión completada",
            folioBoleta: "105",
            linkBoleta: "https://sii.cl/boleta/105"
        )
    }
}

// MARK: - Modelo y Vista del Paywall de Sincronía PRO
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





