import Foundation
import SwiftUI
import SwiftData

// MARK: - 1. Reloj, Formatos y Lenguaje Natural (Reglas §3 y §10)

enum SincroniaFormato {
    static let localeCL = Locale(identifier: "es_CL")
    static let zonaHorariaChile = TimeZone(identifier: "America/Santiago") ?? .current

    static let calendarioConsulta: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.locale = localeCL
        cal.timeZone = zonaHorariaChile
        cal.firstWeekday = 2 // Lunes
        return cal
    }()

    private static let dfFechaLarga: DateFormatter = {
        let df = DateFormatter()
        df.locale = localeCL
        df.timeZone = zonaHorariaChile
        df.dateFormat = "EEEE d 'de' MMMM"
        return df
    }()

    private static let dfFechaLargaConAnio: DateFormatter = {
        let df = DateFormatter()
        df.locale = localeCL
        df.timeZone = zonaHorariaChile
        df.dateFormat = "EEEE d 'de' MMMM 'de' yyyy"
        return df
    }()

    private static let dfFechaCompacta: DateFormatter = {
        let df = DateFormatter()
        df.locale = localeCL
        df.timeZone = zonaHorariaChile
        df.dateFormat = "EEE d MMM"
        return df
    }()

    private static let dfFechaCompactaConAnio: DateFormatter = {
        let df = DateFormatter()
        df.locale = localeCL
        df.timeZone = zonaHorariaChile
        df.dateFormat = "EEE d MMM yyyy"
        return df
    }()

    private static let dfDiaMes: DateFormatter = {
        let df = DateFormatter()
        df.locale = localeCL
        df.timeZone = zonaHorariaChile
        df.dateFormat = "d MMM"
        return df
    }()

    private static let dfDiaMesAnio: DateFormatter = {
        let df = DateFormatter()
        df.locale = localeCL
        df.timeZone = zonaHorariaChile
        df.dateFormat = "d MMM yyyy"
        return df
    }()

    private static let dfMesAno: DateFormatter = {
        let df = DateFormatter()
        df.locale = localeCL
        df.timeZone = zonaHorariaChile
        df.dateFormat = "MMMM yyyy"
        return df
    }()

    private static let dfHora: DateFormatter = {
        let df = DateFormatter()
        df.locale = localeCL
        df.timeZone = zonaHorariaChile
        df.dateFormat = "HH:mm"
        return df
    }()

    private static let nfPesos: NumberFormatter = {
        let nf = NumberFormatter()
        nf.numberStyle = .currency
        nf.locale = localeCL
        nf.maximumFractionDigits = 0
        nf.minimumFractionDigits = 0
        return nf
    }()

    /// Capitaliza únicamente la letra inicial de la cadena (evita "Miércoles 16 De Diciembre").
    static func capitalizarInicial(_ texto: String) -> String {
        let limpio = texto.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let primero = limpio.first else { return "" }
        return String(primero).uppercased(with: localeCL) + limpio.dropFirst()
    }

    static func fechaLarga(_ fecha: Date, capitalizarInicio: Bool = false, incluirAnioSiDistintoDe referencia: Date? = nil) -> String {
        let base: String
        if let ref = referencia,
           calendarioConsulta.component(.year, from: fecha) != calendarioConsulta.component(.year, from: ref) {
            base = dfFechaLargaConAnio.string(from: fecha)
        } else {
            base = dfFechaLarga.string(from: fecha)
        }
        return capitalizarInicio ? capitalizarInicial(base) : base.lowercased(with: localeCL)
    }

    static func fechaCompacta(
        _ fecha: Date,
        capitalizarInicio: Bool = true,
        incluirAnioSiDistintoDe referencia: Date? = nil
    ) -> String {
        let formato: DateFormatter
        if let ref = referencia,
           calendarioConsulta.component(.year, from: fecha) != calendarioConsulta.component(.year, from: ref) {
            formato = dfFechaCompactaConAnio
        } else {
            formato = dfFechaCompacta
        }
        let raw = formato.string(from: fecha).replacingOccurrences(of: ".", with: "")
        return capitalizarInicio ? capitalizarInicial(raw) : raw.lowercased(with: localeCL)
    }

    static func fechaDiaMes(_ fecha: Date, referenciaAnio: Date? = nil) -> String {
        let formatter: DateFormatter
        if let ref = referenciaAnio,
           calendarioConsulta.component(.year, from: fecha) != calendarioConsulta.component(.year, from: ref) {
            formatter = dfDiaMesAnio
        } else {
            formatter = dfDiaMes
        }
        return formatter.string(from: fecha)
            .replacingOccurrences(of: ".", with: "")
            .lowercased(with: localeCL)
    }

    static func mesAno(_ fecha: Date) -> String {
        capitalizarInicial(dfMesAno.string(from: fecha))
    }

    static func hora(_ fecha: Date, incluirHrs: Bool = false) -> String {
        let base = dfHora.string(from: fecha)
        return incluirHrs ? "\(base) hrs" : base
    }

    private static let nfEnteroConMiles: NumberFormatter = {
        let nf = NumberFormatter()
        nf.numberStyle = .decimal
        nf.locale = localeCL
        nf.maximumFractionDigits = 0
        nf.minimumFractionDigits = 0
        return nf
    }()

    static func enteroConSeparadorMiles(_ valor: Int) -> String {
        nfEnteroConMiles.string(from: NSNumber(value: max(0, valor))) ?? "\(max(0, valor))"
    }

    /// Formatea entrada monetaria CLP conservando cursor, borrado sobre separadores y distinción vacío vs cero.
    static func procesarEdicionPesos(
        textoActual: String,
        rango: NSRange,
        reemplazo: String
    ) -> (textoFormateado: String, valor: Int, estaVacio: Bool, indiceCursorUTF16: Int) {
        let nsActual = textoActual as NSString
        var rangoEfectivo = rango

        // Si el usuario borra justo un punto separador o el signo $, borra también el dígito previo
        if reemplazo.isEmpty && rangoEfectivo.length == 1 && rangoEfectivo.location > 0 && rangoEfectivo.location <= nsActual.length {
            let eliminado = nsActual.substring(with: rangoEfectivo)
            if eliminado == "." || eliminado == "$" {
                var locBuscar = rangoEfectivo.location - 1
                while locBuscar >= 0 {
                    let ch = nsActual.substring(with: NSRange(location: locBuscar, length: 1))
                    if ch.rangeOfCharacter(from: .decimalDigits) != nil {
                        rangoEfectivo = NSRange(location: locBuscar, length: (rangoEfectivo.location + 1) - locBuscar)
                        break
                    }
                    if locBuscar == 0 { break }
                    locBuscar -= 1
                }
            }
        }

        let safeLoc = min(max(0, rangoEfectivo.location), nsActual.length)
        let safeLen = min(max(0, rangoEfectivo.length), nsActual.length - safeLoc)
        let safeRange = NSRange(location: safeLoc, length: safeLen)

        let sustituido = nsActual.replacingCharacters(in: safeRange, with: reemplazo) as NSString
        let hastaCursor = min(sustituido.length, safeRange.location + (reemplazo as NSString).length)
        let prefijoHastaCursor = sustituido.substring(to: hastaCursor)
        let digitosAntesCursor = prefijoHastaCursor.filter(\.isNumber).count

        let todosDigitos = String((sustituido as String).filter(\.isNumber).prefix(9))
        if todosDigitos.isEmpty {
            return ("", 0, true, 0)
        }

        let valor = Int(todosDigitos) ?? 0
        let formateado = "$\(enteroConSeparadorMiles(valor))"
        let nsFormateado = formateado as NSString

        if digitosAntesCursor == 0 {
            return (formateado, valor, false, min(1, nsFormateado.length))
        }

        var contados = 0
        var posUTF16 = nsFormateado.length
        for i in 0..<nsFormateado.length {
            let u = nsFormateado.character(at: i)
            if let scalar = UnicodeScalar(u), CharacterSet.decimalDigits.contains(scalar) {
                contados += 1
                if contados >= digitosAntesCursor {
                    posUTF16 = i + 1
                    break
                }
            }
        }
        return (formateado, valor, false, posUTF16)
    }

    static func pesos(_ valor: Int) -> String {
        if valor < 0 {
            let positivo = nfPesos.string(from: NSNumber(value: abs(valor))) ?? "$\(abs(valor))"
            return "-\(positivo)"
        }
        return nfPesos.string(from: NSNumber(value: valor)) ?? "$\(valor)"
    }

    static func plural(_ cantidad: Int, _ singular: String, _ pluralTexto: String) -> String {
        "\(cantidad) \(cantidad == 1 ? singular : pluralTexto)"
    }

    static func rangoHorario(_ inicio: Date, duracionMinutos: Int) -> String {
        let fin = inicio.addingTimeInterval(TimeInterval(max(1, duracionMinutos) * 60))
        return "\(hora(inicio)) – \(hora(fin))"
    }

    static func duracionBloqueo(_ minutos: Int) -> String {
        let limpio = max(1, minutos)
        if limpio < 60 {
            return "Duración: \(limpio) min"
        }
        let horas = limpio / 60
        let resto = limpio % 60
        if resto == 0 {
            return horas == 1 ? "Duración: 1 hora" : "Duración: \(horas) horas"
        }
        return "Duración: \(horas) h \(resto) min"
    }

    static func primerNombre(_ nombreCompleto: String) -> String {
        let limpio = nombreCompleto.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpio.isEmpty else { return "" }
        let prefijos = Set(["dra.", "dr.", "ps.", "lic.", "klgo.", "klga.", "fono.", "nut.", "prof."])
        let partes = limpio.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        for parte in partes {
            if !prefijos.contains(parte.lowercased()) {
                return parte
            }
        }
        return partes.first ?? limpio
    }

    static func inicialesPerfil(_ nombreCompleto: String) -> String {
        let limpio = nombreCompleto
            .replacingOccurrences(of: "(Demo)", with: "", options: .caseInsensitive)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpio.isEmpty else { return "" }
        let prefijos = Set(["dra.", "dr.", "ps.", "lic.", "klgo.", "klga.", "fono.", "nut.", "prof."])
        let partesValidas = limpio
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)
            .filter { !prefijos.contains($0.lowercased()) }
        let fuente = partesValidas.isEmpty ? limpio.split(whereSeparator: { $0.isWhitespace }).map(String.init) : partesValidas
        var iniciales = ""
        for token in fuente {
            if let letra = token.first(where: { $0.isLetter }) {
                iniciales.append(String(letra).uppercased(with: localeCL))
                if iniciales.count == 2 { break }
            }
        }
        return iniciales
    }

    static func normalizarParaBusqueda(_ texto: String) -> String {
        let sinDiacriticos = texto
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: localeCL)
            .lowercased(with: localeCL)
        return sinDiacriticos
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
}

// MARK: - 2. Persistencia Ligera de Cierre de Saldo Parcial

enum SincroniaCierreSaldoStorage {
    private static let keyCerradas = "sincronia_citas_saldo_cerrado_v1"

    static var citasCerradas: Set<String> {
        get { Set(UserDefaults.standard.stringArray(forKey: keyCerradas) ?? []) }
        set { UserDefaults.standard.set(Array(newValue).sorted(), forKey: keyCerradas) }
    }

    static func marcarSaldoCerrado(citaID: UUID) {
        var actual = citasCerradas
        actual.insert(citaID.uuidString.lowercased())
        citasCerradas = actual
    }

    static func desmarcarSaldoCerrado(citaID: UUID) {
        var actual = citasCerradas
        actual.remove(citaID.uuidString.lowercased())
        citasCerradas = actual
    }

    static func estaCerrada(citaID: UUID) -> Bool {
        citasCerradas.contains(citaID.uuidString.lowercased())
    }

    static func tieneMarcadorEnObservacion(_ observacion: String) -> Bool {
        let norm = SincroniaFormato.normalizarParaBusqueda(observacion)
        let claves = ["saldo cerrado", "pago completo acordado", "precio acordado", "arancel ajustado", "cerrada con abono"]
        return claves.contains { norm.contains($0) }
    }
}

// MARK: - 3. Resolución Única de Plan / Suscripción (Resuelve Discrepancia #10)

enum PlanEfectivoCuenta: Equatable {
    case proAppStore(nombrePlan: String)
    case proPruebaGratuita(diasRestantes: Int?)
    case proCuentaNube
    case proSimuladoDebug
    case esencial

