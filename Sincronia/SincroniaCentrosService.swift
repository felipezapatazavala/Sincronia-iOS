import Foundation
import SwiftUI

// MARK: - DTOs Sincronía Centros (Paridad 1:1 con /api/v1/centers/*)

struct CenterPlanDTO: Codable, Identifiable, Sendable {
    let id: String
    let titulo: String
    let max_professionals: Int
    let precio_mensual_clp: Int
    let precio_lanzamiento_clp: Int
    let precio_anual_clp: Int
    let precio_anual_lanzamiento_clp: Int
    let extra_professional_clp: Int
    let badge: String
    let descripcion: String
}

struct CenterMembershipDTO: Codable, Identifiable, Sendable {
    let id: String
    let centerId: String
    let userId: String?
    let email: String
    let fullName: String
    let role: String
    let isOwner: Bool
    let status: String
    let specialty: String
    let colorHex: String
    let defaultBillingMode: String
    let commissionType: String
    let commissionValue: Double
}

struct CenterRoomDTO: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let centerId: String
    let name: String
    let location: String
    let description: String
    let tags: [String]
    let bufferMinutes: Int
    let colorHex: String
    let active: Bool
    let sortOrder: Int
}

struct CenterSummaryDTO: Codable, Identifiable, Sendable {
    let id: String
    let name: String
    let slug: String
    let rutCentro: String
    let razonSocial: String
    let billingMode: String
    let address: String
    let phone: String
    let email: String
    let timezone: String
    let planTier: String
    let planStatus: String
    let maxProfessionals: Int
    let myMembership: CenterMembershipDTO?
}

struct CenterDetailDTO: Codable, Identifiable, Sendable {
    let id: String
    let name: String
    let slug: String
    let rutCentro: String
    let razonSocial: String
    let billingMode: String
    let address: String
    let phone: String
    let email: String
    let timezone: String
    let planTier: String
    let planStatus: String
    let maxProfessionals: Int
    let myMembership: CenterMembershipDTO?
    let rooms: [CenterRoomDTO]
    let members: [CenterMembershipDTO]
}

struct CenterInvitationDTO: Codable, Identifiable, Sendable {
    var id: String { membershipId }
    let membershipId: String
    let centerId: String
    let centerName: String
    let centerSlug: String
    let role: String
    let invitedAt: Double
}

struct CenterRoomBlockDTO: Codable, Identifiable, Sendable {
    let id: String
    let centerId: String
    let roomId: String
    let startsAt: String
    let endsAt: String
    let motivo: String
    let nota: String
}

struct CenterPatientDTO: Codable, Identifiable, Sendable {
    let id: String
    let centerId: String
    let nombre: String
    let rut: String
    let telefono: String
    let correo: String
    let valorSesion: Int
    let modalidad: String
    let esActivo: Bool
    let professionalIds: [String]
    let sharedAcrossProfessionals: Bool
    let linkedExisting: Bool?
}

struct CenterAppointmentDTO: Codable, Identifiable, Sendable {
    let id: String
    let centerId: String
    let professionalUserId: String
    let professionalName: String
    let professionalColor: String
    let patientId: String?
    let nombrePaciente: String
    let roomId: String?
    let roomName: String
    let startsAt: String
    let endsAt: String
    let duracion: Int
    let modalidad: String
    let estado: String
    let notas: String
    let masked: Bool
}

struct CenterPaymentDTO: Codable, Identifiable, Sendable {
    let id: String
    let centerId: String
    let professionalUserId: String
    let patientId: String
    let nombrePaciente: String
    let appointmentId: String?
    let fecha: String
    let monto: Int
    let medio: String
    let observacion: String
    let collectedBy: String
    let issuerMode: String
    let issuerRut: String
    let tipoDocumento: String
    let boletaEmitida: Bool
    let retencionSii: Int
    let montoBruto: Int
    let centerFeeAmount: Int
    let professionalNetAmount: Int
}

struct CenterDashboardDTO: Codable, Sendable {
    struct Summary: Codable, Sendable {
        let totalAppointments: Int
        let cancelledAppointments: Int
        let presencialAppointments: Int
        let onlineAppointments: Int
        let totalRevenue: Int
        let totalCenterFee: Int
        let revenueByIssuer: [String: Int]
        let revenueByDocumentType: [String: Int]
        let activeRooms: Int
        let activeMembers: Int
    }
    struct RoomUsage: Codable, Identifiable, Sendable {
        var id: String { roomId }
        let roomId: String
        let roomName: String
        let appointments: Int
        let minutesUsed: Int
    }
    let scope: String
    let summary: Summary
    let roomsUsage: [RoomUsage]
}

