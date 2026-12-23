import CryptoKit
import Foundation
import SwiftData
import SwiftUI

// MARK: - Configuración y Endpoints Sincronía Web / Cloud
enum SincroniaWebAPIConfig {
    static let defaultBaseURL = "https://appsincronia.cl"
    static let webAppPortalURL = "https://appsincronia.cl/app/"
    static let customURLDefaultsKey = "sincronia_web_backend_url"

    static var baseURL: String {
        #if DEBUG
        if let custom = UserDefaults.standard.string(forKey: customURLDefaultsKey)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !custom.isEmpty {
            return custom.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        }
        #endif
        return defaultBaseURL
    }
}

// MARK: - Helpers ISO8601 y Hash Determinístico
private enum SincroniaCloudISO {
    nonisolated(unsafe) private static let standardFormatter: ISO8601DateFormatter = {
        let df = ISO8601DateFormatter()
        df.formatOptions = [.withInternetDateTime]
        df.timeZone = TimeZone(secondsFromGMT: 0)
        return df
    }()

    nonisolated(unsafe) private static let fractionalFormatter: ISO8601DateFormatter = {
        let df = ISO8601DateFormatter()
        df.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        df.timeZone = TimeZone(secondsFromGMT: 0)
        return df
    }()

    static func format(_ date: Date) -> String {
        let rounded = Date(timeIntervalSince1970: floor(date.timeIntervalSince1970))
        return standardFormatter.string(from: rounded)
    }

    static func parse(_ raw: String?) -> Date? {
        guard let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        if let d = standardFormatter.date(from: trimmed) { return d }
        if let d = fractionalFormatter.date(from: trimmed) { return d }
        return nil
    }

    static func sha256Hex<T: Encodable>(_ value: T) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(value) else { return "" }
        let digest = SHA256.hash(data: data)
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - Contratos JSON compatibilidad 1:1 con WebStore / FastAPI
struct WebAccountDTO: Codable, Sendable {
    let userId: String
    let email: String
    let fullName: String
    let hasPassword: Bool?
    let plan: String
    let planProductId: String
    let planSource: String
    let planExpiresAt: Double?
    let trialDaysRemaining: Int?
    let trialBlockedReason: String?
    let promoPricingEligible: Bool?
    let promoMonthsRemaining: Int?
    let promoUntil: Double?
}

struct WebQuotaDTO: Codable, Sendable {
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

struct WebGlosasDTO: Codable, Sendable, Equatable {
    var prestacionPersonalizada: String
    var plantillaPresencial: String
    var plantillaOnline: String
    var incluirModalidadAutomatica: Bool
}

struct WebProfileBundleDTO: Codable, Sendable {
    var profesional: [String: String]
    var glosasBoleta: WebGlosasDTO
    var plantillasMensajes: [String: String]
    var updatedAt: Double?
}

struct WebPatientDTO: Codable, Sendable {
    var id: String
    var nombre: String
    var rut: String
    var direccion: String
    var adultoResponsable: String
    var telefono: String
    var correo: String
    var valorSesion: Int
    var modalidad: String
    var fechaRegistro: String
    var fechaPrimeraSesion: String?
    var esActivo: Bool
    var esMenorDeEdad: Bool
    var parentescoApoderado: String
    var telefonoApoderado: String
    var boletaAOtro: Bool
    var nombreBoleta: String
    var rutBoleta: String
    var correoBoleta: String
    var updatedAt: Double?
}

struct WebAppointmentDTO: Codable, Sendable {
    var id: String
    var pacienteID: String
    var nombrePaciente: String
    var fecha: String
    var duracion: Int
    var modalidad: String
    var estado: String
    var notas: String
    var linkReunion: String
    var cobrarInasistencia: Bool? = nil
    var updatedAt: Double?
}

struct WebBlockDTO: Codable, Sendable {
    var id: String
    var fechaInicio: String
    var duracionMinutos: Int
    var motivo: String
    var nota: String
    var updatedAt: Double?
}

struct WebPaymentDTO: Codable, Sendable {
    var id: String
    var pacienteID: String
    var nombrePaciente: String
    var citaID: String?
    var fecha: String
    var monto: Int
    var medio: String
    var observacion: String
    var boletaEmitida: Bool
    var folioBoleta: Int?
    var urlPdfBoleta: String
    var retencionSII: Int
    var montoBruto: Int
    var tipoDocumento: String? = nil
    var tipoRetencion: String? = nil
    var documentoEnviado: Bool? = nil
    var documentoEnviadoCanal: String? = nil
    var documentoEnviadoFecha: String? = nil
    var tienePdfGuardado: Bool?
    var pdfBase64: String? = nil
    var updatedAt: Double?
}

struct WebDeletionItemDTO: Codable, Sendable {
    let id: String
    let deletedAt: Double
}

struct WebDeletionsDTO: Codable, Sendable {
    var patients: [WebDeletionItemDTO]?
    var appointments: [WebDeletionItemDTO]?
    var blocks: [WebDeletionItemDTO]?
    var payments: [WebDeletionItemDTO]?
}

// MARK: - Contratos Agenda Pública (Auto-agendamiento /agendar/<slug>)
struct WebBookingTimeWindowDTO: Codable, Sendable, Equatable, Identifiable {
    var start: String
    var end: String
    var id: String { "\(start)-\(end)" }
}

struct WebBookingServiceItemDTO: Codable, Sendable, Equatable, Identifiable {
    var id: String
    var nombre: String
    var duracion: Int
    var precio: Int
    var modalidades: [String]
    var descripcion: String?
}

struct WebBookingRecordDTO: Codable, Sendable, Identifiable {
    var id: String
    var appointmentId: String
    var patientId: String
    var serviceId: String
    var serviceName: String
    var precio: Int
    var patientName: String
    var patientRut: String?
    var patientEmail: String?
    var patientPhone: String?
    var notes: String?
    var status: String
    var fecha: String?
    var duracion: Int?
    var modalidad: String?
    var appointmentEstado: String?
    var createdAt: Double?
    var updatedAt: Double?
}

struct WebBookingReviewItemDTO: Codable, Sendable, Identifiable {
    var id: String
    var appointmentId: String
    var bookingId: String
    var patientId: String
    var patientName: String
    var serviceName: String
    var displayName: String
    var displayMode: String
    var rating: Int
    var comment: String
    var privateFeedback: String
    var status: String
    var replyText: String
    var repliedAt: Double?
    var moderatedAt: Double?
    var createdAt: Double
    var updatedAt: Double
}

struct WebBookingReviewStatsDTO: Codable, Sendable, Equatable {
    var total: Int
    var pendingCount: Int
    var approvedCount: Int
    var rejectedCount: Int
    var averageRating: Double
}

struct WebBookingSettingsDTO: Codable, Sendable {
    var enabled: Bool
    var slug: String
    var suggestedSlug: String
    var publicUrl: String
    var suggestedPublicUrl: String
    var headline: String
    var bio: String
    var timezone: String
    var modalities: [String]
    var services: [WebBookingServiceItemDTO]
    var weeklySchedule: [String: [WebBookingTimeWindowDTO]]
    var bufferMinutes: Int
    var slotStepMinutes: Int
    var minNoticeHours: Int
    var maxAdvanceDays: Int
    var cancelNoticeHours: Int
    var requireRut: Bool
    var showPrices: Bool
    var showTransferDetails: Bool
    var showSocialLinks: Bool
    var notifyEmail: Bool
    var reviewsEnabled: Bool
    var reviewsShowPublic: Bool
    var reviewsAutoEmail: Bool
    var reviewsEmailDelayHours: Int
    var updatedAt: Double?
    var bookings: [WebBookingRecordDTO]?
    var reviews: [WebBookingReviewItemDTO]?
    var reviewsStats: WebBookingReviewStatsDTO?
}

struct WebBookingSettingsUpdateDTO: Encodable, Sendable {
    var enabled: Bool
    var slug: String
    var headline: String
    var bio: String
    var timezone: String
    var modalities: [String]
    var services: [WebBookingServiceItemDTO]
    var weeklySchedule: [String: [WebBookingTimeWindowDTO]]
    var bufferMinutes: Int
    var slotStepMinutes: Int
    var minNoticeHours: Int
    var maxAdvanceDays: Int
    var cancelNoticeHours: Int
    var requireRut: Bool
    var showPrices: Bool
    var showTransferDetails: Bool
    var showSocialLinks: Bool
    var notifyEmail: Bool
    var reviewsEnabled: Bool
    var reviewsShowPublic: Bool
    var reviewsAutoEmail: Bool
    var reviewsEmailDelayHours: Int
}

struct WebBookingSlugCheckDTO: Decodable, Sendable {
    let available: Bool
    let slug: String
    let message: String
    let publicUrl: String
}

struct WebBookingReviewModerateRequestDTO: Encodable, Sendable {
    var status: String?
    var replyText: String?
}

struct WebBookingReviewModerateResponseDTO: Decodable, Sendable {
    let review: WebBookingReviewItemDTO
    let stats: WebBookingReviewStatsDTO
}

struct WebBookingReviewDeleteResponseDTO: Decodable, Sendable {
    let deleted: Bool
    let stats: WebBookingReviewStatsDTO
}

@MainActor
final class SincroniaBookingCache: ObservableObject {
    static let shared = SincroniaBookingCache()

    private enum Keys {
        static let settings = "sincronia_booking_settings_cache_v1"
        static let localSchedule = "sincronia_local_clinic_schedule_v1"
    }

    @Published private(set) var settings: WebBookingSettingsDTO?
    @Published var localScheduleFallback: [String: [WebBookingTimeWindowDTO]]?

    private init() {
        cargar()
    }

    var enabled: Bool { settings?.enabled ?? false }
    var slug: String { settings?.slug ?? settings?.suggestedSlug ?? "" }
    var publicUrl: String {
        if let u = settings?.publicUrl, !u.isEmpty { return u }
        if let s = settings?.suggestedPublicUrl, !s.isEmpty { return s }
        return slug.isEmpty ? "" : "\(SincroniaWebAPIConfig.baseURL)/agendar/\(slug)"
    }
    var pendingReviewsCount: Int { settings?.reviewsStats?.pendingCount ?? 0 }

    /// Horario semanal activo para cálculos clínicos: prioriza Agenda Pública cuando tiene bloques definidos, sino usa horario local.
    var weeklyScheduleParaAnalitica: [String: [WebBookingTimeWindowDTO]]? {
        if let remote = settings?.weeklySchedule, minutosTotales(remote) > 0 {
            return remote
        }
        if let local = localScheduleFallback, minutosTotales(local) > 0 {
            return local
        }
        return nil
    }

    func minutosTotales(_ schedule: [String: [WebBookingTimeWindowDTO]]) -> Int {
        schedule.values.flatMap { $0 }.reduce(0) { acc, win in
            let p1 = win.start.split(separator: ":").compactMap { Int($0) }
            let p2 = win.end.split(separator: ":").compactMap { Int($0) }
            guard p1.count == 2, p2.count == 2 else { return acc }
            let m1 = p1[0] * 60 + p1[1]
            let m2 = (p2[0] == 23 && p2[1] == 59) ? 1440 : (p2[0] * 60 + p2[1])
            return acc + max(0, m2 - m1)
        }
    }

    func actualizarDesdeServidor(_ dto: WebBookingSettingsDTO) {
        settings = dto
        UserDefaults.standard.set(dto.cancelNoticeHours, forKey: "booking_cancel_notice_hours_cache")
        if let data = try? JSONEncoder().encode(dto) {
            UserDefaults.standard.set(data, forKey: Keys.settings)
        }
    }

    func guardarHorarioLocal(_ schedule: [String: [WebBookingTimeWindowDTO]]) {
        localScheduleFallback = schedule
        if let data = try? JSONEncoder().encode(schedule) {
            UserDefaults.standard.set(data, forKey: Keys.localSchedule)
        }
    }

    func limpiarAlCerrarSesion() {
        settings = nil
        UserDefaults.standard.removeObject(forKey: Keys.settings)
        UserDefaults.standard.removeObject(forKey: "booking_cancel_notice_hours_cache")
    }