    var tituloCorto: String {
        switch self {
        case .proAppStore(let nombre): return nombre.isEmpty ? "Sincronía PRO" : "PRO · \(nombre)"
        case .proPruebaGratuita(let dias):
            if let dias, dias > 0 {
                return "Prueba PRO · \(SincroniaFormato.plural(dias, "día restante", "días restantes"))"
            }
            return "Prueba PRO activa"
        case .proCuentaNube: return "Sincronía PRO"
        case .proSimuladoDebug: return "Simulación PRO (Solo Debug)"
        case .esencial: return "Esencial (Gratis)"
        }
    }

    var esProInterfaz: Bool {
        switch self {
        case .esencial: return false
        case .proAppStore, .proPruebaGratuita, .proCuentaNube, .proSimuladoDebug: return true
        }
    }

    var esSoloSimulacionDebug: Bool {
        if case .proSimuladoDebug = self { return true }
        return false
    }

    static func resolver(
        storeKitTienePro: Bool,
        planActivoID: String?,
        cloudPlanRaw: String?,
        diasRestantesTrial: Int?,
        simulacionDebugActiva: Bool
    ) -> PlanEfectivoCuenta {
        if storeKitTienePro {
            let nombre: String
            switch planActivoID {
            case SincroniaProductoID.anual: nombre = "Anual"
            case SincroniaProductoID.semestral: nombre = "Semestral"
            case SincroniaProductoID.mensual: nombre = "Mensual"
            default: nombre = "App Store"
            }
            return .proAppStore(nombrePlan: nombre)
        }
        let cloudLower = (cloudPlanRaw ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if cloudLower == "trial" || cloudLower == "prueba" {
            return .proPruebaGratuita(diasRestantes: diasRestantesTrial)
        }
        if cloudLower == "pro" || cloudLower == "active" {
            return .proCuentaNube
        }
        #if DEBUG
        if simulacionDebugActiva {
            return .proSimuladoDebug
        }
        #endif
        return .esencial
    }
}

// MARK: - 4. Reglas Comunes de Sesión, Pagos y Boletas (§3 y §11)

enum CampoFocoFormularioPaciente: Hashable {
    case nombre
    case rut
    case rutReceptor
    case nombreReceptor
    case valorSesion
}

struct FaltantesDatosBoleta: Equatable {
    let faltaRutEmisor: Bool
    let faltaClaveSII: Bool
    let faltaRutReceptor: Bool
    let faltaNombreReceptor: Bool

    var hayFaltantesBloqueantes: Bool {
        faltaRutEmisor || faltaClaveSII || faltaRutReceptor || faltaNombreReceptor
    }

    var necesitaDatosEnPerfil: Bool {
        faltaRutEmisor || faltaClaveSII
    }

    var necesitaDatosEnPaciente: Bool {
        faltaRutReceptor || faltaNombreReceptor
    }

    var soloFaltaRutReceptor: Bool {
        !faltaRutEmisor && !faltaClaveSII && faltaRutReceptor && !faltaNombreReceptor
    }

    var tituloAccionCorta: String {
        if necesitaDatosEnPerfil { return "Completar datos SII" }
        if soloFaltaRutReceptor { return "Completar RUT" }
        return "Completar datos del receptor"
    }

    var resumenLegible: String {
        var partes: [String] = []
        if faltaRutEmisor { partes.append("tu RUT SII") }
        if faltaClaveSII { partes.append("tu clave tributaria SII") }
        if faltaRutReceptor { partes.append("el RUT del receptor") }
        if faltaNombreReceptor { partes.append("el nombre del receptor") }
        guard !partes.isEmpty else { return "" }
        if partes.count == 1 { return "Falta \(partes[0])" }
        return "Falta \(partes.dropLast().joined(separator: ", ")) y \(partes.last ?? "")"
    }
}

struct ConfiguracionSIIEvaluacion {
    let regimen: RegimenBoletaSII
    let rutEmisor: String
    let tieneClaveSII: Bool
    let requerirClaveEnApp: Bool

    @MainActor
    static func actualDesdePerfil() -> ConfiguracionSIIEvaluacion {
        ConfiguracionSIIEvaluacion(
            regimen: PerfilStorage.regimenActivo,
            rutEmisor: PerfilStorage.rutSII,
            tieneClaveSII: !PerfilStorage.claveTributaria.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            requerirClaveEnApp: true
        )
    }

    static let demoCompleta = ConfiguracionSIIEvaluacion(
        regimen: .emisor,
        rutEmisor: "12.345.678-5",
        tieneClaveSII: true,
        requerirClaveEnApp: false
    )

    func validarParaPaciente(_ paciente: Paciente?, modoDemo: Bool = false) -> FaltantesDatosBoleta? {
        if modoDemo { return nil }
        let rutEmisorValido = ValidadorRUT.esValido(rutEmisor)
        let faltaClave = requerirClaveEnApp && !tieneClaveSII

        let receptor = paciente?.receptorFiscal
        let requiereOtroReceptor = (paciente?.boletaAOtro ?? false) || (paciente?.esMenorDeEdad ?? false)
        let requiereRutReceptor = !regimen.esEBoleta || requiereOtroReceptor
        let rutReceptorTexto = receptor?.rut.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let faltaRutReceptor = requiereRutReceptor && (rutReceptorTexto.isEmpty || !ValidadorRUT.esValido(rutReceptorTexto))

        let nombreReceptorTexto = receptor?.nombre.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let faltaNombreReceptor = requiereOtroReceptor && nombreReceptorTexto.isEmpty

        let faltantes = FaltantesDatosBoleta(
            faltaRutEmisor: !rutEmisorValido,
            faltaClaveSII: faltaClave,
            faltaRutReceptor: faltaRutReceptor,
            faltaNombreReceptor: faltaNombreReceptor
        )
        return faltantes.hayFaltantesBloqueantes ? faltantes : nil
    }
}

enum AccionPrioritariaSesion: Equatable {
    case confirmarAsistencia
    case cobrar
    case emitirBoleta
    case completarDatosBoleta(necesitaPerfil: Bool)
    case enviarBoleta
    case compartirBoleta
    case verDetalle
    case ninguno
}

enum EstadoOperacionSesion: Equatable {
    case agendada
    case enCurso(pagada: Bool)
    case pagoAnticipado(montoPagado: Int)
    case asistenciaPorConfirmar
    case pagadaAsistenciaPorConfirmar(montoPagado: Int)
    case porCobrar(montoPendiente: Int, esSaldoParcial: Bool)
    case porEmitir
    case faltanDatosParaEmitir(FaltantesDatosBoleta)
    case emitidaPendienteEnvio(folio: Int?)
    case emitidaYEnviada(folio: Int?, canal: String)
    case realizadaSinCobro
    case inasistenciaSinCobro
    case cancelada(pagada: Bool)

    var tituloBadge: String {
        switch self {
        case .agendada:
            return "Agendada"
        case .enCurso(let pagada):
            return pagada ? "En horario de sesión · Pago anticipado" : "En horario de sesión"
        case .pagoAnticipado:
            return "Pago anticipado"
        case .asistenciaPorConfirmar:
            return "Asistencia por confirmar"
        case .pagadaAsistenciaPorConfirmar:
            return "Pagada · Asistencia por confirmar"
        case .porCobrar(let monto, let esParcial):
            let prefijo = esParcial ? "Saldo pendiente" : "Por cobrar"
            return "\(prefijo) · \(SincroniaFormato.pesos(monto))"
        case .porEmitir:
            return "Por emitir"
        case .faltanDatosParaEmitir:
            return "Faltan datos para emitir"
        case .emitidaPendienteEnvio(let folio):
            return folio.map { "Emitida · N° \($0) · Envío pendiente" } ?? "Emitida · Envío pendiente"
        case .emitidaYEnviada(let folio, _):
            return folio.map { "Enviada · N° \($0)" } ?? "Enviada"
        case .realizadaSinCobro:
            return "Realizada"
        case .inasistenciaSinCobro:
            return "No asistió · Sin cobro"
        case .cancelada(let pagada):
            return pagada ? "Cancelada · Pago registrado" : "Cancelada"
        }
    }

    var tituloCortoBadge: String {
        switch self {
        case .agendada: return "Agendada"
        case .enCurso: return "En horario de sesión"
        case .pagoAnticipado: return "Pago anticipado"
        case .asistenciaPorConfirmar: return "Por confirmar"
        case .pagadaAsistenciaPorConfirmar: return "Pagada · Por confirmar"
        case .porCobrar(let monto, let esParcial):
            return esParcial ? "Saldo \(SincroniaFormato.pesos(monto))" : "Por cobrar · \(SincroniaFormato.pesos(monto))"
        case .porEmitir: return "Por emitir"
        case .faltanDatosParaEmitir: return "Faltan datos"
        case .emitidaPendienteEnvio(let folio):
            return folio.map { "Emitida N° \($0)" } ?? "Emitida"
        case .emitidaYEnviada(let folio, _):
            return folio.map { "Enviada N° \($0)" } ?? "Enviada"
        case .realizadaSinCobro: return "Realizada"
        case .inasistenciaSinCobro: return "No asistió"
        case .cancelada: return "Cancelada"
        }
    }

    var color: Color {
        switch self {
        case .agendada:
            return TemaSalud.primario
        case .pagoAnticipado:
            return Color(red: 0.04, green: 0.56, blue: 0.54)
        case .enCurso:
            return TemaSalud.indigo
        case .asistenciaPorConfirmar:
            return TemaSalud.advertencia
        case .pagadaAsistenciaPorConfirmar:
            return Color(red: 0.08, green: 0.48, blue: 0.72)
        case .porCobrar:
            return TemaSalud.alerta
        case .porEmitir:
            return TemaSalud.pagadoSinBoleta
        case .faltanDatosParaEmitir:
            return Color(red: 0.85, green: 0.35, blue: 0.12)
        case .emitidaPendienteEnvio:
            return Color(red: 0.16, green: 0.68, blue: 0.52)
        case .emitidaYEnviada:
            return TemaSalud.exito
        case .realizadaSinCobro:
            return Color(red: 0.38, green: 0.62, blue: 0.28)
        case .inasistenciaSinCobro:
            return Color(red: 0.58, green: 0.42, blue: 0.28)
        case .cancelada:
            return .secondary
        }
    }

    var icono: String {
        switch self {
        case .agendada: return "calendar"
        case .enCurso: return "waveform.circle.fill"
        case .pagoAnticipado: return "creditcard.fill"
        case .asistenciaPorConfirmar, .pagadaAsistenciaPorConfirmar: return "clock.badge.questionmark"
        case .porCobrar: return "dollarsign.circle.fill"
        case .porEmitir: return "doc.badge.plus"
        case .faltanDatosParaEmitir: return "exclamationmark.triangle.fill"
        case .emitidaPendienteEnvio: return "checkmark.seal.fill"
        case .emitidaYEnviada: return "paperplane.circle.fill"
        case .realizadaSinCobro: return "checkmark.circle.fill"
        case .inasistenciaSinCobro: return "person.fill.xmark"
        case .cancelada: return "xmark.circle"
        }
    }

    var accionPrincipal: AccionPrioritariaSesion {
        switch self {
        case .agendada, .pagoAnticipado:
            return .verDetalle
        case .enCurso, .asistenciaPorConfirmar, .pagadaAsistenciaPorConfirmar:
            return .confirmarAsistencia
        case .porCobrar:
            return .cobrar
        case .porEmitir:
            return .emitirBoleta
        case .faltanDatosParaEmitir(let faltantes):
            return .completarDatosBoleta(necesitaPerfil: faltantes.necesitaDatosEnPerfil)
        case .emitidaPendienteEnvio:
            return .enviarBoleta
        case .emitidaYEnviada:
            return .compartirBoleta
        case .realizadaSinCobro, .inasistenciaSinCobro, .cancelada:
            return .ninguno
        }
    }