// MARK: - Error Tipado (incluye sugerencias de boxes libres en 409 Conflict)

struct SincroniaCentrosAPIError: LocalizedError, Sendable {
    let status: Int
    let detail: String
    let code: String?
    let alternatives: [CenterRoomDTO]

    var errorDescription: String? { detail }
}

private struct CenterErrorEnvelope: Decodable {
    let detail: String?
    let code: String?
    let alternatives: [CenterRoomDTO]?
}

// MARK: - Store Observable Principal (Paridad Web + iOS)

@MainActor
final class SincroniaCentrosStore: ObservableObject {
    static let shared = SincroniaCentrosStore()

    @Published var cargandoLista = false
    @Published var cargandoCentro = false
    @Published var planes: [CenterPlanDTO] = []
    @Published var centros: [CenterSummaryDTO] = []
    @Published var invitaciones: [CenterInvitationDTO] = []
    @Published var centroSeleccionadoID: String = ""

    @Published var detalle: CenterDetailDTO?
    @Published var citas: [CenterAppointmentDTO] = []
    @Published var bloqueos: [CenterRoomBlockDTO] = []
    @Published var pacientes: [CenterPatientDTO] = []
    @Published var pagos: [CenterPaymentDTO] = []
    @Published var dashboard: CenterDashboardDTO?
    @Published var mensajeEstado: String?