    private func cargar() {
        if let data = UserDefaults.standard.data(forKey: Keys.settings),
           let decoded = try? JSONDecoder().decode(WebBookingSettingsDTO.self, from: data) {
            settings = decoded
        }
        if let data = UserDefaults.standard.data(forKey: Keys.localSchedule),
           let decoded = try? JSONDecoder().decode([String: [WebBookingTimeWindowDTO]].self, from: data) {
            localScheduleFallback = decoded
        }
    }
}

struct WebSessionResponseDTO: Decodable, Sendable {
    let access_token: String
    let token_type: String
    let expires_at: Double
    let account: WebAccountDTO
    let quota: WebQuotaDTO
    let profile: WebProfileBundleDTO
}

private struct WebEmailCodeRequestDTO: Encodable, Sendable {
    let email: String
    let fullName: String
}

private struct WebEmailCodeRequestResponseDTO: Decodable, Sendable {
    let ok: Bool
    let email: String
    let expiresInMinutes: Int
    let mensaje: String
}

private struct WebEmailCodeVerifyDTO: Encodable, Sendable {
    let email: String
    let code: String
    let fullName: String
}

private struct WebSetPasswordDTO: Encodable, Sendable {
    let currentPassword: String?
    let newPassword: String
}

private struct WebSetPasswordResponseDTO: Decodable, Sendable {
    let ok: Bool
    let hasPassword: Bool
}

private struct WebAppleSyncRequestDTO: Encodable, Sendable {
    let storekitTransactions: [String]
}

private struct WebSyncRequestDTO: Encodable, Sendable {
    let lastSyncAt: Double?
    let isInitialSync: Bool
    let profileChanged: Bool
    let profile: WebProfileBundleDTO?
    let patients: [WebPatientDTO]
    let appointments: [WebAppointmentDTO]
    let blocks: [WebBlockDTO]
    let payments: [WebPaymentDTO]
    let deletions: WebDeletionsDTO
    let storekitTransactions: [String]
}

private struct WebSyncResponseDTO: Decodable, Sendable {
    let ok: Bool
    let serverTime: Double
    let appleProSynced: Bool?
    let externalCalendarEvents: [WebExternalCalendarEventDTO]?
    let access_token: String?
    let expires_at: Double?
    let account: WebAccountDTO
    let quota: WebQuotaDTO
    let profile: WebProfileBundleDTO
    let patients: [WebPatientDTO]
    let appointments: [WebAppointmentDTO]
    let blocks: [WebBlockDTO]
    let payments: [WebPaymentDTO]
    let deletions: WebDeletionsDTO?
}

private struct WebAPIErrorPayload: Decodable {
    let detail: String?
}

enum SincroniaCloudError: LocalizedError {
    case urlInvalida
    case noAutenticado
    case sesionExpirada
    case servidor(Int, String)

    var errorDescription: String? {
        switch self {
        case .urlInvalida:
            return "Dirección del servidor Sincronía Web inválida."
        case .noAutenticado:
            return "Inicia sesión con tu Cuenta Sincronía para sincronizar."
        case .sesionExpirada:
            return "Tu sesión expiró. Vuelve a iniciar sesión para continuar sincronizando."
        case .servidor(_, let msg):
            return msg
        }
    }
}

// MARK: - Ledger Local de Sincronización (Hash + Timestamps + Tombstones sin alterar @Model)
private struct SincroniaSyncLedger: Codable {
    var lastSyncAt: Double = 0
    var profileHash: String = ""
    var profileUpdatedAt: Double = 0

    var patientHashes: [String: String] = [:]
    var patientTimestamps: [String: Double] = [:]
    var pendingPatientDeletions: [String: Double] = [:]
    var supersededPatientIDs: [String: Double] = [:]

    var appointmentHashes: [String: String] = [:]
    var appointmentTimestamps: [String: Double] = [:]
    var pendingAppointmentDeletions: [String: Double] = [:]

    var blockHashes: [String: String] = [:]
    var blockTimestamps: [String: Double] = [:]
    var pendingBlockDeletions: [String: Double] = [:]

    var paymentHashes: [String: String] = [:]
    var paymentTimestamps: [String: Double] = [:]
    var pendingPaymentDeletions: [String: Double] = [:]

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        lastSyncAt = try c.decodeIfPresent(Double.self, forKey: .lastSyncAt) ?? 0
        profileHash = try c.decodeIfPresent(String.self, forKey: .profileHash) ?? ""
        profileUpdatedAt = try c.decodeIfPresent(Double.self, forKey: .profileUpdatedAt) ?? 0
        patientHashes = try c.decodeIfPresent([String: String].self, forKey: .patientHashes) ?? [:]
        patientTimestamps = try c.decodeIfPresent([String: Double].self, forKey: .patientTimestamps) ?? [:]
        pendingPatientDeletions = try c.decodeIfPresent([String: Double].self, forKey: .pendingPatientDeletions) ?? [:]
        supersededPatientIDs = try c.decodeIfPresent([String: Double].self, forKey: .supersededPatientIDs) ?? [:]
        appointmentHashes = try c.decodeIfPresent([String: String].self, forKey: .appointmentHashes) ?? [:]
        appointmentTimestamps = try c.decodeIfPresent([String: Double].self, forKey: .appointmentTimestamps) ?? [:]
        pendingAppointmentDeletions = try c.decodeIfPresent([String: Double].self, forKey: .pendingAppointmentDeletions) ?? [:]
        blockHashes = try c.decodeIfPresent([String: String].self, forKey: .blockHashes) ?? [:]
        blockTimestamps = try c.decodeIfPresent([String: Double].self, forKey: .blockTimestamps) ?? [:]
        pendingBlockDeletions = try c.decodeIfPresent([String: Double].self, forKey: .pendingBlockDeletions) ?? [:]
        paymentHashes = try c.decodeIfPresent([String: String].self, forKey: .paymentHashes) ?? [:]
        paymentTimestamps = try c.decodeIfPresent([String: Double].self, forKey: .paymentTimestamps) ?? [:]
        pendingPaymentDeletions = try c.decodeIfPresent([String: Double].self, forKey: .pendingPaymentDeletions) ?? [:]
    }
}

// MARK: - Gestor Central de Cuenta y Sincronización Cloud (iOS <-> Web)
@MainActor
final class SincroniaCloudManager: ObservableObject {
    static let shared = SincroniaCloudManager()

    private enum Keys {
        static let token = "sincronia_web_jwt"
        static let accountJSON = "sincronia_web_account_json"
        static let lastSyncDate = "sincronia_web_last_sync_date"
        static let supersededPatients = "sincronia_web_superseded_patients_v1"
    }

    @Published private(set) var estaAutenticado = false
    @Published private(set) var userId = ""
    @Published private(set) var email = ""
    @Published private(set) var nombreCompleto = ""
    @Published private(set) var tieneContrasena = false
    @Published private(set) var planCuenta = "free"
    @Published private(set) var fuentePlan = "free"
    @Published private(set) var expiraPlan: Date?
    @Published private(set) var razonTrialBloqueado = ""
    @Published private(set) var promoPrecioElegible = true
    @Published private(set) var promoMesesRestantes = 6
    @Published private(set) var ultimaCuotaServidor: WebQuotaDTO?

    @Published private(set) var sincronizando = false
    @Published private(set) var ultimaSincronizacion: Date?
    @Published private(set) var ultimoError: String?
    @Published private(set) var ultimoResumen: String?

    private var tokenJWT = ""
    private var estaAplicandoCambiosServidor = false
    private var enFusionPacientesLocal = false
    private var syncMutationEpoch: Int = 0
    private var debounceSyncTask: Task<Void, Never>?
    private var necesitaResincronizarAlTerminar = false
    private var ultimoPerfilHashEnMemoria = ""

    private init() {
        cargarEstadoPersistido()
    }

    var tokenAcceso: String? {
        estaAutenticado && !tokenJWT.isEmpty ? tokenJWT : nil
    }

    var esProEnCuentaWeb: Bool {
        guard estaAutenticado, planCuenta == "pro" else { return false }
        if let expira = expiraPlan {
            return expira > Date()
        }
        return true
    }

    var esEnPruebaGratuita: Bool {
        guard esProEnCuentaWeb, fuentePlan == "trial" else { return false }
        if SincroniaStoreManager.shared.tieneSuscripcionAppStoreActiva { return false }
        return true
    }

    var diasRestantesPruebaGratuita: Int {
        guard esEnPruebaGratuita else { return 0 }
        if let expira = expiraPlan {
            return max(0, Int(ceil(expira.timeIntervalSinceNow / 86_400.0)))
        }
        return 0
    }

    var textoTiempoRestantePrueba: String {
        guard esEnPruebaGratuita else { return "" }
        if let expira = expiraPlan {
            let segundos = expira.timeIntervalSinceNow
            if segundos <= 0 { return "Finalizada" }
            if segundos < 86_400 {
                let horas = max(1, Int(ceil(segundos / 3600.0)))
                return horas == 1 ? "Queda 1 hora" : "Quedan \(horas) horas"
            }
            let dias = max(1, Int(ceil(segundos / 86_400.0)))
            return dias == 1 ? "Queda 1 día" : "Quedan \(dias) días"
        }
        return "30 días activos"
    }

    var trialBloqueadoPorRut: Bool {
        razonTrialBloqueado == "rut_already_used"
    }

    func diasRestantesSuscripcion(renovacionApple: Date?) -> Int? {
        let fechaRef = renovacionApple ?? expiraPlan
        guard let fecha = fechaRef, fecha > Date() else { return nil }
        return max(1, Int(ceil(fecha.timeIntervalSinceNow / 86_400.0)))
    }

    func textoDiasRestantesSuscripcion(renovacionApple: Date?) -> String {
        if let dias = diasRestantesSuscripcion(renovacionApple: renovacionApple) {
            return dias == 1 ? "Queda 1 día" : "Quedan \(dias) días"
        }
        return ""
    }

    #if DEBUG
    func aplicarEstadoDemoAutenticadoV12() {
        estaAutenticado = true
        userId = "demo-user-v12"
        email = "camila.valenzuela@consulta360.cl"
        nombreCompleto = "Dra. Camila Valenzuela"
        tieneContrasena = true
        planCuenta = "pro"
        fuentePlan = "apple"
        ultimaSincronizacion = Date()
        ultimoError = nil
        ultimoResumen = "Sincronización al día"
        let demoSettings = WebBookingSettingsDTO(
            enabled: true,
            slug: "camila-valenzuela",
            suggestedSlug: "camila-valenzuela",
            publicUrl: "https://appsincronia.cl/agendar/camila-valenzuela",
            suggestedPublicUrl: "https://appsincronia.cl/agendar/camila-valenzuela",
            headline: "Psicóloga Clínica · Atención adultos",
            bio: "Sesiones online y presenciales en Providencia.",
            timezone: "America/Santiago",
            modalities: ["Presencial", "Online"],
            services: [
                WebBookingServiceItemDTO(
                    id: "srv-demo-1",
                    nombre: "Sesión individual",
                    duracion: 50,
                    precio: 40000,
                    modalidades: ["Presencial", "Online"],
                    descripcion: "Sesión clínica de 50 minutos"
                )
            ],
            weeklySchedule: SincroniaBookingScheduleHelper.horarioEstandarSemana(),
            bufferMinutes: 10,
            slotStepMinutes: 30,
            minNoticeHours: 4,
            maxAdvanceDays: 30,
            cancelNoticeHours: 24,
            requireRut: false,
            showPrices: true,
            showTransferDetails: true,
            showSocialLinks: true,
            notifyEmail: true,
            reviewsEnabled: true,
            reviewsShowPublic: true,
            reviewsAutoEmail: true,
            reviewsEmailDelayHours: 24,
            updatedAt: nil,
            bookings: nil,
            reviews: nil,
            reviewsStats: nil
        )
        SincroniaBookingCache.shared.actualizarDesdeServidor(demoSettings)
    }
    #endif