    var tituloAccionPrincipal: String? {
        switch self {
        case .faltanDatosParaEmitir(let faltantes):
            return faltantes.tituloAccionCorta
        default:
            switch accionPrincipal {
            case .confirmarAsistencia: return "Confirmar asistencia"
            case .cobrar: return "Registrar pago"
            case .emitirBoleta: return "Revisar boleta"
            case .completarDatosBoleta(let necesitaPerfil):
                return necesitaPerfil ? "Completar datos SII" : "Completar datos del receptor"
            case .enviarBoleta, .compartirBoleta: return "Compartir boleta"
            case .verDetalle, .ninguno: return nil
            }
        }
    }
}

struct SaldoCitaCalculado {
    let arancelReferencia: Int
    let totalPagado: Int
    let saldoPendiente: Int
    let saldoCerrado: Bool

    var estaPagadaCompleta: Bool {
        saldoPendiente == 0 && (totalPagado > 0 || saldoCerrado)
    }

    var tieneAbonoParcial: Bool {
        totalPagado > 0 && saldoPendiente > 0
    }
}

enum SincroniaReglasSesion {
    static func fechaFin(_ cita: Cita) -> Date {
        cita.fecha.addingTimeInterval(TimeInterval(max(1, cita.duracion) * 60))
    }

    static func estaEnCurso(_ cita: Cita, ahora: Date = Date()) -> Bool {
        guard cita.estado == .agendada else { return false }
        let fin = fechaFin(cita)
        return cita.fecha <= ahora && fin > ahora
    }

    /// Verdadero cuando el inicio de la sesión aún es futuro respecto a `ahora`.
    static func esSesionFutura(_ cita: Cita, ahora: Date = Date()) -> Bool {
        ahora < cita.fecha
    }

    /// Solo se permite registrar asistencia (`Realizada` / `No asistió`) cuando la sesión ya comenzó (`ahora >= cita.fecha`).
    static func permiteRegistrarAsistencia(_ cita: Cita, ahora: Date = Date()) -> Bool {
        !esSesionFutura(cita, ahora: ahora)
    }

    enum ErrorCambioEstadoCita: LocalizedError, Equatable {
        case sesionFuturaNoPermiteAsistencia

        var errorDescription: String? {
            switch self {
            case .sesionFuturaNoPermiteAsistencia:
                return "No es posible registrar asistencia antes de la hora de inicio de la sesión."
            }
        }
    }

    @discardableResult
    static func validarYAplicarEstado(
        _ cita: Cita,
        nuevoEstado: EstadoCita,
        cobrarInasistencia: Bool,
        ahora: Date = Date()
    ) throws -> (estadoAnterior: EstadoCita, cobrarAnterior: Bool) {
        if (nuevoEstado == .realizada || nuevoEstado == .inasistencia),
           !permiteRegistrarAsistencia(cita, ahora: ahora) {
            throw ErrorCambioEstadoCita.sesionFuturaNoPermiteAsistencia
        }
        let anterior = cita.estado
        let cobrarAnterior = cita.cobrarInasistencia
        cita.estado = nuevoEstado
        cita.cobrarInasistencia = (nuevoEstado == .inasistencia) ? cobrarInasistencia : false
        return (anterior, cobrarAnterior)
    }

    /// Sesión agendada cuyo bloque horario ya finalizó y aún no ha sido confirmada como realizada, inasistencia o cancelada.
    static func esPasadaSinConfirmar(_ cita: Cita, ahora: Date = Date()) -> Bool {
        guard cita.estado == .agendada else { return false }
        if cita.duracion <= 0 {
            return cita.fecha < ahora
        }
        return fechaFin(cita) <= ahora
    }

    /// Sesión agendada vigente (en curso o futura). Nunca incluye citas pasadas sin confirmar.
    static func esAgendadaVigente(_ cita: Cita, ahora: Date = Date()) -> Bool {
        cita.estado == .agendada && !esPasadaSinConfirmar(cita, ahora: ahora)
    }

    static func saldoCita(
        _ cita: Cita,
        pagosCita: [Pago],
        paciente: Paciente?
    ) -> SaldoCitaCalculado {
        let arancel = max(0, paciente?.valorSesion ?? 35000)
        let totalPagado = pagosCita.reduce(0) { $0 + max(0, $1.monto) }
        let tieneBoleta = pagosCita.contains { $0.boletaEmitida }
        let cerradaManual = SincroniaCierreSaldoStorage.estaCerrada(citaID: cita.id)
            || pagosCita.contains { SincroniaCierreSaldoStorage.tieneMarcadorEnObservacion($0.observacion) }
        let cerrada = tieneBoleta || cerradaManual

        let esExigible = cita.habilitaCobroYBoleta
        guard esExigible else {
            return SaldoCitaCalculado(
                arancelReferencia: arancel,
                totalPagado: totalPagado,
                saldoPendiente: 0,
                saldoCerrado: cerrada
            )
        }

        if pagosCita.isEmpty {
            return SaldoCitaCalculado(
                arancelReferencia: arancel,
                totalPagado: 0,
                saldoPendiente: arancel,
                saldoCerrado: cerrada
            )
        }

        if cerrada || totalPagado >= arancel {
            return SaldoCitaCalculado(
                arancelReferencia: arancel,
                totalPagado: totalPagado,
                saldoPendiente: 0,
                saldoCerrado: cerrada
            )
        }

        return SaldoCitaCalculado(
            arancelReferencia: arancel,
            totalPagado: totalPagado,
            saldoPendiente: max(0, arancel - totalPagado),
            saldoCerrado: false
        )
    }

    static func resolverEstadoOperacion(
        cita: Cita,
        pagosCita: [Pago],
        paciente: Paciente?,
        configSII: ConfiguracionSIIEvaluacion,
        modoDemo: Bool = false,
        ahora: Date = Date()
    ) -> EstadoOperacionSesion {
        let pagosOrdenados = pagosCita.sorted { $0.fecha > $1.fecha }
        let totalPagado = pagosOrdenados.reduce(0) { $0 + max(0, $1.monto) }
        let hayPago = !pagosOrdenados.isEmpty
        let pagoPrincipal = pagosOrdenados.first(where: { $0.boletaEmitida }) ?? pagosOrdenados.first

        if let pago = pagoPrincipal, pago.boletaEmitida {
            if pago.documentoEnviado {
                return .emitidaYEnviada(folio: pago.folioBoleta, canal: pago.documentoEnviadoCanal)
            }
            return .emitidaPendienteEnvio(folio: pago.folioBoleta)
        }

        switch cita.estado {
        case .cancelada:
            return .cancelada(pagada: hayPago)

        case .inasistencia:
            if !cita.cobrarInasistencia && !hayPago {
                return .inasistenciaSinCobro
            }
            return resolverEstadoExigible(
                cita: cita,
                pagosCita: pagosOrdenados,
                paciente: paciente,
                configSII: configSII,
                modoDemo: modoDemo
            )

        case .agendada:
            if esPasadaSinConfirmar(cita, ahora: ahora) {
                return hayPago
                    ? .pagadaAsistenciaPorConfirmar(montoPagado: totalPagado)
                    : .asistenciaPorConfirmar
            }
            if estaEnCurso(cita, ahora: ahora) {
                return .enCurso(pagada: hayPago)
            }
            return hayPago ? .pagoAnticipado(montoPagado: totalPagado) : .agendada

        case .realizada:
            return resolverEstadoExigible(
                cita: cita,
                pagosCita: pagosOrdenados,
                paciente: paciente,
                configSII: configSII,
                modoDemo: modoDemo
            )
        }
    }

    private static func resolverEstadoExigible(
        cita: Cita,
        pagosCita: [Pago],
        paciente: Paciente?,
        configSII: ConfiguracionSIIEvaluacion,
        modoDemo: Bool
    ) -> EstadoOperacionSesion {
        let saldo = saldoCita(cita, pagosCita: pagosCita, paciente: paciente)
        if saldo.saldoPendiente > 0 {
            return .porCobrar(
                montoPendiente: saldo.saldoPendiente,
                esSaldoParcial: saldo.tieneAbonoParcial
            )
        }
        if !pagosCita.isEmpty {
            if let faltantes = configSII.validarParaPaciente(paciente, modoDemo: modoDemo) {
                return .faltanDatosParaEmitir(faltantes)
            }
            return .porEmitir
        }
        // Arancel $0 sin pago: sesión realizada sin cobro pendiente
        return .realizadaSinCobro
    }
}

// MARK: - 5. Calculador Único y Compartido de Métricas Consulta (§3, §5, §8, §11)

enum PeriodoEstadisticasFinanzas: String, CaseIterable, Identifiable {
    case semana = "Semana"
    case mes = "Mes"
    case anio = "Año"
    var id: String { rawValue }
}

struct ItemPorCobrar: Identifiable {
    let cita: Cita
    let paciente: Paciente?
    let totalPagado: Int
    let montoPendiente: Int
    let esSaldoParcial: Bool
    var id: UUID { cita.id }
}

struct ItemBoletaPendiente: Identifiable {
    enum Categoria {
        case listaParaEmitir
        case pagoAnticipadoEnEspera
        case abonoParcialEnEspera
        case pagoSinSesionAsociada
    }

    let pago: Pago
    let cita: Cita?
    let paciente: Paciente?
    let categoria: Categoria
    let faltantes: FaltantesDatosBoleta?
    var id: UUID { pago.id }
}

struct ItemProximaSesion: Identifiable {
    let cita: Cita
    let paciente: Paciente?
    let yaPagada: Bool
    let montoPrevisto: Int
    var id: UUID { cita.id }
}

struct PuntoSerieIngresos: Identifiable {
    let id: String
    let etiqueta: String
    let bruto: Int
    let cantidadPagos: Int
    let fechaInicio: Date
}

struct ResumenConsultaCompartido {
    // Finanzas - Por cobrar (global y del período)
    let itemsPorCobrarGlobal: [ItemPorCobrar]
    let montoPorCobrarGlobal: Int
    let itemsPorCobrarPeriodo: [ItemPorCobrar]
    let montoPorCobrarPeriodo: Int

    // Pasadas sin confirmar (SIEMPRE incluye pagadas y no pagadas — corrige discrepancia #1 y #4)
    let pasadasPorConfirmar: [Cita]
    let pasadasPorConfirmarSinPagoCount: Int
    let pasadasPorConfirmarConPagoCount: Int

    // Ingresos del período (fecha de Pago)
    let pagosPeriodo: [Pago]
    let ingresosRecibidosBruto: Int
    let ingresosRecibidosLiquido: Int
    let retencionSIITotal: Int
    let retencionSIIConfirmada: Int
    let retencionSIIEstimada: Int
    let liquidoConfirmado: Int
    let liquidoEstimado: Int
    let tasasRetencionAplicadasBps: [Int]
    let modoRetencionEstimadoDominante: String
    let pagosDeSesionesRealizadasMonto: Int
    let pagosAnticipadosMonto: Int
    let pagosAnticipadosCount: Int
    let pagosSinCitaMonto: Int
    let pagosSinCitaCount: Int

    // Actividad clínica del período (fecha de Cita)
    let realizadasPeriodo: [Cita]
    let futurasPeriodo: [ItemProximaSesion]
    let inasistenciasPeriodoCount: Int
    let canceladasPeriodoCount: Int
    let pasadasSinConfirmarPeriodoCount: Int

    // Promedio consistente sobre realizadas del período (nil -> "Sin datos")
    let promedioPorSesionRealizada: Int?
    let valorProducidoRealizadasPeriodo: Int

    // Ingresos previstos (futuras agendadas sin pago en el período)
    let montoIngresosPrevistosPeriodo: Int
    let futurasPendientesPagoPeriodoCount: Int

    // Ingresos previstos globales desde ahora
    let futurasDesdeAhora: [ItemProximaSesion]
    let montoIngresosPrevistosGlobal: Int

    // Boletas SII (estado actual global)
    let boletasListasParaEmitir: [ItemBoletaPendiente]
    let boletasFaltanDatosCount: Int
    let pagosAnticipadosEnEsperaBoleta: [ItemBoletaPendiente]
    let pagosAbonoParcialEnEsperaBoleta: [ItemBoletaPendiente]
    let pagosSinCitaSinBoleta: [ItemBoletaPendiente]
    let pagosCanceladasSinBoleta: [ItemBoletaPendiente]
    let boletasEmitidas: [Pago]
    let boletasEmitidasSinEnviar: [Pago]
    let boletasEmitidasEnviadas: [Pago]

    // Modalidades reales (de sesiones realizadas en el período) y futuras agendadas
    let realizadasPresencialesPeriodo: Int
    let realizadasOnlinePeriodo: Int
    let futurasPresencialesPeriodo: Int
    let futurasOnlinePeriodo: Int

