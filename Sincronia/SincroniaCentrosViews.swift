import SwiftUI

// MARK: - Sincronía Centros Workspace (Paridad completa iOS)

enum CentrosSubtab: String, CaseIterable, Identifiable {
    case agenda = "Agenda"
    case pacientes = "Pacientes"
    case finanzas = "Finanzas"
    case resumen = "Resumen"
    case gestion = "Gestión"

    var id: String { rawValue }
}

struct SincroniaCentrosWorkspaceView: View {
    @ObservedObject private var store = SincroniaCentrosStore.shared
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared

    @State private var subtab: CentrosSubtab = .agenda
    @State private var vistaPorBox = true
    @State private var fechaSeleccionada = Date()

    @State private var mostrarCrearCentro = false
    @State private var mostrarNuevaCita = false
    @State private var mostrarNuevoPaciente = false
    @State private var mostrarNuevoPago = false
    @State private var mostrarNuevoBox = false
    @State private var mostrarInvitar = false
    @State private var pagoParaEmitir: CenterPaymentDTO?
    @State private var busquedaPaciente = ""

    private var tabsVisibles: [CentrosSubtab] {
        store.esAdministrador ? CentrosSubtab.allCases : [.agenda, .pacientes, .finanzas, .resumen]
    }

    var body: some View {
        NavigationStack {
            Group {
                if !cloudManager.estaAutenticado {
                    VStack(spacing: 14) {
                        Image(systemName: "building.2.crop.circle")
                            .font(.system(size: 52))
                            .foregroundStyle(TemaSalud.primario)
                        Text("Sincronía Centros")
                            .font(.title3.bold())
                        Text("Inicia sesión con tu cuenta Sincronía (en Mi consulta) para crear tu centro, aceptar invitaciones y sincronizar boxes sin topes.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        VStack(spacing: 14) {
                            encabezadoCentros

                            if !store.invitaciones.isEmpty {
                                tarjetaInvitaciones
                            }

                            if let detail = store.detalle {
                                Picker("Sección", selection: $subtab) {
                                    ForEach(tabsVisibles) { t in
                                        Text(t.rawValue).tag(t)
                                    }
                                }
                                .pickerStyle(.segmented)

                                switch subtab {
                                case .agenda:
                                    seccionAgenda(detail: detail)
                                case .pacientes:
                                    seccionPacientes
                                case .finanzas:
                                    seccionFinanzas
                                case .resumen:
                                    seccionResumen
                                case .gestion:
                                    if store.esAdministrador {
                                        seccionGestion(detail: detail)
                                    }
                                }
                            } else if !store.cargandoLista {
                                VStack(spacing: 12) {
                                    Text("Aún no perteneces a ningún centro.")
                                        .font(.headline)
                                    Text("Crea tu centro con boxes flexibles o acepta una invitación de tu Administrador.")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                        .multilineTextAlignment(.center)
                                    Button("Crear mi centro") {
                                        mostrarCrearCentro = true
                                    }
                                    .buttonStyle(.borderedProminent)
                                }
                                .padding(20)
                                .frame(maxWidth: .infinity)
                                .background(Color(.secondarySystemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .navigationTitle("Sincronía Centros")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if cloudManager.estaAutenticado {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            mostrarCrearCentro = true
                        } label: {
                            Image(systemName: "plus.circle.fill")
                        }
                    }
                }
            }
            .task {
                await store.cargarLista()
                if !store.centroSeleccionadoID.isEmpty {
                    await store.cargarCentro(fecha: fechaSeleccionada)
                }
            }
            .onChange(of: store.centroSeleccionadoID) { _, _ in
                Task { await store.cargarCentro(fecha: fechaSeleccionada) }
            }
            .onChange(of: fechaSeleccionada) { _, nueva in
                Task { await store.cargarCentro(fecha: nueva) }
            }
            .sheet(isPresented: $mostrarCrearCentro) {
                CrearCentroSheet {
                    Task { await store.cargarCentro(fecha: fechaSeleccionada) }
                }
            }
            .sheet(isPresented: $mostrarNuevaCita) {
                if let detail = store.detalle {
                    NuevaCitaCentroSheet(detail: detail, fechaBase: fechaSeleccionada) {
                        Task { await store.cargarCentro(fecha: fechaSeleccionada) }
                    }
                }
            }
            .sheet(isPresented: $mostrarNuevoPaciente) {
                NuevoPacienteCentroSheet {
                    Task { await store.cargarCentro(fecha: fechaSeleccionada) }
                }
            }
            .sheet(isPresented: $mostrarNuevoPago) {
                if let detail = store.detalle {
                    NuevoPagoCentroSheet(detail: detail) {
                        Task { await store.cargarCentro(fecha: fechaSeleccionada) }
                    }
                }
            }
            .sheet(isPresented: $mostrarNuevoBox) {
                NuevoBoxSheet {
                    Task { await store.cargarCentro(fecha: fechaSeleccionada) }
                }
            }
            .sheet(isPresented: $mostrarInvitar) {
                InvitarMiembroSheet {
                    Task { await store.cargarCentro(fecha: fechaSeleccionada) }
                }
            }
            .sheet(item: $pagoParaEmitir) { pago in
                EmitirSIICentroSheet(pago: pago) {
                    Task { await store.cargarCentro(fecha: fechaSeleccionada) }
                }
            }
            .alert("Aviso", isPresented: Binding(
                get: { store.mensajeEstado != nil },
                set: { if !$0 { store.mensajeEstado = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(store.mensajeEstado ?? "")
            }
        }
    }

    private var encabezadoCentros: some View {
        HStack {
            if !store.centros.isEmpty {
                Picker("Centro", selection: $store.centroSeleccionadoID) {
                    ForEach(store.centros) { c in
                        Text("\(c.name) (\(c.myMembership?.role == "administrador" ? "Admin" : "Prof."))")
                            .tag(c.id)
                    }
                }
                .pickerStyle(.menu)
            } else {
                Text("Sin centros activos").foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                Task {
                    await store.cargarLista()
                    await store.cargarCentro(fecha: fechaSeleccionada)
                }
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.bordered)
        }
        .padding(12)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var tarjetaInvitaciones: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Invitaciones pendientes")
                .font(.headline)
            ForEach(store.invitaciones) { inv in
                HStack {
                    VStack(alignment: .leading) {
                        Text(inv.centerName).font(.subheadline.bold())
                        Text("Rol: \(inv.role)").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Aceptar") {
                        Task {
                            do {
                                try await store.aceptarInvitacion(centerId: inv.centerId)
                                await store.cargarCentro(fecha: fechaSeleccionada)
                            } catch {
                                store.mensajeEstado = error.localizedDescription
                            }
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
            }
        }
        .padding(14)
        .background(TemaSalud.primario.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Agenda de Boxes
    private func seccionAgenda(detail: CenterDetailDTO) -> some View {
        VStack(spacing: 12) {
            HStack {
                DatePicker("", selection: $fechaSeleccionada, displayedComponents: .date)
                    .labelsHidden()
                Spacer()
                Picker("Vista", selection: $vistaPorBox) {
                    Text("Por Box").tag(true)
                    Text("Profesional").tag(false)
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 190)
            }

            HStack {
                Button {
                    mostrarNuevaCita = true
                } label: {
                    Label("Nueva cita", systemImage: "plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }

            if vistaPorBox {
                ForEach(detail.rooms) { room in
                    let citasBox = store.citas.filter { $0.roomId == room.id }
                    let bloqueosBox = store.bloqueos.filter { $0.roomId == room.id }
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(room.name).font(.headline)
                            if room.bufferMinutes > 0 {
                                Text("+\(room.bufferMinutes)m aseo")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(citasBox.count) cita(s)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        ForEach(bloqueosBox) { blk in
                            HStack {
                                Image(systemName: "lock.fill").foregroundStyle(.orange)
                                Text("\(horaTexto(blk.startsAt))–\(horaTexto(blk.endsAt)) · \(blk.motivo)")
                                    .font(.caption)
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.orange.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }

                        if citasBox.isEmpty && bloqueosBox.isEmpty {
                            Text("Libre todo el día")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(citasBox) { cita in
                                filaCita(cita)
                            }
                        }
                    }
                    .padding(12)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            } else {
                ForEach(detail.members.filter { $0.status == "active" && $0.userId != nil }) { mem in
                    let citasProf = store.citas.filter { $0.professionalUserId == mem.userId }
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(mem.fullName).font(.headline)
                            Spacer()
                            Text("\(citasProf.count) cita(s)").font(.caption).foregroundStyle(.secondary)
                        }
                        if citasProf.isEmpty {
                            Text("Sin citas hoy").font(.caption).foregroundStyle(.secondary)
                        } else {
                            ForEach(citasProf) { cita in
                                filaCita(cita)
                            }
                        }
                    }
                    .padding(12)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
        }
    }

    private func filaCita(_ cita: CenterAppointmentDTO) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("\(horaTexto(cita.startsAt))–\(horaTexto(cita.endsAt))")
                    .font(.caption.bold())
                Text(cita.nombrePaciente)
                    .font(.subheadline.bold())
                Spacer()
                Text(cita.estado)
                    .font(.caption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(TemaSalud.primario.opacity(0.14))
                    .clipShape(Capsule())
            }
            Text("\(cita.professionalName) · \(cita.roomName.isEmpty ? "Online" : cita.roomName)")
                .font(.caption)
                .foregroundStyle(.secondary)
            if !cita.masked && cita.estado != "Cancelada" {
                HStack(spacing: 10) {
                    Button("Realizada") {
                        Task {
                            try? await store.cambiarEstadoCita(appointmentId: cita.id, estado: "Realizada")
                            await store.cargarCentro(fecha: fechaSeleccionada)
                        }
                    }
                    .font(.caption)
                    Button("Cancelar", role: .destructive) {
                        Task {
                            try? await store.cambiarEstadoCita(appointmentId: cita.id, estado: "Cancelada")
                            await store.cargarCentro(fecha: fechaSeleccionada)
                        }
                    }
                    .font(.caption)
                }
                .padding(.top, 2)
            }
        }
        .padding(10)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - Pacientes Compartidos
    private var seccionPacientes: some View {
        VStack(spacing: 10) {
            HStack {
                TextField("Buscar por nombre o RUT...", text: $busquedaPaciente)
                    .textFieldStyle(.roundedBorder)
                Button {
                    mostrarNuevoPaciente = true
                } label: {
                    Image(systemName: "person.badge.plus")
                }
                .buttonStyle(.borderedProminent)
            }

            let filtrados = store.pacientes.filter { p in
                let q = busquedaPaciente.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                if q.isEmpty { return true }
                return p.nombre.lowercased().contains(q) || p.rut.lowercased().contains(q)
            }

            ForEach(filtrados) { p in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(p.nombre).font(.subheadline.bold())
                        Text("\(p.rut.isEmpty ? "Sin RUT" : p.rut) · $\(p.valorSesion.formatted())")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if p.sharedAcrossProfessionals {
                        Text("Compartido (\(p.professionalIds.count))")
                            .font(.caption2.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(TemaSalud.primario.opacity(0.15))
                            .clipShape(Capsule())
                    }
                }
                .padding(12)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    // MARK: - Finanzas Híbridas
    private var seccionFinanzas: some View {
        VStack(spacing: 10) {
            Button {
                mostrarNuevoPago = true
            } label: {
                Label("Registrar pago híbrido", systemImage: "plus.circle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)

            ForEach(store.pagos) { p in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(p.nombrePaciente).font(.subheadline.bold())
                        Text("Emite: \(p.issuerMode == "center" ? "Centro" : "Profesional") (\(p.tipoDocumento))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("$\(p.monto.formatted())").font(.subheadline.bold())
                        Text("Comisión: $\(p.centerFeeAmount.formatted())")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        if p.boletaEmitida {
                            Text("Emitida SII")
                                .font(.caption2.bold())
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.green.opacity(0.15))
                                .clipShape(Capsule())
                        } else {
                            Button("Emitir SII") {
                                pagoParaEmitir = p
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                        }
                    }
                }
                .padding(12)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    // MARK: - Resumen
    private var seccionResumen: some View {
        VStack(spacing: 12) {
            if let dash = store.dashboard {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    kpiCard(titulo: "Recaudación", valor: "$\(dash.summary.totalRevenue.formatted())")
                    kpiCard(titulo: "Comisión centro", valor: "$\(dash.summary.totalCenterFee.formatted())")
                    kpiCard(titulo: "Citas activas", valor: "\(dash.summary.totalAppointments)")
                    kpiCard(titulo: "Boxes activos", valor: "\(dash.summary.activeRooms)")
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Uso por Box").font(.headline)
                    ForEach(dash.roomsUsage) { r in
                        HStack {
                            Text(r.roomName)
                            Spacer()
                            Text("\(r.appointments) cita(s) · \(String(format: "%.1f", Double(r.minutesUsed) / 60.0)) h")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(12)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    private func kpiCard(titulo: String, valor: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(titulo).font(.caption).foregroundStyle(.secondary)
            Text(valor).font(.title3.bold())
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Gestión (Administrador)
    private func seccionGestion(detail: CenterDetailDTO) -> some View {
        VStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Boxes (\(detail.rooms.count))").font(.headline)
                    Spacer()
                    Button("Agregar") { mostrarNuevoBox = true }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }
                ForEach(detail.rooms) { r in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(r.name).font(.subheadline.bold())
                            Text("Buffer \(r.bufferMinutes) min").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button(role: .destructive) {
                            Task {
                                try? await store.eliminarBox(roomId: r.id)
                                await store.cargarCentro(fecha: fechaSeleccionada)
                            }
                        } label: {
                            Image(systemName: "trash")
                        }
                    }
                }
            }
            .padding(12)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Equipo (\(detail.members.count)/\(detail.maxProfessionals))").font(.headline)
                    Spacer()
                    Button("Invitar") { mostrarInvitar = true }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                }
                ForEach(detail.members) { m in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(m.fullName.isEmpty ? m.email : m.fullName).font(.subheadline.bold())
                            Text("\(m.isOwner ? "Administrador titular" : m.role) · \(m.status)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                }
            }
            .padding(12)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    private func horaTexto(_ iso: String) -> String {
        guard let d = store.parsearISO(iso) else { return iso }
        let df = DateFormatter()
        df.timeStyle = .short
        return df.string(from: d)
    }
}

// MARK: - Sheets de Creación

private struct CrearCentroSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onSaved: () -> Void

    @State private var nombre = ""
    @State private var rut = ""
    @State private var razonSocial = ""
    @State private var billingMode = "hybrid"
    @State private var planTier = "inicial"
    @State private var boxesTexto = "Box 1, Box 2"
    @State private var errorMsg = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Datos del centro") {
                    TextField("Nombre del centro", text: $nombre)
                    TextField("RUT centro (opcional)", text: $rut)
                    TextField("Razón social (opcional)", text: $razonSocial)
                    Picker("Modalidad SII", selection: $billingMode) {
                        Text("Híbrido").tag("hybrid")
                        Text("Solo Centro").tag("center")
                        Text("Solo Profesional").tag("professional")
                    }
                    Picker("Plan (30d prueba)", selection: $planTier) {
                        Text("Inicial · $24.990 (3 prof.)").tag("inicial")
                        Text("Crecimiento · $39.990 (7 prof.)").tag("crecimiento")
                        Text("Pro · $64.990 (15 prof.)").tag("pro")
                    }
                }
                Section("Boxes iniciales (separados por coma)") {
                    TextField("Box 1, Box 2", text: $boxesTexto)
                }
                if !errorMsg.isEmpty {
                    Text(errorMsg).foregroundStyle(.red).font(.caption)
                }
            }
            .navigationTitle("Nuevo Centro")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Crear") {
                        Task {
                            do {
                                let boxes = boxesTexto.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                                try await SincroniaCentrosStore.shared.crearCentro(
                                    nombre: nombre, rut: rut, razonSocial: razonSocial,
                                    billingMode: billingMode, planTier: planTier, boxesNombres: boxes
                                )
                                onSaved()
                                dismiss()
                            } catch {
                                errorMsg = error.localizedDescription
                            }
                        }
                    }
                    .disabled(nombre.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

private struct NuevaCitaCentroSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store = SincroniaCentrosStore.shared
    let detail: CenterDetailDTO
    let fechaBase: Date
    let onSaved: () -> Void

    @State private var patientId = ""
    @State private var inicio: Date
    @State private var duracion = 60
    @State private var modalidad = "Presencial"
    @State private var roomId = ""
    @State private var notas = ""
    @State private var boxesLibres: [CenterRoomDTO] = []
    @State private var conflictoMsg = ""
    @State private var alternativas: [CenterRoomDTO] = []

    init(detail: CenterDetailDTO, fechaBase: Date, onSaved: @escaping () -> Void) {
        self.detail = detail
        self.fechaBase = fechaBase
        self.onSaved = onSaved
        let cal = Calendar.current
        let base = cal.date(bySettingHour: 10, minute: 0, second: 0, of: fechaBase) ?? fechaBase
        _inicio = State(initialValue: base)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Cita") {
                    Picker("Paciente", selection: $patientId) {
                        Text("Selecciona...").tag("")
                        ForEach(store.pacientes) { p in
                            Text(p.nombre).tag(p.id)
                        }
                    }
                    DatePicker("Inicio", selection: $inicio)
                    Stepper("Duración: \(duracion) min", value: $duracion, in: 15...240, step: 15)
                    Picker("Modalidad", selection: $modalidad) {
                        Text("Presencial (Box)").tag("Presencial")
                        Text("Online").tag("Online")
                    }
                    if modalidad == "Presencial" {
                        Picker("Box libre (\(boxesLibres.count))", selection: $roomId) {
                            if boxesLibres.isEmpty {
                                Text("Sin boxes libres").tag("")
                            } else {
                                ForEach(boxesLibres) { r in
                                    Text(r.name).tag(r.id)
                                }
                            }
                        }
                    }
                    TextField("Notas (opcional)", text: $notas)
                }
                if !conflictoMsg.isEmpty {
                    Section("Conflicto de horario") {
                        Text(conflictoMsg).foregroundStyle(.red).font(.caption)
                        ForEach(alternativas) { alt in
                            Button("Usar \(alt.name)") {
                                roomId = alt.id
                                conflictoMsg = ""
                                alternativas = []
                            }
                        }
                    }
                }
            }
            .navigationTitle("Agendar en Centro")
            .task(id: "\(inicio.timeIntervalSince1970)-\(duracion)-\(modalidad)") {
                if modalidad == "Presencial" {
                    let fin = inicio.addingTimeInterval(Double(duracion * 60))
                    boxesLibres = await store.obtenerBoxesDisponibles(inicio: inicio, fin: fin)
                    if !boxesLibres.contains(where: { $0.id == roomId }) {
                        roomId = boxesLibres.first?.id ?? ""
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        Task {
                            do {
                                try await store.crearCita(
                                    patientId: patientId,
                                    professionalUserId: nil,
                                    roomId: modalidad == "Presencial" ? roomId : nil,
                                    inicio: inicio,
                                    duracion: duracion,
                                    modalidad: modalidad,
                                    notas: notas
                                )
                                onSaved()
                                dismiss()
                            } catch let err as SincroniaCentrosAPIError where err.status == 409 {
                                conflictoMsg = err.detail
                                alternativas = err.alternatives
                            } catch {
                                conflictoMsg = error.localizedDescription
                            }
                        }
                    }
                    .disabled(patientId.isEmpty || (modalidad == "Presencial" && roomId.isEmpty))
                }
            }
        }
    }
}

private struct NuevoPacienteCentroSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onSaved: () -> Void
    @State private var nombre = ""
    @State private var rut = ""
    @State private var telefono = ""
    @State private var correo = ""
    @State private var valor = 35000
    @State private var errorMsg = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nombre completo *", text: $nombre)
                TextField("RUT (deduplica si ya existe)", text: $rut)
                TextField("Teléfono", text: $telefono)
                TextField("Correo", text: $correo)
                TextField("Valor sesión", value: $valor, format: .number)
                if !errorMsg.isEmpty { Text(errorMsg).foregroundStyle(.red).font(.caption) }
            }
            .navigationTitle("Paciente del Centro")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        Task {
                            do {
                                let p = try await SincroniaCentrosStore.shared.crearPaciente(
                                    nombre: nombre, rut: rut, telefono: telefono, correo: correo, valorSesion: valor
                                )
                                if p.linkedExisting == true {
                                    SincroniaCentrosStore.shared.mensajeEstado = "El paciente ya existía en el centro y fue vinculado a tu agenda."
                                }
                                onSaved()
                                dismiss()
                            } catch {
                                errorMsg = error.localizedDescription
                            }
                        }
                    }
                    .disabled(nombre.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

private struct NuevoPagoCentroSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store = SincroniaCentrosStore.shared
    let detail: CenterDetailDTO
    let onSaved: () -> Void

    @State private var patientId = ""
    @State private var monto = 35000
    @State private var medio = "Transferencia bancaria"
    @State private var collectedBy = "center"
    @State private var issuerMode = "professional"
    @State private var tipoDocumento = "bhe"
    @State private var errorMsg = ""

    var body: some View {
        NavigationStack {
            Form {
                Picker("Paciente", selection: $patientId) {
                    Text("Selecciona...").tag("")
                    ForEach(store.pacientes) { p in Text(p.nombre).tag(p.id) }
                }
                TextField("Monto CLP", value: $monto, format: .number)
                TextField("Medio de pago", text: $medio)
                Picker("Quién recauda", selection: $collectedBy) {
                    Text("Centro").tag("center")
                    Text("Profesional").tag("professional")
                }
                Picker("Quién emite SII", selection: $issuerMode) {
                    Text("Profesional (BHE)").tag("professional")
                    Text("Centro (e-Boleta)").tag("center")
                }
                Picker("Documento", selection: $tipoDocumento) {
                    Text("BHE").tag("bhe")
                    Text("e-Boleta Exenta (DTE 41)").tag("eboleta_exenta")
                    Text("e-Boleta Afecta (DTE 39)").tag("eboleta_afecta")
                }
                if !errorMsg.isEmpty { Text(errorMsg).foregroundStyle(.red).font(.caption) }
            }
            .navigationTitle("Registrar Pago")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        Task {
                            do {
                                try await store.crearPago(
                                    patientId: patientId, professionalUserId: nil, monto: monto,
                                    medio: medio, collectedBy: collectedBy, issuerMode: issuerMode,
                                    tipoDocumento: tipoDocumento
                                )
                                onSaved()
                                dismiss()
                            } catch {
                                errorMsg = error.localizedDescription
                            }
                        }
                    }
                    .disabled(patientId.isEmpty || monto <= 0)
                }
            }
        }
    }
}

private struct NuevoBoxSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onSaved: () -> Void
    @State private var nombre = ""
    @State private var tags = ""
    @State private var buffer = 10
    @State private var errorMsg = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nombre box (ej: Box 3)", text: $nombre)
                TextField("Etiquetas (camilla, infantil)", text: $tags)
                Stepper("Higienización: \(buffer) min", value: $buffer, in: 0...60, step: 5)
                if !errorMsg.isEmpty { Text(errorMsg).foregroundStyle(.red).font(.caption) }
            }
            .navigationTitle("Nuevo Box")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Crear") {
                        Task {
                            do {
                                let list = tags.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                                try await SincroniaCentrosStore.shared.crearBox(nombre: nombre, tags: list, bufferMinutes: buffer)
                                onSaved()
                                dismiss()
                            } catch {
                                errorMsg = error.localizedDescription
                            }
                        }
                    }
                    .disabled(nombre.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

private struct InvitarMiembroSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onSaved: () -> Void
    @State private var email = ""
    @State private var nombre = ""
    @State private var role = "profesional"
    @State private var especialidad = ""
    @State private var billingMode = "professional"
    @State private var commType = "percent"
    @State private var commValue = 20.0
    @State private var errorMsg = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Correo *", text: $email).textInputAutocapitalization(.never)
                TextField("Nombre", text: $nombre)
                Picker("Rol", selection: $role) {
                    Text("Profesional").tag("profesional")
                    Text("Administrador").tag("administrador")
                }
                TextField("Especialidad", text: $especialidad)
                Picker("Emisión SII", selection: $billingMode) {
                    Text("Profesional (BHE)").tag("professional")
                    Text("Centro (e-Boleta)").tag("center")
                }
                Picker("Comisión / arriendo", selection: $commType) {
                    Text("Sin comisión").tag("none")
                    Text("% por sesión").tag("percent")
                    Text("Fijo por sesión").tag("fixed_session")
                    Text("Por hora box").tag("fixed_box_hour")
                }
                if commType != "none" {
                    TextField("Valor", value: $commValue, format: .number)
                }
                if !errorMsg.isEmpty { Text(errorMsg).foregroundStyle(.red).font(.caption) }
            }
            .navigationTitle("Invitar al Equipo")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enviar") {
                        Task {
                            do {
                                try await SincroniaCentrosStore.shared.invitarMiembro(
                                    email: email, nombre: nombre, role: role, especialidad: especialidad,
                                    billingMode: billingMode, commissionType: commType, commissionValue: commValue
                                )
                                onSaved()
                                dismiss()
                            } catch {
                                errorMsg = error.localizedDescription
                            }
                        }
                    }
                    .disabled(email.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

private struct EmitirSIICentroSheet: View {
    @Environment(\.dismiss) private var dismiss
    let pago: CenterPaymentDTO
    let onDone: () -> Void
    @State private var clave = ""
    @State private var glosa = "Atención profesional de salud"
    @State private var emitiendo = false
    @State private var errorMsg = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Documento a emitir") {
                    Text("\(pago.nombrePaciente) · $\(pago.monto.formatted())")
                    Text("Emite: \(pago.issuerMode == "center" ? "Centro" : "Profesional") · \(pago.tipoDocumento)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    SecureField("Clave tributaria SII (no se guarda)", text: $clave)
                    TextField("Glosa", text: $glosa)
                }
                if !errorMsg.isEmpty {
                    Text(errorMsg).foregroundStyle(.red).font(.caption)
                }
            }
            .navigationTitle("Emitir en el SII")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(emitiendo ? "Emitiendo..." : "Emitir") {
                        emitiendo = true
                        Task {
                            defer { emitiendo = false }
                            do {
                                let msg = try await SincroniaCentrosStore.shared.emitirPagoSII(
                                    paymentId: pago.id,
                                    claveSii: clave,
                                    glosa: glosa
                                )
                                SincroniaCentrosStore.shared.mensajeEstado = msg
                                onDone()
                                dismiss()
                            } catch {
                                errorMsg = error.localizedDescription
                            }
                        }
                    }
                    .disabled(emitiendo || clave.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
