import AuthenticationServices
import CryptoKit
import EventKit
import Foundation
import SwiftData
import SwiftUI
import UIKit

// MARK: - Modelos y DTOs de Sincronización de Calendarios
enum SincroniaCalendarPrivacyMode: String, CaseIterable, Identifiable, Codable {
    case detailed = "detailed"
    case initials = "initials"
    case privateOnly = "private"

    var id: String { rawValue }

    var titulo: String {
        switch self {
        case .detailed: return "Nombre completo"
        case .initials: return "Solo iniciales"
        case .privateOnly: return "Solo horario ocupado"
        }
    }

    var descripcionCorta: String {
        switch self {
        case .detailed: return "Muestra nombre completo del paciente y modalidad o dirección/enlace."
        case .initials: return "Muestra solo iniciales del paciente sin datos de contacto ni ubicación."
        case .privateOnly: return "Muestra únicamente «Ocupado» sin nombres, modalidad ni datos clínicos."
        }
    }
}

struct WebExternalCalendarEventDTO: Codable, Sendable, Identifiable {
    let id: String
    let externalId: String
    let source: String
    let calendarId: String
    let calendarName: String
    let title: String
    let start: String
    let end: String
    let allDay: Bool
}

struct WebGoogleCalendarOptionDTO: Decodable, Sendable, Identifiable {
    let id: String
    let summary: String
    let primary: Bool
    let accessRole: String
    let selected: Bool
    let backgroundColor: String?
}

struct WebCalendarStatusDTO: Decodable, Sendable {
    let feedEnabled: Bool
    let feedUrlHttps: String
    let feedUrlWebcal: String
    let privacyMode: String
    let includeBlocks: Bool
    let googleCalendarConfigured: Bool
    let googleConnected: Bool
    let googleEmail: String
    let googleCalendarId: String
    let googleCalendarName: String
    let googleTwoWay: Bool
    let googleBusyCalendarIds: [String]
    let googleLastSyncedAt: Double?
    let googleLastError: String
    let externalEvents: [WebExternalCalendarEventDTO]
    let externalBusyCount: Int
}

private struct WebGoogleCalendarsListResponseDTO: Decodable, Sendable {
    let items: [WebGoogleCalendarOptionDTO]
}

private struct WebGoogleOAuthStartResponseDTO: Decodable, Sendable {
    let ok: Bool
    let authUrl: String
}

private struct WebGoogleSyncSummaryDTO: Decodable, Sendable {
    let ok: Bool
    let pushed: Int?
    let deleted: Int?
    let pulled: Int?
    let error: String?
}

private struct WebGoogleSyncRouteResponseDTO: Decodable, Sendable {
    let ok: Bool
    let syncResult: WebGoogleSyncSummaryDTO
    let status: WebCalendarStatusDTO
}

struct SincroniaExternalBusyEvent: Identifiable, Hashable, Sendable {
    let id: String
    let source: String
    let calendarName: String
    let title: String
    let start: Date
    let end: Date
    let allDay: Bool

    var fuenteEtiqueta: String {
        source == "apple" ? "Apple Calendar" : "Google Calendar"
    }

    var duracionMinutos: Int {
        max(15, Int(round(end.timeIntervalSince(start) / 60.0)))
    }

    func ocupaDia(_ day: Date) -> Bool {
        let cal = Calendar.current
        if allDay {
            let dayStart = cal.startOfDay(for: day)
            let startDay = cal.startOfDay(for: start)
            let endDay = cal.startOfDay(for: end)
            return dayStart >= startDay && dayStart < max(endDay, startDay.addingTimeInterval(86400))
        }
        return cal.isDate(start, inSameDayAs: day)
    }

    func colisiona(inicio: Date, duracionMinutos: Int) -> Bool {
        guard !allDay else { return false }
        let finNuevo = inicio.addingTimeInterval(TimeInterval(max(15, duracionMinutos) * 60))
        return inicio < end && start < finNuevo
    }
}

private struct CalendarAPINoBody: Encodable {}
private struct CalendarAPIErrorPayload: Decodable { let detail: String? }

private enum SincroniaCalendarISODecoder {
    nonisolated(unsafe) static let internet: ISO8601DateFormatter = {
        let df = ISO8601DateFormatter()
        df.formatOptions = [.withInternetDateTime]
        df.timeZone = TimeZone(secondsFromGMT: 0)
        return df
    }()

    nonisolated(unsafe) static let fractional: ISO8601DateFormatter = {
        let df = ISO8601DateFormatter()
        df.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        df.timeZone = TimeZone(secondsFromGMT: 0)
        return df
    }()

    static let localDateOnly: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "yyyy-MM-dd"
        return df
    }()

    static func parse(_ raw: String, allDay: Bool) -> Date? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if allDay && trimmed.count >= 10 {
            let dayPrefix = String(trimmed.prefix(10))
            if let d = localDateOnly.date(from: dayPrefix) {
                return d
            }
        }
        if let d = internet.date(from: trimmed) { return d }
        if let d = fractional.date(from: trimmed) { return d }
        return nil
    }
}

private final class SincroniaAuthContextProvider: NSObject, ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow } ?? ASPresentationAnchor()
    }
}

// MARK: - Gestor Central de Calendarios (Apple EventKit + Google Calendar Cloud)
@MainActor
final class SincroniaCalendarManager: ObservableObject {
    static let shared = SincroniaCalendarManager()

    private enum Keys {
        static let appleEnabled = "sincronia_cal_apple_enabled"
        static let appleTwoWay = "sincronia_cal_apple_two_way"
        static let appleCalendarId = "sincronia_cal_apple_calendar_id"
        static let includeBlocks = "sincronia_cal_include_blocks"
        static let privacyMode = "sincronia_cal_privacy_mode"
        static let ekEventMap = "sincronia_cal_ek_event_map_v1"
        static let ekHashMap = "sincronia_cal_ek_hash_map_v1"
        static let googleBusyCache = "sincronia_cal_google_busy_cache_v1"
    }