    // MARK: - Autenticación (Correo+Clave o OTP 6 dígitos)
    func iniciarSesion(email: String, password: String, context: ModelContext) async throws {
        let limpio = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !limpio.isEmpty, !password.isEmpty else {
            throw SincroniaCloudError.servidor(422, "Ingresa tu correo y contraseña.")
        }
        struct Body: Encodable { let email: String; let password: String }
        let res: WebSessionResponseDTO = try await requestJSON(
            path: "/api/v1/web/auth/login",
            method: "POST",
            body: Body(email: limpio, password: password),
            bearerToken: nil
        )
        aplicarSesionRecibida(res)
        await sincronizarSuscripcionAppleSoloSiAutenticado()
        try await sincronizarAhora(context: context, silencioso: false)
    }

    func crearCuenta(nombreCompleto: String, email: String, password: String, context: ModelContext) async throws {
        let limpio = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let nombre = nombreCompleto.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !nombre.isEmpty else {
            throw SincroniaCloudError.servidor(422, "Ingresa tu nombre completo.")
        }
        guard !limpio.isEmpty else {
            throw SincroniaCloudError.servidor(422, "Ingresa un correo electrónico válido.")
        }
        guard password.count >= 8 else {
            throw SincroniaCloudError.servidor(422, "La contraseña debe tener al menos 8 caracteres.")
        }
        struct Body: Encodable { let email: String; let password: String; let fullName: String }
        let res: WebSessionResponseDTO = try await requestJSON(
            path: "/api/v1/web/auth/register",
            method: "POST",
            body: Body(email: limpio, password: password, fullName: nombre),
            bearerToken: nil
        )
        aplicarSesionRecibida(res)
        await sincronizarSuscripcionAppleSoloSiAutenticado()
        try await sincronizarAhora(context: context, silencioso: false)
    }

    func solicitarCodigoCorreo(email: String, nombreCompleto: String = "") async throws -> String {
        let limpio = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !limpio.isEmpty else {
            throw SincroniaCloudError.servidor(422, "Ingresa un correo electrónico válido.")
        }
        let res: WebEmailCodeRequestResponseDTO = try await requestJSON(
            path: "/api/v1/web/auth/email-code/request",
            method: "POST",
            body: WebEmailCodeRequestDTO(email: limpio, fullName: nombreCompleto.trimmingCharacters(in: .whitespacesAndNewlines)),
            bearerToken: nil
        )
        return res.mensaje
    }

    func verificarCodigoCorreo(email: String, codigo: String, nombreCompleto: String = "", context: ModelContext) async throws {
        let limpio = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let limpioCod = codigo.filter(\.isNumber)
        guard limpioCod.count == 6 else {
            throw SincroniaCloudError.servidor(422, "El código debe tener exactamente 6 dígitos.")
        }
        let res: WebSessionResponseDTO = try await requestJSON(
            path: "/api/v1/web/auth/email-code/verify",
            method: "POST",
            body: WebEmailCodeVerifyDTO(
                email: limpio,
                code: limpioCod,
                fullName: nombreCompleto.trimmingCharacters(in: .whitespacesAndNewlines)
            ),
            bearerToken: nil
        )
        aplicarSesionRecibida(res)
        await sincronizarSuscripcionAppleSoloSiAutenticado()
        try await sincronizarAhora(context: context, silencioso: false)
    }

    func definirContrasena(nuevaContrasena: String, actual: String? = nil) async throws {
        guard estaAutenticado, !tokenJWT.isEmpty else { throw SincroniaCloudError.noAutenticado }
        guard nuevaContrasena.count >= 8 else {
            throw SincroniaCloudError.servidor(422, "La nueva contraseña debe tener al menos 8 caracteres.")
        }
        let res: WebSetPasswordResponseDTO = try await requestJSON(
            path: "/api/v1/web/auth/password",
            method: "POST",
            body: WebSetPasswordDTO(currentPassword: actual?.isEmpty == false ? actual : nil, newPassword: nuevaContrasena),
            bearerToken: tokenJWT
        )
        tieneContrasena = res.hasPassword
        persistirCuentaActual()
    }

    func refrescarCuenta() async {
        guard estaAutenticado, !tokenJWT.isEmpty else { return }
        do {
            let res: WebSessionResponseDTO = try await requestJSON(
                path: "/api/v1/web/auth/me",
                method: "GET",
                body: Optional<String>.none,
                bearerToken: tokenJWT
            )
            aplicarSesionRecibida(res)
        } catch SincroniaCloudError.sesionExpirada {
            manejarTokenExpirado()
        } catch {
            // Mantiene el estado cacheado si no hay red
        }
    }

    func sincronizarSuscripcionAppleSoloSiAutenticado() async {
        guard estaAutenticado, !tokenJWT.isEmpty else { return }
        let txs = SincroniaStoreManager.shared.transaccionesJWSActivas
        guard !txs.isEmpty else { return }
        do {
            let res: WebSessionResponseDTO = try await requestJSON(
                path: "/api/v1/web/billing/apple/sync",
                method: "POST",
                body: WebAppleSyncRequestDTO(storekitTransactions: txs),
                bearerToken: tokenJWT
            )
            aplicarSesionRecibida(res)
        } catch {
            // Se reintentará automáticamente en la próxima sincronización completa
        }
    }

    func cerrarSesion(conservarDatosLocales: Bool = true) {
        let prevUser = userId
        debounceSyncTask?.cancel()
        KeychainHelper.eliminarSecreto(cuenta: Keys.token)
        KeychainHelper.eliminarSecreto(cuenta: Keys.accountJSON)
        UserDefaults.standard.removeObject(forKey: Keys.lastSyncDate)
        SincroniaPerfilAvatarManager.shared.descartarImagenAlCerrarOCambiarCuenta(cuentaAnterior: prevUser, nuevaCuenta: "")

        if conservarDatosLocales && !prevUser.isEmpty {
            eliminarLedger(userId: prevUser)
        }

        tokenJWT = ""
        estaAutenticado = false
        userId = ""
        email = ""
        nombreCompleto = ""
        tieneContrasena = false
        planCuenta = "free"
        fuentePlan = "free"
        expiraPlan = nil
        razonTrialBloqueado = ""
        promoPrecioElegible = true
        promoMesesRestantes = 6
        ultimaCuotaServidor = nil
        ultimaSincronizacion = nil
        ultimoError = nil
        ultimoResumen = nil
        SincroniaBookingCache.shared.limpiarAlCerrarSesion()
        SincroniaStoreManager.shared.actualizarEstadoProCuentaNube(false)
    }

    func eliminarCuentaEnNube() async throws {
        guard estaAutenticado, !tokenJWT.isEmpty else { throw SincroniaCloudError.noAutenticado }
        struct EmptyResp: Decodable { let ok: Bool }
        let _: EmptyResp = try await requestJSON(
            path: "/api/v1/web/account",
            method: "DELETE",
            body: Optional<String>.none,
            bearerToken: tokenJWT
        )
        cerrarSesion(conservarDatosLocales: true)
    }