    // Ocupación y analítica clínica delegada
    let analiticaClinica: ResumenAnaliticaClinica

    // Desglose tributario del período
    let boletasEmitidasPeriodoCount: Int
    let boletasPendientesEnPagosPeriodoCount: Int
    let pagosPeriodoSinBoletaRealizadasCount: Int
    let pagosPeriodoSinBoletaFuturasCount: Int
    let pagosPeriodoSinBoletaPorConfirmarCount: Int
    let pagosPeriodoSinBoletaCanceladasCount: Int
    let pagosPeriodoSinBoletaSinCitaCount: Int

    // Conteo por estado de boletas sobre el total
    var totalPendientesEmisionAccionables: Int {
        boletasListasParaEmitir.count
    }
}

enum SincroniaMetricasConsulta {
    static func rangoPeriodo(
        modo: PeriodoEstadisticasFinanzas,
        fechaAncla: Date,
        calendario: Calendar = SincroniaFormato.calendarioConsulta
    ) -> (inicio: Date, finExclusivo: Date, titulo: String) {
        switch modo {
        case .semana:
            let interval = calendario.dateInterval(of: .weekOfYear, for: fechaAncla)
            let ini = interval?.start ?? calendario.startOfDay(for: fechaAncla)
            let fin = calendario.date(byAdding: .day, value: 7, to: ini) ?? ini.addingTimeInterval(7 * 86400)
            let finInclusivo = calendario.date(byAdding: .day, value: 6, to: ini) ?? ini
            let titulo = "\(SincroniaFormato.fechaDiaMes(ini)) al \(SincroniaFormato.fechaDiaMes(finInclusivo, referenciaAnio: ini))"
            return (ini, fin, SincroniaFormato.capitalizarInicial(titulo))
        case .mes:
            let comps = calendario.dateComponents([.year, .month], from: fechaAncla)
            let ini = calendario.date(from: comps) ?? calendario.startOfDay(for: fechaAncla)
            let fin = calendario.date(byAdding: .month, value: 1, to: ini) ?? ini.addingTimeInterval(31 * 86400)
            return (ini, fin, SincroniaFormato.mesAno(ini))
        case .anio:
            let anio = calendario.component(.year, from: fechaAncla)
            let ini = calendario.date(from: DateComponents(year: anio, month: 1, day: 1)) ?? fechaAncla
            let fin = calendario.date(byAdding: .year, value: 1, to: ini) ?? ini.addingTimeInterval(366 * 86400)
            return (ini, fin, "Año \(anio)")
        }
    }

    static func descripcionPeriodoEnlace(
        modo: PeriodoEstadisticasFinanzas,
        fechaAncla: Date,
        calendario: Calendar = SincroniaFormato.calendarioConsulta
    ) -> String {
        switch modo {
        case .mes:
            let df = DateFormatter()
            df.locale = SincroniaFormato.localeCL
            df.timeZone = SincroniaFormato.zonaHorariaChile
            df.dateFormat = "MMMM"
            let mesSolo = df.string(from: fechaAncla).lowercased(with: SincroniaFormato.localeCL)
            let mismoAnio = calendario.component(.year, from: fechaAncla) == calendario.component(.year, from: Date())
            if mismoAnio { return mesSolo }
            return "\(mesSolo) de \(calendario.component(.year, from: fechaAncla))"
        case .semana:
            return rangoPeriodo(modo: .semana, fechaAncla: fechaAncla, calendario: calendario).titulo.lowercased(with: SincroniaFormato.localeCL)
        case .anio:
            return "\(calendario.component(.year, from: fechaAncla))"
        }
    }

    static func desplazarAncla(
        modo: PeriodoEstadisticasFinanzas,
        fechaAncla: Date,
        paso: Int,
        calendario: Calendar = SincroniaFormato.calendarioConsulta
    ) -> Date {
        switch modo {
        case .semana:
            return calendario.date(byAdding: .weekOfYear, value: paso, to: fechaAncla) ?? fechaAncla
        case .mes:
            return calendario.date(byAdding: .month, value: paso, to: fechaAncla) ?? fechaAncla
        case .anio:
            return calendario.date(byAdding: .year, value: paso, to: fechaAncla) ?? fechaAncla
        }
    }