    @Published var appleCalendarEnabled: Bool {
        didSet { UserDefaults.standard.set(appleCalendarEnabled, forKey: Keys.appleEnabled) }
    }
    @Published var appleCalendarTwoWay: Bool {
        didSet {
            UserDefaults.standard.set(appleCalendarTwoWay, forKey: Keys.appleTwoWay)
            cargarEventosAppleExternos()
        }
    }
    @Published var includeBlocks: Bool {
        didSet { UserDefaults.standard.set(includeBlocks, forKey: Keys.includeBlocks) }
    }
    @Published var privacyMode: SincroniaCalendarPrivacyMode {
        didSet { UserDefaults.standard.set(privacyMode.rawValue, forKey: Keys.privacyMode) }
    }

    @Published private(set) var tienePermisoApple = false
    @Published private(set) var nombreCalendarioApple = "Sincronía"
    @Published private(set) var ultimaSincronizacionApple: Date?
    @Published private(set) var ultimoErrorApple: String?
    @Published private(set) var sincronizandoApple = false

    @Published private(set) var cloudStatus: WebCalendarStatusDTO?
    @Published private(set) var googleCalendars: [WebGoogleCalendarOptionDTO] = []
    @Published private(set) var cargandoCloud = false
    @Published private(set) var conectandoGoogle = false
    @Published private(set) var ultimoErrorCloud: String?

    @Published private(set) var externalBusyEvents: [SincroniaExternalBusyEvent] = []

    private let eventStore = EKEventStore()
    private var appleBusyEvents: [SincroniaExternalBusyEvent] = []
    private var googleBusyEvents: [SincroniaExternalBusyEvent] = []
    private var debounceTask: Task<Void, Never>?
    private var storeObserver: NSObjectProtocol?
    private var activeAuthSession: ASWebAuthenticationSession?
    private var activeAuthProvider: SincroniaAuthContextProvider?