    private let isoFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        f.timeZone = TimeZone(secondsFromGMT: 0)
        return f
    }()

    private init() {}

    var esAdministrador: Bool {
        detalle?.myMembership?.role == "administrador"
    }

    func formatearISO(_ fecha: Date) -> String {
        isoFormatter.string(from: fecha)
    }

    func parsearISO(_ raw: String) -> Date? {
        if let d = isoFormatter.date(from: raw) { return d }
        let frac = ISO8601DateFormatter()
        frac.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return frac.date(from: raw)
    }

    private func request<T: Decodable>(
        path: String,
        method: String = "GET",
        body: [String: Any]? = nil,
        requireAuth: Bool = true
    ) async throws -> T {
        guard let url = URL(string: "\(SincroniaWebAPIConfig.baseURL)\(path)") else {
            throw SincroniaCentrosAPIError(status: 0, detail: "URL de servidor inválida.", code: nil, alternatives: [])
        }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if requireAuth {
            guard let token = SincroniaCloudManager.shared.tokenAcceso, !token.isEmpty else {
                throw SincroniaCentrosAPIError(
                    status: 401,
                    detail: "Inicia sesión en tu cuenta Sincronía (en Mi consulta) para usar Sincronía Centros.",
                    code: "unauthenticated",
                    alternatives: []
                )
            }
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else {
            throw SincroniaCentrosAPIError(status: 0, detail: "Sin respuesta del servidor.", code: nil, alternatives: [])
        }
        if !(200..<300).contains(http.statusCode) {
            let env = try? JSONDecoder().decode(CenterErrorEnvelope.self, from: data)
            throw SincroniaCentrosAPIError(
                status: http.statusCode,
                detail: env?.detail ?? "Error HTTP \(http.statusCode)",
                code: env?.code,
                alternatives: env?.alternatives ?? []
            )
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    func cargarLista() async {
        cargandoLista = true
        defer { cargandoLista = false }
        struct PlansResp: Decodable { let plans: [CenterPlanDTO] }
        struct MineResp: Decodable { let centers: [CenterSummaryDTO]; let invitations: [CenterInvitationDTO] }
        do {
            let pResp: PlansResp = try await request(path: "/api/v1/centers/plans", requireAuth: false)
            self.planes = pResp.plans
            if SincroniaCloudManager.shared.tokenAcceso != nil {
                let mResp: MineResp = try await request(path: "/api/v1/centers")
                self.centros = mResp.centers
                self.invitaciones = mResp.invitations
                if centroSeleccionadoID.isEmpty || !mResp.centers.contains(where: { $0.id == centroSeleccionadoID }) {
                    centroSeleccionadoID = mResp.centers.first?.id ?? ""
                }
            }
        } catch {
            mensajeEstado = error.localizedDescription
        }
    }

    func cargarCentro(fecha: Date) async {
        guard !centroSeleccionadoID.isEmpty else {
            detalle = nil
            return
        }
        cargandoCentro = true
        defer { cargandoCentro = false }

        let cal = Calendar.current
        let inicioDia = cal.startOfDay(for: fecha)
        let finDia = cal.date(byAdding: .day, value: 1, to: inicioDia) ?? fecha.addingTimeInterval(86400)
        let fromQ = formatearISO(inicioDia).addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let toQ = formatearISO(finDia).addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let cid = centroSeleccionadoID

        struct DetailResp: Decodable { let center: CenterDetailDTO }
        struct ApptsResp: Decodable { let appointments: [CenterAppointmentDTO] }
        struct BlocksResp: Decodable { let blocks: [CenterRoomBlockDTO] }
        struct PatsResp: Decodable { let patients: [CenterPatientDTO] }
        struct PaysResp: Decodable { let payments: [CenterPaymentDTO] }

        do {
            async let d: DetailResp = request(path: "/api/v1/centers/\(cid)")
            async let a: ApptsResp = request(path: "/api/v1/centers/\(cid)/appointments?from=\(fromQ)&to=\(toQ)")
            async let b: BlocksResp = request(path: "/api/v1/centers/\(cid)/room-blocks?from=\(fromQ)&to=\(toQ)")
            async let p: PatsResp = request(path: "/api/v1/centers/\(cid)/patients")
            async let py: PaysResp = request(path: "/api/v1/centers/\(cid)/payments")
            async let dash: CenterDashboardDTO = request(path: "/api/v1/centers/\(cid)/dashboard")

            self.detalle = try await d.center
            self.citas = try await a.appointments
            self.bloqueos = try await b.blocks
            self.pacientes = try await p.patients
            self.pagos = try await py.payments
            self.dashboard = try await dash
        } catch {
            mensajeEstado = error.localizedDescription
        }
    }

    func crearCentro(
        nombre: String,
        rut: String,
        razonSocial: String,
        billingMode: String,
        planTier: String,
        boxesNombres: [String]
    ) async throws {
        struct Resp: Decodable { let center: CenterDetailDTO }
        let roomsPayload = boxesNombres.map { ["name": $0, "bufferMinutes": 10] as [String: Any] }
        let resp: Resp = try await request(
            path: "/api/v1/centers",
            method: "POST",
            body: [
                "name": nombre,
                "rutCentro": rut,
                "razonSocial": razonSocial,
                "billingMode": billingMode,
                "planTier": planTier,
                "initialRooms": roomsPayload
            ]
        )
        await cargarLista()
        centroSeleccionadoID = resp.center.id
    }

    func aceptarInvitacion(centerId: String) async throws {
        struct Resp: Decodable { let center: CenterSummaryDTO }
        let resp: Resp = try await request(path: "/api/v1/centers/\(centerId)/accept-invite", method: "POST")
        await cargarLista()
        centroSeleccionadoID = resp.center.id
    }

    func obtenerBoxesDisponibles(inicio: Date, fin: Date) async -> [CenterRoomDTO] {
        guard !centroSeleccionadoID.isEmpty else { return [] }
        let s = formatearISO(inicio).addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let e = formatearISO(fin).addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        struct Resp: Decodable { let rooms: [CenterRoomDTO] }
        do {
            let res: Resp = try await request(path: "/api/v1/centers/\(centroSeleccionadoID)/rooms/available?start=\(s)&end=\(e)")
            return res.rooms
        } catch {
            return []
        }
    }

    func crearCita(
        patientId: String,
        professionalUserId: String?,
        roomId: String?,
        inicio: Date,
        duracion: Int,
        modalidad: String,
        notas: String
    ) async throws {
        struct Resp: Decodable { let appointment: CenterAppointmentDTO }
        var body: [String: Any] = [
            "patientId": patientId,
            "startsAt": formatearISO(inicio),
            "duracion": duracion,
            "modalidad": modalidad,
            "notas": notas
        ]
        if let professionalUserId, !professionalUserId.isEmpty { body["professionalUserId"] = professionalUserId }
        if let roomId, !roomId.isEmpty, modalidad == "Presencial" { body["roomId"] = roomId }
        let _: Resp = try await request(path: "/api/v1/centers/\(centroSeleccionadoID)/appointments", method: "POST", body: body)
    }

    func cambiarEstadoCita(appointmentId: String, estado: String) async throws {
        struct Resp: Decodable { let appointment: CenterAppointmentDTO }
        let _: Resp = try await request(
            path: "/api/v1/centers/\(centroSeleccionadoID)/appointments/\(appointmentId)",
            method: "PATCH",
            body: ["estado": estado]
        )
    }

    func crearBloqueoBox(roomId: String, inicio: Date, fin: Date, motivo: String) async throws {
        struct Resp: Decodable { let block: CenterRoomBlockDTO }
        let _: Resp = try await request(
            path: "/api/v1/centers/\(centroSeleccionadoID)/room-blocks",
            method: "POST",
            body: [
                "roomId": roomId,
                "startsAt": formatearISO(inicio),
                "endsAt": formatearISO(fin),
                "motivo": motivo
            ]
        )
    }

    func crearPaciente(nombre: String, rut: String, telefono: String, correo: String, valorSesion: Int) async throws -> CenterPatientDTO {
        struct Resp: Decodable { let patient: CenterPatientDTO }
        let resp: Resp = try await request(
            path: "/api/v1/centers/\(centroSeleccionadoID)/patients",
            method: "POST",
            body: [
                "nombre": nombre,
                "rut": rut,
                "telefono": telefono,
                "correo": correo,
                "valorSesion": valorSesion
            ]
        )
        return resp.patient
    }

    func crearPago(
        patientId: String,
        professionalUserId: String?,
        monto: Int,
        medio: String,
        collectedBy: String,
        issuerMode: String,
        tipoDocumento: String
    ) async throws {
        struct Resp: Decodable { let payment: CenterPaymentDTO }
        var body: [String: Any] = [
            "patientId": patientId,
            "monto": monto,
            "medio": medio,
            "collectedBy": collectedBy,
            "issuerMode": issuerMode,
            "tipoDocumento": tipoDocumento
        ]
        if let professionalUserId, !professionalUserId.isEmpty { body["professionalUserId"] = professionalUserId }
        let _: Resp = try await request(path: "/api/v1/centers/\(centroSeleccionadoID)/payments", method: "POST", body: body)
    }

    func crearBox(nombre: String, tags: [String], bufferMinutes: Int) async throws {
        struct Resp: Decodable { let room: CenterRoomDTO }
        let _: Resp = try await request(
            path: "/api/v1/centers/\(centroSeleccionadoID)/rooms",
            method: "POST",
            body: ["name": nombre, "tags": tags, "bufferMinutes": bufferMinutes]
        )
    }

    func eliminarBox(roomId: String) async throws {
        struct Resp: Decodable { let deleted: Bool }
        let _: Resp = try await request(path: "/api/v1/centers/\(centroSeleccionadoID)/rooms/\(roomId)", method: "DELETE")
    }

    func invitarMiembro(
        email: String,
        nombre: String,
        role: String,
        especialidad: String,
        billingMode: String,
        commissionType: String,
        commissionValue: Double
    ) async throws {
        struct Resp: Decodable { let member: CenterMembershipDTO }
        let _: Resp = try await request(
            path: "/api/v1/centers/\(centroSeleccionadoID)/members/invite",
            method: "POST",
            body: [
                "email": email,
                "fullName": nombre,
                "role": role,
                "specialty": especialidad,
                "defaultBillingMode": billingMode,
                "commissionType": commissionType,
                "commissionValue": commissionValue
            ]
        )
    }

    func emitirPagoSII(paymentId: String, claveSii: String, glosa: String) async throws -> String {
        struct SIIPayload: Decodable { let ok: Bool; let mensaje: String; let folio: Int? }
        struct Resp: Decodable { let sii: SIIPayload }
        let res: Resp = try await request(
            path: "/api/v1/centers/\(centroSeleccionadoID)/payments/\(paymentId)/emitir-sii",
            method: "POST",
            body: [
                "claveSii": claveSii,
                "glosa": glosa,
                "enviarCorreo": true,
                "modoBorrador": false
            ]
        )
        if res.sii.ok, let folio = res.sii.folio {
            return "Boleta emitida en el SII (Folio \(folio))."
        }
        return res.sii.mensaje
    }

    func actualizarReservasPublicas(habilitado: Bool) async throws {
        struct Settings: Decodable { let enabled: Bool }
        struct Resp: Decodable { let settings: Settings }
        let _: Resp = try await request(
            path: "/api/v1/centers/\(centroSeleccionadoID)/booking-settings",
            method: "PATCH",
            body: ["enabled": habilitado]
        )
    }
}