    static func calcular(
        citas: [Cita],
        pagos: [Pago],
        pacientes: [Paciente],
        bloqueos: [BloqueoAgenda],
        inicioPeriodo: Date,
        finExclusivoPeriodo: Date,
        horarioSemanalAgendaPublica: [String: [WebBookingTimeWindowDTO]]? = nil,
        metaSemanalManual: Double = 24.0,
        configSII: ConfiguracionSIIEvaluacion? = nil,
        modoDemo: Bool = false,
        ahora: Date = Date()
    ) -> ResumenConsultaCompartido {
        let mapaPacientes = Dictionary(pacientes.map { ($0.id, $0) }, uniquingKeysWith: { primero, _ in primero })
        let mapaCitas = Dictionary(citas.map { ($0.id, $0) }, uniquingKeysWith: { primero, _ in primero })
        var pagosPorCita: [UUID: [Pago]] = [:]
        for p in pagos {
            if let cid = p.citaID {
                pagosPorCita[cid, default: []].append(p)
            }
        }

        let evalSII = configSII ?? ConfiguracionSIIEvaluacion(
            regimen: .emisor,
            rutEmisor: "12.345.678-5",
            tieneClaveSII: false,
            requerirClaveEnApp: false
        )

        // 1. Por cobrar global y del período
        var itemsCobrarGlobal: [ItemPorCobrar] = []
        var itemsCobrarPeriodo: [ItemPorCobrar] = []

        for cita in citas where cita.habilitaCobroYBoleta {
            let pac = mapaPacientes[cita.pacienteID]
            let pagosCita = pagosPorCita[cita.id] ?? []
            let saldo = SincroniaReglasSesion.saldoCita(cita, pagosCita: pagosCita, paciente: pac)
            if saldo.saldoPendiente > 0 {
                let item = ItemPorCobrar(
                    cita: cita,
                    paciente: pac,
                    totalPagado: saldo.totalPagado,
                    montoPendiente: saldo.saldoPendiente,
                    esSaldoParcial: saldo.tieneAbonoParcial
                )
                itemsCobrarGlobal.append(item)
                if cita.fecha >= inicioPeriodo && cita.fecha < finExclusivoPeriodo {
                    itemsCobrarPeriodo.append(item)
                }
            }
        }
        itemsCobrarGlobal.sort { $0.cita.fecha > $1.cita.fecha }
        itemsCobrarPeriodo.sort { $0.cita.fecha > $1.cita.fecha }

        // 2. Pasadas sin confirmar (incluye pagadas y no pagadas)
        let pasadasConfirmar = citas
            .filter { SincroniaReglasSesion.esPasadaSinConfirmar($0, ahora: ahora) }
            .sorted { $0.fecha < $1.fecha }
        let pasadasConPagoCount = pasadasConfirmar.filter { !(pagosPorCita[$0.id]?.isEmpty ?? true) }.count
        let pasadasSinPagoCount = pasadasConfirmar.count - pasadasConPagoCount

        // 3. Ingresos recibidos del período (por fecha de Pago)
        let pagosPeriodo = pagos
            .filter { $0.fecha >= inicioPeriodo && $0.fecha < finExclusivoPeriodo }
            .sorted { $0.fecha > $1.fecha }

        var ingresosBruto = 0
        var ingresosLiquido = 0
        var retencionTotal = 0
        var retencionConfirmada = 0
        var retencionEstimada = 0
        var liquidoConfirmado = 0
        var liquidoEstimado = 0
        var tasasSet: Set<Int> = []
        var modosEstimadosSet: Set<String> = []
        var montoPagosRealizadas = 0
        var montoAnticipados = 0
        var countAnticipados = 0
        var montoSinCita = 0
        var countSinCita = 0
        var boletasEmitidasPeriodoCount = 0
        var boletasPendientesPeriodoCount = 0
        var sinBoletaRealizadas = 0
        var sinBoletaFuturas = 0
        var sinBoletaPorConfirmar = 0
        var sinBoletaCanceladas = 0
        var sinBoletaSinCita = 0

        for pago in pagosPeriodo {
            let det = pago.desgloseTributarioDetallado
            ingresosBruto += det.bruto
            ingresosLiquido += det.liquido
            retencionTotal += det.retencion
            if det.esConfirmado {
                retencionConfirmada += det.retencion
                liquidoConfirmado += det.liquido
            } else {
                retencionEstimada += det.retencion
                liquidoEstimado += det.liquido
                if det.retencion > 0 {
                    modosEstimadosSet.insert(det.modoRetencion)
                }
            }
            if det.retencion > 0, let bps = det.tasaBasisPoints, bps > 0 {
                tasasSet.insert(bps)
            }
            if pago.boletaEmitida {
                boletasEmitidasPeriodoCount += 1
            } else {
                boletasPendientesPeriodoCount += 1
                if let cid = pago.citaID, let c = mapaCitas[cid] {
                    if c.habilitaCobroYBoleta {
                        sinBoletaRealizadas += 1
                    } else if c.estado == .agendada {
                        if SincroniaReglasSesion.esPasadaSinConfirmar(c, ahora: ahora) {
                            sinBoletaPorConfirmar += 1
                        } else {
                            sinBoletaFuturas += 1
                        }
                    } else {
                        sinBoletaCanceladas += 1
                    }
                } else {
                    sinBoletaSinCita += 1
                }
            }

            if let cid = pago.citaID, let c = mapaCitas[cid] {
                if c.estado == .agendada {
                    montoAnticipados += det.bruto
                    countAnticipados += 1
                } else {
                    montoPagosRealizadas += det.bruto
                }
            } else {
                montoSinCita += det.bruto
                countSinCita += 1
            }
        }
        let tasasOrdenadas = tasasSet.sorted()
        let modoEstimadoDominante: String = {
            if modosEstimadosSet.count == 1, let unico = modosEstimadosSet.first {
                return unico
            }
            return modosEstimadosSet.isEmpty ? "emisor" : "mixto"
        }()

        // 4. Citas del período
        let citasPeriodo = citas.filter { $0.fecha >= inicioPeriodo && $0.fecha < finExclusivoPeriodo }
        let realizadasPeriodo = citasPeriodo
            .filter { $0.estado == .realizada }
            .sorted { $0.fecha > $1.fecha }
        let inasistenciasPeriodo = citasPeriodo.filter { $0.estado == .inasistencia }
        let canceladasPeriodo = citasPeriodo.filter { $0.estado == .cancelada }
        let pasadasPeriodoCount = citasPeriodo.filter { SincroniaReglasSesion.esPasadaSinConfirmar($0, ahora: ahora) }.count

        let futurasEnPeriodoCitas = citasPeriodo
            .filter { SincroniaReglasSesion.esAgendadaVigente($0, ahora: ahora) }
            .sorted { $0.fecha < $1.fecha }

        let futurasPeriodoItems: [ItemProximaSesion] = futurasEnPeriodoCitas.map { cita in
            let pac = mapaPacientes[cita.pacienteID]
            let pagosCita = pagosPorCita[cita.id] ?? []
            let totalPag = pagosCita.reduce(0) { $0 + max(0, $1.monto) }
            let arancel = max(0, pac?.valorSesion ?? 35000)
            let previsto = max(0, arancel - totalPag)
            let yaPagada = previsto == 0 && !pagosCita.isEmpty
            return ItemProximaSesion(cita: cita, paciente: pac, yaPagada: yaPagada, montoPrevisto: previsto)
        }

        let futurasDesdeAhoraItems: [ItemProximaSesion] = citas
            .filter { SincroniaReglasSesion.esAgendadaVigente($0, ahora: ahora) }
            .sorted { $0.fecha < $1.fecha }
            .map { cita in
                let pac = mapaPacientes[cita.pacienteID]
                let pagosCita = pagosPorCita[cita.id] ?? []
                let totalPag = pagosCita.reduce(0) { $0 + max(0, $1.monto) }
                let arancel = max(0, pac?.valorSesion ?? 35000)
                let previsto = max(0, arancel - totalPag)
                let yaPagada = previsto == 0 && !pagosCita.isEmpty
                return ItemProximaSesion(cita: cita, paciente: pac, yaPagada: yaPagada, montoPrevisto: previsto)
            }

        // 5. Promedio consistente sobre SESIONES REALIZADAS del período
        // Suma de lo pagado en cada sesión realizada + su saldo pendiente (evita dividir anticipos entre 0 realizadas).
        var valorProducidoRealizadas = 0
        for cita in realizadasPeriodo {
            let pac = mapaPacientes[cita.pacienteID]
            let pagosCita = pagosPorCita[cita.id] ?? []
            let saldo = SincroniaReglasSesion.saldoCita(cita, pagosCita: pagosCita, paciente: pac)
            valorProducidoRealizadas += (saldo.totalPagado + saldo.saldoPendiente)
        }
        let promedioRealizada: Int? = realizadasPeriodo.isEmpty
            ? nil
            : (valorProducidoRealizadas / realizadasPeriodo.count)

        // 6. Clasificación global de boletas
        var listosBoleta: [ItemBoletaPendiente] = []
        var faltanDatosCount = 0
        var anticipadosEspera: [ItemBoletaPendiente] = []
        var abonosParcialesEspera: [ItemBoletaPendiente] = []
        var sinCitaSinBoleta: [ItemBoletaPendiente] = []
        var canceladasSinBoleta: [ItemBoletaPendiente] = []
        var emitidas: [Pago] = []
        var emitidasSinEnviar: [Pago] = []
        var emitidasEnviadas: [Pago] = []

        for pago in pagos.sorted(by: { $0.fecha > $1.fecha }) {
            let pac = mapaPacientes[pago.pacienteID]
            if pago.boletaEmitida {
                emitidas.append(pago)
                if pago.documentoEnviado {
                    emitidasEnviadas.append(pago)
                } else {
                    emitidasSinEnviar.append(pago)
                }
                continue
            }

            let faltantes = evalSII.validarParaPaciente(pac, modoDemo: modoDemo)
            if let cid = pago.citaID, let cita = mapaCitas[cid] {
                if cita.habilitaCobroYBoleta {
                    let pagosDeCita = pagosPorCita[cid] ?? [pago]
                    let saldoCita = SincroniaReglasSesion.saldoCita(cita, pagosCita: pagosDeCita, paciente: pac)
                    if saldoCita.saldoPendiente == 0 {
                        if faltantes != nil { faltanDatosCount += 1 }
                        listosBoleta.append(
                            ItemBoletaPendiente(
                                pago: pago,
                                cita: cita,
                                paciente: pac,
                                categoria: .listaParaEmitir,
                                faltantes: faltantes
                            )
                        )
                    } else {
                        abonosParcialesEspera.append(
                            ItemBoletaPendiente(
                                pago: pago,
                                cita: cita,
                                paciente: pac,
                                categoria: .abonoParcialEnEspera,
                                faltantes: faltantes
                            )
                        )
                    }
                } else if cita.estado == .agendada {
                    anticipadosEspera.append(
                        ItemBoletaPendiente(
                            pago: pago,
                            cita: cita,
                            paciente: pac,
                            categoria: .pagoAnticipadoEnEspera,
                            faltantes: faltantes
                        )
                    )
                } else {
                    // Pago en cita cancelada o inasistencia sin cobro acordado -> separado de pagos realmente sin sesión
                    canceladasSinBoleta.append(
                        ItemBoletaPendiente(
                            pago: pago,
                            cita: cita,
                            paciente: pac,
                            categoria: .pagoSinSesionAsociada,
                            faltantes: faltantes
                        )
                    )
                }
            } else {
                sinCitaSinBoleta.append(
                    ItemBoletaPendiente(
                        pago: pago,
                        cita: nil,
                        paciente: pac,
                        categoria: .pagoSinSesionAsociada,
                        faltantes: faltantes
                    )
                )
            }
        }

        // Ordenar anticipos por fecha de sesión ascendente (más próxima primero)
        anticipadosEspera.sort {
            ($0.cita?.fecha ?? $0.pago.fecha) < ($1.cita?.fecha ?? $1.pago.fecha)
        }

        // 7. Modalidades reales (de sesiones realizadas en el período)
        let realizadasPresenciales = realizadasPeriodo.filter { $0.modalidad == .presencial }.count
        let realizadasOnline = realizadasPeriodo.filter { $0.modalidad == .online }.count
        let futurasPresenciales = futurasEnPeriodoCitas.filter { $0.modalidad == .presencial }.count
        let futurasOnline = futurasEnPeriodoCitas.filter { $0.modalidad == .online }.count

        // 8. Analítica clínica delegada usando datos coherentes
        let analitica = AnaliticaClinicaCalculator.calcular(
            citas: citas,
            pagos: pagos,
            pacientes: pacientes,
            bloqueos: bloqueos,
            inicioPeriodo: inicioPeriodo,
            finExclusivoPeriodo: finExclusivoPeriodo,
            horarioSemanalAgendaPublica: horarioSemanalAgendaPublica,
            metaSemanalManual: metaSemanalManual,
            ahora: ahora
        )

        let montoPrevistoPeriodo = futurasPeriodoItems.reduce(0) { $0 + $1.montoPrevisto }
        let futurasPendPagoCount = futurasPeriodoItems.filter { !$0.yaPagada }.count
        let montoPrevistoGlobal = futurasDesdeAhoraItems.reduce(0) { $0 + $1.montoPrevisto }

        return ResumenConsultaCompartido(
            itemsPorCobrarGlobal: itemsCobrarGlobal,
            montoPorCobrarGlobal: itemsCobrarGlobal.reduce(0) { $0 + $1.montoPendiente },
            itemsPorCobrarPeriodo: itemsCobrarPeriodo,
            montoPorCobrarPeriodo: itemsCobrarPeriodo.reduce(0) { $0 + $1.montoPendiente },
            pasadasPorConfirmar: pasadasConfirmar,
            pasadasPorConfirmarSinPagoCount: pasadasSinPagoCount,
            pasadasPorConfirmarConPagoCount: pasadasConPagoCount,
            pagosPeriodo: pagosPeriodo,
            ingresosRecibidosBruto: ingresosBruto,
            ingresosRecibidosLiquido: ingresosLiquido,
            retencionSIITotal: retencionTotal,
            retencionSIIConfirmada: retencionConfirmada,
            retencionSIIEstimada: retencionEstimada,
            liquidoConfirmado: liquidoConfirmado,
            liquidoEstimado: liquidoEstimado,
            tasasRetencionAplicadasBps: tasasOrdenadas,
            modoRetencionEstimadoDominante: modoEstimadoDominante,
            pagosDeSesionesRealizadasMonto: montoPagosRealizadas,
            pagosAnticipadosMonto: montoAnticipados,
            pagosAnticipadosCount: countAnticipados,
            pagosSinCitaMonto: montoSinCita,
            pagosSinCitaCount: countSinCita,
            realizadasPeriodo: realizadasPeriodo,
            futurasPeriodo: futurasPeriodoItems,
            inasistenciasPeriodoCount: inasistenciasPeriodo.count,
            canceladasPeriodoCount: canceladasPeriodo.count,
            pasadasSinConfirmarPeriodoCount: pasadasPeriodoCount,
            promedioPorSesionRealizada: promedioRealizada,
            valorProducidoRealizadasPeriodo: valorProducidoRealizadas,
            montoIngresosPrevistosPeriodo: montoPrevistoPeriodo,
            futurasPendientesPagoPeriodoCount: futurasPendPagoCount,
            futurasDesdeAhora: futurasDesdeAhoraItems,
            montoIngresosPrevistosGlobal: montoPrevistoGlobal,
            boletasListasParaEmitir: listosBoleta,
            boletasFaltanDatosCount: faltanDatosCount,
            pagosAnticipadosEnEsperaBoleta: anticipadosEspera,
            pagosAbonoParcialEnEsperaBoleta: abonosParcialesEspera,
            pagosSinCitaSinBoleta: sinCitaSinBoleta,
            pagosCanceladasSinBoleta: canceladasSinBoleta,
            boletasEmitidas: emitidas,
            boletasEmitidasSinEnviar: emitidasSinEnviar,
            boletasEmitidasEnviadas: emitidasEnviadas,
            realizadasPresencialesPeriodo: realizadasPresenciales,
            realizadasOnlinePeriodo: realizadasOnline,
            futurasPresencialesPeriodo: futurasPresenciales,
            futurasOnlinePeriodo: futurasOnline,
            analiticaClinica: analitica,
            boletasEmitidasPeriodoCount: boletasEmitidasPeriodoCount,
            boletasPendientesEnPagosPeriodoCount: boletasPendientesPeriodoCount,
            pagosPeriodoSinBoletaRealizadasCount: sinBoletaRealizadas,
            pagosPeriodoSinBoletaFuturasCount: sinBoletaFuturas,
            pagosPeriodoSinBoletaPorConfirmarCount: sinBoletaPorConfirmar,
            pagosPeriodoSinBoletaCanceladasCount: sinBoletaCanceladas,
            pagosPeriodoSinBoletaSinCitaCount: sinBoletaSinCita
        )
    }

    struct PresentacionAnticiposIngresos: Equatable {
        let todosSonAnticipos: Bool
        let textoCorto: String?
    }

    /// Aclaración compartida para Inicio ("Este mes") y Estadísticas ("Ingresos recibidos") sin repetir montos (C08).
    static func presentacionAnticipos(
        ingresosRecibidosBruto: Int,
        pagosAnticipadosMonto: Int,
        pagosAnticipadosCount: Int,
        totalPagosPeriodo: Int
    ) -> PresentacionAnticiposIngresos {
        guard pagosAnticipadosCount > 0, pagosAnticipadosMonto > 0 else {
            return PresentacionAnticiposIngresos(todosSonAnticipos: false, textoCorto: nil)
        }
        let todosAnticipos = totalPagosPeriodo > 0
            && pagosAnticipadosCount == totalPagosPeriodo
            && pagosAnticipadosMonto == ingresosRecibidosBruto
        if todosAnticipos {
            return PresentacionAnticiposIngresos(
                todosSonAnticipos: true,
                textoCorto: SincroniaFormato.plural(pagosAnticipadosCount, "pago anticipado", "pagos anticipados")
            )
        }
        return PresentacionAnticiposIngresos(
            todosSonAnticipos: false,
            textoCorto: "Incluye \(SincroniaFormato.pesos(pagosAnticipadosMonto)) en anticipos"
        )
    }