    private init() {
        let d = UserDefaults.standard
        self.appleCalendarEnabled = d.object(forKey: Keys.appleEnabled) as? Bool ?? false
        self.appleCalendarTwoWay = d.object(forKey: Keys.appleTwoWay) as? Bool ?? true
        self.includeBlocks = d.object(forKey: Keys.includeBlocks) as? Bool ?? true
        let rawPrivacy = d.string(forKey: Keys.privacyMode) ?? SincroniaCalendarPrivacyMode.privateOnly.rawValue
        self.privacyMode = SincroniaCalendarPrivacyMode(rawValue: rawPrivacy) ?? .privateOnly

        actualizarEstadoPermisoApple()
        cargarCacheGoogleLocal()
        if appleCalendarEnabled && tienePermisoApple {
            cargarEventosAppleExternos()
        }
        reconstruirEventosExternosCombinados()

        storeObserver = NotificationCenter.default.addObserver(
            forName: .EKEventStoreChanged,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.appleCalendarEnabled else { return }
                self.cargarEventosAppleExternos()
            }
        }
    }

    func actualizarEstadoPermisoApple() {
        let st = EKEventStore.authorizationStatus(for: .event)
        tienePermisoApple = (st == .fullAccess)
    }

    // MARK: - Apple Calendar (EventKit Nativo)
    func activarAppleCalendar(context: ModelContext) async -> Bool {
        do {
            let granted = try await eventStore.requestFullAccessToEvents()
            actualizarEstadoPermisoApple()
            guard granted || tienePermisoApple else {
                appleCalendarEnabled = false
                ultimoErrorApple = "Permiso denegado. Habilita el acceso a Calendarios en Ajustes > Sincronía."
                return false
            }
            appleCalendarEnabled = true
            ultimoErrorApple = nil
            await reconciliarAppleCalendarAhora(context: context)
            return true
        } catch {
            appleCalendarEnabled = false
            ultimoErrorApple = "No se pudo solicitar acceso a Apple Calendar: \(error.localizedDescription)"
            return false
        }
    }

    func desactivarAppleCalendar(eliminarCalendarioLocal: Bool = false) {
        appleCalendarEnabled = false
        appleBusyEvents = []
        if eliminarCalendarioLocal, let calId = UserDefaults.standard.string(forKey: Keys.appleCalendarId),
           let cal = eventStore.calendar(withIdentifier: calId) {
            try? eventStore.removeCalendar(cal, commit: true)
            UserDefaults.standard.removeObject(forKey: Keys.appleCalendarId)
            UserDefaults.standard.removeObject(forKey: Keys.ekEventMap)
            UserDefaults.standard.removeObject(forKey: Keys.ekHashMap)
        }
        reconstruirEventosExternosCombinados()
    }

    func programarReconciliacion(context: ModelContext) {
        guard appleCalendarEnabled else { return }
        debounceTask?.cancel()
        debounceTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard !Task.isCancelled else { return }
            await self?.reconciliarAppleCalendarAhora(context: context)
        }
    }

    func reconciliarTodo(context: ModelContext) async {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--demo-v12-calendarios") {
            return
        }
        #endif
        if appleCalendarEnabled {
            await reconciliarAppleCalendarAhora(context: context)
        }
        if SincroniaCloudManager.shared.estaAutenticado {
            await cargarEstadoCalendarioNube()
        }
    }

    func reconciliarAppleCalendarAhora(context: ModelContext) async {
        actualizarEstadoPermisoApple()
        guard appleCalendarEnabled, tienePermisoApple else {
            cargarEventosAppleExternos()
            return
        }
        guard !sincronizandoApple else { return }
        sincronizandoApple = true
        defer { sincronizandoApple = false }

        do {
            guard let targetCal = try asegurarCalendarioSincronia() else {
                ultimoErrorApple = "No se encontró una cuenta de calendario editable en el iPhone."
                return
            }
            nombreCalendarioApple = targetCal.title

            let citas = try context.fetch(FetchDescriptor<Cita>())
            let bloqueos = includeBlocks ? try context.fetch(FetchDescriptor<BloqueoAgenda>()) : []

            var eventMap = UserDefaults.standard.dictionary(forKey: Keys.ekEventMap) as? [String: String] ?? [:]
            var hashMap = UserDefaults.standard.dictionary(forKey: Keys.ekHashMap) as? [String: String] ?? [:]

            var desiredKeys = Set<String>()
            var pendingCommit = false

            for cita in citas where cita.estado != .cancelada {
                let key = "cita:\(cita.id.uuidString.uppercased())"
                desiredKeys.insert(key)
                let details = formatearDetallesCita(cita)
                let start = cita.fecha
                let end = cita.fecha.addingTimeInterval(TimeInterval(max(15, cita.duracion) * 60))
                let hash = hashPayload([
                    targetCal.calendarIdentifier,
                    details.title,
                    details.notes,
                    details.location,
                    String(Int(start.timeIntervalSince1970)),
                    String(Int(end.timeIntervalSince1970))
                ])

                let existingIdentifier = eventMap[key]
                var existingEvent = existingIdentifier.flatMap { eventStore.event(withIdentifier: $0) }
                if let ev = existingEvent, ev.calendar.calendarIdentifier != targetCal.calendarIdentifier {
                    try? eventStore.remove(ev, span: .thisEvent, commit: false)
                    existingEvent = nil
                    pendingCommit = true
                }

                if existingEvent != nil && hashMap[key] == hash {
                    continue
                }

                let ekEvent = existingEvent ?? EKEvent(eventStore: eventStore)
                ekEvent.calendar = targetCal
                ekEvent.title = details.title
                ekEvent.notes = details.notes
                ekEvent.location = details.location.isEmpty ? nil : details.location
                ekEvent.startDate = start
                ekEvent.endDate = end
                ekEvent.isAllDay = false
                if existingEvent == nil {
                    ekEvent.alarms = [EKAlarm(relativeOffset: -15 * 60)]
                }

                try eventStore.save(ekEvent, span: .thisEvent, commit: false)
                if let savedId = ekEvent.eventIdentifier {
                    eventMap[key] = savedId
                }
                hashMap[key] = hash
                pendingCommit = true
            }

            for bloqueo in bloqueos {
                let key = "block:\(bloqueo.id.uuidString.uppercased())"
                desiredKeys.insert(key)
                let details = formatearDetallesBloqueo(bloqueo)
                let start = bloqueo.fechaInicio
                let end = bloqueo.fechaFin
                let hash = hashPayload([
                    targetCal.calendarIdentifier,
                    details.title,
                    details.notes,
                    String(Int(start.timeIntervalSince1970)),
                    String(Int(end.timeIntervalSince1970))
                ])

                let existingIdentifier = eventMap[key]
                let existingEvent = existingIdentifier.flatMap { eventStore.event(withIdentifier: $0) }
                if existingEvent != nil && hashMap[key] == hash {
                    continue
                }

                let ekEvent = existingEvent ?? EKEvent(eventStore: eventStore)
                ekEvent.calendar = targetCal
                ekEvent.title = details.title
                ekEvent.notes = details.notes
                ekEvent.location = nil
                ekEvent.startDate = start
                ekEvent.endDate = end
                ekEvent.isAllDay = false

                try eventStore.save(ekEvent, span: .thisEvent, commit: false)
                if let savedId = ekEvent.eventIdentifier {
                    eventMap[key] = savedId
                }
                hashMap[key] = hash
                pendingCommit = true
            }

            // Eliminar citas canceladas / eliminadas y bloqueos removidos
            for (key, ekId) in eventMap where !desiredKeys.contains(key) {
                if let ekEvent = eventStore.event(withIdentifier: ekId) {
                    try? eventStore.remove(ekEvent, span: .thisEvent, commit: false)
                    pendingCommit = true
                }
                eventMap.removeValue(forKey: key)
                hashMap.removeValue(forKey: key)
            }

            if pendingCommit {
                try eventStore.commit()
                // Asegurar identifiers definitivos tras commit
                for cita in citas where cita.estado != .cancelada {
                    let key = "cita:\(cita.id.uuidString.uppercased())"
                    if let curId = eventMap[key], curId.isEmpty {
                        eventMap.removeValue(forKey: key)
                    }
                }
            }

            UserDefaults.standard.set(eventMap, forKey: Keys.ekEventMap)
            UserDefaults.standard.set(hashMap, forKey: Keys.ekHashMap)
            ultimaSincronizacionApple = Date()
            ultimoErrorApple = nil
        } catch {
            ultimoErrorApple = "Error al sincronizar Apple Calendar: \(error.localizedDescription)"
        }

        cargarEventosAppleExternos()
    }

    func cargarEventosAppleExternos() {
        actualizarEstadoPermisoApple()
        guard appleCalendarEnabled, appleCalendarTwoWay, tienePermisoApple else {
            appleBusyEvents = []
            reconstruirEventosExternosCombinados()
            return
        }

        let targetId = UserDefaults.standard.string(forKey: Keys.appleCalendarId) ?? ""
        let syncCals = eventStore.calendars(for: .event).filter { cal in
            if !targetId.isEmpty && cal.calendarIdentifier == targetId { return false }
            if cal.type == .birthday { return false }
            if cal.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased().hasPrefix("sincronía") {
                return false
            }
            if cal.type == .subscription && cal.title.lowercased().contains("sincronia") {
                return false
            }
            return true
        }

        guard !syncCals.isEmpty else {
            appleBusyEvents = []
            reconstruirEventosExternosCombinados()
            return
        }

        let now = Date()
        let start = Calendar.current.date(byAdding: .day, value: -7, to: now) ?? now
        let end = Calendar.current.date(byAdding: .day, value: 90, to: now) ?? now
        let pred = eventStore.predicateForEvents(withStart: start, end: end, calendars: syncCals)
        let fetched = eventStore.events(matching: pred)

        let mapped: [SincroniaExternalBusyEvent] = fetched.compactMap { ev in
            guard ev.status != .canceled, ev.availability != .free else { return nil }
            return SincroniaExternalBusyEvent(
                id: "apple:\(ev.eventIdentifier ?? UUID().uuidString):\(Int(ev.startDate.timeIntervalSince1970))",
                source: "apple",
                calendarName: ev.calendar.title,
                title: ev.title?.isEmpty == false ? ev.title : "Ocupado",
                start: ev.startDate,
                end: ev.endDate,
                allDay: ev.isAllDay
            )
        }
        appleBusyEvents = mapped
        reconstruirEventosExternosCombinados()
    }

    private func asegurarCalendarioSincronia() throws -> EKCalendar? {
        if let savedId = UserDefaults.standard.string(forKey: Keys.appleCalendarId),
           let existing = eventStore.calendar(withIdentifier: savedId),
           existing.allowsContentModifications {
            return existing
        }

        if let byTitle = eventStore.calendars(for: .event).first(where: {
            $0.allowsContentModifications && $0.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == "sincronía"
        }) {
            UserDefaults.standard.set(byTitle.calendarIdentifier, forKey: Keys.appleCalendarId)
            return byTitle
        }

        let newCal = EKCalendar(for: .event, eventStore: eventStore)
        newCal.title = "Sincronía"
        newCal.cgColor = UIColor(red: 0.52, green: 0.15, blue: 0.87, alpha: 1.0).cgColor

        let sources = eventStore.sources
        if let icloud = sources.first(where: { $0.sourceType == .calDAV && $0.title.lowercased().contains("icloud") }) {
            newCal.source = icloud
        } else if let caldav = sources.first(where: { $0.sourceType == .calDAV }) {
            newCal.source = caldav
        } else if let defaultSource = eventStore.defaultCalendarForNewEvents?.source {
            newCal.source = defaultSource
        } else if let local = sources.first(where: { $0.sourceType == .local }) {
            newCal.source = local
        } else {
            return eventStore.defaultCalendarForNewEvents
        }

        try eventStore.saveCalendar(newCal, commit: true)
        UserDefaults.standard.set(newCal.calendarIdentifier, forKey: Keys.appleCalendarId)
        return newCal
    }

    nonisolated static func formatearResumenEvento(
        nombrePaciente: String,
        modalidad: ModalidadAtencion,
        linkReunion: String,
        direccionConsulta: String,
        privacidad: SincroniaCalendarPrivacyMode
    ) -> (title: String, notes: String, location: String) {
        let isOnline = modalidad == .online
        let link = linkReunion.trimmingCharacters(in: .whitespacesAndNewlines)
        let dir = direccionConsulta.trimmingCharacters(in: .whitespacesAndNewlines)
        let nombreLimpio = nombrePaciente.trimmingCharacters(in: .whitespacesAndNewlines)

        switch privacidad {
        case .detailed:
            let pacDisplay = nombreLimpio.isEmpty ? "Paciente" : nombreLimpio
            let title = "Sesión con \(pacDisplay)"
            var lines = ["Modalidad: \(modalidad.rawValue)"]
            if isOnline && !link.isEmpty { lines.append("Enlace: \(link)") }
            else if !isOnline && !dir.isEmpty { lines.append("Dirección: \(dir)") }
            let loc = isOnline ? link : dir
            return (title, lines.joined(separator: "\n"), loc)

        case .initials:
            let iniciales = nombreLimpio
                .split(separator: " ")
                .prefix(4)
                .compactMap { $0.first.map { "\($0.uppercased())." } }
                .joined(separator: " ")
            let title = "Sesión con \(iniciales.isEmpty ? "Paciente" : iniciales)"
            // En modo iniciales no exponemos direcciones ni enlaces personales en el calendario externo.
            return (title, "Sincronizado desde Sincronía.", "")

        case .privateOnly:
            return ("Ocupado", "", "")
        }
    }

    private func formatearDetallesCita(_ cita: Cita) -> (title: String, notes: String, location: String) {
        let link = (cita.linkReunion.isEmpty ? PerfilStorage.linkReunionVirtual : cita.linkReunion)
        return Self.formatearResumenEvento(
            nombrePaciente: cita.nombrePaciente,
            modalidad: cita.modalidad,
            linkReunion: link,
            direccionConsulta: PerfilStorage.direccionConsulta,
            privacidad: privacyMode
        )
    }

    private func formatearDetallesBloqueo(_ bloqueo: BloqueoAgenda) -> (title: String, notes: String) {
        if privacyMode == .privateOnly {
            return ("Ocupado", "")
        }
        let nota = bloqueo.nota.trimmingCharacters(in: .whitespacesAndNewlines)
        return ("Bloqueado — \(bloqueo.motivo)", nota.isEmpty ? "Bloqueo horario de Sincronía." : nota)
    }

    private func hashPayload(_ parts: [String]) -> String {
        let joined = parts.joined(separator: "|")
        let digest = SHA256.hash(data: Data(joined.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    // MARK: - Integración Google Calendar & Feed en Backend
    func aplicarEventosGoogleDesdeNube(_ dtos: [WebExternalCalendarEventDTO]) {
        if let data = try? JSONEncoder().encode(dtos) {
            UserDefaults.standard.set(data, forKey: Keys.googleBusyCache)
        }
        googleBusyEvents = dtos.compactMap { dto in
            guard let s = SincroniaCalendarISODecoder.parse(dto.start, allDay: dto.allDay),
                  let e = SincroniaCalendarISODecoder.parse(dto.end, allDay: dto.allDay) else {
                return nil
            }
            return SincroniaExternalBusyEvent(
                id: dto.id,
                source: dto.source,
                calendarName: dto.calendarName,
                title: dto.title,
                start: s,
                end: e,
                allDay: dto.allDay
            )
        }
        reconstruirEventosExternosCombinados()
    }

    private func cargarCacheGoogleLocal() {
        guard let data = UserDefaults.standard.data(forKey: Keys.googleBusyCache),
              let dtos = try? JSONDecoder().decode([WebExternalCalendarEventDTO].self, from: data) else {
            return
        }
        aplicarEventosGoogleDesdeNube(dtos)
    }

    private func reconstruirEventosExternosCombinados() {
        var result = googleBusyEvents
        for appleEv in appleBusyEvents {
            let duplicatedWithGoogle = googleBusyEvents.contains { g in
                g.allDay == appleEv.allDay &&
                abs(g.start.timeIntervalSince(appleEv.start)) < 60 &&
                abs(g.end.timeIntervalSince(appleEv.end)) < 60 &&
                g.title.caseInsensitiveCompare(appleEv.title) == .orderedSame
            }
            if !duplicatedWithGoogle {
                result.append(appleEv)
            }
        }
        externalBusyEvents = result.sorted { $0.start < $1.start }
    }

    func encontrarTopeExterno(inicio: Date, duracionMinutos: Int) -> SincroniaExternalBusyEvent? {
        externalBusyEvents.first { $0.colisiona(inicio: inicio, duracionMinutos: duracionMinutos) }
    }

    func cargarEstadoCalendarioNube() async {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--demo-v12-calendarios") {
            return
        }
        #endif
        guard let token = SincroniaCloudManager.shared.tokenAcceso else {
            cloudStatus = nil
            googleCalendars = []
            aplicarEventosGoogleDesdeNube([])
            return
        }
        cargandoCloud = true
        defer { cargandoCloud = false }
        do {
            let st: WebCalendarStatusDTO = try await apiRequest(
                path: "/api/v1/web/calendar/status",
                method: "GET",
                token: token
            )
            cloudStatus = st
            ultimoErrorCloud = nil
            aplicarEventosGoogleDesdeNube(st.externalEvents)
            if let syncedPrivacy = SincroniaCalendarPrivacyMode(rawValue: st.privacyMode) {
                privacyMode = syncedPrivacy
            }
            includeBlocks = st.includeBlocks
            if st.googleConnected {
                let cals: WebGoogleCalendarsListResponseDTO? = try? await apiRequest(
                    path: "/api/v1/web/calendar/google/calendars",
                    method: "GET",
                    token: token
                )
                googleCalendars = cals?.items ?? []
            } else {
                googleCalendars = []
            }
        } catch {
            ultimoErrorCloud = error.localizedDescription
        }
    }

    func actualizarPreferenciasEnNube(
        context: ModelContext,
        privacy: SincroniaCalendarPrivacyMode? = nil,
        incluirBloqueos: Bool? = nil,
        feedEnabled: Bool? = nil,
        googleCalendarId: String? = nil,
        googleCalendarName: String? = nil,
        googleTwoWay: Bool? = nil
    ) async {
        if let privacy { privacyMode = privacy }
        if let incluirBloqueos { includeBlocks = incluirBloqueos }
        if appleCalendarEnabled {
            await reconciliarAppleCalendarAhora(context: context)
        }
        guard let token = SincroniaCloudManager.shared.tokenAcceso else { return }
        cargandoCloud = true
        defer { cargandoCloud = false }
        struct Body: Encodable {
            let feedEnabled: Bool?
            let privacyMode: String?
            let includeBlocks: Bool?
            let googleCalendarId: String?
            let googleCalendarName: String?
            let googleTwoWay: Bool?
        }
        do {
            let next: WebCalendarStatusDTO = try await apiRequest(
                path: "/api/v1/web/calendar/settings",
                method: "PUT",
                body: Body(
                    feedEnabled: feedEnabled,
                    privacyMode: privacy?.rawValue,
                    includeBlocks: incluirBloqueos,
                    googleCalendarId: googleCalendarId,
                    googleCalendarName: googleCalendarName,
                    googleTwoWay: googleTwoWay
                ),
                token: token
            )
            cloudStatus = next
            aplicarEventosGoogleDesdeNube(next.externalEvents)
            ultimoErrorCloud = nil
        } catch {
            ultimoErrorCloud = error.localizedDescription
        }
    }

    func conectarGoogleCalendarNativo() async {
        guard let token = SincroniaCloudManager.shared.tokenAcceso else {
            ultimoErrorCloud = "Inicia sesión en Cuenta Sincronía primero para vincular Google Calendar."
            return
        }
        conectandoGoogle = true
        ultimoErrorCloud = nil
        defer { conectandoGoogle = false }

        do {
            struct StartReq: Encodable { let platform: String }
            let startRes: WebGoogleOAuthStartResponseDTO = try await apiRequest(
                path: "/api/v1/web/calendar/google/oauth-start",
                method: "POST",
                body: StartReq(platform: "ios"),
                token: token
            )
            guard let authURL = URL(string: startRes.authUrl) else {
                ultimoErrorCloud = "URL OAuth inválida recibida del servidor."
                return
            }

            let callbackURL: URL = try await withCheckedThrowingContinuation { continuation in
                let provider = SincroniaAuthContextProvider()
                let session = ASWebAuthenticationSession(
                    url: authURL,
                    callbackURLScheme: "sincronia"
                ) { [weak self] url, error in
                    Task { @MainActor [weak self] in
                        self?.activeAuthSession = nil
                        self?.activeAuthProvider = nil
                    }
                    if let error {
                        continuation.resume(throwing: error)
                    } else if let url {
                        continuation.resume(returning: url)
                    } else {
                        continuation.resume(throwing: URLError(.cancelled))
                    }
                }
                session.presentationContextProvider = provider
                session.prefersEphemeralWebBrowserSession = false
                self.activeAuthSession = session
                self.activeAuthProvider = provider
                session.start()
            }

            let comps = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)
            let statusParam = comps?.queryItems?.first(where: { $0.name == "status" })?.value ?? ""
            if statusParam == "google_connected" {
                await cargarEstadoCalendarioNube()
            } else if statusParam == "google_denied" {
                ultimoErrorCloud = "Conexión con Google Calendar cancelada."
            } else {
                ultimoErrorCloud = "No se pudo completar la conexión con Google Calendar."
            }
        } catch let authErr as ASWebAuthenticationSessionError where authErr.code == .canceledLogin {
            // Cancelado por el usuario sin error
        } catch {
            ultimoErrorCloud = error.localizedDescription
        }
    }

    func sincronizarGoogleAhora() async {
        guard let token = SincroniaCloudManager.shared.tokenAcceso else { return }
        cargandoCloud = true
        defer { cargandoCloud = false }
        struct Empty: Encodable {}
        do {
            let res: WebGoogleSyncRouteResponseDTO = try await apiRequest(
                path: "/api/v1/web/calendar/google/sync",
                method: "POST",
                body: Empty(),
                token: token
            )
            cloudStatus = res.status
            aplicarEventosGoogleDesdeNube(res.status.externalEvents)
            ultimoErrorCloud = res.ok ? nil : (res.syncResult.error ?? "No se pudo sincronizar Google Calendar.")
        } catch {
            ultimoErrorCloud = error.localizedDescription
        }
    }

    func desconectarGoogle() async {
        guard let token = SincroniaCloudManager.shared.tokenAcceso else { return }
        cargandoCloud = true
        defer { cargandoCloud = false }
        do {
            let next: WebCalendarStatusDTO = try await apiRequest(
                path: "/api/v1/web/calendar/google",
                method: "DELETE",
                token: token
            )
            cloudStatus = next
            googleCalendars = []
            aplicarEventosGoogleDesdeNube([])
            ultimoErrorCloud = nil
        } catch {
            ultimoErrorCloud = error.localizedDescription
        }
    }

    func regenerarFeedEnNube() async {
        guard let token = SincroniaCloudManager.shared.tokenAcceso else { return }
        cargandoCloud = true
        defer { cargandoCloud = false }
        struct Empty: Encodable {}
        do {
            let next: WebCalendarStatusDTO = try await apiRequest(
                path: "/api/v1/web/calendar/feed/regenerate",
                method: "POST",
                body: Empty(),
                token: token
            )
            cloudStatus = next
            ultimoErrorCloud = nil
        } catch {
            ultimoErrorCloud = error.localizedDescription
        }
    }

    private func apiRequest<Res: Decodable>(path: String, method: String, token: String) async throws -> Res {
        return try await apiRequestInternal(path: path, method: method, body: CalendarAPINoBody?.none, token: token)
    }

    private func apiRequest<Req: Encodable, Res: Decodable>(
        path: String,
        method: String,
        body: Req,
        token: String
    ) async throws -> Res {
        try await apiRequestInternal(path: path, method: method, body: Optional.some(body), token: token)
    }

    private func apiRequestInternal<Req: Encodable, Res: Decodable>(
        path: String,
        method: String,
        body: Req?,
        token: String
    ) async throws -> Res {
        let base = SincroniaWebAPIConfig.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: base + path) else {
            throw SincroniaCloudError.urlInvalida
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if let body {
            request.httpBody = try JSONEncoder().encode(body)
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw SincroniaCloudError.servidor(0, "Respuesta inválida del servidor.")
        }
        guard (200...299).contains(http.statusCode) else {
            let msg = (try? JSONDecoder().decode(CalendarAPIErrorPayload.self, from: data))?.detail ?? "Error HTTP \(http.statusCode)"
            throw SincroniaCloudError.servidor(http.statusCode, msg)
        }
        return try JSONDecoder().decode(Res.self, from: data)
    }
}

