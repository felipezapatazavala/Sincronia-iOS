import SwiftUI
import SwiftData
import PhotosUI
import UIKit

// MARK: - Vista Raíz de Mi Consulta (§9)

struct PerfilProfesionalView: View {
    @Environment(\.modelContext) private var context

    @ObservedObject private var router = SincroniaNavegacionRouter.shared
    @ObservedObject private var storeManager = SincroniaStoreManager.shared
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared
    @ObservedObject private var calendarManager = SincroniaCalendarManager.shared
    @ObservedObject private var bookingCache = SincroniaBookingCache.shared

    @Query private var pacientes: [Paciente]
    @Query private var citas: [Cita]
    @Query private var pagos: [Pago]

    @AppStorage("prof_nombre") private var nombre = ""
    @AppStorage("prof_profesion") private var profesion = ""
    @AppStorage("prof_foto_data") private var fotoData: Data?

    @State private var itemFotoSeleccionada: PhotosPickerItem? = nil
    @State private var path: [MiConsultaSubdestino] = []

    private var tituloProfesional: String {
        let limpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        return limpio.isEmpty ? "Tu consulta" : limpio
    }

    private var subtituloEspecialidad: String {
        let esp = profesion.trimmingCharacters(in: .whitespacesAndNewlines)
        return esp.isEmpty ? "Completa tu perfil profesional" : esp
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                // Cabecera compacta (sin credenciales, RUT ni correos sensibles)
                Section {
                    HStack(spacing: 14) {
                        PhotosPicker(selection: $itemFotoSeleccionada, matching: .images) {
                            avatarPerfil
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Cambiar foto de perfil")

                        VStack(alignment: .leading, spacing: 3) {
                            Text(tituloProfesional)
                                .font(.headline)
                            Text(subtituloEspecialidad)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 4)
                    }
                    .padding(.vertical, 4)
                }

                // Secciones ordenadas y limpias (§9)
                Section("Consulta y agenda") {
                    filaNavegacion(
                        destino: .miPerfil,
                        titulo: "Mi perfil",
                        subtitulo: "Datos de contacto y redes sociales",
                        icono: "person.text.rectangle",
                        color: TemaSalud.primario
                    )

                    filaNavegacion(
                        destino: .agendaOnline,
                        titulo: "Agenda online",
                        subtitulo: bookingCache.enabled ? "Activa" : "Reservas por internet",
                        icono: "globe",
                        color: bookingCache.enabled ? TemaSalud.exito : TemaSalud.primario
                    )

                    filaNavegacion(
                        destino: .calendarios,
                        titulo: "Calendarios",
                        subtitulo: resumenCalendariosCorto,
                        icono: "calendar.badge.checkmark",
                        color: TemaSalud.indigo
                    )
                }

                Section("Cobros y comunicación") {
                    filaNavegacion(
                        destino: .pagosYBoletas,
                        titulo: "Pagos y boletas",
                        subtitulo: "Datos bancarios, SII y glosas",
                        icono: "building.columns.fill",
                        color: TemaSalud.exito
                    )

                    filaNavegacion(
                        destino: .mensajesYRecordatorios,
                        titulo: "Mensajes y recordatorios",
                        subtitulo: "Plantillas de WhatsApp y correo",
                        icono: "text.bubble.fill",
                        color: TemaSalud.primario
                    )
                }

                Section("Cuenta y sistema") {
                    filaNavegacion(
                        destino: .cuentaYSincronizacion,
                        titulo: "Cuenta y sincronización",
                        subtitulo: cloudManager.estaAutenticado ? "Conectada" : "Sin conectar",
                        icono: "icloud.fill",
                        color: cloudManager.estaAutenticado ? TemaSalud.exito : .secondary
                    )

                    filaNavegacion(
                        destino: .suscripcion,
                        titulo: "Suscripción",
                        subtitulo: storeManager.planEfectivo.tituloCorto,
                        icono: "crown.fill",
                        color: storeManager.planEfectivo.esProInterfaz ? TemaSalud.primario : .secondary
                    )

                    filaNavegacion(
                        destino: .preferenciasYDatos,
                        titulo: "Preferencias y datos",
                        subtitulo: "Apariencia, avisos y respaldos",
                        icono: "gearshape.fill",
                        color: .secondary
                    )

                    filaNavegacion(
                        destino: .ayuda,
                        titulo: "Ayuda",
                        subtitulo: "Asistente inicial, soporte y privacidad",
                        icono: "questionmark.circle.fill",
                        color: TemaSalud.indigo
                    )
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Mi consulta")
            .navigationDestination(for: MiConsultaSubdestino.self) { destino in
                vistaDestino(destino)
            }
            .onChange(of: itemFotoSeleccionada) { _, nuevoItem in
                guard let nuevoItem else { return }
                Task {
                    if let data = try? await nuevoItem.loadTransferable(type: Data.self),
                       let img = UIImage(data: data),
                       let comprimida = img.jpegData(compressionQuality: 0.72) {
                        await MainActor.run {
                            fotoData = comprimida
                        }
                    }
                }
            }
            .onAppear {
                aplicarDestinoPendienteRouter()
            }
            .onChange(of: router.miConsultaDestinoSolicitado) { _, _ in
                aplicarDestinoPendienteRouter()
            }
        }
    }

    private func aplicarDestinoPendienteRouter() {
        guard let solicitado = router.miConsultaDestinoSolicitado else { return }
        Task { @MainActor in
            router.miConsultaDestinoSolicitado = nil
            if path != [solicitado] {
                path = [solicitado]
            }
        }
    }

    private var resumenCalendariosCorto: String {
        let apple = calendarManager.appleCalendarEnabled && calendarManager.tienePermisoApple
        let google = calendarManager.cloudStatus?.googleConnected == true
        if apple && google { return "Apple y Google conectados" }
        if apple { return "Apple Calendar conectado" }
        if google { return "Google Calendar conectado" }
        return "Conectar calendarios"
    }

    @ViewBuilder
    private var avatarPerfil: some View {
        if let data = fotoData, let img = UIImage(data: data) {
            Image(uiImage: img)
                .resizable()
                .scaledToFill()
                .frame(width: 56, height: 56)
                .clipShape(Circle())
        } else {
            Circle()
                .fill(TemaSalud.primario.opacity(0.14))
                .frame(width: 56, height: 56)
                .overlay {
                    Image(systemName: "camera.fill")
                        .font(.title3)
                        .foregroundStyle(TemaSalud.primario)
                }
        }
    }

    @ViewBuilder
    private func filaNavegacion(
        destino: MiConsultaSubdestino,
        titulo: String,
        subtitulo: String,
        icono: String,
        color: Color
    ) -> some View {
        NavigationLink(value: destino) {
            HStack(spacing: 12) {
                iconoFilaAjuste(icono, color: color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(titulo)
                        .font(.body.weight(.medium))
                    Text(subtitulo)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .padding(.vertical, 2)
        }
    }

    @ViewBuilder
    private func vistaDestino(_ destino: MiConsultaSubdestino) -> some View {
        switch destino {
        case .miPerfil:
            MiPerfilSubvistaView()
        case .agendaOnline:
            SincroniaAgendaOnlineModularView()
        case .pagosYBoletas:
            MiPagosYBoletasSubvistaView()
        case .calendarios:
            SincroniaConfiguracionCalendariosView()
        case .mensajesYRecordatorios:
            PersonalizarPlantillasView()
        case .cuentaYSincronizacion:
            MiCuentaYSincronizacionSubvistaView()
        case .suscripcion:
            MiSuscripcionSubvistaView()
        case .preferenciasYDatos:
            MiPreferenciasYDatosSubvistaView()
        case .ayuda:
            MiAyudaSubvistaView()
        }
    }
}

// MARK: - 9.1 Mi Perfil (Datos de contacto y redes sociales)

private struct MiPerfilSubvistaView: View {
    @AppStorage("prof_nombre") private var nombre = ""
    @AppStorage("prof_profesion") private var profesion = ""
    @AppStorage("prof_correo") private var correo = ""
    @AppStorage("prof_telefono") private var telefono = ""
    @AppStorage("prof_direccion") private var direccionConsulta = ""
    @AppStorage("prof_link_virtual") private var linkReunionVirtual = ""
    @AppStorage("prof_instagram") private var instagram = ""
    @AppStorage("prof_tiktok") private var tiktok = ""
    @AppStorage("prof_facebook") private var facebook = ""
    @AppStorage("prof_x") private var redX = ""

    var body: some View {
        Form {
            Section("Identidad profesional") {
                TextField("Nombre completo (ej. Dra. Camila Valenzuela)", text: $nombre)
                    .textContentType(.name)
                TextField("Profesión o especialidad (ej. Psicología Clínica)", text: $profesion)
            }

            Section {
                TextField("Correo de la consulta", text: $correo)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                TextField("WhatsApp profesional", text: $telefono)
                    .keyboardType(.phonePad)
                TextField("Dirección de atención presencial", text: $direccionConsulta)
                TextField("Link habitual de videollamada", text: $linkReunionVirtual)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            } header: {
                Text("Datos de contacto")
            } footer: {
                Text("Se usa en confirmaciones, recordatorios y en el encabezado de tus boletas.")
            }

            Section {
                TextField("Instagram (ej. @tucuenta)", text: $instagram)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                TextField("TikTok (opcional)", text: $tiktok)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                TextField("Facebook (opcional)", text: $facebook)
                    .textInputAutocapitalization(.never)
                TextField("X (opcional)", text: $redX)
                    .textInputAutocapitalization(.never)
            } header: {
                Text("Redes sociales")
            } footer: {
                Text("Opcional. Puedes mostrar estas redes en tu firma de mensajes y en tu Agenda online.")
            }
        }
        .navigationTitle("Mi perfil")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 9.2 Agenda Online Modular (Reducir Densidad + Agrupación de Horarios + Reglas Claras)

struct SincroniaAgendaOnlineModularView: View {
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared
    @ObservedObject private var bookingCache = SincroniaBookingCache.shared
    @Environment(\.openURL) private var openURL

    @State private var draft: WebBookingSettingsDTO? = nil
    @State private var cargando = false
    @State private var guardando = false
    @State private var hayCambios = false
    @State private var cambiosGuardadosToast = false
    @State private var errorMsg = ""
    @State private var mostrarAuth = false
    @State private var enlaceCopiado = false

    @AppStorage("booking_local_timezone") private var zonaHorariaLocal: String = "America/Santiago"
    @State private var horarioLocal: [String: [WebBookingTimeWindowDTO]] = SincroniaBookingCache.shared.localScheduleFallback
        ?? SincroniaBookingScheduleHelper.horarioEstandarSemana()

    private var urlPublica: String {
        if let d = draft {
            return d.publicUrl.isEmpty ? d.suggestedPublicUrl : d.publicUrl
        }
        return bookingCache.publicUrl
    }

    var body: some View {
        Form {
            if !cloudManager.estaAutenticado {
                Section("Conecta tu cuenta") {
                    Text("Para publicar tu enlace personal de reservas en línea conecta o crea tu cuenta Sincronía sin costo.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button("Iniciar sesión o crear cuenta") {
                        mostrarAuth = true
                    }
                    .font(.subheadline.weight(.semibold))
                }

                Section("Horario semanal de referencia") {
                    NavigationLink {
                        EditorHorarioAgendaOnlineView(
                            schedule: $horarioLocal,
                            timezone: $zonaHorariaLocal,
                            alCambiar: {
                                SincroniaBookingCache.shared.guardarHorarioLocal(horarioLocal)
                            }
                        )
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Horarios habituales")
                                .font(.body.weight(.medium))
                            Text(resumenHorariosAgrupados(horarioLocal))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } else if cargando && draft == nil {
                Section {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("Cargando tu Agenda online...")
                            .foregroundStyle(.secondary)
                    }
                }
            } else if let current = draft {
                // Resumen superior + Activación + Compartir
                Section {
                    Toggle("Activar Agenda online", isOn: Binding(
                        get: { current.enabled },
                        set: { nuevo in
                            draft?.enabled = nuevo
                            hayCambios = true
                        }
                    ))
                    .tint(TemaSalud.exito)

                    if !urlPublica.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Tu enlace de reservas")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(urlPublica.replacingOccurrences(of: "https://", with: ""))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(TemaSalud.primario)
                                .lineLimit(2)

                            HStack(spacing: 10) {
                                Button(enlaceCopiado ? "Copiado" : "Copiar") {
                                    UIPasteboard.general.string = urlPublica
                                    enlaceCopiado = true
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { enlaceCopiado = false }
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)

                                if let url = URL(string: urlPublica) {
                                    ShareLink("Compartir", item: url)
                                        .buttonStyle(.bordered)
                                        .controlSize(.small)

                                    Button("Abrir") { openURL(url) }
                                        .buttonStyle(.bordered)
                                        .controlSize(.small)
                                }
                            }
                            .padding(.top, 2)
                        }
                    }
                }

                // 4 subáreas ordenadas (§9.2)
                Section("Configuración de reservas") {
                    NavigationLink {
                        SubvistaPerfilPublicoBookingView(draft: bindingDraft(), hayCambios: $hayCambios)
                    } label: {
                        LabeledContent("Página y perfil público", value: current.slug.isEmpty ? "Configurar" : "/\(current.slug)")
                    }

                    NavigationLink {
                        EditorHorarioAgendaOnlineView(
                            schedule: Binding(
                                get: { draft?.weeklySchedule ?? SincroniaBookingScheduleHelper.horarioEstandarSemana() },
                                set: { nuevo in
                                    draft?.weeklySchedule = nuevo
                                    hayCambios = true
                                }
                            ),
                            timezone: Binding(
                                get: { draft?.timezone ?? "America/Santiago" },
                                set: { nuevo in
                                    draft?.timezone = nuevo
                                    hayCambios = true
                                }
                            ),
                            alCambiar: { hayCambios = true }
                        )
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Horarios")
                            Text(resumenHorariosAgrupados(current.weeklySchedule))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    NavigationLink {
                        SubvistaServiciosBookingView(draft: bindingDraft(), hayCambios: $hayCambios)
                    } label: {
                        LabeledContent("Servicios y valores", value: SincroniaFormato.plural(current.services.count, "servicio", "servicios"))
                    }

                    NavigationLink {
                        SubvistaReglasReservaBookingView(draft: bindingDraft(), hayCambios: $hayCambios)
                    } label: {
                        LabeledContent("Reglas de reserva", value: "\(current.minNoticeHours)h aviso · \(current.maxAdvanceDays) días")
                    }
                }

                // Evaluaciones opcionales en sección aparte
                Section("Evaluaciones") {
                    NavigationLink {
                        SubvistaEvaluacionesBookingView(draft: bindingDraft(), hayCambios: $hayCambios) {
                            await cargar()
                        }
                    } label: {
                        let pendientes = current.reviewsStats?.pendingCount ?? 0
                        LabeledContent(
                            "Opiniones de pacientes",
                            value: pendientes > 0
                                ? "\(SincroniaFormato.plural(pendientes, "por revisar", "por revisar"))"
                                : (current.reviewsEnabled ? "Activas" : "Pausadas")
                        )
                    }
                }

                if !errorMsg.isEmpty {
                    Section {
                        Text(errorMsg)
                            .font(.caption)
                            .foregroundStyle(TemaSalud.alerta)
                    }
                }

                Section {
                    Button {
                        Task { await guardar() }
                    } label: {
                        HStack {
                            Spacer()
                            if guardando {
                                ProgressView().padding(.trailing, 6)
                                Text("Guardando...")
                            } else if cambiosGuardadosToast {
                                Label("Cambios guardados", systemImage: "checkmark.circle.fill")
                                    .foregroundStyle(TemaSalud.exito)
                            } else {
                                Text("Guardar")
                            }
                            Spacer()
                        }
                        .font(.headline)
                    }
                    .disabled(guardando || !hayCambios)
                }
            }
        }
        .navigationTitle("Agenda online")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if cloudManager.estaAutenticado && draft == nil {
                await cargar()
            }
        }
        .sheet(isPresented: $mostrarAuth) {
            SincroniaCuentaAuthSheetView {
                Task { await cargar() }
            }
        }
    }

    private func bindingDraft() -> Binding<WebBookingSettingsDTO> {
        Binding(
            get: { draft ?? bookingCache.settings ?? WebBookingSettingsDTO(
                enabled: false, slug: "", suggestedSlug: "", publicUrl: "", suggestedPublicUrl: "",
                headline: "", bio: "", timezone: "America/Santiago", modalities: ["Presencial", "Online"],
                services: [], weeklySchedule: horarioLocal, bufferMinutes: 10, slotStepMinutes: 30,
                minNoticeHours: 4, maxAdvanceDays: 30, cancelNoticeHours: 24, requireRut: false,
                showPrices: true, showTransferDetails: true, showSocialLinks: false, notifyEmail: true,
                reviewsEnabled: true, reviewsShowPublic: true, reviewsAutoEmail: true, reviewsEmailDelayHours: 24
            ) },
            set: { draft = $0 }
        )
    }

    private func cargar() async {
        cargando = true
        defer { cargando = false }
        if let cached = bookingCache.settings {
            draft = cached
        }
        do {
            let remote = try await cloudManager.obtenerConfigAgendaPublica()
            draft = remote
            hayCambios = false
            errorMsg = ""
        } catch {
            if draft == nil {
                errorMsg = error.localizedDescription
            }
        }
    }

    private func guardar() async {
        guard let actual = draft else { return }
        guardando = true
        errorMsg = ""
        defer { guardando = false }
        do {
            let saved = try await cloudManager.guardarConfigAgendaPublica(actual)
            draft = saved
            hayCambios = false
            cambiosGuardadosToast = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                cambiosGuardadosToast = false
            }
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func resumenHorariosAgrupados(_ schedule: [String: [WebBookingTimeWindowDTO]]) -> String {
        let diasOrden = [("1", "Lunes"), ("2", "Martes"), ("3", "Miércoles"), ("4", "Jueves"), ("5", "Viernes"), ("6", "Sábado"), ("7", "Domingo")]
        func textoDia(_ key: String) -> String {
            let wins = (schedule[key] ?? []).filter { !$0.start.isEmpty && !$0.end.isEmpty }
            return wins.map { "\($0.start)–\($0.end)" }.joined(separator: " y ")
        }
        var grupos: [(inicioIdx: Int, finIdx: Int, horario: String)] = []
        for idx in diasOrden.indices {
            let h = textoDia(diasOrden[idx].0)
            guard !h.isEmpty else { continue }
            if let last = grupos.last, last.finIdx == idx - 1 && last.horario == h {
                grupos[grupos.count - 1].finIdx = idx
            } else {
                grupos.append((idx, idx, h))
            }
        }
        if grupos.isEmpty { return "Sin horarios configurados" }
        return grupos.prefix(2).map { g in
            let nombre = g.inicioIdx == g.finIdx
                ? diasOrden[g.inicioIdx].1
                : "\(diasOrden[g.inicioIdx].1) a \(diasOrden[g.finIdx].1.lowercased())"
            return "\(nombre) · \(g.horario)"
        }.joined(separator: " | ")
    }
}

private struct SubvistaPerfilPublicoBookingView: View {
    @Binding var draft: WebBookingSettingsDTO
    @Binding var hayCambios: Bool
    @State private var disponibilidadSlug: String? = nil

    var body: some View {
        Form {
            Section("Dirección web") {
                HStack {
                    Text("appsincronia.cl/")
                        .foregroundStyle(.secondary)
                    TextField("tu-nombre", text: Binding(
                        get: { draft.slug },
                        set: { draft.slug = $0.lowercased(); hayCambios = true }
                    ))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                }
                Button("Comprobar disponibilidad") {
                    Task {
                        if let res = try? await SincroniaCloudManager.shared.verificarSlugAgendaPublica(draft.slug) {
                            disponibilidadSlug = res.message
                        }
                    }
                }
                if let msg = disponibilidadSlug {
                    Text(msg)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Presentación visible al paciente") {
                TextField("Titular breve (ej. Psicóloga Clínica · Adultos)", text: Binding(
                    get: { draft.headline },
                    set: { draft.headline = $0; hayCambios = true }
                ))
                TextField("Descripción breve", text: Binding(
                    get: { draft.bio },
                    set: { draft.bio = $0; hayCambios = true }
                ), axis: .vertical)
                .lineLimit(3...6)
            }

            Section("Opciones públicas") {
                Toggle("Mostrar precios de los servicios", isOn: Binding(
                    get: { draft.showPrices },
                    set: { draft.showPrices = $0; hayCambios = true }
                ))
                Toggle("Mostrar datos de transferencia al reservar", isOn: Binding(
                    get: { draft.showTransferDetails },
                    set: { draft.showTransferDetails = $0; hayCambios = true }
                ))
                Toggle("Mostrar mis redes sociales", isOn: Binding(
                    get: { draft.showSocialLinks },
                    set: { draft.showSocialLinks = $0; hayCambios = true }
                ))
            }
        }
        .navigationTitle("Página y perfil público")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct EditorHorarioAgendaOnlineView: View {
    @Binding var schedule: [String: [WebBookingTimeWindowDTO]]
    @Binding var timezone: String
    var alCambiar: () -> Void

    private let zonas: [(id: String, etiqueta: String)] = [
        ("America/Santiago", "Hora de Chile continental"),
        ("America/Argentina/Buenos_Aires", "Hora de Argentina"),
        ("America/Bogota", "Hora de Colombia"),
        ("America/Lima", "Hora de Perú"),
        ("America/Mexico_City", "Hora de México (Centro)"),
        ("Europe/Madrid", "Hora de España")
    ]

    var body: some View {
        Form {
            Section("Zona horaria") {
                Picker("Horario de referencia", selection: $timezone) {
                    ForEach(zonas, id: \.id) { z in
                        Text(z.etiqueta).tag(z.id)
                    }
                }
                .onChange(of: timezone) { _, _ in alCambiar() }
            }

            Section("Días y bloques disponibles") {
                HorarioSemanalAgendaEditor(schedule: $schedule) {
                    alCambiar()
                }
            }
        }
        .navigationTitle("Horarios")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SubvistaServiciosBookingView: View {
    @Binding var draft: WebBookingSettingsDTO
    @Binding var hayCambios: Bool
    @State private var servicioEditando: WebBookingServiceItemDTO? = nil
    @State private var nuevoServicio: WebBookingServiceItemDTO? = nil

    var body: some View {
        List {
            Section("Modalidades habilitadas") {
                Toggle("Presencial", isOn: bindingModalidad("Presencial"))
                Toggle("Online", isOn: bindingModalidad("Online"))
            }

            Section("Servicios que ofreces") {
                ForEach(draft.services) { srv in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(srv.nombre)
                                .font(.body.weight(.medium))
                            Text("\(srv.duracion) min · \(SincroniaFormato.pesos(srv.precio))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Editar") {
                            servicioEditando = srv
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
                .onDelete { offsets in
                    draft.services.remove(atOffsets: offsets)
                    hayCambios = true
                }

                Button {
                    nuevoServicio = WebBookingServiceItemDTO(
                        id: UUID().uuidString,
                        nombre: "",
                        duracion: 50,
                        precio: 35000,
                        modalidades: ["Presencial", "Online"],
                        descripcion: nil
                    )
                } label: {
                    Label("Agregar servicio", systemImage: "plus.circle.fill")
                }
            }
        }
        .navigationTitle("Servicios y valores")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $servicioEditando) { srv in
            EditorServicioSimpleView(itemInicial: srv, esNuevo: false) { guardado in
                if let idx = draft.services.firstIndex(where: { $0.id == guardado.id }) {
                    draft.services[idx] = guardado
                    hayCambios = true
                }
            }
        }
        .sheet(item: $nuevoServicio) { srv in
            EditorServicioSimpleView(itemInicial: srv, esNuevo: true) { guardado in
                draft.services.append(guardado)
                hayCambios = true
            }
        }
    }

    private func bindingModalidad(_ nombre: String) -> Binding<Bool> {
        Binding(
            get: { draft.modalities.contains(nombre) },
            set: { activo in
                if activo {
                    if !draft.modalities.contains(nombre) { draft.modalities.append(nombre) }
                } else if draft.modalities.count > 1 {
                    draft.modalities.removeAll { $0 == nombre }
                }
                hayCambios = true
            }
        )
    }
}

private struct EditorServicioSimpleView: View {
    let itemInicial: WebBookingServiceItemDTO
    let esNuevo: Bool
    let alGuardar: (WebBookingServiceItemDTO) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var nombre: String = ""
    @State private var duracion: Int = 50
    @State private var precio: Int = 35000
    @State private var descripcion: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Servicio") {
                    TextField("Nombre (ej. Sesión individual)", text: $nombre)
                    Stepper("Duración: \(duracion) min", value: $duracion, in: 15...180, step: 5)
                    CampoPesosChileno(titulo: "Valor", monto: $precio)
                    TextField("Descripción opcional", text: $descripcion, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section {
                    Button("Guardar") {
                        var copia = itemInicial
                        copia.nombre = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
                        copia.duracion = duracion
                        copia.precio = max(0, precio)
                        let d = descripcion.trimmingCharacters(in: .whitespacesAndNewlines)
                        copia.descripcion = d.isEmpty ? nil : d
                        alGuardar(copia)
                        dismiss()
                    }
                    .disabled(nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .navigationTitle(esNuevo ? "Nuevo servicio" : "Editar servicio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") { dismiss() }
                }
            }
            .onAppear {
                nombre = itemInicial.nombre
                duracion = itemInicial.duracion
                precio = itemInicial.precio
                descripcion = itemInicial.descripcion ?? ""
            }
        }
    }
}

private struct SubvistaReglasReservaBookingView: View {
    @Binding var draft: WebBookingSettingsDTO
    @Binding var hayCambios: Bool

    var body: some View {
        Form {
            Section("Tiempos de reserva") {
                ReglaTiempoCarruselRow(
                    titulo: "Anticipación mínima",
                    valorTexto: draft.minNoticeHours == 0
                        ? "Sin mínimo"
                        : SincroniaFormato.plural(draft.minNoticeHours, "hora antes", "horas antes"),
                    seleccion: Binding(get: { draft.minNoticeHours }, set: { draft.minNoticeHours = $0 }),
                    valores: Array(0...168),
                    etiquetaValor: { h in
                        h == 0 ? "Sin mínimo" : SincroniaFormato.plural(h, "hora antes", "horas antes")
                    },
                    alCambiar: { hayCambios = true }
                )

                ReglaTiempoCarruselRow(
                    titulo: "Ventana futura",
                    valorTexto: SincroniaFormato.plural(draft.maxAdvanceDays, "día", "días"),
                    seleccion: Binding(get: { draft.maxAdvanceDays }, set: { draft.maxAdvanceDays = $0 }),
                    valores: Array(1...365),
                    etiquetaValor: { d in
                        SincroniaFormato.plural(d, "día", "días")
                    },
                    alCambiar: { hayCambios = true }
                )

                ReglaTiempoCarruselRow(
                    titulo: "Cancelar o cambiar",
                    valorTexto: draft.cancelNoticeHours < 0
                        ? "Deshabilitado"
                        : (draft.cancelNoticeHours == 0
                           ? "Sin mínimo"
                           : SincroniaFormato.plural(draft.cancelNoticeHours, "hora antes", "horas antes")),
                    seleccion: Binding(get: { draft.cancelNoticeHours }, set: { draft.cancelNoticeHours = $0 }),
                    valores: Array(-1...168),
                    etiquetaValor: { h in
                        if h < 0 { return "Deshabilitar cambios online" }
                        if h == 0 { return "Sin anticipación (0 h)" }
                        return SincroniaFormato.plural(h, "hora antes", "horas antes")
                    },
                    alCambiar: { hayCambios = true }
                )
            }

            Section("Bloques de la agenda") {
                ReglaTiempoCarruselRow(
                    titulo: "Intervalo entre horarios",
                    valorTexto: "Cada \(draft.slotStepMinutes) min",
                    seleccion: Binding(get: { draft.slotStepMinutes }, set: { draft.slotStepMinutes = $0 }),
                    valores: Array(1...120),
                    etiquetaValor: { m in "Cada \(m) min" },
                    alCambiar: { hayCambios = true }
                )

                ReglaTiempoCarruselRow(
                    titulo: "Pausa entre sesiones",
                    valorTexto: draft.bufferMinutes == 0 ? "Sin pausa" : "\(draft.bufferMinutes) min",
                    seleccion: Binding(get: { draft.bufferMinutes }, set: { draft.bufferMinutes = $0 }),
                    valores: Array(0...120),
                    etiquetaValor: { m in m == 0 ? "Sin pausa (0 min)" : "\(m) min" },
                    alCambiar: { hayCambios = true }
                )
            }

            Section("Datos y avisos") {
                Toggle("Pedir RUT al paciente al reservar", isOn: Binding(
                    get: { draft.requireRut },
                    set: { draft.requireRut = $0; hayCambios = true }
                ))
                Toggle("Recibir aviso por correo en cada reserva", isOn: Binding(
                    get: { draft.notifyEmail },
                    set: { draft.notifyEmail = $0; hayCambios = true }
                ))
            }
        }
        .navigationTitle("Reglas de reserva")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SubvistaEvaluacionesBookingView: View {
    @Binding var draft: WebBookingSettingsDTO
    @Binding var hayCambios: Bool
    var onRefresh: () async -> Void

    var body: some View {
        List {
            Section("Configuración") {
                Toggle("Permitir evaluaciones de pacientes", isOn: Binding(
                    get: { draft.reviewsEnabled },
                    set: { draft.reviewsEnabled = $0; hayCambios = true }
                ))
                if draft.reviewsEnabled {
                    Toggle("Mostrar opiniones aprobadas en la página", isOn: Binding(
                        get: { draft.reviewsShowPublic },
                        set: { draft.reviewsShowPublic = $0; hayCambios = true }
                    ))
                    Toggle("Enviar encuesta tras sesiones realizadas", isOn: Binding(
                        get: { draft.reviewsAutoEmail },
                        set: { draft.reviewsAutoEmail = $0; hayCambios = true }
                    ))
                }
            }

            if let reviews = draft.reviews, !reviews.isEmpty {
                Section("Opiniones recibidas (\(reviews.count))") {
                    ForEach(reviews) { rv in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(rv.patientName)
                                    .font(.subheadline.weight(.semibold))
                                Spacer()
                                Text(String(repeating: "★", count: max(1, min(5, rv.rating))))
                                    .foregroundStyle(TemaSalud.advertencia)
                            }
                            if !rv.comment.isEmpty {
                                Text("“\(rv.comment)”")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            if rv.status != "approved" {
                                Button("Aprobar y publicar") {
                                    Task {
                                        _ = try? await SincroniaCloudManager.shared.moderarEvaluacionAgendaPublica(
                                            id: rv.id, status: "approved", replyText: rv.replyText
                                        )
                                        await onRefresh()
                                    }
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }
                        .padding(.vertical, 3)
                    }
                }
            }
        }
        .navigationTitle("Evaluaciones")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 9.3 Pagos y Boletas (§9.3)

private struct MiPagosYBoletasSubvistaView: View {
    @AppStorage("prof_banco_titular") private var titularCuenta = ""
    @AppStorage("prof_banco_rut") private var rutBanco = ""
    @AppStorage("prof_banco_nombre") private var nombreBanco = "Banco Estado"
    @AppStorage("prof_banco_tipo") private var tipoCuenta = "Cuenta Corriente"
    @AppStorage("prof_banco_numero") private var numeroCuenta = ""

    @AppStorage("sii_rut") private var rutSII = ""
    @AppStorage("sii_tipo_contribuyente") private var tipoContribuyenteSII = TipoContribuyenteSII.personaNatural.rawValue
    @AppStorage("sii_razon_social") private var razonSocialSII = ""
    @AppStorage("sii_rut_representante") private var rutRepresentanteSII = ""
    @AppStorage("sii_regimen_boleta") private var regimenBoletaSII = RegimenBoletaSII.emisor.rawValue
    @AppStorage(GlosasBoletaStorage.keyPrestacion) private var prestacionPersonalizada = ""

    @State private var mostrarClaveSheet = false
    @State private var tieneClaveConfigurada = !PerfilStorage.claveTributaria.isEmpty

    private var tipoContribuyenteEnum: TipoContribuyenteSII {
        TipoContribuyenteSII(rawValue: tipoContribuyenteSII) ?? .personaNatural
    }

    private var descripcionPrestacionMostrada: String {
        let limpia = prestacionPersonalizada.trimmingCharacters(in: .whitespacesAndNewlines)
        return limpia.isEmpty ? GlosasBoletaStorage.prestacionEfectiva : limpia
    }

    var body: some View {
        Form {
            Section {
                Picker("¿A nombre de quién emites?", selection: $tipoContribuyenteSII) {
                    Text("A título personal (BHE)").tag(TipoContribuyenteSII.personaNatural.rawValue)
                    Text("Sociedad de profesionales").tag(TipoContribuyenteSII.sociedadProfesionales.rawValue)
                    Text("Empresa 1ª Categoría").tag(TipoContribuyenteSII.empresaPrimeraCat.rawValue)
                }
                .onChange(of: tipoContribuyenteSII) { _, nuevo in
                    if nuevo == TipoContribuyenteSII.empresaPrimeraCat.rawValue {
                        if regimenBoletaSII != RegimenBoletaSII.eboletaExenta.rawValue && regimenBoletaSII != RegimenBoletaSII.eboletaAfecta.rawValue {
                            regimenBoletaSII = RegimenBoletaSII.eboletaExenta.rawValue
                        }
                    } else if regimenBoletaSII == RegimenBoletaSII.eboletaExenta.rawValue || regimenBoletaSII == RegimenBoletaSII.eboletaAfecta.rawValue {
                        regimenBoletaSII = nuevo == TipoContribuyenteSII.sociedadProfesionales.rawValue
                            ? RegimenBoletaSII.sinRetencion.rawValue
                            : RegimenBoletaSII.emisor.rawValue
                    }
                }

                TextField("RUT emisor SII", text: $rutSII)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .onChange(of: rutSII) { _, nuevo in
                        let fmt = ValidadorRUT.formatear(nuevo)
                        if fmt != nuevo { rutSII = fmt }
                    }

                if tipoContribuyenteEnum != .personaNatural {
                    TextField("Razón social", text: $razonSocialSII)
                }
                if tipoContribuyenteEnum == .empresaPrimeraCat {
                    TextField("RUT representante legal", text: $rutRepresentanteSII)
                        .onChange(of: rutRepresentanteSII) { _, nuevo in
                            let fmt = ValidadorRUT.formatear(nuevo)
                            if fmt != nuevo { rutRepresentanteSII = fmt }
                        }
                }

                Picker("Régimen / Retención", selection: $regimenBoletaSII) {
                    if tipoContribuyenteEnum == .empresaPrimeraCat {
                        Text("e-Boleta Exenta IVA").tag(RegimenBoletaSII.eboletaExenta.rawValue)
                        Text("e-Boleta Afecta 19% IVA").tag(RegimenBoletaSII.eboletaAfecta.rawValue)
                    } else {
                        Text("BHE · Retiene Emisor (15,25%)").tag(RegimenBoletaSII.emisor.rawValue)
                        Text("BHE · Retiene Receptor").tag(RegimenBoletaSII.receptor.rawValue)
                        Text("BHE · Sin Retención (Sociedad 0%)").tag(RegimenBoletaSII.sinRetencion.rawValue)
                    }
                }

                Button {
                    mostrarClaveSheet = true
                } label: {
                    HStack {
                        Text("Clave tributaria SII")
                            .foregroundStyle(.primary)
                        Spacer()
                        Text(tieneClaveConfigurada ? "Configurada" : "Agregar")
                            .foregroundStyle(tieneClaveConfigurada ? TemaSalud.exito : TemaSalud.primario)
                    }
                }
            } header: {
                Text("Boletas electrónicas SII")
            } footer: {
                Text("Tu clave tributaria se guarda cifrada únicamente en este iPhone.")
            }

            Section("Descripción de la boleta") {
                NavigationLink {
                    ConfigurarGlosasBoletaView()
                } label: {
                    LabeledContent("Texto predeterminado", value: descripcionPrestacionMostrada)
                }
            }

            Section {
                TextField("Titular de la cuenta", text: $titularCuenta)
                TextField("RUT titular", text: $rutBanco)
                    .onChange(of: rutBanco) { _, nuevo in
                        let fmt = ValidadorRUT.formatear(nuevo)
                        if fmt != nuevo { rutBanco = fmt }
                    }
                Picker("Banco", selection: $nombreBanco) {
                    ForEach(CatalogosBancariosChile.bancos, id: \.self) { b in Text(b).tag(b) }
                }
                Picker("Tipo de cuenta", selection: $tipoCuenta) {
                    ForEach(CatalogosBancariosChile.tiposCuenta, id: \.self) { t in Text(t).tag(t) }
                }
                TextField("Número de cuenta", text: $numeroCuenta)
                    .keyboardType(.numberPad)
            } header: {
                Text("Datos bancarios para transferencias")
            } footer: {
                Text("Se insertan solo cuando envías un cobro manual por WhatsApp o correo.")
            }
        }
        .navigationTitle("Pagos y boletas")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            nombreBanco = CatalogosBancariosChile.normalizarBanco(nombreBanco)
            tipoCuenta = CatalogosBancariosChile.normalizarTipoCuenta(tipoCuenta)
            if tipoContribuyenteEnum == .empresaPrimeraCat,
               regimenBoletaSII != RegimenBoletaSII.eboletaExenta.rawValue,
               regimenBoletaSII != RegimenBoletaSII.eboletaAfecta.rawValue {
                regimenBoletaSII = RegimenBoletaSII.eboletaExenta.rawValue
            }
        }
        .sheet(isPresented: $mostrarClaveSheet) {
            ModalClaveSIISeguraView {
                tieneClaveConfigurada = !PerfilStorage.claveTributaria.isEmpty
            }
        }
    }
}

private struct ModalClaveSIISeguraView: View {
    var alGuardar: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var clave = PerfilStorage.claveTributaria

    var body: some View {
        NavigationStack {
            Form {
                Section("Clave tributaria SII") {
                    SecureField("Ingresa tu clave SII", text: $clave)
                }
                Section {
                    Button("Guardar de forma segura") {
                        PerfilStorage.claveTributaria = clave.trimmingCharacters(in: .whitespacesAndNewlines)
                        alGuardar()
                        dismiss()
                    }
                    if !clave.isEmpty {
                        Button("Borrar clave guardada", role: .destructive) {
                            PerfilStorage.claveTributaria = ""
                            alGuardar()
                            dismiss()
                        }
                    }
                } footer: {
                    Text("Sincronía no comparte tu clave en respaldos ni en texto visible.")
                }
            }
            .navigationTitle("Clave tributaria")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Configurar Descripción de Boleta (§9.3)

struct ConfigurarGlosasBoletaView: View {
    @AppStorage(GlosasBoletaStorage.keyPrestacion) private var prestacionPersonalizada = ""
    @AppStorage(GlosasBoletaStorage.keyPlantillaPresencial) private var plantillaPresencial = GlosasBoletaStorage.plantillaPresencialPorDefecto
    @AppStorage(GlosasBoletaStorage.keyPlantillaOnline) private var plantillaOnline = GlosasBoletaStorage.plantillaOnlinePorDefecto
    @AppStorage(GlosasBoletaStorage.keyForzarModalidad) private var incluirModalidadAutomatica = true
    @State private var expandirPersonalizacion = false

    var body: some View {
        Form {
            Section("Vista previa real en boleta") {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Presencial:")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                    Text(GlosasBoletaStorage.construirGlosa(modalidad: "Presencial", fecha: Date()))
                        .font(.footnote)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("Online:")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                    Text(GlosasBoletaStorage.construirGlosa(modalidad: "Online", fecha: Date()))
                        .font(.footnote)
                }
            }

            Section("Prestación principal") {
                TextField("Ej. PSICOTERAPIA, KINESIOLOGÍA...", text: $prestacionPersonalizada)
                    .textInputAutocapitalization(.characters)
                Toggle("Agregar modalidad automáticamente si falta", isOn: $incluirModalidadAutomatica)
                    .tint(TemaSalud.primario)
            }

            Section {
                DisclosureGroup("Personalizar texto avanzado", isExpanded: $expandirPersonalizacion) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Plantilla Presencial")
                            .font(.caption.weight(.semibold))
                        TextField("Plantilla", text: $plantillaPresencial, axis: .vertical)
                            .font(.caption)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Plantilla Online")
                            .font(.caption.weight(.semibold))
                        TextField("Plantilla", text: $plantillaOnline, axis: .vertical)
                            .font(.caption)
                    }
                    Button("Restablecer valores por defecto", role: .destructive) {
                        GlosasBoletaStorage.restablecerPorDefecto()
                    }
                }
            }
        }
        .navigationTitle("Descripción de boleta")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 9.5 Mensajes y Recordatorios (Ejemplo Real Primero + Personalización Colapsada)

struct PersonalizarPlantillasView: View {
    var body: some View {
        List {
            Section("Agenda y citas") {
                NavigationLink {
                    EditorPlantillaView(tipo: .confirmacionCita)
                } label: {
                    Label("Confirmación de cita", systemImage: "calendar.badge.checkmark")
                }
                NavigationLink {
                    EditorPlantillaView(tipo: .recordatorioSesion)
                } label: {
                    Label("Recordatorio de sesión", systemImage: "bell.badge")
                }
            }

            Section("Cobros pendientes") {
                NavigationLink {
                    EditorPlantillaView(tipo: .cobroWhatsApp)
                } label: {
                    Label("Cobro por WhatsApp", systemImage: "message")
                }
                NavigationLink {
                    EditorPlantillaView(tipo: .cobroCorreo)
                } label: {
                    Label("Cobro por correo", systemImage: "envelope")
                }
            }

            Section("Pagos y boletas") {
                NavigationLink {
                    EditorPlantillaView(tipo: .comprobantePago)
                } label: {
                    Label("Comprobante de pago", systemImage: "checkmark.circle")
                }
                NavigationLink {
                    EditorPlantillaView(tipo: .envioBoleta)
                } label: {
                    Label("Envío de boleta SII", systemImage: "doc.text")
                }
            }
        }
        .navigationTitle("Mensajes")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct EditorPlantillaView: View {
    let tipo: TipoPlantillaMensaje
    @State private var textoPlantilla: String = ""
    @State private var expandirEditor = false

    private let tokensCompatibles = [
        "{paciente}", "{receptor}", "{fecha}", "{hora}", "{monto}",
        "{modalidad}", "{link}", "{folio}", "{profesional}", "{datos_bancarios}", "{firma}"
    ]

    private var vistaPreviaReal: String {
        let pacEjemplo = Paciente(
            nombre: "Sofía Morales Castro",
            rut: "16.420.315-8",
            telefono: "+56 9 7234 5109",
            correo: "sofia.morales@ejemplo.cl",
            valorSesion: 40000
        )
        let citaEjemplo = Cita(
            pacienteID: pacEjemplo.id,
            nombrePaciente: pacEjemplo.nombre,
            fecha: Date(),
            modalidad: .online,
            linkReunion: PerfilStorage.linkReunionVirtual.isEmpty ? "https://meet.google.com/ejemplo" : PerfilStorage.linkReunionVirtual
        )
        let pagoEjemplo = Pago(pacienteID: pacEjemplo.id, nombrePaciente: pacEjemplo.nombre, citaID: citaEjemplo.id, monto: 40000, boletaEmitida: true, folioBoleta: 148)

        switch tipo {
        case .confirmacionCita:
            return PlantillasMensajesStorage.generarConfirmacionCita(paciente: pacEjemplo, fecha: Date(), modalidad: .online, linkVirtual: citaEjemplo.linkReunion)
        case .recordatorioSesion:
            return PlantillasMensajesStorage.generarRecordatorioSesion(cita: citaEjemplo, paciente: pacEjemplo)
        case .cobroWhatsApp:
            return PlantillasMensajesStorage.generarCobroWhatsApp(cita: citaEjemplo, paciente: pacEjemplo, monto: 40000)
        case .cobroCorreo:
            return PlantillasMensajesStorage.generarCobroCorreo(cita: citaEjemplo, paciente: pacEjemplo, monto: 40000)
        case .comprobantePago:
            return PlantillasMensajesStorage.generarComprobantePago(pago: pagoEjemplo, paciente: pacEjemplo, cita: citaEjemplo)
        case .envioBoleta:
            return PlantillasMensajesStorage.generarEnvioBoleta(pago: pagoEjemplo, paciente: pacEjemplo, receptor: pacEjemplo.receptorFiscal, folio: 148, urlBoleta: "https://appsincronia.cl/boleta/148", modalidad: "Online")
        }
    }

    var body: some View {
        Form {
            // Vista previa real PRIMERO (§9.5)
            Section("Así lo verá tu paciente") {
                Text(vistaPreviaReal)
                    .font(.subheadline)
                    .padding(.vertical, 4)
            }

            // Personalización colapsada con tokens tocables
            Section {
                DisclosureGroup("Personalizar mensaje", isExpanded: $expandirEditor) {
                    TextField("Plantilla", text: $textoPlantilla, axis: .vertical)
                        .lineLimit(5...12)
                        .onChange(of: textoPlantilla) { _, nuevo in
                            PlantillasMensajesStorage.guardarTexto(nuevo, para: tipo)
                        }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(tokensCompatibles, id: \.self) { token in
                                Button(token) {
                                    textoPlantilla += " \(token)"
                                    PlantillasMensajesStorage.guardarTexto(textoPlantilla, para: tipo)
                                }
                                .font(.caption.monospaced())
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    Button("Restablecer mensaje original", role: .destructive) {
                        PlantillasMensajesStorage.restablecer(tipo: tipo)
                        textoPlantilla = PlantillasMensajesStorage.obtenerTexto(para: tipo)
                    }
                }
            }
        }
        .navigationTitle(tipo.titulo)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            textoPlantilla = PlantillasMensajesStorage.obtenerTexto(para: tipo)
        }
    }
}

// MARK: - 9.6 Cuenta y Sincronización (Separa Cambios Recientes de Total Real §3 #9)

private struct MiCuentaYSincronizacionSubvistaView: View {
    @Environment(\.modelContext) private var context
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared

    @Query private var pacientes: [Paciente]
    @Query private var citas: [Cita]
    @Query private var pagos: [Pago]

    @State private var mostrarAuth = false
    @State private var expandirDetallesSync = false
    @State private var sincronizandoAhora = false

    var body: some View {
        Form {
            if !cloudManager.estaAutenticado {
                Section("Conectar cuenta Sincronía") {
                    Text("Sincroniza este iPhone con tu cuenta web de Sincronía para respaldo en la nube y Agenda online.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button("Iniciar sesión o crear cuenta") {
                        mostrarAuth = true
                    }
                    .font(.headline)
                }
            } else {
                Section("Cuenta conectada") {
                    if !cloudManager.nombreCompleto.isEmpty {
                        LabeledContent("Nombre", value: cloudManager.nombreCompleto)
                    }
                    LabeledContent("Correo", value: cloudManager.email)
                }

                Section("Estado de sincronización") {
                    if let fecha = cloudManager.ultimaSincronizacion {
                        LabeledContent("Última actualización", value: SincroniaFormato.fechaCompacta(fecha))
                    }
                    if let err = cloudManager.ultimoError, !err.isEmpty {
                        Text(err)
                            .font(.caption)
                            .foregroundStyle(TemaSalud.alerta)
                    }

                    Button {
                        sincronizandoAhora = true
                        Task {
                            try? await cloudManager.sincronizarAhora(context: context, silencioso: false)
                            sincronizandoAhora = false
                        }
                    } label: {
                        HStack {
                            Label(sincronizandoAhora ? "Sincronizando..." : "Sincronizar ahora", systemImage: "arrow.triangle.2.circlepath")
                            Spacer()
                            if sincronizandoAhora { ProgressView() }
                        }
                    }
                    .disabled(sincronizandoAhora)
                }

                // Desambiguación explícita: cambios recientes vs total real en consulta (§3 #9)
                Section {
                    DisclosureGroup("Ver detalles de tu consulta", isExpanded: $expandirDetallesSync) {
                        LabeledContent("Pacientes en este dispositivo", value: "\(pacientes.count)")
                        LabeledContent("Sesiones registradas", value: "\(citas.count)")
                        LabeledContent("Pagos registrados", value: "\(pagos.count)")
                        if let resumen = cloudManager.ultimoResumen, !resumen.isEmpty {
                            Text(resumen)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section {
                    Button("Cerrar sesión (mantener datos en el iPhone)", role: .destructive) {
                        cloudManager.cerrarSesion(conservarDatosLocales: true)
                    }
                }
            }
        }
        .navigationTitle("Cuenta y sincronización")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $mostrarAuth) {
            SincroniaCuentaAuthSheetView()
        }
    }
}

// MARK: - 9.7 Suscripción (Fuente Única de Plan + Cero Controles Debug en Release)

private struct MiSuscripcionSubvistaView: View {
    @ObservedObject private var storeManager = SincroniaStoreManager.shared
    @State private var mostrarPaywall = false

    private var plan: PlanEfectivoCuenta {
        storeManager.planEfectivo
    }

    var body: some View {
        Form {
            Section("Tu plan actual") {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(plan.tituloCorto)
                            .font(.headline)
                        Text(descripcionPlan)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    SincroniaPillBadge(
                        texto: plan.esProInterfaz ? "Activo" : "Gratis",
                        color: plan.esProInterfaz ? TemaSalud.exito : .secondary
                    )
                }
                .padding(.vertical, 4)

                Button(plan.esProInterfaz ? "Ver planes y beneficios PRO" : "Conocer Sincronía PRO") {
                    mostrarPaywall = true
                }
                .font(.subheadline.weight(.semibold))
            }

            Section("Compras anteriores") {
                Button("Restaurar suscripción") {
                    Task {
                        _ = try? await storeManager.restaurarCompras()
                    }
                }
            }

            #if DEBUG
            Section {
                Toggle("Simular PRO (solo interfaz Debug)", isOn: Binding(
                    get: { storeManager.estaSimulandoProDebug },
                    set: { nuevo in
                        Task { await storeManager.definirSimulacionDebug(nuevo) }
                    }
                ))
            } header: {
                Text("Herramientas de desarrollo")
            } footer: {
                Text("Visible solo en compilaciones Debug. No existe en App Store ni habilita emisión real en el servidor SII.")
            }
            #endif
        }
        .navigationTitle("Suscripción")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $mostrarPaywall) {
            PantallaPaywallView()
        }
    }

    private var descripcionPlan: String {
        switch plan {
        case .proAppStore:
            return "Suscripción PRO gestionada por App Store."
        case .proPruebaGratuita:
            return "Tienes acceso completo a boletas SII, Agenda online y reportes."
        case .proCuentaNube:
            return "Suscripción PRO vinculada a tu cuenta Sincronía."
        case .proSimuladoDebug:
            return "Simulación local de interfaz en compilación Debug."
        case .esencial:
            return "Agenda, pacientes y registro de cobros sin costo."
        }
    }
}

// MARK: - 9.8 Preferencias y Datos (Respaldos + Zona Peligrosa Aislada)

private struct MiPreferenciasYDatosSubvistaView: View {
    @Environment(\.modelContext) private var context
    @Query private var pacientes: [Paciente]
    @Query private var citas: [Cita]
    @Query private var pagos: [Pago]
    @Query private var bloqueos: [BloqueoAgenda]

    @AppStorage(AparienciaApp.defaultsKey) private var aparienciaRaw = AparienciaApp.system.rawValue
    @AppStorage("alertas_proximas_sesiones") private var alertasSesiones = true
    @AppStorage("alertas_inactividad_48h") private var alertasInactividad = true
    @AppStorage("preferir_gmail_envio") private var preferirGmail = true

    @State private var mostrarExportarRespaldo = false
    @State private var expandirZonaAvanzada = false
    @State private var confirmarVaciar = false
    @State private var textoEliminar = ""

    var body: some View {
        Form {
            Section("Apariencia") {
                Picker("Tema de la aplicación", selection: $aparienciaRaw) {
                    ForEach(AparienciaApp.allCases) { ap in
                        Text(ap.titulo).tag(ap.rawValue)
                    }
                }
            }

            Section("Notificaciones") {
                Toggle("Recordar sesiones 15 minutos antes", isOn: $alertasSesiones)
                    .tint(TemaSalud.primario)
                    .onChange(of: alertasSesiones) { _, activo in
                        if activo { GestorNotificaciones.solicitarPermiso() }
                    }
                Toggle("Recordatorio si pasan 48 horas sin actividad", isOn: $alertasInactividad)
                    .tint(TemaSalud.primario)
                    .onChange(of: alertasInactividad) { _, _ in
                        GestorNotificaciones.reprogramarRecordatorioInactividad(context: context)
                    }
                Toggle("Preferir Gmail al preparar correos", isOn: $preferirGmail)
                    .tint(TemaSalud.primario)
            }

            Section("Respaldo y portabilidad") {
                Button {
                    mostrarExportarRespaldo = true
                } label: {
                    Label("Exportar o restaurar respaldo completo", systemImage: "externaldrive.badge.checkmark")
                }
            }

            Section {
                DisclosureGroup("Zona avanzada", isExpanded: $expandirZonaAvanzada) {
                    Text("Usa esta opción solo si necesitas limpiar completamente los datos locales de este dispositivo.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button("Vaciar datos locales de la consulta", role: .destructive) {
                        textoEliminar = ""
                        confirmarVaciar = true
                    }
                }
            }
        }
        .navigationTitle("Preferencias y datos")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $mostrarExportarRespaldo) {
            ExportarRespaldoView()
        }
        .alert("Vaciar datos locales", isPresented: $confirmarVaciar) {
            TextField("Escribe ELIMINAR", text: $textoEliminar)
            Button("Vaciar ahora", role: .destructive) {
                guard textoEliminar.trimmingCharacters(in: .whitespacesAndNewlines) == "ELIMINAR" else { return }
                for p in pacientes { context.delete(p) }
                for c in citas { context.delete(c) }
                for g in pagos { context.delete(g) }
                for b in bloqueos { context.delete(b) }
                try? context.save()
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Se eliminarán \(pacientes.count) pacientes, \(citas.count) sesiones y \(pagos.count) pagos locales de este dispositivo. Escribe ELIMINAR para confirmar.")
        }
    }
}

// MARK: - 9.9 Ayuda (Onboarding, Soporte y Privacidad Clara)

private struct MiAyudaSubvistaView: View {
    @State private var mostrarOnboarding = false

    private var versionTexto: String {
        let ver = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.3"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
        return build.isEmpty ? "Versión \(ver)" : "Versión \(ver) (\(build))"
    }

    var body: some View {
        List {
            Section("Primeros pasos") {
                Button {
                    mostrarOnboarding = true
                } label: {
                    Label("Abrir asistente de configuración inicial", systemImage: "wand.and.stars")
                }
            }

            Section {
                if let urlSoporte = URL(string: "https://www.appsincronia.cl/soporte#soporte") {
                    Link(destination: urlSoporte) {
                        Label("Formulario de contacto en appsincronia.cl", systemImage: "safari")
                    }
                }
                Text("Escríbenos desde nuestro sitio web y responderemos directamente a tu correo.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("Soporte")
            }

            Section("Privacidad y documentos legales") {
                Text("En este iPhone tu respaldo local y tus datos de pacientes, agenda y cobros permanecen en el almacenamiento privado de tu app y tu clave tributaria SII se cifra en el Llavero del sistema. Si activas cuenta en la nube o Agenda online, los datos de agenda y facturación elegidos se sincronizan con appsincronia.cl.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if let urlPriv = URL(string: "\(SincroniaBackendConfig.baseURL)/privacidad") {
                    Link("Política de Privacidad", destination: urlPriv)
                }
                if let urlTerm = URL(string: "\(SincroniaBackendConfig.baseURL)/terminos") {
                    Link("Términos del Servicio", destination: urlTerm)
                }
            }

            Section {
                LabeledContent("Aplicación", value: "Sincronía")
                LabeledContent("Versión", value: versionTexto)
            }
        }
        .navigationTitle("Ayuda")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $mostrarOnboarding) {
            PantallaBienvenidaOnboardingView(alFinalizar: {})
        }
    }
}