    // MARK: - Sincronización Bidireccional Automática y Manual
    func programarSincronizacionPorCambios(context: ModelContext) {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--demo-screenshots") { return }
        #endif
        guard estaAutenticado, !sincronizando, !estaAplicandoCambiosServidor, !enFusionPacientesLocal else { return }
        debounceSyncTask?.cancel()
        debounceSyncTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 500_000_000)
            guard let self, !Task.isCancelled else { return }
            try? await self.sincronizarAhora(context: context, silencioso: true)
        }
    }

    func programarSincronizacionSiCambioPerfil(context: ModelContext) {
        guard estaAutenticado, !sincronizando, !estaAplicandoCambiosServidor else { return }
        let hashActual = SincroniaCloudISO.sha256Hex(construirPerfilBundleActual())
        if ultimoPerfilHashEnMemoria.isEmpty {
            let ledger = cargarLedger(userId: userId)
            ultimoPerfilHashEnMemoria = ledger.profileHash
        }
        guard hashActual != ultimoPerfilHashEnMemoria else { return }
        programarSincronizacionPorCambios(context: context)
    }

    func sincronizarSiCorrespondePorTiempo(context: ModelContext, intervaloMinimo: TimeInterval = 20) async {
        guard estaAutenticado, !sincronizando, !estaAplicandoCambiosServidor else { return }
        if let ultima = ultimaSincronizacion, Date().timeIntervalSince(ultima) < intervaloMinimo {
            return
        }
        try? await sincronizarAhora(context: context, silencioso: true)
    }

    func sincronizarAhora(context: ModelContext, silencioso: Bool = false) async throws {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--demo-screenshots") { return }
        #endif
        guard estaAutenticado, !tokenJWT.isEmpty, !userId.isEmpty else {
            if !silencioso { throw SincroniaCloudError.noAutenticado }
            return
        }
        if sincronizando {
            necesitaResincronizarAlTerminar = true
            return
        }

        sincronizando = true
        if !silencioso { ultimoError = nil }
        defer {
            sincronizando = false
            if necesitaResincronizarAlTerminar {
                necesitaResincronizarAlTerminar = false
                Task { @MainActor [weak self] in
                    try? await self?.sincronizarAhora(context: context, silencioso: true)
                }
            }
        }

        do {
            var ledger = cargarLedger(userId: userId)
            let now = max(Date().timeIntervalSince1970, ledger.lastSyncAt > 0 ? ledger.lastSyncAt + 1.0 : 0)
            let isInitial = ledger.lastSyncAt <= 0
            let epochAlInicio = syncMutationEpoch
            let localesSuprimidos = Self.cargarSupersededPatientsLocales()
            for (eid, ts) in localesSuprimidos where ledger.supersededPatientIDs[eid] == nil {
                ledger.supersededPatientIDs[eid] = ts
            }

            let pacientes = try context.fetch(FetchDescriptor<Paciente>())
            let citas = try context.fetch(FetchDescriptor<Cita>())
            let bloqueos = try context.fetch(FetchDescriptor<BloqueoAgenda>())
            let pagos = try context.fetch(FetchDescriptor<Pago>())

            let profileSnapshot = construirPerfilBundleActual()
            let profileHashActual = SincroniaCloudISO.sha256Hex(profileSnapshot)
            let profileChanged: Bool
            if isInitial {
                profileChanged = perfilLocalTieneDatosPersonalizados()
                if profileChanged {
                    ledger.profileUpdatedAt = ledger.profileUpdatedAt > 0 ? ledger.profileUpdatedAt : now
                }
            } else if profileHashActual != ledger.profileHash {
                profileChanged = true
                ledger.profileUpdatedAt = now
            } else {
                profileChanged = false
            }

            let pacientesActualesIDs = Set(pacientes.map { $0.id.uuidString.uppercased() })
            for (supID, supTS) in ledger.supersededPatientIDs where !pacientesActualesIDs.contains(supID) {
                if ledger.pendingPatientDeletions[supID] == nil && (isInitial || ledger.lastSyncAt <= supTS + 30.0) {
                    ledger.pendingPatientDeletions[supID] = max(supTS, now)
                }
                ledger.patientHashes.removeValue(forKey: supID)
                ledger.patientTimestamps.removeValue(forKey: supID)
            }

            let patDiff = detectarCambiosEntidad(
                items: pacientes.map { (id: $0.id.uuidString.uppercased(), dto: Self.mapearPaciente($0, updatedAt: nil)) },
                hashesGuardados: &ledger.patientHashes,
                timestampsGuardados: &ledger.patientTimestamps,
                eliminacionesPendientes: &ledger.pendingPatientDeletions,
                isInitial: isInitial,
                now: now,
                assignTimestamp: { dto, ts in
                    var copy = dto
                    copy.updatedAt = ts
                    return copy
                }
            )
            let citDiff = detectarCambiosEntidad(
                items: citas.map { (id: $0.id.uuidString.uppercased(), dto: Self.mapearCita($0, updatedAt: nil)) },
                hashesGuardados: &ledger.appointmentHashes,
                timestampsGuardados: &ledger.appointmentTimestamps,
                eliminacionesPendientes: &ledger.pendingAppointmentDeletions,
                isInitial: isInitial,
                now: now,
                assignTimestamp: { dto, ts in
                    var copy = dto
                    copy.updatedAt = ts
                    return copy
                }
            )
            let blkDiff = detectarCambiosEntidad(
                items: bloqueos.map { (id: $0.id.uuidString.uppercased(), dto: Self.mapearBloqueo($0, updatedAt: nil)) },
                hashesGuardados: &ledger.blockHashes,
                timestampsGuardados: &ledger.blockTimestamps,
                eliminacionesPendientes: &ledger.pendingBlockDeletions,
                isInitial: isInitial,
                now: now,
                assignTimestamp: { dto, ts in
                    var copy = dto
                    copy.updatedAt = ts
                    return copy
                }
            )
            let payDiff = detectarCambiosEntidad(
                items: pagos.map { (id: $0.id.uuidString.uppercased(), dto: Self.mapearPago($0, updatedAt: nil)) },
                hashesGuardados: &ledger.paymentHashes,
                timestampsGuardados: &ledger.paymentTimestamps,
                eliminacionesPendientes: &ledger.pendingPaymentDeletions,
                isInitial: isInitial,
                now: now,
                assignTimestamp: { dto, ts in
                    var copy = dto
                    copy.updatedAt = ts
                    return copy
                }
            )

            // Guardamos marcas de tiempo locales detectadas antes de enviar por red
            ledger.profileHash = profileHashActual
            guardarLedger(ledger, userId: userId)

            var profilePayload: WebProfileBundleDTO?
            if profileChanged {
                var pCopy = profileSnapshot
                pCopy.updatedAt = ledger.profileUpdatedAt
                profilePayload = pCopy
            }

            let pagosPorId = Dictionary(pagos.map { ($0.id.uuidString.uppercased(), $0) }, uniquingKeysWith: { actual, _ in actual })
            let paymentUpsertsConPDF: [WebPaymentDTO] = payDiff.upserts.map { dto in
                var copy = dto
                if copy.boletaEmitida,
                   let pagoLocal = pagosPorId[copy.id.uppercased()],
                   let pdfURL = SincroniaBHEService.resolverURLPDFGuardado(pagoLocal.urlPdfBoleta),
                   let pdfData = try? Data(contentsOf: pdfURL),
                   !pdfData.isEmpty,
                   pdfData.count <= 2_500_000 {
                    copy.pdfBase64 = pdfData.base64EncodedString()
                }
                return copy
            }

            let reqBody = WebSyncRequestDTO(
                lastSyncAt: isInitial ? nil : ledger.lastSyncAt,
                isInitialSync: isInitial,
                profileChanged: profileChanged,
                profile: profilePayload,
                patients: patDiff.upserts,
                appointments: citDiff.upserts,
                blocks: blkDiff.upserts,
                payments: paymentUpsertsConPDF,
                deletions: WebDeletionsDTO(
                    patients: patDiff.deletions,
                    appointments: citDiff.deletions,
                    blocks: blkDiff.deletions,
                    payments: payDiff.deletions
                ),
                storekitTransactions: SincroniaStoreManager.shared.transaccionesJWSActivas
            )

            let res: WebSyncResponseDTO = try await requestJSON(
                path: "/api/v1/web/sync",
                method: "POST",
                body: reqBody,
                bearerToken: tokenJWT
            )

            if let newToken = res.access_token, !newToken.isEmpty {
                tokenJWT = newToken
                KeychainHelper.guardarSecreto(newToken, cuenta: Keys.token)
            }
            actualizarMetadataCuenta(res.account, quota: res.quota)

            // Si durante la llamada de red hubo una fusión o eliminación local de pacientes, descartamos la reconciliación obsoleta y re-sincronizamos con el estado fresco.
            if syncMutationEpoch != epochAlInicio || enFusionPacientesLocal {
                necesitaResincronizarAlTerminar = true
                return
            }

            // Reconciliar datos del servidor en SwiftData + UserDefaults
            try aplicarEstadoServidorEnLocal(res: res, context: context, ledger: &ledger)
            SincroniaCalendarManager.shared.aplicarEventosGoogleDesdeNube(res.externalCalendarEvents ?? [])
            await SincroniaCalendarManager.shared.reconciliarAppleCalendarAhora(context: context)

            ledger.lastSyncAt = res.serverTime
            ultimoPerfilHashEnMemoria = ledger.profileHash
            ledger.pendingPatientDeletions.removeAll()
            ledger.pendingAppointmentDeletions.removeAll()
            ledger.pendingBlockDeletions.removeAll()
            ledger.pendingPaymentDeletions.removeAll()
            guardarLedger(ledger, userId: userId)

            let ahoraDate = Date()
            ultimaSincronizacion = ahoraDate
            UserDefaults.standard.set(ahoraDate.timeIntervalSince1970, forKey: Keys.lastSyncDate)
            ultimoError = nil
            let hayCambiosDelta = !res.patients.isEmpty || !res.appointments.isEmpty || !res.payments.isEmpty
            if hayCambiosDelta {
                let p = SincroniaFormato.plural(res.patients.count, "paciente", "pacientes")
                let c = SincroniaFormato.plural(res.appointments.count, "sesión", "sesiones")
                let g = SincroniaFormato.plural(res.payments.count, "pago", "pagos")
                ultimoResumen = "Últimos cambios sincronizados: \(p), \(c) y \(g)."
            } else {
                ultimoResumen = "Tu consulta está sincronizada y al día."
            }
            Task { @MainActor [weak self] in
                await self?.refrescarAgendaPublicaSilencioso()
            }
        } catch SincroniaCloudError.sesionExpirada {
            manejarTokenExpirado()
            if !silencioso { throw SincroniaCloudError.sesionExpirada }
        } catch {
            ultimoError = error.localizedDescription
            if !silencioso { throw error }
        }
    }

    func iniciarFusionPacientesLocal() {
        debounceSyncTask?.cancel()
        syncMutationEpoch &+= 1
        enFusionPacientesLocal = true
    }

    func finalizarSoloBanderaFusionSiVacio() {
        enFusionPacientesLocal = false
    }

    /// Marca UUIDs de pacientes eliminados/fusionados para bloquear resurrecciones desde respuestas de red en vuelo o desfase de reloj.
    func registrarPacientesEliminadosLocalmente(_ ids: [UUID], tiempoReferencia: Double? = nil) {
        guard !ids.isEmpty else { return }
        syncMutationEpoch &+= 1
        var mapaGlobal = Self.cargarSupersededPatientsLocales()
        var ledger = userId.isEmpty ? nil : cargarLedger(userId: userId)
        let ref = max(
            Date().timeIntervalSince1970,
            max(ledger?.lastSyncAt ?? 0, tiempoReferencia ?? 0) + 5.0
        )

        for uuid in ids {
            let eid = uuid.uuidString.uppercased()
            mapaGlobal[eid] = max(mapaGlobal[eid] ?? 0, ref)
            if var leg = ledger {
                leg.supersededPatientIDs[eid] = max(leg.supersededPatientIDs[eid] ?? 0, ref)
                leg.pendingPatientDeletions[eid] = max(leg.pendingPatientDeletions[eid] ?? 0, ref)
                leg.patientHashes.removeValue(forKey: eid)
                leg.patientTimestamps.removeValue(forKey: eid)
                ledger = leg
            }
        }
        Self.guardarSupersededPatientsLocales(mapaGlobal)
        if let leg = ledger, !userId.isEmpty {
            guardarLedger(leg, userId: userId)
        }
    }

    private static func cargarSupersededPatientsLocales() -> [String: Double] {
        guard let dict = UserDefaults.standard.dictionary(forKey: Keys.supersededPatients) as? [String: Double] else {
            return [:]
        }
        let limiteAntiguedad = Date().timeIntervalSince1970 - (30 * 86_400)
        return dict.filter { $0.value >= limiteAntiguedad }
    }

    private static func guardarSupersededPatientsLocales(_ dict: [String: Double]) {
        let limiteAntiguedad = Date().timeIntervalSince1970 - (30 * 86_400)
        let podado = dict.filter { $0.value >= limiteAntiguedad }
        UserDefaults.standard.set(podado, forKey: Keys.supersededPatients)
    }

    func finalizarFusionPacientesYSincronizar(primaryId: String, secondaryIds: [String], context: ModelContext) async {
        defer { enFusionPacientesLocal = false }
        let secUUIDs = secondaryIds.compactMap { UUID(uuidString: $0) }
        registrarPacientesEliminadosLocalmente(secUUIDs)
        guard estaAutenticado, !tokenJWT.isEmpty else { return }

        var mergeRemotoOK = true
        if !secondaryIds.isEmpty {
            mergeRemotoOK = await sincronizarFusionPacientesRemota(primaryId: primaryId, secondaryIds: secondaryIds)
        }
        try? await sincronizarAhora(context: context, silencioso: true)
        if !mergeRemotoOK, !secondaryIds.isEmpty {
            // Si falló con 404 porque el principal acababa de nacer offline en el iPhone, reintentamos tras subir el primario.
            _ = await sincronizarFusionPacientesRemota(primaryId: primaryId, secondaryIds: secondaryIds)
        }
    }

    @discardableResult
    func sincronizarFusionPacientesRemota(primaryId: String, secondaryIds: [String]) async -> Bool {
        guard estaAutenticado, !tokenJWT.isEmpty, !secondaryIds.isEmpty else { return false }
        struct MergeReq: Encodable {
            let primaryPatientId: String
            let secondaryPatientIds: [String]
        }
        struct MergeRes: Decodable {
            let ok: Bool?
        }
        do {
            let _: MergeRes = try await requestJSON(
                path: "/api/v1/web/patients/merge",
                method: "POST",
                body: MergeReq(
                    primaryPatientId: primaryId.uppercased(),
                    secondaryPatientIds: secondaryIds.map { $0.uppercased() }
                ),
                bearerToken: tokenJWT
            )
            return true
        } catch {
            return false
        }
    }

    // MARK: - Reconciliación Server -> Local
    private func aplicarEstadoServidorEnLocal(
        res: WebSyncResponseDTO,
        context: ModelContext,
        ledger: inout SincroniaSyncLedger
    ) throws {
        estaAplicandoCambiosServidor = true
        defer { estaAplicandoCambiosServidor = false }

        aplicarPerfilDesdeServidor(res.profile)
        ledger.profileHash = SincroniaCloudISO.sha256Hex(construirPerfilBundleActual())
        ledger.profileUpdatedAt = res.profile.updatedAt ?? res.serverTime

        let pacientesLocales = try context.fetch(FetchDescriptor<Paciente>())
        var mapPacientes = Dictionary(pacientesLocales.map { ($0.id.uuidString.uppercased(), $0) }, uniquingKeysWith: { actual, _ in actual })

        let citasLocales = try context.fetch(FetchDescriptor<Cita>())
        var mapCitas = Dictionary(citasLocales.map { ($0.id.uuidString.uppercased(), $0) }, uniquingKeysWith: { actual, _ in actual })

        let bloqueosLocales = try context.fetch(FetchDescriptor<BloqueoAgenda>())
        var mapBloqueos = Dictionary(bloqueosLocales.map { ($0.id.uuidString.uppercased(), $0) }, uniquingKeysWith: { actual, _ in actual })

        let pagosLocales = try context.fetch(FetchDescriptor<Pago>())
        var mapPagos = Dictionary(pagosLocales.map { ($0.id.uuidString.uppercased(), $0) }, uniquingKeysWith: { actual, _ in actual })

        if let deletions = res.deletions {
            for del in deletions.patients ?? [] {
                let eid = del.id.uppercased()
                if let obj = mapPacientes[eid] {
                    let localTs = ledger.patientTimestamps[eid] ?? 0
                    if del.deletedAt >= localTs - 1.0 {
                        context.delete(obj)
                        mapPacientes.removeValue(forKey: eid)
                    }
                }
            }
            for del in deletions.appointments ?? [] {
                let eid = del.id.uppercased()
                if let obj = mapCitas[eid] {
                    let localTs = ledger.appointmentTimestamps[eid] ?? 0
                    if del.deletedAt >= localTs - 1.0 {
                        context.delete(obj)
                        mapCitas.removeValue(forKey: eid)
                    }
                }
            }
            for del in deletions.blocks ?? [] {
                let eid = del.id.uppercased()
                if let obj = mapBloqueos[eid] {
                    let localTs = ledger.blockTimestamps[eid] ?? 0
                    if del.deletedAt >= localTs - 1.0 {
                        context.delete(obj)
                        mapBloqueos.removeValue(forKey: eid)
                    }
                }
            }
            for del in deletions.payments ?? [] {
                let eid = del.id.uppercased()
                if let obj = mapPagos[eid] {
                    let localTs = ledger.paymentTimestamps[eid] ?? 0
                    if del.deletedAt >= localTs - 1.0 {
                        context.delete(obj)
                        mapPagos.removeValue(forKey: eid)
                    }
                }
            }
        }

        // Upserts Pacientes
        let suprimidosGlobales = Self.cargarSupersededPatientsLocales()
        for srv in res.patients {
            let eid = srv.id.uppercased()
            if suprimidosGlobales[eid] != nil || ledger.supersededPatientIDs[eid] != nil || ledger.pendingPatientDeletions[eid] != nil {
                if let existente = mapPacientes[eid] {
                    context.delete(existente)
                    mapPacientes.removeValue(forKey: eid)
                }
                continue
            }
            guard let uuid = UUID(uuidString: eid) else { continue }
            let modal = ModalidadAtencion(rawValue: srv.modalidad) ?? .presencial
            let fReg = SincroniaCloudISO.parse(srv.fechaRegistro) ?? Date()
            let fPrimParsed = SincroniaCloudISO.parse(srv.fechaPrimeraSesion)
            let rutVisual = ValidadorRUT.limpiar(srv.rut).count >= 7 ? ValidadorRUT.formatear(srv.rut) : srv.rut
            let rutBoletaVisual = ValidadorRUT.limpiar(srv.rutBoleta).count >= 7 ? ValidadorRUT.formatear(srv.rutBoleta) : srv.rutBoleta

            if let local = mapPacientes[eid] {
                local.nombre = srv.nombre
                local.rut = rutVisual
                local.direccion = srv.direccion
                local.adultoResponsable = srv.adultoResponsable
                local.telefono = srv.telefono
                local.correo = srv.correo
                local.valorSesion = srv.valorSesion
                local.modalidad = modal
                local.fechaRegistro = fReg
                if let fPrim = fPrimParsed {
                    // Evita adoptar el fallback automático del backend (`f_prim = f_reg`) cuando el paciente local no tiene fecha anterior.
                    if local.fechaPrimeraSesionSinAntecedente && abs(fPrim.timeIntervalSince(fReg)) < 60 {
                        local.fechaPrimeraSesion = nil
                    } else {
                        local.fechaPrimeraSesion = fPrim
                        local.fechaPrimeraSesionSinAntecedente = false
                    }
                } else {
                    local.fechaPrimeraSesion = nil
                    local.fechaPrimeraSesionSinAntecedente = true
                }
                local.esActivo = srv.esActivo
                local.esMenorDeEdad = srv.esMenorDeEdad
                local.parentescoApoderado = srv.parentescoApoderado
                local.telefonoApoderado = srv.telefonoApoderado
                local.boletaAOtro = srv.boletaAOtro
                local.nombreBoleta = srv.nombreBoleta
                local.rutBoleta = rutBoletaVisual
                local.correoBoleta = srv.correoBoleta
            } else {
                let nuevo = Paciente(
                    id: uuid,
                    nombre: srv.nombre,
                    rut: rutVisual,
                    direccion: srv.direccion,
                    adultoResponsable: srv.adultoResponsable,
                    telefono: srv.telefono,
                    correo: srv.correo,
                    valorSesion: srv.valorSesion,
                    modalidad: modal,
                    fechaRegistro: fReg,
                    fechaPrimeraSesion: fPrimParsed,
                    fechaPrimeraSesionSinAntecedente: fPrimParsed == nil,
                    esActivo: srv.esActivo,
                    esMenorDeEdad: srv.esMenorDeEdad,
                    parentescoApoderado: srv.parentescoApoderado,
                    telefonoApoderado: srv.telefonoApoderado,
                    boletaAOtro: srv.boletaAOtro,
                    nombreBoleta: srv.nombreBoleta,
                    rutBoleta: rutBoletaVisual,
                    correoBoleta: srv.correoBoleta
                )
                context.insert(nuevo)
                mapPacientes[eid] = nuevo
            }
        }

        // Upserts Citas
        for srv in res.appointments {
            let eid = srv.id.uppercased()
            guard let uuid = UUID(uuidString: eid),
                  let pacUUID = UUID(uuidString: srv.pacienteID) else { continue }
            let modal = ModalidadAtencion(rawValue: srv.modalidad) ?? .presencial
            let estado = EstadoCita(rawValue: srv.estado) ?? .agendada
            let fecha = SincroniaCloudISO.parse(srv.fecha) ?? Date()
            let cobrarInasist = srv.cobrarInasistencia ?? false

            if let local = mapCitas[eid] {
                local.pacienteID = pacUUID
                local.nombrePaciente = srv.nombrePaciente
                local.fecha = fecha
                local.duracion = srv.duracion
                local.modalidad = modal
                local.estado = estado
                local.notas = srv.notas
                local.linkReunion = srv.linkReunion
                local.cobrarInasistencia = cobrarInasist
            } else {
                let nueva = Cita(
                    id: uuid,
                    pacienteID: pacUUID,
                    nombrePaciente: srv.nombrePaciente,
                    fecha: fecha,
                    duracion: srv.duracion,
                    modalidad: modal,
                    estado: estado,
                    notas: srv.notas,
                    linkReunion: srv.linkReunion,
                    cobrarInasistencia: cobrarInasist
                )
                context.insert(nueva)
                mapCitas[eid] = nueva
            }
        }

        // Upserts Bloqueos de Agenda
        for srv in res.blocks {
            let eid = srv.id.uppercased()
            guard let uuid = UUID(uuidString: eid) else { continue }
            let inicio = SincroniaCloudISO.parse(srv.fechaInicio) ?? Date()

            if let local = mapBloqueos[eid] {
                local.fechaInicio = inicio
                local.duracionMinutos = max(15, srv.duracionMinutos)
                local.motivo = srv.motivo
                local.nota = srv.nota
            } else {
                let nuevo = BloqueoAgenda(
                    id: uuid,
                    fechaInicio: inicio,
                    duracionMinutos: srv.duracionMinutos,
                    motivo: srv.motivo,
                    nota: srv.nota
                )
                context.insert(nuevo)
                mapBloqueos[eid] = nuevo
            }
        }

        // Upserts Pagos
        for srv in res.payments {
            let eid = srv.id.uppercased()
            guard let uuid = UUID(uuidString: eid),
                  let pacUUID = UUID(uuidString: srv.pacienteID) else { continue }
            let citaUUID = srv.citaID.flatMap { UUID(uuidString: $0) }
            let fecha = SincroniaCloudISO.parse(srv.fecha) ?? Date()

            if let local = mapPagos[eid] {
                local.pacienteID = pacUUID
                local.nombrePaciente = srv.nombrePaciente
                local.citaID = citaUUID
                local.fecha = fecha
                local.monto = srv.monto
                local.medio = srv.medio
                local.observacion = srv.observacion
                local.boletaEmitida = srv.boletaEmitida
                local.folioBoleta = srv.folioBoleta
                let srvUrlSanitizada = srv.urlPdfBoleta.localizedCaseInsensitiveContains("redcumbre") ? "" : srv.urlPdfBoleta
                if !srv.boletaEmitida {
                    local.urlPdfBoleta = ""
                } else if !srvUrlSanitizada.isEmpty {
                    local.urlPdfBoleta = srvUrlSanitizada
                } else if SincroniaBHEService.resolverURLPDFGuardado(local.urlPdfBoleta) == nil ||
                            local.urlPdfBoleta.localizedCaseInsensitiveContains("redcumbre") {
                    local.urlPdfBoleta = ""
                }
                local.retencionSII = srv.retencionSII
                local.montoBruto = srv.montoBruto
                if let td = srv.tipoDocumento, !td.isEmpty { local.tipoDocumento = td }
                if let tr = srv.tipoRetencion { local.tipoRetencion = tr }
                if let env = srv.documentoEnviado {
                    local.documentoEnviado = env
                    local.documentoEnviadoCanal = srv.documentoEnviadoCanal ?? ""
                    local.documentoEnviadoFecha = srv.documentoEnviadoFecha.flatMap { SincroniaCloudISO.parse($0) }
                }
            } else {
                let srvUrlNueva = (!srv.boletaEmitida || srv.urlPdfBoleta.localizedCaseInsensitiveContains("redcumbre")) ? "" : srv.urlPdfBoleta
                let nuevo = Pago(
                    id: uuid,
                    pacienteID: pacUUID,
                    nombrePaciente: srv.nombrePaciente,
                    citaID: citaUUID,
                    fecha: fecha,
                    monto: srv.monto,
                    medio: srv.medio,
                    observacion: srv.observacion,
                    boletaEmitida: srv.boletaEmitida,
                    folioBoleta: srv.folioBoleta,
                    urlPdfBoleta: srvUrlNueva,
                    retencionSII: srv.retencionSII,
                    montoBruto: srv.montoBruto,
                    tipoDocumento: srv.tipoDocumento ?? "bhe",
                    tipoRetencion: srv.tipoRetencion ?? "",
                    documentoEnviado: srv.documentoEnviado ?? false,
                    documentoEnviadoCanal: srv.documentoEnviadoCanal ?? "",
                    documentoEnviadoFecha: srv.documentoEnviadoFecha.flatMap { SincroniaCloudISO.parse($0) }
                )
                context.insert(nuevo)
                mapPagos[eid] = nuevo
            }
        }

        if context.hasChanges {
            try context.save()
        }

        let idsParaDescargarPDF: [(id: String, folio: Int?)] = res.payments.compactMap { srv in
            let eid = srv.id.uppercased()
            guard srv.boletaEmitida, (srv.tienePdfGuardado ?? false),
                  let pagoLocal = mapPagos[eid],
                  SincroniaBHEService.resolverURLPDFGuardado(pagoLocal.urlPdfBoleta) == nil else {
                return nil
            }
            return (id: eid, folio: srv.folioBoleta)
        }
        if !idsParaDescargarPDF.isEmpty {
            Task { @MainActor [weak self] in
                await self?.descargarPDFsFaltantes(para: idsParaDescargarPDF, context: context)
            }
        }

        // Reconstruir snapshot hash exacto tras reconciliación
        let finalPac = try context.fetch(FetchDescriptor<Paciente>())
        let finalCit = try context.fetch(FetchDescriptor<Cita>())
        let finalBlk = try context.fetch(FetchDescriptor<BloqueoAgenda>())
        let finalPay = try context.fetch(FetchDescriptor<Pago>())

        let srvPatTS = Dictionary(res.patients.map { ($0.id.uppercased(), $0.updatedAt ?? res.serverTime) }, uniquingKeysWith: { _, nuevo in nuevo })
        let srvCitTS = Dictionary(res.appointments.map { ($0.id.uppercased(), $0.updatedAt ?? res.serverTime) }, uniquingKeysWith: { _, nuevo in nuevo })
        let srvBlkTS = Dictionary(res.blocks.map { ($0.id.uppercased(), $0.updatedAt ?? res.serverTime) }, uniquingKeysWith: { _, nuevo in nuevo })
        let srvPayTS = Dictionary(res.payments.map { ($0.id.uppercased(), $0.updatedAt ?? res.serverTime) }, uniquingKeysWith: { _, nuevo in nuevo })

        ledger.patientHashes = Dictionary(finalPac.map {
            let eid = $0.id.uuidString.uppercased()
            return (eid, SincroniaCloudISO.sha256Hex(Self.mapearPaciente($0, updatedAt: nil)))
        }, uniquingKeysWith: { actual, _ in actual })
        ledger.patientTimestamps = Dictionary(finalPac.map {
            let eid = $0.id.uuidString.uppercased()
            return (eid, srvPatTS[eid] ?? res.serverTime)
        }, uniquingKeysWith: { actual, _ in actual })

        ledger.appointmentHashes = Dictionary(finalCit.map {
            let eid = $0.id.uuidString.uppercased()
            return (eid, SincroniaCloudISO.sha256Hex(Self.mapearCita($0, updatedAt: nil)))
        }, uniquingKeysWith: { actual, _ in actual })
        ledger.appointmentTimestamps = Dictionary(finalCit.map {
            let eid = $0.id.uuidString.uppercased()
            return (eid, srvCitTS[eid] ?? res.serverTime)
        }, uniquingKeysWith: { actual, _ in actual })

        ledger.blockHashes = Dictionary(finalBlk.map {
            let eid = $0.id.uuidString.uppercased()
            return (eid, SincroniaCloudISO.sha256Hex(Self.mapearBloqueo($0, updatedAt: nil)))
        }, uniquingKeysWith: { actual, _ in actual })
        ledger.blockTimestamps = Dictionary(finalBlk.map {
            let eid = $0.id.uuidString.uppercased()
            return (eid, srvBlkTS[eid] ?? res.serverTime)
        }, uniquingKeysWith: { actual, _ in actual })

        ledger.paymentHashes = Dictionary(finalPay.map {
            let eid = $0.id.uuidString.uppercased()
            return (eid, SincroniaCloudISO.sha256Hex(Self.mapearPago($0, updatedAt: nil)))
        }, uniquingKeysWith: { actual, _ in actual })
        ledger.paymentTimestamps = Dictionary(finalPay.map {
            let eid = $0.id.uuidString.uppercased()
            return (eid, srvPayTS[eid] ?? res.serverTime)
        }, uniquingKeysWith: { actual, _ in actual })
    }

    // MARK: - Helper Genérico de Diff para Pacientes, Citas, Bloqueos y Pagos
    private func detectarCambiosEntidad<DTO: Encodable>(
        items: [(id: String, dto: DTO)],
        hashesGuardados: inout [String: String],
        timestampsGuardados: inout [String: Double],
        eliminacionesPendientes: inout [String: Double],
        isInitial: Bool,
        now: Double,
        assignTimestamp: (DTO, Double) -> DTO
    ) -> (upserts: [DTO], deletions: [WebDeletionItemDTO]) {
        var upserts: [DTO] = []
        var idsActuales = Set<String>()

        for item in items {
            idsActuales.insert(item.id)
            eliminacionesPendientes.removeValue(forKey: item.id)
            let h = SincroniaCloudISO.sha256Hex(item.dto)

            if isInitial {
                let ts = timestampsGuardados[item.id] ?? now
                hashesGuardados[item.id] = h
                timestampsGuardados[item.id] = ts
                upserts.append(assignTimestamp(item.dto, ts))
            } else if hashesGuardados[item.id] != h {
                let ts = now
                hashesGuardados[item.id] = h
                timestampsGuardados[item.id] = ts
                upserts.append(assignTimestamp(item.dto, ts))
            }
        }

        if !isInitial {
            let desaparecidos = Set(hashesGuardados.keys).subtracting(idsActuales)
            for idEliminado in desaparecidos {
                hashesGuardados.removeValue(forKey: idEliminado)
                timestampsGuardados.removeValue(forKey: idEliminado)
                if eliminacionesPendientes[idEliminado] == nil {
                    eliminacionesPendientes[idEliminado] = now
                }
            }
        }

        let deletions = eliminacionesPendientes.map { WebDeletionItemDTO(id: $0.key, deletedAt: $0.value) }
        return (upserts, deletions)
    }

    // MARK: - Mappers 1:1 Perfil / Entidades
    private func perfilLocalTieneDatosPersonalizados() -> Bool {
        let textosPersonalizados = [
            PerfilStorage.nombre,
            PerfilStorage.profesion,
            PerfilStorage.correo,
            PerfilStorage.telefono,
            PerfilStorage.direccionConsulta,
            PerfilStorage.instagram,
            PerfilStorage.facebook,
            PerfilStorage.tiktok,
            PerfilStorage.redX,
            PerfilStorage.linkReunionVirtual,
            PerfilStorage.titularCuenta,
            PerfilStorage.rutBanco,
            PerfilStorage.numeroCuenta,
            PerfilStorage.rutSII,
            PerfilStorage.razonSocialSII,
            PerfilStorage.rutRepresentanteSII,
            GlosasBoletaStorage.prestacionPersonalizada,
        ]
        if textosPersonalizados.contains(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
            return true
        }
        if PerfilStorage.tipoContribuyenteSII != "persona_natural" || PerfilStorage.regimenBoletaSII != "emisor" {
            return true
        }
        if PerfilStorage.nombreBanco != "Banco Estado" && !PerfilStorage.nombreBanco.isEmpty {
            return true
        }
        if PerfilStorage.tipoCuenta != "Cuenta Corriente" && !PerfilStorage.tipoCuenta.isEmpty {
            return true
        }
        if !GlosasBoletaStorage.incluirModalidadAutomatica {
            return true
        }
        for tipo in TipoPlantillaMensaje.allCases {
            if PlantillasMensajesStorage.obtenerTexto(para: tipo) != tipo.textoPorDefecto {
                return true
            }
        }
        return false
    }

    private func descargarPDFsFaltantes(para pendientes: [(id: String, folio: Int?)], context: ModelContext) async {
        guard estaAutenticado, !tokenJWT.isEmpty else { return }
        let base = SincroniaWebAPIConfig.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let pagosLocales = try? context.fetch(FetchDescriptor<Pago>()) else { return }
        let mapPagos = Dictionary(pagosLocales.map { ($0.id.uuidString.uppercased(), $0) }, uniquingKeysWith: { actual, _ in actual })

        var actualizoAlguno = false
        for item in pendientes {
            guard let pagoLocal = mapPagos[item.id.uppercased()],
                  SincroniaBHEService.resolverURLPDFGuardado(pagoLocal.urlPdfBoleta) == nil,
                  let url = URL(string: "\(base)/api/v1/web/payments/\(item.id)/pdf") else {
                continue
            }
            var req = URLRequest(url: url)
            req.timeoutInterval = 20
            req.setValue("Bearer \(tokenJWT)", forHTTPHeaderField: "Authorization")
            guard let (data, resp) = try? await URLSession.shared.data(for: req),
                  let http = resp as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  !data.isEmpty,
                  let savedURL = SincroniaBHEService.shared.guardarPDFPermanente(
                    data,
                    folio: item.folio,
                    idempotencyKey: "pago-\(item.id)"
                  ) else {
                continue
            }
            estaAplicandoCambiosServidor = true
            pagoLocal.urlPdfBoleta = savedURL.path
            estaAplicandoCambiosServidor = false
            actualizoAlguno = true
        }
        if actualizoAlguno, context.hasChanges {
            estaAplicandoCambiosServidor = true
            try? context.save()
            estaAplicandoCambiosServidor = false
        }
    }

    private func construirPerfilBundleActual() -> WebProfileBundleDTO {
        let prof: [String: String] = [
            "nombre": PerfilStorage.nombre,
            "profesion": PerfilStorage.profesion,
            "correo": PerfilStorage.correo,
            "telefono": PerfilStorage.telefono,
            "direccionConsulta": PerfilStorage.direccionConsulta,
            "instagram": PerfilStorage.instagram,
            "facebook": PerfilStorage.facebook,
            "tiktok": PerfilStorage.tiktok,
            "redX": PerfilStorage.redX,
            "linkReunionVirtual": PerfilStorage.linkReunionVirtual,
            "titularCuenta": PerfilStorage.titularCuenta,
            "rutBanco": PerfilStorage.rutBanco,
            "nombreBanco": PerfilStorage.nombreBanco,
            "tipoCuenta": PerfilStorage.tipoCuenta,
            "numeroCuenta": PerfilStorage.numeroCuenta,
            "rutSII": PerfilStorage.rutSII,
            "tipoContribuyenteSII": PerfilStorage.tipoContribuyenteSII,
            "razonSocialSII": PerfilStorage.razonSocialSII,
            "rutRepresentanteSII": PerfilStorage.rutRepresentanteSII,
            "regimenBoletaSII": PerfilStorage.regimenBoletaSII,
        ]
        let glosas = WebGlosasDTO(
            prestacionPersonalizada: GlosasBoletaStorage.prestacionPersonalizada,
            plantillaPresencial: GlosasBoletaStorage.plantillaPresencial,
            plantillaOnline: GlosasBoletaStorage.plantillaOnline,
            incluirModalidadAutomatica: GlosasBoletaStorage.incluirModalidadAutomatica
        )
        var plantillas: [String: String] = [:]
        for tipo in TipoPlantillaMensaje.allCases {
            plantillas[tipo.rawValue] = PlantillasMensajesStorage.obtenerTexto(para: tipo)
        }
        return WebProfileBundleDTO(profesional: prof, glosasBoleta: glosas, plantillasMensajes: plantillas, updatedAt: nil)
    }

    private func aplicarPerfilDesdeServidor(_ bundle: WebProfileBundleDTO) {
        let p = bundle.profesional
        if let v = p["nombre"], v != PerfilStorage.nombre { PerfilStorage.nombre = v }
        if let v = p["profesion"], v != PerfilStorage.profesion { PerfilStorage.profesion = v }
        if let v = p["correo"], v != PerfilStorage.correo { PerfilStorage.correo = v }
        if let v = p["telefono"], v != PerfilStorage.telefono { PerfilStorage.telefono = v }
        if let v = p["direccionConsulta"], v != PerfilStorage.direccionConsulta { PerfilStorage.direccionConsulta = v }
        if let v = p["instagram"], v != PerfilStorage.instagram { PerfilStorage.instagram = v }
        if let v = p["facebook"], v != PerfilStorage.facebook { PerfilStorage.facebook = v }
        if let v = p["tiktok"], v != PerfilStorage.tiktok { PerfilStorage.tiktok = v }
        if let v = p["redX"], v != PerfilStorage.redX { PerfilStorage.redX = v }
        if let v = p["linkReunionVirtual"], v != PerfilStorage.linkReunionVirtual { PerfilStorage.linkReunionVirtual = v }
        if let v = p["titularCuenta"], v != PerfilStorage.titularCuenta { PerfilStorage.titularCuenta = v }
        if let v = p["rutBanco"], v != PerfilStorage.rutBanco { PerfilStorage.rutBanco = v }
        if let v = p["nombreBanco"], !v.isEmpty, v != PerfilStorage.nombreBanco { PerfilStorage.nombreBanco = v }
        if let v = p["tipoCuenta"], !v.isEmpty, v != PerfilStorage.tipoCuenta { PerfilStorage.tipoCuenta = v }
        if let v = p["numeroCuenta"], v != PerfilStorage.numeroCuenta { PerfilStorage.numeroCuenta = v }
        if let v = p["rutSII"], v != PerfilStorage.rutSII { PerfilStorage.rutSII = v }
        if let v = p["tipoContribuyenteSII"], !v.isEmpty, v != PerfilStorage.tipoContribuyenteSII { PerfilStorage.tipoContribuyenteSII = v }
        if let v = p["razonSocialSII"], v != PerfilStorage.razonSocialSII { PerfilStorage.razonSocialSII = v }
        if let v = p["rutRepresentanteSII"], v != PerfilStorage.rutRepresentanteSII { PerfilStorage.rutRepresentanteSII = v }
        if let v = p["regimenBoletaSII"], !v.isEmpty, v != PerfilStorage.regimenBoletaSII { PerfilStorage.regimenBoletaSII = v }

        let g = bundle.glosasBoleta
        if g.prestacionPersonalizada != GlosasBoletaStorage.prestacionPersonalizada {
            GlosasBoletaStorage.prestacionPersonalizada = g.prestacionPersonalizada
        }
        if !g.plantillaPresencial.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           g.plantillaPresencial != GlosasBoletaStorage.plantillaPresencial {
            GlosasBoletaStorage.plantillaPresencial = g.plantillaPresencial
        }
        if !g.plantillaOnline.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           g.plantillaOnline != GlosasBoletaStorage.plantillaOnline {
            GlosasBoletaStorage.plantillaOnline = g.plantillaOnline
        }
        if g.incluirModalidadAutomatica != GlosasBoletaStorage.incluirModalidadAutomatica {
            GlosasBoletaStorage.incluirModalidadAutomatica = g.incluirModalidadAutomatica
        }

        for tipo in TipoPlantillaMensaje.allCases {
            if let v = bundle.plantillasMensajes[tipo.rawValue],
               !v.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               v != PlantillasMensajesStorage.obtenerTexto(para: tipo) {
                PlantillasMensajesStorage.guardarTexto(v, para: tipo)
            }
        }
    }

    private static func mapearPaciente(_ p: Paciente, updatedAt: Double?) -> WebPatientDTO {
        WebPatientDTO(
            id: p.id.uuidString.uppercased(),
            nombre: p.nombre,
            rut: p.rut,
            direccion: p.direccion,
            adultoResponsable: p.adultoResponsable,
            telefono: p.telefono,
            correo: p.correo,
            valorSesion: p.valorSesion,
            modalidad: p.modalidad.rawValue,
            fechaRegistro: SincroniaCloudISO.format(p.fechaRegistro),
            fechaPrimeraSesion: (!p.fechaPrimeraSesionSinAntecedente ? p.fechaPrimeraSesion : nil).map { SincroniaCloudISO.format($0) },
            esActivo: p.esActivo,
            esMenorDeEdad: p.esMenorDeEdad,
            parentescoApoderado: p.parentescoApoderado,
            telefonoApoderado: p.telefonoApoderado,
            boletaAOtro: p.boletaAOtro,
            nombreBoleta: p.nombreBoleta,
            rutBoleta: p.rutBoleta,
            correoBoleta: p.correoBoleta,
            updatedAt: updatedAt
        )
    }

    private static func mapearCita(_ c: Cita, updatedAt: Double?) -> WebAppointmentDTO {
        WebAppointmentDTO(
            id: c.id.uuidString.uppercased(),
            pacienteID: c.pacienteID.uuidString.uppercased(),
            nombrePaciente: c.nombrePaciente,
            fecha: SincroniaCloudISO.format(c.fecha),
            duracion: c.duracion,
            modalidad: c.modalidad.rawValue,
            estado: c.estado.rawValue,
            notas: c.notas,
            linkReunion: c.linkReunion,
            cobrarInasistencia: c.cobrarInasistencia,
            updatedAt: updatedAt
        )
    }

    private static func mapearBloqueo(_ b: BloqueoAgenda, updatedAt: Double?) -> WebBlockDTO {
        WebBlockDTO(
            id: b.id.uuidString.uppercased(),
            fechaInicio: SincroniaCloudISO.format(b.fechaInicio),
            duracionMinutos: b.duracionMinutos,
            motivo: b.motivo,
            nota: b.nota,
            updatedAt: updatedAt
        )
    }

    private static func mapearPago(_ p: Pago, updatedAt: Double?) -> WebPaymentDTO {
        let urlRemota = p.urlPdfBoleta.trimmingCharacters(in: .whitespacesAndNewlines)
        let esRedcumbre = urlRemota.localizedCaseInsensitiveContains("redcumbre")
        let urlPublica = (!esRedcumbre && urlRemota.lowercased().hasPrefix("http")) ? urlRemota : ""
        return WebPaymentDTO(
            id: p.id.uuidString.uppercased(),
            pacienteID: p.pacienteID.uuidString.uppercased(),
            nombrePaciente: p.nombrePaciente,
            citaID: p.citaID?.uuidString.uppercased(),
            fecha: SincroniaCloudISO.format(p.fecha),
            monto: p.monto,
            medio: p.medio,
            observacion: p.observacion,
            boletaEmitida: p.boletaEmitida,
            folioBoleta: p.folioBoleta,
            urlPdfBoleta: urlPublica,
            retencionSII: p.retencionSII,
            montoBruto: p.montoBruto,
            tipoDocumento: p.tipoDocumento,
            tipoRetencion: p.tipoRetencion,
            documentoEnviado: p.documentoEnviado,
            documentoEnviadoCanal: p.documentoEnviadoCanal,
            documentoEnviadoFecha: p.documentoEnviadoFecha.map { SincroniaCloudISO.format($0) },
            tienePdfGuardado: nil,
            pdfBase64: nil,
            updatedAt: updatedAt
        )
    }

    // MARK: - Persistencia Keychain, Ledger & HTTP Client
    private func aplicarSesionRecibida(_ session: WebSessionResponseDTO) {
        tokenJWT = session.access_token
        KeychainHelper.guardarSecreto(session.access_token, cuenta: Keys.token)
        actualizarMetadataCuenta(session.account, quota: session.quota)
    }

    private func actualizarMetadataCuenta(_ account: WebAccountDTO, quota: WebQuotaDTO) {
        let prevUser = userId
        userId = account.userId
        SincroniaPerfilAvatarManager.shared.descartarImagenAlCerrarOCambiarCuenta(cuentaAnterior: prevUser, nuevaCuenta: account.userId)
        email = account.email
        nombreCompleto = account.fullName
        tieneContrasena = account.hasPassword ?? tieneContrasena
        planCuenta = account.plan
        fuentePlan = account.planSource
        expiraPlan = account.planExpiresAt.map { Date(timeIntervalSince1970: $0) }
        razonTrialBloqueado = account.trialBlockedReason ?? ""
        promoPrecioElegible = account.promoPricingEligible ?? true
        promoMesesRestantes = account.promoMonthsRemaining ?? 6
        ultimaCuotaServidor = quota
        estaAutenticado = true

        if quota.plan == "free" {
            GestorBoletas.sincronizarConServidor(
                usadas: quota.used,
                anuladas: quota.annul_used,
                periodoServidor: quota.periodo
            )
        }
        persistirCuentaActual()
        SincroniaStoreManager.shared.actualizarEstadoProCuentaNube(esProEnCuentaWeb)
    }

    private func persistirCuentaActual() {
        let snapshot = WebAccountDTO(
            userId: userId,
            email: email,
            fullName: nombreCompleto,
            hasPassword: tieneContrasena,
            plan: planCuenta,
            planProductId: "",
            planSource: fuentePlan,
            planExpiresAt: expiraPlan?.timeIntervalSince1970,
            trialDaysRemaining: diasRestantesPruebaGratuita,
            trialBlockedReason: razonTrialBloqueado,
            promoPricingEligible: promoPrecioElegible,
            promoMonthsRemaining: promoMesesRestantes,
            promoUntil: nil
        )
        if let data = try? JSONEncoder().encode(snapshot),
           let raw = String(data: data, encoding: .utf8) {
            KeychainHelper.guardarSecreto(raw, cuenta: Keys.accountJSON)
        }
    }

    private func cargarEstadoPersistido() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--demo-screenshots") { return }
        #endif
        let token = KeychainHelper.obtenerSecreto(cuenta: Keys.token).trimmingCharacters(in: .whitespacesAndNewlines)
        let rawAcc = KeychainHelper.obtenerSecreto(cuenta: Keys.accountJSON)
        guard !token.isEmpty,
              let data = rawAcc.data(using: .utf8),
              let account = try? JSONDecoder().decode(WebAccountDTO.self, from: data) else {
            return
        }
        tokenJWT = token
        userId = account.userId
        email = account.email
        nombreCompleto = account.fullName
        tieneContrasena = account.hasPassword ?? false
        planCuenta = account.plan
        fuentePlan = account.planSource
        expiraPlan = account.planExpiresAt.map { Date(timeIntervalSince1970: $0) }
        razonTrialBloqueado = account.trialBlockedReason ?? ""
        promoPrecioElegible = account.promoPricingEligible ?? true
        promoMesesRestantes = account.promoMonthsRemaining ?? 6
        estaAutenticado = !account.userId.isEmpty
        let lastTS = UserDefaults.standard.double(forKey: Keys.lastSyncDate)
        if lastTS > 0 {
            ultimaSincronizacion = Date(timeIntervalSince1970: lastTS)
        }
    }

    func actualizarEstadoProLocalInicialSiAplica() {
        SincroniaStoreManager.shared.actualizarEstadoProCuentaNube(esProEnCuentaWeb)
    }

    private func manejarTokenExpirado() {
        KeychainHelper.eliminarSecreto(cuenta: Keys.token)
        tokenJWT = ""
        estaAutenticado = false
        ultimoError = SincroniaCloudError.sesionExpirada.localizedDescription
        SincroniaStoreManager.shared.actualizarEstadoProCuentaNube(false)
    }

    private func ledgerURL(userId: String) -> URL? {
        guard !userId.isEmpty,
              let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        let dir = appSupport.appendingPathComponent("SincroniaSync", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("ledger_\(userId).json")
    }

    private func cargarLedger(userId: String) -> SincroniaSyncLedger {
        guard let url = ledgerURL(userId: userId),
              let data = try? Data(contentsOf: url),
              let ledger = try? JSONDecoder().decode(SincroniaSyncLedger.self, from: data) else {
            return SincroniaSyncLedger()
        }
        return ledger
    }

    private func guardarLedger(_ ledger: SincroniaSyncLedger, userId: String) {
        guard let url = ledgerURL(userId: userId),
              let data = try? JSONEncoder().encode(ledger) else { return }
        try? data.write(to: url, options: .atomic)
    }

    private func eliminarLedger(userId: String) {
        guard let url = ledgerURL(userId: userId) else { return }
        try? FileManager.default.removeItem(at: url)
    }

    private func requestJSON<Req: Encodable, Res: Decodable>(
        path: String,
        method: String,
        body: Req?,
        bearerToken: String?
    ) async throws -> Res {
        let base = SincroniaWebAPIConfig.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: base + path) else {
            throw SincroniaCloudError.urlInvalida
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 35
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let bearerToken, !bearerToken.isEmpty {
            request.setValue("Bearer \(bearerToken)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.httpBody = try JSONEncoder().encode(body)
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw SincroniaCloudError.servidor(0, "Respuesta inválida del servidor.")
        }
        guard (200...299).contains(http.statusCode) else {
            if http.statusCode == 401 && bearerToken != nil {
                throw SincroniaCloudError.sesionExpirada
            }
            let parsed = try? JSONDecoder().decode(WebAPIErrorPayload.self, from: data)
            let msg = parsed?.detail ?? "Error HTTP \(http.statusCode)"
            throw SincroniaCloudError.servidor(http.statusCode, msg)
        }
        return try JSONDecoder().decode(Res.self, from: data)
    }

    // MARK: - Envío Automático de Correos a Pacientes
    private struct WebNotificationEmailRequest: Encodable {
        let to: String
        let subject: String
        let message: String
    }

    private struct WebNotificationEmailResponse: Decodable {
        let ok: Bool?
        let message: String?
    }

    @discardableResult
    func enviarCorreoNotificacion(a destinatario: String, asunto: String, mensaje: String) async -> Bool {
        let correoLimpio = destinatario.trimmingCharacters(in: .whitespacesAndNewlines)
        let asuntoLimpio = asunto.trimmingCharacters(in: .whitespacesAndNewlines)
        let mensajeLimpio = mensaje.trimmingCharacters(in: .whitespacesAndNewlines)
        guard estaAutenticado, !tokenJWT.isEmpty,
              correoLimpio.contains("@"), correoLimpio.contains("."),
              !asuntoLimpio.isEmpty, !mensajeLimpio.isEmpty else {
            return false
        }
        do {
            let payload = WebNotificationEmailRequest(
                to: correoLimpio,
                subject: asuntoLimpio,
                message: mensajeLimpio
            )
            let res: WebNotificationEmailResponse = try await requestJSON(
                path: "/api/v1/web/notifications/email",
                method: "POST",
                body: payload,
                bearerToken: tokenJWT
            )
            return res.ok ?? true
        } catch {
            return false
        }
    }

    // MARK: - API Agenda Pública (/agendar/<slug>)
    func obtenerConfigAgendaPublica() async throws -> WebBookingSettingsDTO {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--demo-v12-calendarios"),
           let demo = SincroniaBookingCache.shared.settings {
            return demo
        }
        #endif
        guard estaAutenticado, !tokenJWT.isEmpty else { throw SincroniaCloudError.noAutenticado }
        let res: WebBookingSettingsDTO = try await requestJSON(
            path: "/api/v1/web/booking/settings",
            method: "GET",
            body: Optional<String>.none,
            bearerToken: tokenJWT
        )
        SincroniaBookingCache.shared.actualizarDesdeServidor(res)
        return res
    }

    func refrescarAgendaPublicaSilencioso() async {
        guard estaAutenticado, !tokenJWT.isEmpty else { return }
        _ = try? await obtenerConfigAgendaPublica()
    }

    func verificarSlugAgendaPublica(_ slug: String) async throws -> WebBookingSlugCheckDTO {
        guard estaAutenticado, !tokenJWT.isEmpty else { throw SincroniaCloudError.noAutenticado }
        let clean = slug.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? slug
        return try await requestJSON(
            path: "/api/v1/web/booking/slug-check?slug=\(clean)",
            method: "GET",
            body: Optional<String>.none,
            bearerToken: tokenJWT
        )
    }

    func guardarConfigAgendaPublica(_ draft: WebBookingSettingsDTO) async throws -> WebBookingSettingsDTO {
        guard estaAutenticado, !tokenJWT.isEmpty else { throw SincroniaCloudError.noAutenticado }
        let payload = WebBookingSettingsUpdateDTO(
            enabled: draft.enabled,
            slug: draft.slug.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? draft.suggestedSlug
                : draft.slug.trimmingCharacters(in: .whitespacesAndNewlines),
            headline: draft.headline,
            bio: draft.bio,
            timezone: draft.timezone,
            modalities: draft.modalities,
            services: draft.services,
            weeklySchedule: draft.weeklySchedule,
            bufferMinutes: draft.bufferMinutes,
            slotStepMinutes: draft.slotStepMinutes,
            minNoticeHours: draft.minNoticeHours,
            maxAdvanceDays: draft.maxAdvanceDays,
            cancelNoticeHours: draft.cancelNoticeHours,
            requireRut: draft.requireRut,
            showPrices: draft.showPrices,
            showTransferDetails: draft.showTransferDetails,
            showSocialLinks: draft.showSocialLinks,
            notifyEmail: draft.notifyEmail,
            reviewsEnabled: draft.reviewsEnabled,
            reviewsShowPublic: draft.reviewsShowPublic,
            reviewsAutoEmail: draft.reviewsAutoEmail,
            reviewsEmailDelayHours: draft.reviewsEmailDelayHours
        )
        let saved: WebBookingSettingsDTO = try await requestJSON(
            path: "/api/v1/web/booking/settings",
            method: "PUT",
            body: payload,
            bearerToken: tokenJWT
        )
        SincroniaBookingCache.shared.actualizarDesdeServidor(saved)
        return saved
    }

    func moderarEvaluacionAgendaPublica(
        id: String,
        status: String?,
        replyText: String?
    ) async throws -> WebBookingReviewModerateResponseDTO {
        guard estaAutenticado, !tokenJWT.isEmpty else { throw SincroniaCloudError.noAutenticado }
        let encId = id.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? id
        let res: WebBookingReviewModerateResponseDTO = try await requestJSON(
            path: "/api/v1/web/booking/reviews/\(encId)",
            method: "PUT",
            body: WebBookingReviewModerateRequestDTO(status: status, replyText: replyText),
            bearerToken: tokenJWT
        )
        await refrescarAgendaPublicaSilencioso()
        return res
    }

    func eliminarEvaluacionAgendaPublica(id: String) async throws -> WebBookingReviewDeleteResponseDTO {
        guard estaAutenticado, !tokenJWT.isEmpty else { throw SincroniaCloudError.noAutenticado }
        let encId = id.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? id
        let res: WebBookingReviewDeleteResponseDTO = try await requestJSON(
            path: "/api/v1/web/booking/reviews/\(encId)",
            method: "DELETE",
            body: Optional<String>.none,
            bearerToken: tokenJWT
        )
        await refrescarAgendaPublicaSilencioso()
        return res
    }
}

// MARK: - Pantallas SwiftUI: Login / Registro / Código Correo y Gestión de Contraseña
struct SincroniaCuentaAuthSheetView: View {
    enum ModoAcceso: String, CaseIterable, Identifiable {
        case iniciarSesion = "Entrar"
        case crearCuenta = "Crear Cuenta"
        case codigoCorreo = "Código"
        var id: String { rawValue }
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @ObservedObject private var cloud = SincroniaCloudManager.shared

    @State private var modo: ModoAcceso
    @State private var nombreCompleto = PerfilStorage.nombre
    @State private var correo = PerfilStorage.correo
    @State private var password = ""
    @State private var codigoOTP = ""
    @State private var codigoSolicitado = false
    @State private var procesando = false
    @State private var mensajeError = ""
    @State private var mensajeInfo = ""

    var alCompletarAutenticacion: (() -> Void)?

    init(modoInicial: ModoAcceso = .iniciarSesion, alCompletarAutenticacion: (() -> Void)? = nil) {
        _modo = State(initialValue: modoInicial)
        self.alCompletarAutenticacion = alCompletarAutenticacion
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        Image("AppIcon-Master")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 48, height: 48)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Cuenta Sincronía (iOS y Web)")
                                .font(.headline)
                            Text("Usa la misma cuenta para sincronizar iPhone y Web. Cuentas nuevas reciben 30 días gratis de Sincronía PRO ($0 hoy).")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)

                    Picker("Modo de acceso", selection: $modo) {
                        ForEach(ModoAcceso.allCases) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: modo) { _, _ in
                        mensajeError = ""
                        mensajeInfo = ""
                    }
                }

                if !mensajeError.isEmpty {
                    Section {
                        Text(mensajeError)
                            .font(.subheadline)
                            .foregroundStyle(.red)
                    }
                }

                if !mensajeInfo.isEmpty {
                    Section {
                        Text(mensajeInfo)
                            .font(.subheadline)
                            .foregroundStyle(TemaSalud.exito)
                    }
                }

                Section {
                    if modo == .crearCuenta {
                        TextField("Nombre completo (ej. Dra. Camila Rojas)", text: $nombreCompleto)
                            .textContentType(.name)
                    }

                    TextField("Correo electrónico", text: $correo)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .onChange(of: correo) { _, _ in
                            if codigoSolicitado {
                                codigoSolicitado = false
                                codigoOTP = ""
                            }
                        }

                    if modo == .codigoCorreo {
                        if codigoSolicitado {
                            TextField("Código de 6 dígitos", text: $codigoOTP)
                                .keyboardType(.numberPad)
                                .textContentType(.oneTimeCode)
                                .onChange(of: codigoOTP) { _, nuevo in
                                    codigoOTP = String(nuevo.filter(\.isNumber).prefix(6))
                                }

                            Button("Pedir otro código / cambiar correo") {
                                codigoSolicitado = false
                                codigoOTP = ""
                                mensajeInfo = ""
                                mensajeError = ""
                            }
                            .font(.caption)
                        }
                    } else {
                        SecureField("Contraseña (mín. 8 caracteres)", text: $password)
                            .textContentType(modo == .crearCuenta ? .newPassword : .password)
                    }
                } footer: {
                    if modo == .codigoCorreo {
                        Text("Ideal si creaste tu cuenta en Sincronía Web con Google o sin contraseña fija: recibirás un código de 6 dígitos en tu correo.")
                    } else {
                        Text("Tus datos locales en este iPhone se fusionarán sin duplicados con tu Cuenta Sincronía. Tu Clave Tributaria SII permanece cifrada solo en este dispositivo.")
                    }
                }

                Section {
                    Button {
                        Task { await ejecutarAccion() }
                    } label: {
                        HStack {
                            Spacer()
                            if procesando {
                                ProgressView()
                                    .padding(.trailing, 6)
                            }
                            Text(tituloBotonPrincipal)
                                .font(.headline)
                            Spacer()
                        }
                    }
                    .disabled(procesando)
                }
            }
            .navigationTitle("Sincronía en la Nube")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") { dismiss() }
                        .disabled(procesando)
                }
            }
        }
    }

    private var tituloBotonPrincipal: String {
        if procesando { return "Sincronizando..." }
        switch modo {
        case .iniciarSesion: return "Entrar y sincronizar datos"
        case .crearCuenta: return "Crear cuenta y sincronizar"
        case .codigoCorreo: return codigoSolicitado ? "Verificar código y entrar" : "Enviar código al correo"
        }
    }

    private func ejecutarAccion() async {
        mensajeError = ""
        mensajeInfo = ""
        procesando = true
        defer { procesando = false }

        do {
            switch modo {
            case .iniciarSesion:
                try await cloud.iniciarSesion(email: correo, password: password, context: context)
                alCompletarAutenticacion?()
                dismiss()

            case .crearCuenta:
                try await cloud.crearCuenta(nombreCompleto: nombreCompleto, email: correo, password: password, context: context)
                alCompletarAutenticacion?()
                dismiss()

            case .codigoCorreo:
                if !codigoSolicitado {
                    let msg = try await cloud.solicitarCodigoCorreo(email: correo, nombreCompleto: nombreCompleto)
                    codigoSolicitado = true
                    mensajeInfo = msg
                } else {
                    try await cloud.verificarCodigoCorreo(
                        email: correo,
                        codigo: codigoOTP,
                        nombreCompleto: nombreCompleto,
                        context: context
                    )
                    alCompletarAutenticacion?()
                    dismiss()
                }
            }
        } catch {
            mensajeError = error.localizedDescription
        }
    }
}

struct SincroniaDefinirContrasenaSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var cloud = SincroniaCloudManager.shared

    @State private var actual = ""
    @State private var nueva = ""
    @State private var confirmar = ""
    @State private var guardando = false
    @State private var errorMsg = ""

    var body: some View {
        NavigationStack {
            Form {
                if !errorMsg.isEmpty {
                    Section {
                        Text(errorMsg)
                            .font(.subheadline)
                            .foregroundStyle(.red)
                    }
                }
                Section {
                    if cloud.tieneContrasena {
                        SecureField("Contraseña actual", text: $actual)
                    }
                    SecureField("Nueva contraseña (mín. 8 caracteres)", text: $nueva)
                        .textContentType(.newPassword)
                    SecureField("Confirmar nueva contraseña", text: $confirmar)
                        .textContentType(.newPassword)
                } footer: {
                    Text("Podrás usar este correo (\(cloud.email)) y tu contraseña tanto en iPhone como en Sincronía Web.")
                }

                Section {
                    Button {
                        Task { await guardar() }
                    } label: {
                        HStack {
                            Spacer()
                            if guardando { ProgressView().padding(.trailing, 6) }
                            Text(guardando ? "Guardando..." : "Guardar contraseña")
                                .font(.headline)
                            Spacer()
                        }
                    }
                    .disabled(guardando)
                }
            }
            .navigationTitle(cloud.tieneContrasena ? "Cambiar contraseña" : "Definir contraseña")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") { dismiss() }
                        .disabled(guardando)
                }
            }
        }
    }

    private func guardar() async {
        errorMsg = ""
        guard nueva.count >= 8 else {
            errorMsg = "La contraseña debe tener al menos 8 caracteres."
            return
        }
        guard nueva == confirmar else {
            errorMsg = "Las contraseñas nuevas no coinciden."
            return
        }
        guardando = true
        defer { guardando = false }
        do {
            try await cloud.definirContrasena(nuevaContrasena: nueva, actual: actual)
            dismiss()
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}