// MARK: - Vista de Configuración de Calendarios (Apple Calendar + Google Calendar)
struct SincroniaConfiguracionCalendariosView: View {
    @ObservedObject private var calendarManager = SincroniaCalendarManager.shared
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared
    @Environment(\.modelContext) private var context

    @State private var avisoMensaje = ""
    @State private var mostrarAviso = false
    @State private var mostrarAuthNube = false
    @State private var expandirAdminGoogle = false

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Apple Calendar (iPhone / iCloud)", systemImage: "calendar.badge.checkmark")
                        .font(.subheadline.bold())
                        .foregroundStyle(TemaSalud.primario)

                    Text("Crea un calendario «Sincronía» en tu iPhone o iCloud y sincroniza tus citas y bloqueos.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Toggle(
                    "Sincronizar con Apple Calendar",
                    isOn: Binding(
                        get: { calendarManager.appleCalendarEnabled },
                        set: { activar in
                            if activar {
                                Task {
                                    let ok = await calendarManager.activarAppleCalendar(context: context)
                                    if !ok, let err = calendarManager.ultimoErrorApple {
                                        avisoMensaje = err
                                        mostrarAviso = true
                                    }
                                }
                            } else {
                                calendarManager.desactivarAppleCalendar()
                            }
                        }
                    )
                )

