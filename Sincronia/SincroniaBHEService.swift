import CryptoKit
import Foundation
import SwiftData

// MARK: - Configuración del Microservicio Sincronía Backend (Railway)
enum SincroniaBackendConfig {
    static let baseURL = "https://sincronia-bhe-backend-production.up.railway.app"
    // Secreto HMAC anti-replay para intercambio de sesión JWT (configura la misma clave en Railway: APP_HANDSHAKE_SECRET).
    static let handshakeSecret = "67cd60c1a2e3a2f2b9c93ba72aaf04b69ae507394d581326f3795e81bccafaa7"
}

// MARK: - Contrato HTTP con Sincronía Backend
struct SincroniaCorreosPayload: Codable, Sendable {
    let paciente: String
    let profesional: String
}

struct SincroniaBHERequest: Codable, Sendable {
    let rutEmisor: String
    let rutLogin: String
    let razonSocialEmisor: String
    let clave: String
    let rutReceptor: String
    let nombreReceptor: String
    let direccionReceptor: String
    let monto: Int
    let tipoMonto: String
    let tipoDocumento: String
    let tipoRetencion: String
    let glosa: String
    let nombrePaciente: String
    let nombreProfesional: String
    let profesionProfesional: String
    let correos: SincroniaCorreosPayload
    let modoBorrador: Bool
    let enviarCorreo: Bool
    let idempotencyKey: String
}

struct SincroniaBHEResponse: Codable, Sendable {
    let ok: Bool
    let estado: String
    let mensaje: String
    let folio: Int?
    let tipo_documento: String?
    let tipo_retencion: String?
    let monto_bruto: Int
    let retencion_sii: Int
    let monto_liquido: Int
    let tasa_retencion: Double
    let monto_neto: Int?
    let monto_iva: Int?
    let pdf_base64: String?
    let pdf_es_oficial_sii: Bool
    let codigo_verificacion: String
    let correo_enviado: Bool
    let detalle_correo: String
    let url_final: String?
    let pasos_ejecutados: [String]?
    let botones_detectados: [String]?
    let desde_cache_idempotencia: Bool
    let http_status: Int?
}

private struct AsyncJobBackendResponse: Decodable, Sendable {
    let job_id: String
    let estado: String
    let resultado: SincroniaBHEResponse?
}

enum MotivoAnulacionBHE: String, CaseIterable, Identifiable, Codable, Sendable {
    case errorDigitacion = "error_digitacion"
    case noPago = "no_pago"
    case noPrestacion = "no_prestacion"

    var id: String { rawValue }

    var titulo: String {
        switch self {
        case .errorDigitacion: return "Error en la digitación"
        case .noPago: return "No se efectuó el pago"
        case .noPrestacion: return "No se efectuó la prestación"
        }
    }

    var descripcion: String {
        switch self {
        case .errorDigitacion:
            return "El monto, receptor o glosa contiene un error y emitirás una boleta corregida."
        case .noPago:
            return "El paciente o pagador finalmente no efectuó el pago."
        case .noPrestacion:
            return "La atención o sesión profesional no se realizó."
        }
    }
}

struct SincroniaBHEAnularRequest: Codable, Sendable {
    let rutEmisor: String
    let rutLogin: String
    let razonSocialEmisor: String
    let tipoDocumento: String
    let claveTributaria: String
    let folio: Int
    let motivo: String
    let modoBorrador: Bool
}

struct SincroniaBHEAnularResponse: Codable, Sendable {
    let ok: Bool
    let estado: String
    let mensaje: String
    let folio: Int?
    let motivo: String
    let requiere_confirmacion_receptor: Bool
    let url_final: String?
    let pasos_ejecutados: [String]?
    let botones_detectados: [String]?
    let alertas_sii: [String]?
}

struct ResultadoAnulacionApp: Sendable {
    let anuladaInmediataEnSII: Bool
    let requiereConfirmacionReceptor: Bool
    let yaEstabaAnuladaEnSII: Bool
    let soloRegistroLocal: Bool
    let folioAnterior: Int?
    let mensaje: String
}

private struct FastAPIErrorResponse: Decodable {
    let detail: String?
}

private struct AuthSessionRequest: Encodable, Sendable {
    let deviceId: String
    let rutEmisor: String
    let bundleId: String
    let appVersion: String
    let storekitTransactions: [String]
}

struct QuotaStatusBackend: Decodable, Sendable {
    let plan: String
    let periodo: String
    let limit: Int?
    let used: Int
    let remaining: Int?
    let can_emit: Bool
    let annul_limit: Int?
    let annul_used: Int?
    let annul_remaining: Int?
    let can_annul: Bool?
}

private struct AuthSessionResponse: Decodable, Sendable {
    let access_token: String
    let token_type: String
    let expires_at: Double
    let user_id: String
    let rut_emisor: String
    let plan: String
    let plan_expires_at: Double?
    let quota: QuotaStatusBackend
}

// MARK: - Configuración y Constructor Único de Glosas SII por Modalidad
enum GlosasBoletaStorage {
    static let keyPrestacion = "bhe_glosa_prestacion"
    static let keyPlantillaPresencial = "bhe_glosa_presencial"
    static let keyPlantillaOnline = "bhe_glosa_online"
    static let keyForzarModalidad = "bhe_glosa_forzar_modalidad"

    static let plantillaPresencialPorDefecto = "1x SESIÓN DE {prestacion} (PRESENCIAL) {profesional} RUT {rut} ({fecha})"
    static let plantillaOnlinePorDefecto = "1x SESIÓN DE {prestacion} (ONLINE) {profesional} RUT {rut} ({fecha})"