    /// Construye la serie temporal de ingresos recibidos coherente con el período elegido.
    static func serieIngresos(
        pagos: [Pago],
        modo: PeriodoEstadisticasFinanzas,
        fechaAncla: Date,
        calendario: Calendar = SincroniaFormato.calendarioConsulta
    ) -> [PuntoSerieIngresos] {
        let rango = rangoPeriodo(modo: modo, fechaAncla: fechaAncla, calendario: calendario)
        let pagosRango = pagos.filter { $0.fecha >= rango.inicio && $0.fecha < rango.finExclusivo }

        switch modo {
        case .semana:
            let etiquetas = ["Lun", "Mar", "Mié", "Jue", "Vie", "Sáb", "Dom"]
            return (0..<7).map { offset in
                let dIni = calendario.date(byAdding: .day, value: offset, to: rango.inicio) ?? rango.inicio
                let dFin = calendario.date(byAdding: .day, value: 1, to: dIni) ?? dIni.addingTimeInterval(86400)
                let delDia = pagosRango.filter { $0.fecha >= dIni && $0.fecha < dFin }
                return PuntoSerieIngresos(
                    id: "sem-\(offset)",
                    etiqueta: etiquetas[offset],
                    bruto: delDia.reduce(0) { $0 + $1.desgloseTributario.bruto },
                    cantidadPagos: delDia.count,
                    fechaInicio: dIni
                )
            }

        case .mes:
            // Agrupa el mes en semanas reales (S1..S5)
            var puntos: [PuntoSerieIngresos] = []
            var cursor = rango.inicio
            var idx = 1
            while cursor < rango.finExclusivo {
                let finBloque = min(
                    calendario.date(byAdding: .day, value: 7, to: cursor) ?? rango.finExclusivo,
                    rango.finExclusivo
                )
                let delBloque = pagosRango.filter { $0.fecha >= cursor && $0.fecha < finBloque }
                let diaIni = calendario.component(.day, from: cursor)
                let finInclusivo = calendario.date(byAdding: .day, value: -1, to: finBloque) ?? cursor
                let diaFin = calendario.component(.day, from: finInclusivo)
                let etiqueta = diaIni == diaFin ? "\(diaIni)" : "\(diaIni)–\(diaFin)"
                puntos.append(
                    PuntoSerieIngresos(
                        id: "mes-\(idx)",
                        etiqueta: etiqueta,
                        bruto: delBloque.reduce(0) { $0 + $1.desgloseTributario.bruto },
                        cantidadPagos: delBloque.count,
                        fechaInicio: cursor
                    )
                )
                cursor = finBloque
                idx += 1
            }
            return puntos

        case .anio:
            let mesesCortos = ["Ene", "Feb", "Mar", "Abr", "May", "Jun", "Jul", "Ago", "Sep", "Oct", "Nov", "Dic"]
            let anio = calendario.component(.year, from: rango.inicio)
            return (1...12).map { mes in
                let mIni = calendario.date(from: DateComponents(year: anio, month: mes, day: 1)) ?? rango.inicio
                let mFin = calendario.date(byAdding: .month, value: 1, to: mIni) ?? mIni.addingTimeInterval(31 * 86400)
                let delMes = pagosRango.filter { $0.fecha >= mIni && $0.fecha < mFin }
                return PuntoSerieIngresos(
                    id: "anio-\(mes)",
                    etiqueta: mesesCortos[mes - 1],
                    bruto: delMes.reduce(0) { $0 + $1.desgloseTributario.bruto },
                    cantidadPagos: delMes.count,
                    fechaInicio: mIni
                )
            }
        }
    }
}

// MARK: - 6. Reglas de Pacientes: Búsqueda, Homónimos y Deduplicación

enum SincroniaPacientesDominio {
    /// Detecta conflicto real solo cuando el RUT propio del paciente ya existe en otro registro.
    /// Permite hermanos/menores que comparten apoderado o `rutBoleta`.
    static func detectarConflictoRUT(
        rutIngresado: String,
        excluyendoID: UUID? = nil,
        en pacientes: [Paciente]
    ) -> Paciente? {
        let canonico = ValidadorRUT.claveCanonica(rutIngresado)
        guard !canonico.isEmpty else { return nil }
        return pacientes.first { paciente in
            if let excluyendoID, paciente.id == excluyendoID { return false }
            return ValidadorRUT.claveCanonica(paciente.rut) == canonico
        }
    }

    /// Devuelve un desambiguador sutil sin exponer ni cortar el RUT únicamente cuando existen pacientes homónimos.
    static func desambiguadorSiHomomino(_ paciente: Paciente, en pacientes: [Paciente]) -> String? {
        let normNombre = SincroniaFormato.normalizarParaBusqueda(paciente.nombre)
        guard !normNombre.isEmpty else { return nil }
        let coincidencias = pacientes.filter {
            SincroniaFormato.normalizarParaBusqueda($0.nombre) == normNombre
        }
        guard coincidencias.count > 1 else { return nil }

        let correo = paciente.correoContacto.trimmingCharacters(in: .whitespacesAndNewlines)
        if !correo.isEmpty {
            return correo
        }
        let fono = paciente.telefonoContacto.trimmingCharacters(in: .whitespacesAndNewlines)
        if !fono.isEmpty {
            return "Tel · \(String(fono.suffix(4)))"
        }
        return paciente.esMenorDeEdad ? "Menor · \(paciente.adultoResponsable)" : nil
    }

    struct PrimeraSesionEfectivaInfo {
        let fecha: Date?
        let citaOrigen: Cita?
        let esAutomaticaDesdeCita: Bool
    }

    static func primeraSesionEfectiva(para paciente: Paciente, citas: [Cita]) -> PrimeraSesionEfectivaInfo {
        let primeraRealizada = citas
            .filter { $0.pacienteID == paciente.id && $0.estado == .realizada }
            .min(by: { $0.fecha < $1.fecha })
        let fechaHistorica = paciente.fechaPrimeraSesionSinAntecedente ? nil : paciente.fechaPrimeraSesion

        if let cita = primeraRealizada {
            if let fHist = fechaHistorica {
                let diaCita = SincroniaFormato.calendarioConsulta.startOfDay(for: cita.fecha)
                let diaHist = SincroniaFormato.calendarioConsulta.startOfDay(for: fHist)
                if diaCita <= diaHist {
                    return PrimeraSesionEfectivaInfo(fecha: cita.fecha, citaOrigen: cita, esAutomaticaDesdeCita: true)
                }
                return PrimeraSesionEfectivaInfo(fecha: fHist, citaOrigen: nil, esAutomaticaDesdeCita: false)
            }
            return PrimeraSesionEfectivaInfo(fecha: cita.fecha, citaOrigen: cita, esAutomaticaDesdeCita: true)
        }

        if let fHist = fechaHistorica {
            return PrimeraSesionEfectivaInfo(fecha: fHist, citaOrigen: nil, esAutomaticaDesdeCita: false)
        }
        return PrimeraSesionEfectivaInfo(fecha: nil, citaOrigen: nil, esAutomaticaDesdeCita: false)
    }

    static func coincideBusqueda(_ paciente: Paciente, query: String) -> Bool {
        let qNorm = SincroniaFormato.normalizarParaBusqueda(query)
        guard !qNorm.isEmpty else { return true }

        let qRut = ValidadorRUT.limpiar(query)
        let candidatosTexto = [
            paciente.nombre,
            paciente.adultoResponsable,
            paciente.nombreBoleta,
            paciente.correo,
            paciente.correoBoleta,
            paciente.telefono,
            paciente.telefonoApoderado
        ]
        if candidatosTexto.contains(where: {
            SincroniaFormato.normalizarParaBusqueda($0).contains(qNorm)
        }) {
            return true
        }
        if !qRut.isEmpty {
            let ruts = [paciente.rut, paciente.rutBoleta].map { ValidadorRUT.limpiar($0) }
            if ruts.contains(where: { $0.contains(qRut) }) {
                return true
            }
        }
        return false
    }

    static func filtrarYOrdenar(
        _ pacientes: [Paciente],
        query: String,
        filtro: FiltroEstadoPaciente,
        orden: CriterioOrdenPaciente
    ) -> [Paciente] {
        let filtrados = pacientes.filter { paciente in
            switch filtro {
            case .activos: if !paciente.esActivo { return false }
            case .deAlta: if paciente.esActivo { return false }
            case .todos: break
            }
            return coincideBusqueda(paciente, query: query)
        }

        return filtrados.sorted { a, b in
            switch orden {
            case .alfabetico:
                let cmp = a.nombre.localizedCaseInsensitiveCompare(b.nombre)
                if cmp != .orderedSame { return cmp == .orderedAscending }
                return a.fechaRegistro > b.fechaRegistro
            case .fechaRegistro:
                return a.fechaRegistro > b.fechaRegistro
            case .fechaPrimeraSesion:
                switch (a.fechaPrimeraSesionSinAntecedente ? nil : a.fechaPrimeraSesion,
                        b.fechaPrimeraSesionSinAntecedente ? nil : b.fechaPrimeraSesion) {
                case let (.some(fa), .some(fb)):
                    if fa != fb { return fa < fb }
                    return a.fechaRegistro < b.fechaRegistro
                case (.some, .none):
                    return true
                case (.none, .some):
                    return false
                case (.none, .none):
                    return a.fechaRegistro < b.fechaRegistro
                }
            }
        }
    }

    enum MotivoDuplicadoPaciente: Equatable, Sendable {
        case mismoRUT
        case mismoCorreo
        case mismoTelefono
        case mismoNombreSinConflictoRUT

        var etiquetaBreve: String {
            switch self {
            case .mismoRUT: return "Mismo RUT"
            case .mismoCorreo: return "Mismo correo"
            case .mismoTelefono: return "Mismo teléfono"
            case .mismoNombreSinConflictoRUT: return "Nombre coincidente (revisar)"
            }
        }
    }

    struct GrupoDuplicadoPaciente: Identifiable {
        let clave: String
        let motivo: MotivoDuplicadoPaciente
        let tituloSeccion: String
        let pacientes: [Paciente]

        var id: String { clave }
    }

    private static func normalizarTelefonoComparacion(_ raw: String) -> String {
        let digitos = raw.filter(\.isNumber)
        guard digitos.count >= 8 else { return "" }
        return String(digitos.suffix(9))
    }

    private static func rutsEnConflicto(_ a: Paciente, _ b: Paciente) -> Bool {
        let rA = ValidadorRUT.claveCanonica(a.rut)
        let rB = ValidadorRUT.claveCanonica(b.rut)
        return !rA.isEmpty && !rB.isEmpty && rA != rB
    }

    /// Agrupa pacientes que comparten el mismo RUT canónico normalizado.
    static func gruposDuplicadosPorRUT(en pacientes: [Paciente]) -> [(clave: String, pacientes: [Paciente])] {
        let agrupados = Dictionary(grouping: pacientes.filter { !ValidadorRUT.claveCanonica($0.rut).isEmpty }) {
            ValidadorRUT.claveCanonica($0.rut)
        }
        return agrupados
            .filter { $0.value.count > 1 }
            .map { (clave: $0.key, pacientes: $0.value.sorted { $0.fechaRegistro < $1.fechaRegistro }) }
            .sorted { ($0.pacientes.first?.nombre ?? "") < ($1.pacientes.first?.nombre ?? "") }
    }

    /// Agrupa duplicados por RUT y, adicionalmente, candidatos sin conflicto de RUT (mismo correo, teléfono o nombre exacto cuando al menos una ficha no tiene RUT válido).
    /// Nunca agrupa homónimos que poseen dos RUT canónicos distintos (§6.3).
    static func gruposDuplicadosParaRevision(en pacientes: [Paciente]) -> [GrupoDuplicadoPaciente] {
        var resultado: [GrupoDuplicadoPaciente] = []
        var yaEnGrupoRUT = Set<UUID>()

        for g in gruposDuplicadosPorRUT(en: pacientes) {
            let rutVisual = ValidadorRUT.formatear(g.pacientes.first?.rut ?? g.clave)
            resultado.append(
                GrupoDuplicadoPaciente(
                    clave: "rut:\(g.clave)",
                    motivo: .mismoRUT,
                    tituloSeccion: "RUT \(rutVisual)",
                    pacientes: g.pacientes
                )
            )
            g.pacientes.forEach { yaEnGrupoRUT.insert($0.id) }
        }

        let restantes = pacientes.filter { !yaEnGrupoRUT.contains($0.id) }
        var asignados = Set<UUID>()

        // 1. Coincidencia por correo exacto sin RUT conflictivo
        let porCorreo = Dictionary(grouping: restantes.filter {
            !$0.correo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }) {
            $0.correo.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        }
        for (correo, grupo) in porCorreo.sorted(by: { $0.key < $1.key }) where grupo.count > 1 {
            let compat = grupo.filter { cand in !grupo.contains { rutsEnConflicto(cand, $0) } || grupo.allSatisfy { !rutsEnConflicto(cand, $0) } }
            let filtrados = grupo.filter { cand in
                let ordenados = grupo.filter { $0.id != cand.id }
                return ordenados.contains { !rutsEnConflicto(cand, $0) }
            }
            if filtrados.count > 1 {
                let primerRut = filtrados.first { !ValidadorRUT.claveCanonica($0.rut).isEmpty }
                let sinConflicto = filtrados.filter { p in
                    primerRut.map { !rutsEnConflicto(p, $0) } ?? true
                }.sorted { $0.fechaRegistro < $1.fechaRegistro }
                if sinConflicto.count > 1 {
                    resultado.append(
                        GrupoDuplicadoPaciente(
                            clave: "mail:\(correo)",
                            motivo: .mismoCorreo,
                            tituloSeccion: "Mismo correo · \(correo)",
                            pacientes: sinConflicto
                        )
                    )
                    sinConflicto.forEach { asignados.insert($0.id) }
                }
            }
            _ = compat
        }

        // 2. Coincidencia por teléfono (>=8 dígitos) sin RUT conflictivo
        let remTel = restantes.filter { !asignados.contains($0.id) }
        let porTel = Dictionary(grouping: remTel.filter { !normalizarTelefonoComparacion($0.telefono).isEmpty }) {
            normalizarTelefonoComparacion($0.telefono)
        }
        for (telKey, grupo) in porTel.sorted(by: { $0.key < $1.key }) where grupo.count > 1 {
            let primerRut = grupo.first { !ValidadorRUT.claveCanonica($0.rut).isEmpty }
            let sinConflicto = grupo.filter { p in
                primerRut.map { !rutsEnConflicto(p, $0) } ?? true
            }.sorted { $0.fechaRegistro < $1.fechaRegistro }
            if sinConflicto.count > 1 {
                resultado.append(
                    GrupoDuplicadoPaciente(
                        clave: "tel:\(telKey)",
                        motivo: .mismoTelefono,
                        tituloSeccion: "Mismo teléfono · \(sinConflicto.first?.telefono ?? telKey)",
                        pacientes: sinConflicto
                    )
                )
                sinConflicto.forEach { asignados.insert($0.id) }
            }
        }

        // 3. Mismo nombre normalizado cuando al menos un registro carece de RUT válido (nunca homónimos con distinto RUT)
        let remNom = restantes.filter { !asignados.contains($0.id) }
        let porNombre = Dictionary(grouping: remNom.filter { !SincroniaFormato.normalizarParaBusqueda($0.nombre).isEmpty }) {
            SincroniaFormato.normalizarParaBusqueda($0.nombre)
        }
        for (nomKey, grupo) in porNombre.sorted(by: { $0.key < $1.key }) where grupo.count > 1 {
            let primerRut = grupo.first { !ValidadorRUT.claveCanonica($0.rut).isEmpty }
            let sinConflicto = grupo.filter { p in
                primerRut.map { !rutsEnConflicto(p, $0) } ?? true
            }.sorted { $0.fechaRegistro < $1.fechaRegistro }
            if sinConflicto.count > 1 {
                resultado.append(
                    GrupoDuplicadoPaciente(
                        clave: "nom:\(nomKey)",
                        motivo: .mismoNombreSinConflictoRUT,
                        tituloSeccion: "Nombre coincidente · \(sinConflicto.first?.nombre ?? nomKey)",
                        pacientes: sinConflicto
                    )
                )
            }
        }

        return resultado
    }