                if calendarManager.appleCalendarEnabled {
                    Toggle("Mostrar eventos de Apple Calendar como Ocupado", isOn: $calendarManager.appleCalendarTwoWay)

                    Button {
                        Task {
                            await calendarManager.reconciliarAppleCalendarAhora(context: context)
                            avisoMensaje = "Apple Calendar actualizado correctamente."
                            mostrarAviso = true
                        }
                    } label: {
                        HStack {
                            Image(systemName: "arrow.triangle.2.circlepath")
                            Text(calendarManager.sincronizandoApple ? "Sincronizando..." : "Sincronizar Apple Calendar ahora")
                        }
                    }
                    .disabled(calendarManager.sincronizandoApple)

                    if let ultima = calendarManager.ultimaSincronizacionApple {
                        Text("Última sincronización Apple: \(ultima.formatted(date: .abbreviated, time: .shortened))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }

                if let errApple = calendarManager.ultimoErrorApple, !errApple.isEmpty {
                    Text(errApple)
                        .font(.caption)
                        .foregroundStyle(TemaSalud.alerta)
                }
            } header: {
                Text("Calendario de Apple")
            }

            Section {
                if !cloudManager.estaAutenticado {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Conecta Cuenta Sincronía para usar Google Calendar y tu enlace de calendario")
                            .font(.subheadline.bold())
                        Text("La sincronización bidireccional con Google Calendar y la suscripción privada a otros calendarios funcionan con tu Cuenta Sincronía.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Button {
                            mostrarAuthNube = true
                        } label: {
                            Label("Iniciar sesión en Cuenta Sincronía", systemImage: "person.crop.circle.badge.plus")
                                .font(.subheadline.bold())
                        }
                    }
                } else if let status = calendarManager.cloudStatus {
                    if status.googleConnected {
                        let necesitaRenovar = esErrorDePermisoGoogle(status.googleLastError)
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(status.googleEmail.isEmpty ? "Sincronización activa" : status.googleEmail)
                                    .font(.subheadline.bold())
                                if !status.googleCalendarName.isEmpty {
                                    Text(status.googleCalendarName)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            SincroniaPillBadge(
                                texto: necesitaRenovar ? "Requiere permiso" : "Conectado",
                                color: necesitaRenovar ? TemaSalud.advertencia : TemaSalud.exito
                            )
                        }

                        if necesitaRenovar {
                            Button("Volver a conectar") {
                                Task { await calendarManager.conectarGoogleCalendarNativo() }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(TemaSalud.advertencia)
                        }

                        DisclosureGroup("Administrar conexión", isExpanded: $expandirAdminGoogle) {
                            let editables = calendarManager.googleCalendars.filter { $0.accessRole == "owner" || $0.accessRole == "writer" }
                            if !editables.isEmpty {
                                Picker(
                                    "Calendario destino",
                                    selection: Binding(
                                        get: { status.googleCalendarId },
                                        set: { nuevoId in
                                            let calName = editables.first(where: { $0.id == nuevoId })?.summary ?? nuevoId
                                            Task {
                                                await calendarManager.actualizarPreferenciasEnNube(
                                                    context: context,
                                                    googleCalendarId: nuevoId,
                                                    googleCalendarName: calName
                                                )
                                            }
                                        }
                                    )
                                ) {
                                    ForEach(editables) { cal in
                                        Text(cal.primary ? "\(cal.summary) (Principal)" : cal.summary).tag(cal.id)
                                    }
                                }
                            }

                            Toggle(
                                "Lectura bidireccional (Google → Ocupado)",
                                isOn: Binding(
                                    get: { status.googleTwoWay },
                                    set: { nuevo in
                                        Task {
                                            await calendarManager.actualizarPreferenciasEnNube(
                                                context: context,
                                                googleTwoWay: nuevo
                                            )
                                        }
                                    }
                                )
                            )

                            Button {
                                Task {
                                    await calendarManager.sincronizarGoogleAhora()
                                    avisoMensaje = calendarManager.ultimoErrorCloud ?? "Google Calendar sincronizado."
                                    mostrarAviso = true
                                }
                            } label: {
                                Label("Sincronizar ahora", systemImage: "arrow.triangle.2.circlepath")
                            }
                            .disabled(calendarManager.cargandoCloud)

                            Button(role: .destructive) {
                                Task { await calendarManager.desconectarGoogle() }
                            } label: {
                                Label("Desconectar Google Calendar", systemImage: "xmark.circle")
                            }
                            .disabled(calendarManager.cargandoCloud)
                        }

                        if !status.googleLastError.isEmpty {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(status.googleLastError)
                                    .font(.caption)
                                    .foregroundStyle(TemaSalud.alerta)
                                if !necesitaRenovar {
                                    Button("Reintentar sincronización") {
                                        Task { await calendarManager.sincronizarGoogleAhora() }
                                    }
                                    .font(.caption.weight(.semibold))
                                }
                            }
                        }
                    } else {
                        Button {
                            Task {
                                await calendarManager.conectarGoogleCalendarNativo()
                                if let err = calendarManager.ultimoErrorCloud, !err.isEmpty {
                                    avisoMensaje = err
                                    mostrarAviso = true
                                }
                            }
                        } label: {
                            HStack {
                                Image(systemName: "link.badge.plus")
                                Text(calendarManager.conectandoGoogle ? "Abriendo Google..." : "Conectar calendario")
                                    .bold()
                            }
                            .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                        }
                        .disabled(calendarManager.conectandoGoogle || calendarManager.cargandoCloud)
                    }
                } else if calendarManager.cargandoCloud {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("Cargando estado de Google Calendar...")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(calendarManager.ultimoErrorCloud ?? "No pudimos consultar el estado de Google Calendar.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Button("Reintentar") {
                            Task { await calendarManager.cargarEstadoCalendarioNube() }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
            } header: {
                Text("Google Calendar")
            }

            if cloudManager.estaAutenticado, let status = calendarManager.cloudStatus {
                Section("Enlace privado para otros calendarios") {
                    Text("Enlace de solo lectura para ver tus horarios de Sincronía en Outlook u otra app sin mostrar tu dirección privada en pantalla.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Toggle(
                        "Mantener enlace privado activo",
                        isOn: Binding(
                            get: { status.feedEnabled },
                            set: { nuevo in
                                Task {
                                    await calendarManager.actualizarPreferenciasEnNube(
                                        context: context,
                                        feedEnabled: nuevo
                                    )
                                }
                            }
                        )
                    )

                    if status.feedEnabled, let webcalUrl = URL(string: status.feedUrlWebcal) {
                        Link(destination: webcalUrl) {
                            Label("Suscribirse en Calendario de Apple", systemImage: "calendar.badge.plus")
                        }
                        Button {
                            UIPasteboard.general.string = status.feedUrlHttps
                            avisoMensaje = "Enlace privado de calendario copiado al portapapeles."
                            mostrarAviso = true
                        } label: {
                            Label("Copiar enlace privado", systemImage: "doc.on.doc")
                        }
                        Button {
                            Task {
                                await calendarManager.regenerarFeedEnNube()
                                avisoMensaje = "Enlace privado regenerado."
                                mostrarAviso = true
                            }
                        } label: {
                            Label("Regenerar enlace privado", systemImage: "arrow.clockwise")
                        }
                    }
                }
            }

            Section {
                Picker(
                    "¿Qué mostrar en otros calendarios?",
                    selection: Binding(
                        get: { calendarManager.privacyMode },
                        set: { modo in
                            Task {
                                await calendarManager.actualizarPreferenciasEnNube(context: context, privacy: modo)
                            }
                        }
                    )
                ) {
                    ForEach(SincroniaCalendarPrivacyMode.allCases) { modo in
                        Text(modo.titulo).tag(modo)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Vista previa en tu calendario externo:")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(vistaPreviaPrivacidad(calendarManager.privacyMode))
                        .font(.caption.monospaced())
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(calendarManager.privacyMode.descripcionCorta)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)

                Toggle(
                    "Incluir bloqueos horarios en otros calendarios",
                    isOn: Binding(
                        get: { calendarManager.includeBlocks },
                        set: { nuevo in
                            Task {
                                await calendarManager.actualizarPreferenciasEnNube(context: context, incluirBloqueos: nuevo)
                            }
                        }
                    )
                )
            } header: {
                Text("Privacidad y contenido")
            } footer: {
                Text("Aplica a Apple Calendar, Google Calendar y tu enlace privado para eventos creados o actualizados tras este cambio; los eventos ya sincronizados no cambian automáticamente hasta su próxima actualización.")
            }

            if !calendarManager.externalBusyEvents.isEmpty {
                Section("Bloques ocupados detectados (\(calendarManager.externalBusyEvents.count))") {
                    Text("Estos eventos de Apple Calendar y/o Google Calendar se muestran en tu agenda para ayudarte a evitar topes de horario.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Calendarios")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if cloudManager.estaAutenticado {
                await calendarManager.cargarEstadoCalendarioNube()
            }
        }
        .sheet(isPresented: $mostrarAuthNube) {
            SincroniaCuentaAuthSheetView {
                Task { await calendarManager.cargarEstadoCalendarioNube() }
            }
        }
        .alert("Calendarios", isPresented: $mostrarAviso) {
            Button("Entendido", role: .cancel) {}
        } message: {
            Text(avisoMensaje)
        }
    }

    private func esErrorDePermisoGoogle(_ msg: String) -> Bool {
        let low = msg.lowercased()
        return low.contains("permiso") || low.contains("revoked") || low.contains("token") || low.contains("expired") || low.contains("401") || low.contains("reconect")
    }

    private func vistaPreviaPrivacidad(_ modo: SincroniaCalendarPrivacyMode) -> String {
        SincroniaCalendarManager.formatearResumenEvento(
            nombrePaciente: "Andrea Pérez",
            modalidad: .presencial,
            linkReunion: "",
            direccionConsulta: "",
            privacidad: modo
        ).title
    }
}

#if DEBUG
extension SincroniaCalendarManager {
    func aplicarEstadoDemoCalendariosV12() {
        appleCalendarEnabled = true
        appleCalendarTwoWay = true
        tienePermisoApple = true
        includeBlocks = true
        privacyMode = .initials
        nombreCalendarioApple = "Sincronía"
        ultimaSincronizacionApple = Date()
        ultimoErrorApple = nil
        ultimoErrorCloud = nil

        let cal = Calendar.current
        let hoy = cal.startOfDay(for: Date())
        func hora(_ h: Int, _ m: Int) -> Date {
            cal.date(bySettingHour: h, minute: m, second: 0, of: hoy) ?? hoy
        }

        let fmt = ISO8601DateFormatter()
        fmt.formatOptions = [.withInternetDateTime]
        fmt.timeZone = TimeZone.current

        let gStart = hora(12, 15)
        let gEnd = hora(13, 0)
        let aStart = hora(16, 15)
        let aEnd = hora(17, 0)

        let extDtos = [
            WebExternalCalendarEventDTO(
                id: "demo-g1",
                externalId: "demo-g1",
                source: "google",
                calendarId: "primary",
                calendarName: "Consulta & Trabajo",
                title: "Reunión Equipo Clínico",
                start: fmt.string(from: gStart),
                end: fmt.string(from: gEnd),
                allDay: false
            ),
            WebExternalCalendarEventDTO(
                id: "demo-a1",
                externalId: "demo-a1",
                source: "apple",
                calendarId: "personal",
                calendarName: "Personal",
                title: "Supervisión Clínica Externa",
                start: fmt.string(from: aStart),
                end: fmt.string(from: aEnd),
                allDay: false
            ),
        ]

        cloudStatus = WebCalendarStatusDTO(
            feedEnabled: true,
            feedUrlHttps: "https://appsincronia.cl/api/v1/web/calendar/feed/demo-link.ics",
            feedUrlWebcal: "webcal://appsincronia.cl/api/v1/web/calendar/feed/demo-link.ics",
            privacyMode: SincroniaCalendarPrivacyMode.initials.rawValue,
            includeBlocks: true,
            googleCalendarConfigured: true,
            googleConnected: true,
            googleEmail: "camila.valenzuela@consulta360.cl",
            googleCalendarId: "sincronia",
            googleCalendarName: "Sincronía",
            googleTwoWay: true,
            googleBusyCalendarIds: ["primary"],
            googleLastSyncedAt: Date().timeIntervalSince1970,
            googleLastError: "",
            externalEvents: extDtos,
            externalBusyCount: extDtos.count
        )
        googleCalendars = [
            WebGoogleCalendarOptionDTO(
                id: "sincronia",
                summary: "Sincronía",
                primary: false,
                accessRole: "owner",
                selected: true,
                backgroundColor: "#8525DE"
            ),
            WebGoogleCalendarOptionDTO(
                id: "primary",
                summary: "camila.valenzuela@consulta360.cl",
                primary: true,
                accessRole: "owner",
                selected: true,
                backgroundColor: "#4285F4"
            ),
        ]
        appleBusyEvents = [
            SincroniaExternalBusyEvent(
                id: "demo-a1",
                source: "apple",
                calendarName: "Personal",
                title: "Supervisión Clínica Externa",
                start: aStart,
                end: aEnd,
                allDay: false
            )
        ]
        googleBusyEvents = [
            SincroniaExternalBusyEvent(
                id: "demo-g1",
                source: "google",
                calendarName: "Consulta & Trabajo",
                title: "Reunión Equipo Clínico",
                start: gStart,
                end: gEnd,
                allDay: false
            )
        ]
        externalBusyEvents = (googleBusyEvents + appleBusyEvents).sorted { $0.start < $1.start }
    }
}
#endif