    static var prestacionPersonalizada: String {
        get { UserDefaults.standard.string(forKey: keyPrestacion) ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: keyPrestacion) }
    }

    static var plantillaPresencial: String {
        get {
            let valor = UserDefaults.standard.string(forKey: keyPlantillaPresencial) ?? ""
            return valor.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? plantillaPresencialPorDefecto : valor
        }
        set { UserDefaults.standard.set(newValue, forKey: keyPlantillaPresencial) }
    }

    static var plantillaOnline: String {
        get {
            let valor = UserDefaults.standard.string(forKey: keyPlantillaOnline) ?? ""
            return valor.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? plantillaOnlinePorDefecto : valor
        }
        set { UserDefaults.standard.set(newValue, forKey: keyPlantillaOnline) }
    }

    static var incluirModalidadAutomatica: Bool {
        get {
            if UserDefaults.standard.object(forKey: keyForzarModalidad) == nil {
                return true
            }
            return UserDefaults.standard.bool(forKey: keyForzarModalidad)
        }
        set { UserDefaults.standard.set(newValue, forKey: keyForzarModalidad) }
    }

    /// Transforma la profesión del perfil (ej: "Psicólogo") en la prestación clínica recomendada para boletas (ej: "PSICOTERAPIA").
    static func prestacionSugerida(desdeProfesion profesion: String) -> String {
        let limpia = profesion.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpia.isEmpty else { return "ATENCIÓN CLÍNICA" }

        let lower = limpia.folding(options: .diacriticInsensitive, locale: .current).lowercased()
        let equivalencias: [(clave: String, prestacion: String)] = [
            ("psicolog", "PSICOTERAPIA"),
            ("psiquiat", "PSIQUIATRÍA"),
            ("kinesiolog", "KINESIOLOGÍA"),
            ("fonoaudiolog", "FONOAUDIOLOGÍA"),
            ("nutricion", "NUTRICIÓN"),
            ("matron", "MATRONERÍA"),
            ("enfermer", "ENFERMERÍA"),
            ("odontolog", "ODONTOLOGÍA"),
            ("dentist", "ODONTOLOGÍA"),
            ("medic", "MEDICINA GENERAL")
        ]
        if lower.contains("terap") && lower.contains("ocupacional") {
            return "TERAPIA OCUPACIONAL"
        }
        for item in equivalencias where lower.contains(item.clave) {
            return item.prestacion
        }
        return limpia.uppercased()
    }

    static var prestacionEfectiva: String {
        let custom = prestacionPersonalizada.trimmingCharacters(in: .whitespacesAndNewlines)
        if !custom.isEmpty {
            return custom.uppercased()
        }
        return prestacionSugerida(desdeProfesion: PerfilStorage.profesion)
    }

    static func esModalidadOnline(_ modalidad: String?) -> Bool {
        guard let mod = modalidad?.folding(options: .diacriticInsensitive, locale: .current).lowercased() else {
            return false
        }
        return mod.contains("online") || mod.contains("tele") || mod.contains("virtual") || mod.contains("remota")
    }

    static func construirGlosa(modalidad: String?, fecha: Date) -> String {
        let online = esModalidadOnline(modalidad)
        let modalidadUpper = online ? "ONLINE" : "PRESENCIAL"
        let plantilla = online ? plantillaOnline : plantillaPresencial

        let df = DateFormatter()
        df.dateFormat = "dd/MM/yyyy"
        let fechaStr = df.string(from: fecha)

        let rutBase = PerfilStorage.rutSII.isEmpty ? PerfilStorage.rutBanco : PerfilStorage.rutSII
        let rutLimpio = rutBase.replacingOccurrences(of: ".", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        let nombreProf = PerfilStorage.nombre.trimmingCharacters(in: .whitespacesAndNewlines)

        var resultado = plantilla
        if rutLimpio.isEmpty {
            resultado = resultado.replacingOccurrences(of: "RUT {rut}", with: "")
        }

        resultado = resultado
            .replacingOccurrences(of: "{prestacion}", with: prestacionEfectiva)
            .replacingOccurrences(of: "{modalidad}", with: modalidadUpper)
            .replacingOccurrences(of: "{fecha}", with: fechaStr)
            .replacingOccurrences(of: "{profesional}", with: nombreProf.uppercased())
            .replacingOccurrences(of: "{rut}", with: rutLimpio)

        let normalizado = resultado.folding(options: .diacriticInsensitive, locale: .current).lowercased()
        if incluirModalidadAutomatica
            && !normalizado.contains("presencial")
            && !normalizado.contains("online")
            && !normalizado.contains("tele")
            && !normalizado.contains("virtual") {
            resultado += " (\(modalidadUpper))"
        }

        return resultado
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    static func restablecerPorDefecto() {
        UserDefaults.standard.removeObject(forKey: keyPrestacion)
        UserDefaults.standard.removeObject(forKey: keyPlantillaPresencial)
        UserDefaults.standard.removeObject(forKey: keyPlantillaOnline)
        UserDefaults.standard.set(true, forKey: keyForzarModalidad)
    }
}

// MARK: - Cliente Directo SII + Correo en la Nube (Sesión Multiusuario JWT)
@MainActor
final class SincroniaBHEService {
    static let shared = SincroniaBHEService()
    private static let prefijoIdempotencia = "sincronia_bhe_idem_v_"

    private var cachedSessionToken: String?
    private var cachedSessionExpiry: Date?
    private var cachedSessionRut: String = ""
    private(set) var ultimoCupoServidor: QuotaStatusBackend?
    private var ultimaSincronizacionCupo: Date?

    var baseURL: String {
        #if DEBUG
        let custom = UserDefaults.standard.string(forKey: "sincronia_backend_url")?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !custom.isEmpty {
            return custom
        }
        #endif
        if SincroniaCloudManager.shared.estaAutenticado {
            return SincroniaWebAPIConfig.baseURL
        }
        return SincroniaBackendConfig.baseURL
    }

    private var handshakeSecret: String {
        if let plistVal = Bundle.main.object(forInfoDictionaryKey: "SincroniaHandshakeSecret") as? String {
            let trimmed = plistVal.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                return trimmed
            }
        }
        return SincroniaBackendConfig.handshakeSecret.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func invalidarSesion() {
        cachedSessionToken = nil
        cachedSessionExpiry = nil
        cachedSessionRut = ""
    }

    enum BHEClientError: LocalizedError {
        case urlInvalida
        case faltaConfiguracionSII
        case rutEmisorInvalido(String)
        case cuotaGratuitaAgotada(String)
        case requierePro(String)
        case limiteSolicitudes(String)
        case errorServidor(String)
        case rechazoSII(String)

        var errorDescription: String? {
            switch self {
            case .urlInvalida:
                return "La URL del microservicio de boletas no es válida."
            case .faltaConfiguracionSII:
                return "Configura tu RUT Emisor y Clave Tributaria del SII en la pestaña Mi Consulta antes de emitir."
            case .rutEmisorInvalido(let rut):
                return "Tu RUT Emisor SII ('\(rut)') no es válido. Revísalo en Mi Consulta."
            case .cuotaGratuitaAgotada(let msg):
                return msg
            case .requierePro(let msg):
                return msg
            case .limiteSolicitudes(let msg):
                return msg
            case .errorServidor(let msg):
                return "Error del servidor de boletas: \(msg)"
            case .rechazoSII(let msg):
                return msg
            }
        }
    }

    func claveIdempotencia(para pagoID: UUID) -> String {
        let version = UserDefaults.standard.integer(forKey: Self.prefijoIdempotencia + pagoID.uuidString)
        return version > 0 ? "pago-\(pagoID.uuidString)-v\(version)" : "pago-\(pagoID.uuidString)"
    }

    func rotarClaveIdempotencia(para pagoID: UUID) {
        let clave = Self.prefijoIdempotencia + pagoID.uuidString
        let actual = UserDefaults.standard.integer(forKey: clave)
        UserDefaults.standard.set(actual + 1, forKey: clave)
    }

    private func construirDetalleRechazoSII(mensaje: String, pasos: [String]?, urlFinal: String?) -> String {
        var detalleError = mensaje
        if let ultimoPaso = pasos?.last,
           !ultimoPaso.isEmpty,
           !detalleError.contains(ultimoPaso) {
            detalleError += "\n(Paso: \(ultimoPaso))"
        }
        if let urlFinal = urlFinal,
           !urlFinal.isEmpty,
           !detalleError.contains(urlFinal) {
            detalleError += "\n(URL: \(urlFinal))"
        }
        return detalleError
    }

    private func validarCredencialesSII(rutEmisor: String, claveTributaria: String) throws -> (rutEmisor: String, clave: String) {
        let rutEmisorLimpio = rutEmisor.trimmingCharacters(in: .whitespacesAndNewlines)
        let claveLimpia = claveTributaria.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !rutEmisorLimpio.isEmpty, !claveLimpia.isEmpty else {
            throw BHEClientError.faltaConfiguracionSII
        }
        guard ValidadorRUT.esValido(rutEmisorLimpio) else {
            throw BHEClientError.rutEmisorInvalido(rutEmisorLimpio)
        }
        return (rutEmisorLimpio, claveLimpia)
    }

    private func firmarHandshake(deviceID: String, timestamp: Int, nonce: String) -> String {
        let mensaje = "\(deviceID.lowercased()):\(timestamp):\(nonce)"
        let key = SymmetricKey(data: Data(handshakeSecret.utf8))
        let digest = HMAC<SHA256>.authenticationCode(for: Data(mensaje.utf8), using: key)
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private func asegurarTokenSesion(rutEmisor: String, forceRefresh: Bool = false) async throws -> String {
        if SincroniaCloudManager.shared.estaAutenticado {
            let tieneJWS = !SincroniaStoreManager.shared.transaccionesJWSActivas.isEmpty
            if forceRefresh || (tieneJWS && SincroniaCloudManager.shared.planCuenta != "pro") {
                if tieneJWS {
                    await SincroniaCloudManager.shared.sincronizarSuscripcionAppleSoloSiAutenticado()
                }
                if forceRefresh || SincroniaCloudManager.shared.planCuenta != "pro" {
                    await SincroniaCloudManager.shared.refrescarCuenta()
                }
            }
            if let cloudToken = SincroniaCloudManager.shared.tokenAcceso {
                return cloudToken
            }
        }

        let rutNormalizado = ValidadorRUT.formatoAPI(rutEmisor)
        if !forceRefresh,
           let token = cachedSessionToken,
           let expiry = cachedSessionExpiry,
           expiry > Date().addingTimeInterval(120),
           (cachedSessionRut == rutNormalizado || rutNormalizado.isEmpty) {
            return token
        }

        let endpointString = baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/")) + "/api/v1/auth/session"
        guard let url = URL(string: endpointString) else {
            throw BHEClientError.urlInvalida
        }

        let deviceID = KeychainHelper.obtenerOIDDispositivo()
        let timestamp = Int(Date().timeIntervalSince1970)
        let nonce = UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
        let signature = firmarHandshake(deviceID: deviceID, timestamp: timestamp, nonce: nonce)

        let bundleID = Bundle.main.bundleIdentifier ?? "com.felipe.consulta360"
        let shortVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let buildNumber = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        let reqBody = AuthSessionRequest(
            deviceId: deviceID,
            rutEmisor: rutNormalizado,
            bundleId: bundleID,
            appVersion: "\(shortVersion) (\(buildNumber))",
            storekitTransactions: SincroniaStoreManager.shared.transaccionesJWSActivas
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(String(timestamp), forHTTPHeaderField: "X-Sincronia-Timestamp")
        request.setValue(nonce, forHTTPHeaderField: "X-Sincronia-Nonce")
        request.setValue(signature, forHTTPHeaderField: "X-Sincronia-Signature")
        request.httpBody = try JSONEncoder().encode(reqBody)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw BHEClientError.errorServidor("Respuesta HTTP inválida al autenticar sesión.")
        }
        guard (200...299).contains(http.statusCode) else {
            let parsed = try? JSONDecoder().decode(FastAPIErrorResponse.self, from: data)
            let detail = parsed?.detail ?? (String(data: data, encoding: .utf8) ?? "Código HTTP \(http.statusCode)")
            if http.statusCode == 429 {
                throw BHEClientError.limiteSolicitudes(detail)
            }
            throw BHEClientError.errorServidor(detail)
        }

        let session = try JSONDecoder().decode(AuthSessionResponse.self, from: data)
        cachedSessionToken = session.access_token
        cachedSessionExpiry = Date(timeIntervalSince1970: session.expires_at)
        cachedSessionRut = session.rut_emisor
        ultimoCupoServidor = session.quota
        ultimaSincronizacionCupo = Date()
        if session.quota.plan == "free" {
            GestorBoletas.sincronizarConServidor(
                usadas: session.quota.used,
                anuladas: session.quota.annul_used,
                periodoServidor: session.quota.periodo
            )
        }
        return session.access_token
    }

    /// Sincroniza el cupo mensual gratuito con el servidor (throttled cada 5 minutos salvo que se fuerce).
    func sincronizarCupoDesdeServidor(forzar: Bool = false) async {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--demo-screenshots") { return }
        #endif
        guard !SincroniaStoreManager.shared.esUsuarioPro else { return }
        if !forzar, let ultima = ultimaSincronizacionCupo, Date().timeIntervalSince(ultima) < 300 {
            return
        }
        ultimaSincronizacionCupo = Date()
        let rutRaw = PerfilStorage.rutSII.trimmingCharacters(in: .whitespacesAndNewlines)
        let rutSeguro = ValidadorRUT.esValido(rutRaw) ? rutRaw : ""
        _ = try? await asegurarTokenSesion(rutEmisor: rutSeguro, forceRefresh: forzar)
    }

    private func enviarPeticionJSON<Body: Encodable, Resp: Decodable>(
        ruta: String,
        body: Body,
        rutEmisor: String,
        headersExtra: [String: String] = [:],
        timeoutInterval: TimeInterval = 120
    ) async throws -> Resp {
        let encodedBody = try JSONEncoder().encode(body)
        let (data, _) = try await ejecutarRequestAutenticado(
            ruta: ruta,
            method: "POST",
            encodedBody: encodedBody,
            rutEmisor: rutEmisor,
            headersExtra: headersExtra,
            timeoutInterval: timeoutInterval
        )
        return try JSONDecoder().decode(Resp.self, from: data)
    }

    private func ejecutarRequestAutenticado(
        ruta: String,
        method: String,
        encodedBody: Data?,
        rutEmisor: String,
        headersExtra: [String: String] = [:],
        timeoutInterval: TimeInterval = 30
    ) async throws -> (Data, Int) {
        for intento in 0..<2 {
            let bearerToken = try await asegurarTokenSesion(
                rutEmisor: rutEmisor,
                forceRefresh: intento > 0
            )
            let endpointString = baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/")) + ruta
            guard let url = URL(string: endpointString) else {
                throw BHEClientError.urlInvalida
            }

            var request = URLRequest(url: url)
            request.httpMethod = method
            request.timeoutInterval = timeoutInterval
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("Bearer \(bearerToken)", forHTTPHeaderField: "Authorization")
            for (header, valor) in headersExtra {
                request.setValue(valor, forHTTPHeaderField: header)
            }
            request.httpBody = encodedBody

            let (data, response): (Data, URLResponse)
            do {
                (data, response) = try await URLSession.shared.data(for: request)
            } catch let urlErr as URLError {
                switch urlErr.code {
                case .timedOut:
                    throw BHEClientError.errorServidor(
                        "Tiempo de espera agotado al conectar con el SII. Intenta nuevamente en unos segundos."
                    )
                case .notConnectedToInternet, .networkConnectionLost, .cannotConnectToHost, .cannotFindHost:
                    throw BHEClientError.errorServidor(
                        "Sin conexión con el servidor de boletas (\(urlErr.localizedDescription)). Verifica tu red e intenta nuevamente."
                    )
                default:
                    throw urlErr
                }
            }

            guard let http = response as? HTTPURLResponse else {
                throw BHEClientError.errorServidor("Respuesta HTTP inválida.")
            }

            if http.statusCode == 401 && intento == 0 {
                invalidarSesion()
                continue
            }

            guard (200...299).contains(http.statusCode) else {
                let parsed = try? JSONDecoder().decode(FastAPIErrorResponse.self, from: data)
                let detail = parsed?.detail ?? (String(data: data, encoding: .utf8) ?? "Código HTTP \(http.statusCode)")
                switch http.statusCode {
                case 402:
                    if ruta.contains("/anular") {
                        GestorBoletas.marcarCupoAnulacionGratuitoAgotado()
                    } else {
                        GestorBoletas.marcarCupoGratuitoAgotado()
                    }
                    throw BHEClientError.cuotaGratuitaAgotada(detail)
                case 429:
                    throw BHEClientError.limiteSolicitudes(detail)
                case 404:
                    return (data, 404)
                default:
                    throw BHEClientError.errorServidor(detail)
                }
            }

            return (data, http.statusCode)
        }

        throw BHEClientError.errorServidor("No se pudo validar tu sesión con el servidor de Sincronía.")
    }

    private func emitirConRespaldoAsincrono(
        body: SincroniaBHERequest,
        rutEmisor: String,
        idempotencyKey: String
    ) async throws -> SincroniaBHEResponse {
        let encodedBody = try JSONEncoder().encode(body)
        let (enqueueData, enqueueStatus) = try await ejecutarRequestAutenticado(
            ruta: "/api/v1/bhe/emitir-async",
            method: "POST",
            encodedBody: encodedBody,
            rutEmisor: rutEmisor,
            headersExtra: ["X-Idempotency-Key": idempotencyKey],
            timeoutInterval: 30
        )

        if enqueueStatus == 404 {
            return try await enviarPeticionJSON(
                ruta: "/api/v1/bhe/emitir",
                body: body,
                rutEmisor: rutEmisor,
                headersExtra: ["X-Idempotency-Key": idempotencyKey],
                timeoutInterval: 150
            )
        }

        let initialJob = try JSONDecoder().decode(AsyncJobBackendResponse.self, from: enqueueData)
        var currentJob = initialJob
        let deadline = Date().addingTimeInterval(165)
        var transientErrors = 0

        while currentJob.estado == "procesando" {
            if Date() >= deadline {
                throw BHEClientError.errorServidor(
                    "El portal del SII está tardando más de lo habitual. Revisa si la boleta se emitió antes de reintentar."
                )
            }
            try await Task.sleep(nanoseconds: 1_500_000_000)

            do {
                let (pollData, pollStatus) = try await ejecutarRequestAutenticado(
                    ruta: "/api/v1/bhe/jobs/\(currentJob.job_id)",
                    method: "GET",
                    encodedBody: nil,
                    rutEmisor: rutEmisor,
                    timeoutInterval: 20
                )
                if pollStatus == 404 {
                    throw BHEClientError.errorServidor("El trabajo de emisión expiró o no fue encontrado. Reintenta emitir.")
                }
                transientErrors = 0
                currentJob = try JSONDecoder().decode(AsyncJobBackendResponse.self, from: pollData)
            } catch let err as BHEClientError {
                switch err {
                case .cuotaGratuitaAgotada, .requierePro, .limiteSolicitudes:
                    throw err
                case .errorServidor:
                    transientErrors += 1
                    if transientErrors >= 4 || Date() >= deadline {
                        throw err
                    }
                default:
                    throw err
                }
            } catch {
                transientErrors += 1
                if transientErrors >= 4 || Date() >= deadline {
                    throw error
                }
            }
        }

        guard let resultado = currentJob.resultado else {
            throw BHEClientError.errorServidor("El servidor finalizó el trabajo sin resultado legible.")
        }
        if resultado.http_status == 402 {
            GestorBoletas.marcarCupoGratuitoAgotado()
            throw BHEClientError.cuotaGratuitaAgotada(resultado.mensaje)
        }
        if resultado.http_status == 429 {
            throw BHEClientError.limiteSolicitudes(resultado.mensaje)
        }
        return resultado
    }

    /// Emite una Boleta de Honorarios Electrónica oficial mediante SincroniaBackend,
    /// guarda el PDF oficial en Documentos del dispositivo y lo actualiza en SwiftData.
    func emitirDesdePerfilYActualizar(
        pago: Pago,
        pacienteNombre: String,
        receptor: ReceptorFiscal,
        glosa: String,
        context: ModelContext
    ) async throws -> (folio: Int, pdfLocalURL: URL?, correoEnviado: Bool, detalleCorreo: String) {
        if SincroniaDemoManager.shared.modoDemoActivo {
            let folioDemo = Int.random(in: 510...989)
            let regimen = PerfilStorage.regimenActivo
            let desglose = pago.desgloseTributario

            pago.boletaEmitida = true
            pago.folioBoleta = folioDemo
            pago.montoBruto = desglose.bruto
            pago.retencionSII = desglose.retencion
            pago.tipoDocumento = regimen.tipoDocumentoAPI
            pago.tipoRetencion = regimen.tipoRetencionAPI
            if pago.observacion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || pago.observacion == "Transferencia confirmada" {
                pago.observacion = "Boleta ficticia generada en Modo Demo"
            }

            let pdfURL = Self.obtenerOGenerarPDF(
                para: pago,
                paciente: nil,
                receptor: receptor,
                fechaReferencia: pago.fecha,
                modalidad: nil
            )
            pago.urlPdfBoleta = pdfURL?.path ?? ""
            _ = GestorBoletas.registrarEmision()
            try? context.save()

            return (
                folio: folioDemo,
                pdfLocalURL: pdfURL,
                correoEnviado: false,
                detalleCorreo: "Boleta ficticia N° \(folioDemo) generada en Modo Demo (sin conexión real al SII). Usa Correo o WhatsApp para probar el registro de envío."
            )
        }

        let regimen = PerfilStorage.regimenActivo
        let nombreProfesional = PerfilStorage.nombreEmisorTributario.trimmingCharacters(in: .whitespacesAndNewlines)
        let profesionProfesional = PerfilStorage.profesion.trimmingCharacters(in: .whitespacesAndNewlines)
        let direccionLimpia = receptor.direccion.trimmingCharacters(in: .whitespacesAndNewlines)

        let resultado = try await emitirBoletaYEnviarCorreo(
            rutEmisor: PerfilStorage.rutSII,
            claveTributaria: PerfilStorage.claveTributaria,
            rutReceptor: receptor.rut,
            nombreReceptor: receptor.nombre,
            direccionReceptor: direccionLimpia.isEmpty ? "Santiago" : direccionLimpia,
            nombrePaciente: pacienteNombre,
            correoPaciente: receptor.correo,
            montoBruto: pago.monto,
            glosa: glosa,
            nombreProfesional: nombreProfesional.isEmpty ? "Profesional de la Salud" : nombreProfesional,
            profesionProfesional: profesionProfesional.isEmpty ? "Profesional de la Salud" : profesionProfesional,
            correoProfesional: PerfilStorage.correo,
            idempotencyKey: claveIdempotencia(para: pago.id),
            modoBorrador: false,
            tipoDocumento: regimen.tipoDocumentoAPI,
            tipoRetencion: regimen.tipoRetencionAPI,
            rutLogin: PerfilStorage.rutRepresentanteSII,
            razonSocialEmisor: PerfilStorage.razonSocialSII
        )

        let respuesta = resultado.respuesta
        let folioFinal = respuesta.folio ?? 0

        pago.boletaEmitida = true
        if folioFinal > 0 {
            pago.folioBoleta = folioFinal
        }
        pago.montoBruto = respuesta.monto_bruto
        pago.retencionSII = respuesta.retencion_sii
        pago.tipoDocumento = respuesta.tipo_documento ?? regimen.tipoDocumentoAPI
        pago.tipoRetencion = respuesta.tipo_retencion ?? regimen.tipoRetencionAPI
        pago.urlPdfBoleta = resultado.pdfLocalURL?.path ?? ""
        if respuesta.correo_enviado {
            pago.registrarEnvioDocumento(canal: "Correo electrónico")
        }

        _ = GestorBoletas.registrarEmision()
        try? context.save()
        if SincroniaCloudManager.shared.estaAutenticado {
            Task { @MainActor in
                await SincroniaCloudManager.shared.refrescarCuenta()
            }
        }

        return (
            folio: folioFinal,
            pdfLocalURL: resultado.pdfLocalURL,
            correoEnviado: respuesta.correo_enviado,
            detalleCorreo: respuesta.detalle_correo
        )
    }

    /// Anula una Boleta de Honorarios Electrónica o e-Boleta en el SII (o solo restablece el estado local si el usuario lo solicita)
    /// y devuelve el pago al estado "Boleta pendiente" para corregir datos y reemitir.
    func anularDesdePerfilYActualizar(
        pago: Pago,
        motivo: MotivoAnulacionBHE,
        soloRegistroLocal: Bool,
        context: ModelContext
    ) async throws -> ResultadoAnulacionApp {
        let folioAnterior = pago.folioBoleta

        if !soloRegistroLocal {
            if SincroniaDemoManager.shared.modoDemoActivo {
                limpiarPagoDespuesDeAnulacion(pago, context: context, revertirCupo: false)
                let etiquetaFolio = folioAnterior.map { " N° \($0)" } ?? ""
                return ResultadoAnulacionApp(
                    anuladaInmediataEnSII: true,
                    requiereConfirmacionReceptor: false,
                    yaEstabaAnuladaEnSII: false,
                    soloRegistroLocal: false,
                    folioAnterior: folioAnterior,
                    mensaje: "Boleta ficticia\(etiquetaFolio) anulada en Modo Demo (sin conexión real al SII). El pago volvió a 'Boleta pendiente'."
                )
            }

            guard GestorBoletas.puedeAnularBoleta else {
                throw BHEClientError.requierePro(
                    "La anulación directa de boletas ante el SII requiere Sincronía PRO (incluido durante los primeros 30 días sin costo al crear cuenta). También puedes usar 'Solo restablecer estado local'."
                )
            }
            guard let folio = folioAnterior, folio > 0 else {
                throw BHEClientError.rechazoSII("Este cobro no tiene un N° de folio SII válido para anular en el portal. Usa 'Solo restablecer estado local' si deseas corregir el registro en la app.")
            }

            let respuesta = try await anularBoletaSII(
                rutEmisor: PerfilStorage.rutSII,
                claveTributaria: PerfilStorage.claveTributaria,
                folio: folio,
                motivo: motivo,
                modoBorrador: false,
                tipoDocumento: pago.tipoDocumento,
                rutLogin: PerfilStorage.rutRepresentanteSII,
                razonSocialEmisor: PerfilStorage.razonSocialSII
            )

            if respuesta.ok {
                _ = GestorBoletas.registrarAnulacion()
            }

            let revertirCupo = respuesta.ok
                && respuesta.estado == "anulada"
                && !respuesta.requiere_confirmacion_receptor
            limpiarPagoDespuesDeAnulacion(pago, context: context, revertirCupo: revertirCupo)
            if SincroniaCloudManager.shared.estaAutenticado {
                Task { @MainActor in
                    await SincroniaCloudManager.shared.refrescarCuenta()
                }
            }

            return ResultadoAnulacionApp(
                anuladaInmediataEnSII: respuesta.ok && !respuesta.requiere_confirmacion_receptor,
                requiereConfirmacionReceptor: respuesta.requiere_confirmacion_receptor,
                yaEstabaAnuladaEnSII: respuesta.estado == "ya_anulada",
                soloRegistroLocal: false,
                folioAnterior: folioAnterior,
                mensaje: respuesta.mensaje
            )
        }

        limpiarPagoDespuesDeAnulacion(pago, context: context, revertirCupo: false)
        let etiquetaFolio = folioAnterior.map { " N° \($0)" } ?? ""
        return ResultadoAnulacionApp(
            anuladaInmediataEnSII: false,
            requiereConfirmacionReceptor: false,
            yaEstabaAnuladaEnSII: false,
            soloRegistroLocal: true,
            folioAnterior: folioAnterior,
            mensaje: "Se restableció la boleta\(etiquetaFolio) en Sincronía como pendiente. El monto cobrado se conservó para que puedas corregirlo y emitir nuevamente."
        )
    }

    private func limpiarPagoDespuesDeAnulacion(_ pago: Pago, context: ModelContext, revertirCupo: Bool) {
        if let pdfURL = Self.resolverURLPDFGuardado(pago.urlPdfBoleta) {
            try? FileManager.default.removeItem(at: pdfURL)
        }
        pago.boletaEmitida = false
        pago.folioBoleta = nil
        pago.urlPdfBoleta = ""
        pago.montoBruto = 0
        pago.retencionSII = 0
        pago.tipoDocumento = "bhe"
        pago.tipoRetencion = ""
        pago.documentoEnviado = false
        pago.documentoEnviadoCanal = ""
        pago.documentoEnviadoFecha = nil
        rotarClaveIdempotencia(para: pago.id)
        if revertirCupo {
            GestorBoletas.revertirEmisionPorAnulacion()
        }
        try? context.save()
    }

    func anularBoletaSII(
        rutEmisor: String,
        claveTributaria: String,
        folio: Int,
        motivo: MotivoAnulacionBHE,
        modoBorrador: Bool = false,
        tipoDocumento: String = "bhe",
        rutLogin: String = "",
        razonSocialEmisor: String = ""
    ) async throws -> SincroniaBHEAnularResponse {
        let creds = try validarCredencialesSII(rutEmisor: rutEmisor, claveTributaria: claveTributaria)
        guard folio > 0 else {
            throw BHEClientError.rechazoSII("El N° de folio a anular debe ser mayor a cero.")
        }

        let payload = SincroniaBHEAnularRequest(
            rutEmisor: creds.rutEmisor,
            rutLogin: rutLogin.trimmingCharacters(in: .whitespacesAndNewlines),
            razonSocialEmisor: razonSocialEmisor.trimmingCharacters(in: .whitespacesAndNewlines),
            tipoDocumento: tipoDocumento.isEmpty ? "bhe" : tipoDocumento,
            claveTributaria: creds.clave,
            folio: folio,
            motivo: motivo.rawValue,
            modoBorrador: modoBorrador
        )

        let decoded: SincroniaBHEAnularResponse = try await enviarPeticionJSON(
            ruta: "/api/v1/bhe/anular",
            body: payload,
            rutEmisor: creds.rutEmisor
        )

        guard decoded.ok || decoded.estado == "ya_anulada" else {
            let detalleError = construirDetalleRechazoSII(
                mensaje: decoded.mensaje,
                pasos: decoded.pasos_ejecutados,
                urlFinal: decoded.url_final
            )
            throw BHEClientError.rechazoSII(detalleError)
        }

        return decoded
    }

    /// Coordina la emisión en segundo plano y entrega el estado listo para actualizar la vista SwiftUI.
    func ejecutarEmisionDesdeVista(
        pago: Pago,
        pacienteNombre: String,
        receptor: ReceptorFiscal,
        glosa: String,
        context: ModelContext,
        alCompletar: @escaping @MainActor (_ correoExitoso: Bool, _ mensajeEstadoCorreo: String) -> Void,
        alFallar: @escaping @MainActor (_ mensajeError: String) -> Void,
        alRequerirPro: (@MainActor () -> Void)? = nil
    ) {
        let receptorCopia = receptor
        Task { @MainActor in
            do {
                let res = try await emitirDesdePerfilYActualizar(
                    pago: pago,
                    pacienteNombre: pacienteNombre,
                    receptor: receptorCopia,
                    glosa: glosa,
                    context: context
                )
                let mensajeEstado = res.correoEnviado
                    ? "Boleta emitida en el SII y enviada automáticamente a \(receptorCopia.correo)."
                    : (res.detalleCorreo.isEmpty
                        ? "Boleta oficial emitida en el SII. Usa el botón inferior para enviarla con el PDF adjunto a \(receptorCopia.correo)."
                        : res.detalleCorreo)
                alCompletar(res.correoEnviado, mensajeEstado)
            } catch BHEClientError.cuotaGratuitaAgotada(let msg) {
                GestorBoletas.marcarCupoGratuitoAgotado()
                #if DEBUG
                if SincroniaStoreManager.shared.estaSimulandoProDebug && !SincroniaStoreManager.shared.tieneSuscripcionAppStoreActiva {
                    alFallar("Simular PRO (Solo Debug) solo desbloquea la interfaz local.\n\nEl servidor validó tu cuenta real y respondió:\n\(msg)\n\nPara probar boletas reales desde Debug, usa una cuenta en prueba gratuita de 30 días, suscríbete usando StoreKit local (SincroniaProducts.storekit) o usa Modo Demo para boletas ficticias.")
                    return
                }
                #endif
                if let alRequerirPro {
                    alRequerirPro()
                } else {
                    alFallar(msg)
                }
            } catch BHEClientError.requierePro(let msg) {
                #if DEBUG
                if SincroniaStoreManager.shared.estaSimulandoProDebug && !SincroniaStoreManager.shared.tieneSuscripcionAppStoreActiva {
                    alFallar("Simular PRO (Solo Debug) solo desbloquea la interfaz local.\n\nEl servidor validó tu cuenta real y respondió:\n\(msg)")
                    return
                }
                #endif
                if let alRequerirPro {
                    alRequerirPro()
                } else {
                    alFallar(msg)
                }
            } catch {
                alFallar(error.localizedDescription)
            }
        }
    }

    func emitirBoletaYEnviarCorreo(
        rutEmisor: String,
        claveTributaria: String,
        rutReceptor: String,
        nombreReceptor: String,
        direccionReceptor: String,
        nombrePaciente: String,
        correoPaciente: String,
        montoBruto: Int,
        glosa: String,
        nombreProfesional: String,
        profesionProfesional: String,
        correoProfesional: String,
        idempotencyKey: String = UUID().uuidString,
        modoBorrador: Bool = false,
        tipoDocumento: String = "bhe",
        tipoRetencion: String = "emisor",
        rutLogin: String = "",
        razonSocialEmisor: String = ""
    ) async throws -> (respuesta: SincroniaBHEResponse, pdfLocalURL: URL?) {
        let creds = try validarCredencialesSII(rutEmisor: rutEmisor, claveTributaria: claveTributaria)

        let glosaRecortada = String(glosa.trimmingCharacters(in: .whitespacesAndNewlines).prefix(300))
        let glosaFinal = glosaRecortada.count >= 2 ? glosaRecortada : "ATENCION PROFESIONAL"

        let payload = SincroniaBHERequest(
            rutEmisor: creds.rutEmisor,
            rutLogin: rutLogin.trimmingCharacters(in: .whitespacesAndNewlines),
            razonSocialEmisor: razonSocialEmisor.trimmingCharacters(in: .whitespacesAndNewlines),
            clave: creds.clave,
            rutReceptor: rutReceptor,
            nombreReceptor: nombreReceptor,
            direccionReceptor: direccionReceptor,
            monto: montoBruto,
            tipoMonto: "bruto",
            tipoDocumento: tipoDocumento.isEmpty ? "bhe" : tipoDocumento,
            tipoRetencion: tipoRetencion.isEmpty ? "emisor" : tipoRetencion,
            glosa: glosaFinal,
            nombrePaciente: nombrePaciente,
            nombreProfesional: nombreProfesional,
            profesionProfesional: profesionProfesional,
            correos: SincroniaCorreosPayload(
                paciente: correoPaciente,
                profesional: correoProfesional
            ),
            modoBorrador: modoBorrador,
            enviarCorreo: true,
            idempotencyKey: idempotencyKey
        )

        let decoded: SincroniaBHEResponse = try await emitirConRespaldoAsincrono(
            body: payload,
            rutEmisor: creds.rutEmisor,
            idempotencyKey: idempotencyKey
        )

        guard decoded.ok else {
            let detalleError = construirDetalleRechazoSII(
                mensaje: decoded.mensaje,
                pasos: decoded.pasos_ejecutados,
                urlFinal: decoded.url_final
            )
            throw BHEClientError.rechazoSII(detalleError)
        }

        var pdfLocalURL: URL?
        if let b64 = decoded.pdf_base64, let pdfData = Data(base64Encoded: b64) {
            pdfLocalURL = guardarPDFPermanente(pdfData, folio: decoded.folio, idempotencyKey: idempotencyKey)
        }

        return (decoded, pdfLocalURL)
    }

    func guardarPDFPermanente(_ data: Data, folio: Int?, idempotencyKey: String) -> URL? {
        let baseDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let folioLabel = folio.map(String.init) ?? "BHE"
        let safeKey = String(
            idempotencyKey.filter { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }.prefix(48)
        )
        let suffix = safeKey.isEmpty ? UUID().uuidString : safeKey
        let fileURL = baseDir.appendingPathComponent("Boleta_Oficial_SII_\(folioLabel)_\(suffix).pdf")
        do {
            try data.write(to: fileURL, options: .atomic)
            return fileURL
        } catch {
            return nil
        }
    }

    /// Resuelve la ruta guardada en Pago incluso si iOS cambió el UUID del contenedor tras recompilar.
    static func resolverURLPDFGuardado(_ rutaGuardada: String) -> URL? {
        guard !rutaGuardada.isEmpty else { return nil }
        let fileURL = rutaGuardada.hasPrefix("/")
            ? URL(fileURLWithPath: rutaGuardada)
            : (URL(string: rutaGuardada) ?? URL(fileURLWithPath: rutaGuardada))

        if FileManager.default.fileExists(atPath: fileURL.path) {
            return fileURL
        }

        if let docsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            let reconstruida = docsDir.appendingPathComponent(fileURL.lastPathComponent)
            if FileManager.default.fileExists(atPath: reconstruida.path) {
                return reconstruida
            }
        }
        return nil
    }

    /// Devuelve el PDF oficial del SII guardado en disco o genera un PDF respaldo si aún no existe en este dispositivo.
    static func obtenerOGenerarPDF(
        para pago: Pago,
        paciente: Paciente?,
        receptor: ReceptorFiscal,
        fechaReferencia: Date,
        modalidad: String? = nil
    ) -> URL? {
        if let urlExistente = resolverURLPDFGuardado(pago.urlPdfBoleta) {
            return urlExistente
        }

        let desglose = pago.desgloseTributario
        let bruto = desglose.bruto
        let retencion = desglose.retencion
        let folio = pago.folioBoleta ?? 1

        let rutBase = PerfilStorage.rutSII.isEmpty ? PerfilStorage.rutBanco : PerfilStorage.rutSII
        let glosaOficial = GlosasBoletaStorage.construirGlosa(
            modalidad: modalidad,
            fecha: fechaReferencia
        )

        let regimenDoc = pago.boletaEmitida ? pago.tipoDocumento : PerfilStorage.regimenActivo.tipoDocumentoAPI
        let regimenRet = pago.boletaEmitida ? pago.tipoRetencion : PerfilStorage.regimenActivo.tipoRetencionAPI
        let emisorNombre = PerfilStorage.nombreEmisorTributario
        let datos = DatosBoletaSII(
            folio: folio,
            fechaEmision: pago.fecha,
            emisorNombre: emisorNombre.isEmpty ? "Profesional de Salud" : emisorNombre,
            emisorRut: rutBase.isEmpty ? (SincroniaDemoManager.shared.modoDemoActivo ? "16.890.421-5" : "Sin RUT configurado") : rutBase,
            emisorGiro: PerfilStorage.profesion.isEmpty ? "Servicios profesionales de salud" : PerfilStorage.profesion,
            emisorEspecialidad: PerfilStorage.profesion,
            emisorDireccion: PerfilStorage.direccionConsulta.isEmpty ? "Santiago" : PerfilStorage.direccionConsulta,
            emisorCiudad: "Santiago",
            emisorCorreo: PerfilStorage.correo,
            emisorTelefono: PerfilStorage.telefono,
            receptorNombre: receptor.nombre,
            receptorRut: receptor.rut,
            receptorDireccion: receptor.direccion.isEmpty ? "Santiago" : receptor.direccion,
            nombrePacienteAtendido: paciente?.nombre ?? pago.nombrePaciente,
            glosaPrestacion: glosaOficial,
            montoBruto: bruto,
            retencionSII: retencion,
            montoLiquido: desglose.liquido,
            codigoVerificacionURL: pago.urlPdfBoleta,
            tipoDocumento: regimenDoc,
            tipoRetencion: regimenRet
        )

        return GeneradorBoletaSIIPDF.generarPDF(datos: datos)
    }

    static func construirDatosCorreoBoleta(
        pago: Pago,
        paciente: Paciente,
        receptor: ReceptorFiscal,
        modalidad: String,
        archivoURL: URL
    ) -> DatosCorreoBoleta {
        let folio = pago.folioBoleta ?? 1
        let nombreProf = PerfilStorage.nombre.isEmpty ? "Profesional de la Salud" : PerfilStorage.nombre
        let asunto = "Boleta de Honorarios N° \(folio) - \(nombreProf) (\(modalidad))"
        let cuerpo = PlantillasMensajesStorage.generarEnvioBoleta(
            pago: pago,
            paciente: paciente,
            receptor: receptor,
            folio: folio,
            urlBoleta: "Documento PDF adjunto en este correo.",
            modalidad: modalidad
        )
        return DatosCorreoBoleta(
            pagoID: pago.id,
            destinatario: receptor.correo.trimmingCharacters(in: .whitespacesAndNewlines),
            cc: PerfilStorage.correo.trimmingCharacters(in: .whitespacesAndNewlines),
            asunto: asunto,
            cuerpo: cuerpo,
            archivoURL: archivoURL
        )
    }
}