    /// Fusiona fichas duplicadas preservando citas, pagos y campos de contacto faltantes en el registro principal.
    @discardableResult
    static func fusionarPacientes(
        grupo: [Paciente],
        principal: Paciente,
        citas: [Cita],
        pagos: [Pago],
        context: ModelContext
    ) -> [UUID] {
        (try? fusionarPacientesEstricto(
            grupo: grupo,
            principal: principal,
            citas: citas,
            pagos: pagos,
            context: context
        )) ?? []
    }

    struct ResultadoFusionPacientes {
        let eliminadosLocales: Int
        let idsNubeEliminados: [UUID]
    }

    /// Variante estricta que distingue registros incluso si comparten UUID (ej. réplicas CloudKit), reasigna citas/pagos en SwiftData y propaga errores de guardado.
    @discardableResult
    static func fusionarPacientesEstricto(
        grupo: [Paciente],
        principal: Paciente,
        citas: [Cita],
        pagos: [Pago],
        context: ModelContext
    ) throws -> [UUID] {
        try fusionarPacientesDetalleEstricto(
            grupo: grupo,
            principal: principal,
            citas: citas,
            pagos: pagos,
            context: context
        ).idsNubeEliminados
    }

    static func fusionarPacientesDetalleEstricto(
        grupo: [Paciente],
        principal: Paciente,
        citas: [Cita],
        pagos: [Pago],
        context: ModelContext
    ) throws -> ResultadoFusionPacientes {
        let secundarios = grupo.filter {
            $0 !== principal && $0.persistentModelID != principal.persistentModelID
        }
        guard !secundarios.isEmpty else {
            return ResultadoFusionPacientes(eliminadosLocales: 0, idsNubeEliminados: [])
        }
        let secIDs = Set(secundarios.map(\.id))

        func rellenar(_ actual: inout String, candidatos: [String]) {
            if !actual.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return }
            if let primero = candidatos.first(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                actual = primero.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }

        rellenar(&principal.rut, candidatos: secundarios.map(\.rut))
        let fmtRut = ValidadorRUT.formatear(principal.rut)
        if !fmtRut.isEmpty {
            principal.rut = fmtRut
        }

        rellenar(&principal.telefono, candidatos: secundarios.map(\.telefono))
        rellenar(&principal.correo, candidatos: secundarios.map(\.correo))
        rellenar(&principal.direccion, candidatos: secundarios.map(\.direccion))
        rellenar(&principal.adultoResponsable, candidatos: secundarios.map(\.adultoResponsable))
        rellenar(&principal.parentescoApoderado, candidatos: secundarios.map(\.parentescoApoderado))
        rellenar(&principal.telefonoApoderado, candidatos: secundarios.map(\.telefonoApoderado))
        rellenar(&principal.nombreBoleta, candidatos: secundarios.map(\.nombreBoleta))
        rellenar(&principal.rutBoleta, candidatos: secundarios.map(\.rutBoleta))
        rellenar(&principal.correoBoleta, candidatos: secundarios.map(\.correoBoleta))

        principal.esActivo = principal.esActivo || secundarios.contains(where: \.esActivo)
        principal.esMenorDeEdad = principal.esMenorDeEdad || secundarios.contains(where: \.esMenorDeEdad)
        principal.boletaAOtro = principal.boletaAOtro || secundarios.contains(where: \.boletaAOtro)
        if principal.valorSesion <= 0, let valorSec = secundarios.first(where: { $0.valorSesion > 0 })?.valorSesion {
            principal.valorSesion = valorSec
        }
        if let minReg = ([principal.fechaRegistro] + secundarios.map(\.fechaRegistro)).min() {
            principal.fechaRegistro = minReg
        }
        let fechasValidas = ([principal] + secundarios).compactMap { p -> Date? in
            p.fechaPrimeraSesionSinAntecedente ? nil : p.fechaPrimeraSesion
        }
        if let minPrim = fechasValidas.min() {
            principal.fechaPrimeraSesion = minPrim
            principal.fechaPrimeraSesionSinAntecedente = false
        } else {
            principal.fechaPrimeraSesion = nil
            principal.fechaPrimeraSesionSinAntecedente = true
        }

        let citasFetch = (try? context.fetch(FetchDescriptor<Cita>())) ?? []
        var todasCitasPorID = Dictionary(citas.map { ($0.id, $0) }, uniquingKeysWith: { actual, _ in actual })
        for c in citasFetch { todasCitasPorID[c.id] = c }
        for cita in todasCitasPorID.values where secIDs.contains(cita.pacienteID) || cita.pacienteID == principal.id {
            cita.pacienteID = principal.id
            cita.nombrePaciente = principal.nombre
        }

        let pagosFetch = (try? context.fetch(FetchDescriptor<Pago>())) ?? []
        var todosPagosPorID = Dictionary(pagos.map { ($0.id, $0) }, uniquingKeysWith: { actual, _ in actual })
        for p in pagosFetch { todosPagosPorID[p.id] = p }
        for pago in todosPagosPorID.values where secIDs.contains(pago.pacienteID) || pago.pacienteID == principal.id {
            pago.pacienteID = principal.id
            pago.nombrePaciente = principal.nombre
        }

        // Nunca marcamos principal.id para eliminación en la nube si una réplica local compartía el mismo UUID.
        var vistosNube = Set<UUID>()
        var idsNube: [UUID] = []
        for sec in secundarios where sec.id != principal.id {
            if vistosNube.insert(sec.id).inserted {
                idsNube.append(sec.id)
            }
        }
        let eliminadosLocalesCount = secundarios.count
        for sec in secundarios {
            context.delete(sec)
        }
        try context.save()
        return ResultadoFusionPacientes(
            eliminadosLocales: eliminadosLocalesCount,
            idsNubeEliminados: idsNube
        )
    }
}

// MARK: - 7. Reglas de Agenda y Solapamientos

struct BloqueHorarioAgrupado: Identifiable {
    let inicio: Date
    let citas: [Cita]
    var id: String {
        let ts = Int(inicio.timeIntervalSince1970)
        return "\(ts)-\(citas.map(\.id.uuidString).joined(separator: "-"))"
    }
    var tieneMultiplesCitas: Bool { citas.count > 1 }
}

enum SincroniaAgendaDominio {
    static func agruparPorInicio(_ citasDelDia: [Cita], calendario: Calendar = SincroniaFormato.calendarioConsulta) -> [BloqueHorarioAgrupado] {
        let ordenadas = citasDelDia.sorted { $0.fecha < $1.fecha }
        var grupos: [BloqueHorarioAgrupado] = []

        for cita in ordenadas {
            let minutoInicio = calendario.dateInterval(of: .minute, for: cita.fecha)?.start ?? cita.fecha
            if let lastIdx = grupos.indices.last {
                let ultimo = grupos[lastIdx]
                let diff = abs(ultimo.inicio.timeIntervalSince(minutoInicio))
                let seSolapan = ultimo.citas.contains { existente in
                    let eIni = existente.fecha
                    let eFin = SincroniaReglasSesion.fechaFin(existente)
                    let cFin = SincroniaReglasSesion.fechaFin(cita)
                    return eIni < cFin && cita.fecha < eFin
                }
                if diff < 60 || seSolapan {
                    grupos[lastIdx] = BloqueHorarioAgrupado(
                        inicio: min(ultimo.inicio, minutoInicio),
                        citas: ultimo.citas + [cita]
                    )
                    continue
                }
            }
            grupos.append(BloqueHorarioAgrupado(inicio: minutoInicio, citas: [cita]))
        }
        return grupos
    }

    /// Calcula la hora sugerida de enfoque inicial para la línea de tiempo diaria (Agenda).
    static func horaFocoInicialDia(
        fechaDia: Date,
        citasDelDia: [Cita],
        bloqueosDelDia: [BloqueoAgenda],
        externosTimedDelDia: [SincroniaExternalBusyEvent],
        rangoHoras: ClosedRange<Int>,
        ahora: Date = Date(),
        calendario: Calendar = SincroniaFormato.calendarioConsulta
    ) -> Int {
        if calendario.isDate(fechaDia, inSameDayAs: ahora) {
            let horaActual = calendario.component(.hour, from: ahora)
            return min(rangoHoras.upperBound, max(rangoHoras.lowerBound, horaActual - 2))
        }
        var fechasInicio: [Date] = citasDelDia.map(\.fecha)
        fechasInicio.append(contentsOf: bloqueosDelDia.map(\.fechaInicio))
        fechasInicio.append(contentsOf: externosTimedDelDia.map(\.start))
        if let masTemprano = fechasInicio.min() {
            let h = calendario.component(.hour, from: masTemprano)
            return min(rangoHoras.upperBound, max(rangoHoras.lowerBound, h - 1))
        }
        return max(rangoHoras.lowerBound, 8)
    }

    /// Calcula el próximo horario disponible respetando horario laboral (o Lun–Vie 09:00–19:00 por defecto), citas, bloqueos y eventos externos.
    static func proximoHorarioDisponible(
        schedule: [String: [WebBookingTimeWindowDTO]],
        duracionMin: Int = 50,
        slotStepMin: Int = 30,
        citas: [Cita],
        bloqueos: [BloqueoAgenda],
        externos: [SincroniaExternalBusyEvent] = [],
        ahora: Date = Date(),
        maxDiasBusqueda: Int = 21,
        calendario: Calendar = SincroniaFormato.calendarioConsulta
    ) -> Date? {
        let duracion = max(1, min(90, duracionMin))
        let paso = max(5, slotStepMin)
        let inicioHoy = calendario.startOfDay(for: ahora)

        let tieneVentanasConfiguradas = schedule.values.contains { !$0.isEmpty }
        let scheduleEfectivo: [String: [WebBookingTimeWindowDTO]] = tieneVentanasConfiguradas
            ? schedule
            : Dictionary(
                uniqueKeysWithValues: (1...5).map {
                    (String($0), [WebBookingTimeWindowDTO(start: "09:00", end: "19:00")])
                }
            )

        for offset in 0..<max(1, maxDiasBusqueda) {
            guard let dia = calendario.date(byAdding: .day, value: offset, to: inicioHoy) else { continue }
            let weekdayApple = calendario.component(.weekday, from: dia) // 1=Dom .. 7=Sab
            let claveDia = String(weekdayApple == 1 ? 7 : weekdayApple - 1) // 1=Lun .. 7=Dom
            let ventanas = scheduleEfectivo[claveDia] ?? []
            guard !ventanas.isEmpty else { continue }

            let minutosAhoraEnDia: Int = {
                guard offset == 0 else { return 0 }
                let comps = calendario.dateComponents([.hour, .minute, .second], from: ahora)
                let baseMin = (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
                return (comps.second ?? 0) > 0 ? baseMin + 1 : baseMin
            }()

            let ventanasOrdenadas = ventanas.sorted { $0.start < $1.start }
            for v in ventanasOrdenadas {
                let p1 = v.start.split(separator: ":").compactMap { Int($0) }
                let p2 = v.end.split(separator: ":").compactMap { Int($0) }
                guard p1.count == 2, p2.count == 2 else { continue }
                let startMin = p1[0] * 60 + p1[1]
                let endMin = (p2[0] == 23 && p2[1] == 59) ? 1440 : (p2[0] * 60 + p2[1])

                var curMin = startMin
                if offset == 0 && minutosAhoraEnDia > startMin {
                    let pasos = (minutosAhoraEnDia - startMin + paso - 1) / paso
                    curMin = startMin + pasos * paso
                }

                while curMin + duracion <= endMin {
                    guard let slotStart = calendario.date(byAdding: .minute, value: curMin, to: dia) else {
                        curMin += paso
                        continue
                    }
                    let slotFin = slotStart.addingTimeInterval(TimeInterval(duracion * 60))

                    let chocaCita = citas.contains { c in
                        guard c.estado != .cancelada else { return false }
                        let cFin = SincroniaReglasSesion.fechaFin(c)
                        return c.fecha < slotFin && slotStart < cFin
                    }
                    let chocaBloqueo = bloqueos.contains { b in
                        let bFin = b.fechaInicio.addingTimeInterval(TimeInterval(max(15, b.duracionMinutos) * 60))
                        return b.fechaInicio < slotFin && slotStart < bFin
                    }
                    let chocaExterno = externos.contains { ev in
                        if ev.allDay { return ev.ocupaDia(dia) }
                        return ev.start < slotFin && slotStart < ev.end
                    }

                    if !chocaCita && !chocaBloqueo && !chocaExterno {
                        return slotStart
                    }
                    curMin += paso
                }
            }
        }
        return nil
    }

    struct ActividadesVisiblesDia: Equatable {
        let citasCount: Int
        let bloqueosCount: Int
        let externosTimedCount: Int
        let externosTodoElDiaCount: Int

        var tieneCitas: Bool { citasCount > 0 }
        var tieneBloqueos: Bool { bloqueosCount > 0 }
        var tieneExternos: Bool { externosTimedCount > 0 || externosTodoElDiaCount > 0 }
        var tieneActividadVisible: Bool { tieneCitas || tieneBloqueos || tieneExternos }

        var resumenSubtitulo: String {
            guard tieneActividadVisible else { return "Sin actividades programadas" }
            var partes: [String] = []
            if citasCount > 0 { partes.append(SincroniaFormato.plural(citasCount, "sesión", "sesiones")) }
            if bloqueosCount > 0 { partes.append(SincroniaFormato.plural(bloqueosCount, "bloqueo", "bloqueos")) }
            let extTotal = externosTimedCount + externosTodoElDiaCount
            if extTotal > 0 { partes.append(SincroniaFormato.plural(extTotal, "evento externo", "eventos externos")) }
            return partes.joined(separator: " · ")
        }
    }

    /// Fuente única compartida entre el punto de calendario (C06) y el resumen del día en Agenda (C02).
    static func actividadesVisiblesEnDia(
        _ fecha: Date,
        citas: [Cita],
        bloqueos: [BloqueoAgenda],
        externos: [SincroniaExternalBusyEvent] = [],
        calendario: Calendar = SincroniaFormato.calendarioConsulta
    ) -> ActividadesVisiblesDia {
        let cCount = citas.reduce(0) { partial, c in
            (c.estado != .cancelada && calendario.isDate(c.fecha, inSameDayAs: fecha)) ? partial + 1 : partial
        }
        let bCount = bloqueos.reduce(0) { partial, b in
            calendario.isDate(b.fechaInicio, inSameDayAs: fecha) ? partial + 1 : partial
        }
        let eTimed = externos.reduce(0) { partial, ev in
            (!ev.allDay && ev.ocupaDia(fecha)) ? partial + 1 : partial
        }
        let eAllDay = externos.reduce(0) { partial, ev in
            (ev.allDay && ev.ocupaDia(fecha)) ? partial + 1 : partial
        }
        return ActividadesVisiblesDia(
            citasCount: cCount,
            bloqueosCount: bCount,
            externosTimedCount: eTimed,
            externosTodoElDiaCount: eAllDay
        )
    }
}

// MARK: - 8. Catálogos Bancarios Unificados y Enrutador Único de Navegación

enum CatalogosBancariosChile {
    static let bancos: [String] = [
        "Banco Estado",
        "Banco de Chile / Edwards",
        "Banco Santander",
        "Banco BCI",
        "Banco Scotiabank",
        "Banco Itaú",
        "Banco Falabella",
        "Mercado Pago",
        "Tenpo",
        "Otro"
    ]

    static let tiposCuenta: [String] = [
        "Cuenta Corriente",
        "Cuenta Vista / RUT",
        "Cuenta de Ahorro",
        "Cuenta Pro"
    ]

    static func normalizarBanco(_ valor: String) -> String {
        switch valor.trimmingCharacters(in: .whitespacesAndNewlines) {
        case "Banco de Chile": return "Banco de Chile / Edwards"
        case "BCI": return "Banco BCI"
        case "Scotiabank": return "Banco Scotiabank"
        case "Itaú": return "Banco Itaú"
        case "Tenpo / Prepago": return "Tenpo"
        case let v where bancos.contains(v): return v
        case "": return bancos[0]
        default: return "Otro"
        }
    }

    static func normalizarTipoCuenta(_ valor: String) -> String {
        let limpio = valor.trimmingCharacters(in: .whitespacesAndNewlines)
        return tiposCuenta.contains(limpio) ? limpio : tiposCuenta[0]
    }
}

enum FinanzasSubtab: Int, CaseIterable, Identifiable {
    case porCobrar = 0
    case boletas = 1
    case estadisticas = 2

    var id: Int { rawValue }

    var titulo: String {
        switch self {
        case .porCobrar: return "Por cobrar"
        case .boletas: return "Boletas"
        case .estadisticas: return "Estadísticas"
        }
    }
}

enum MiConsultaSubdestino: String, Identifiable, Hashable {
    case miPerfil
    case agendaOnline
    case pagosYBoletas
    case calendarios
    case mensajesYRecordatorios
    case cuentaYSincronizacion
    case suscripcion
    case preferenciasYDatos
    case ayuda

    var id: String { rawValue }
}

@MainActor
final class SincroniaNavegacionRouter: ObservableObject {
    static let shared = SincroniaNavegacionRouter()

    @Published var finanzasSubtab: FinanzasSubtab = {
        #if DEBUG
        for arg in ProcessInfo.processInfo.arguments {
            if arg == "--demo-subtab=0" { return .porCobrar }
            if arg == "--demo-subtab=1" { return .boletas }
            if arg == "--demo-subtab=2" { return .estadisticas }
        }
        #endif
        return .porCobrar
    }()

    @Published var boletasIrAEmitidasSinEnviar: Bool = false
    @Published var filtroPeriodoBoletas: (inicio: Date, finExclusivo: Date, titulo: String)? = nil
    @Published var retornoDesdeInicio: Bool = false
    @Published var retornoDesdeEstadisticasEnBoletas: Bool = false
    @Published var estadisticasModoPeriodo: PeriodoEstadisticasFinanzas = .mes
    @Published var estadisticasFechaAncla: Date = Date()
    @Published var estadisticasExpandirMas: Bool = false
    @Published var estadisticasExpandirDetalleTributario: Bool = false
    @Published var miConsultaDestinoSolicitado: MiConsultaSubdestino? = {
        #if DEBUG
        for arg in ProcessInfo.processInfo.arguments {
            if arg == "--demo-mi-consulta=miPerfil" { return .miPerfil }
            if arg == "--demo-mi-consulta=agendaOnline" { return .agendaOnline }
            if arg == "--demo-mi-consulta=pagosYBoletas" { return .pagosYBoletas }
            if arg == "--demo-mi-consulta=calendarios" { return .calendarios }
            if arg == "--demo-mi-consulta=mensajes" { return .mensajesYRecordatorios }
            if arg == "--demo-mi-consulta=cuenta" { return .cuentaYSincronizacion }
        }
        #endif
        return nil
    }()
    @Published var filtroAgendaPasadasSinConfirmar: Bool = false
    @Published var agendaSolicitarDiaHoyNonce: Int = 0
    @Published var agendaFechaDestinoSolicitada: Date? = nil
    @Published var agendaCitaAbrirSolicitada: Cita? = nil
    @Published var triggerNuevoPago: Bool = false
    @Published var triggerNuevaCita: Bool = false
    @Published var triggerNuevoPaciente: Bool = false
    @Published var pagoParaEmitirBoletaID: UUID? = nil

    var alCambiarPestaña: ((PestañaApp) -> Void)?

    private init() {}

    func ir(a pestaña: PestañaApp) {
        if pestaña != .pagos {
            retornoDesdeInicio = false
        }
        alCambiarPestaña?(pestaña)
    }

    @Published var irABoletasPorEmitirNonce: Int = 0

    func irAFinanzas(_ subtab: FinanzasSubtab, desdeInicio: Bool = false) {
        retornoDesdeInicio = desdeInicio
        if subtab != .boletas {
            retornoDesdeEstadisticasEnBoletas = false
        } else {
            filtroPeriodoBoletas = nil
            boletasIrAEmitidasSinEnviar = false
            irABoletasPorEmitirNonce += 1
        }
        finanzasSubtab = subtab
        alCambiarPestaña?(.pagos)
    }

    func irABoletasEmitidasPendientesEnvio(desdeInicio: Bool = false) {
        retornoDesdeInicio = desdeInicio
        retornoDesdeEstadisticasEnBoletas = false
        filtroPeriodoBoletas = nil
        boletasIrAEmitidasSinEnviar = true
        finanzasSubtab = .boletas
        alCambiarPestaña?(.pagos)
    }

    func irABoletasSinBoletaEnPeriodo(inicio: Date, finExclusivo: Date, tituloPeriodo: String) {
        filtroPeriodoBoletas = (inicio, finExclusivo, tituloPeriodo)
        boletasIrAEmitidasSinEnviar = false
        retornoDesdeEstadisticasEnBoletas = true
        finanzasSubtab = .boletas
        alCambiarPestaña?(.pagos)
    }

    func volverAEstadisticasDesdeBoletas() {
        retornoDesdeEstadisticasEnBoletas = false
        finanzasSubtab = .estadisticas
        alCambiarPestaña?(.pagos)
    }

    func volverAInicioSiCorresponde() {
        retornoDesdeInicio = false
        retornoDesdeEstadisticasEnBoletas = false
        alCambiarPestaña?(.inicio)
    }

    func irAMiConsulta(_ destino: MiConsultaSubdestino) {
        miConsultaDestinoSolicitado = destino
        alCambiarPestaña?(.perfil)
    }

    func irARevisarPasadasEnAgenda() {
        filtroAgendaPasadasSinConfirmar = true
        alCambiarPestaña?(.agenda)
    }

    func irAAgendaHoyDia() {
        agendaSolicitarDiaHoyNonce &+= 1
        alCambiarPestaña?(.agenda)
    }

    func irAAgenda(fecha: Date, abrirCita: Cita? = nil) {
        agendaFechaDestinoSolicitada = fecha
        agendaCitaAbrirSolicitada = abrirCita
        alCambiarPestaña?(.agenda)
    }

    /// Espera a que termine la animación de cierre de una hoja modal antes de presentar otra o cambiar de pestaña.
    static func ejecutarTrasCerrarModal(_ accion: @escaping @MainActor () -> Void) {
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 350_000_000)
            accion()
        }
    }
}

