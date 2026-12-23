import SwiftUI

// MARK: - Tarjeta Destacada de Página de Agendamiento (Inicio y Mi Consulta)

struct TarjetaDestacadaAgendaPublicaView: View {
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared
    @ObservedObject private var bookingCache = SincroniaBookingCache.shared

    var compacto: Bool = false
    var onConfigurar: () -> Void

    @State private var enlaceCopiado = false

    private var urlPublica: String {
        bookingCache.publicUrl
    }

    var body: some View {
        VStack(alignment: .leading, spacing: compacto ? 10 : 12) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: 10) {
                    cabeceraTexto
                    Spacer(minLength: 6)
                    badgeEstado
                }
                VStack(alignment: .leading, spacing: 6) {
                    cabeceraTexto
                    badgeEstado
                }
            }

            if cloudManager.estaAutenticado && bookingCache.enabled && !urlPublica.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text(urlPublica.replacingOccurrences(of: "https://", with: ""))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(TemaSalud.primario)
                        .textSelection(.enabled)

                    if bookingCache.pendingReviewsCount > 0 {
                        SincroniaPillBadge(
                            texto: "\(bookingCache.pendingReviewsCount) reseña(s) por aprobar",
                            icono: "star.fill",
                            color: TemaSalud.advertencia
                        )
                    }
                }

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        botonCopiarLink
                        if let url = URL(string: urlPublica) {
                            ShareLink(item: url) {
                                Label("Compartir", systemImage: "square.and.arrow.up")
                            }
                            .buttonStyle(SincroniaSecondaryButtonStyle(minHeight: 44, cornerRadius: 14, compacto: true))
                        }
                        botonConfigurar(primario: false)
                    }

                    VStack(spacing: 8) {
                        HStack(spacing: 8) {
                            botonCopiarLink
                            if let url = URL(string: urlPublica) {
                                ShareLink(item: url) {
                                    Label("Compartir", systemImage: "square.and.arrow.up")
                                }
                                .buttonStyle(SincroniaSecondaryButtonStyle(minHeight: 44, cornerRadius: 14, compacto: true))
                            }
                        }
                        botonConfigurar(primario: false)
                    }
                }
            } else {
                Text(
                    cloudManager.estaAutenticado
                        ? "Activa tu enlace propio (appsincronia.cl/agendar/tu-nombre) para que tus pacientes reserven hora en tus espacios disponibles, sin mensajes ida y vuelta."
                        : "Crea tu enlace web personal para que tus pacientes reserven hora directo en tu agenda disponible, sin cruces de horario ni comisiones."
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

                botonConfigurar(primario: true)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(
                    (bookingCache.enabled ? TemaSalud.exito : TemaSalud.primario).opacity(0.26),
                    lineWidth: 1.2
                )
        )
        .task {
            if cloudManager.estaAutenticado && bookingCache.settings == nil {
                await cloudManager.refrescarAgendaPublicaSilencioso()
            }
        }
    }

    private var cabeceraTexto: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(TemaSalud.primario.opacity(0.14))
                    .frame(width: 38, height: 38)
                Image(systemName: "globe")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(TemaSalud.primario)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Agenda online")
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                Text(compacto ? "Comparte tu enlace para que pacientes reserven hora directo" : "Configura enlace, horarios y prestaciones")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var badgeEstado: some View {
        SincroniaPillBadge(
            texto: cloudManager.estaAutenticado
                ? (bookingCache.enabled ? "Activa" : "Desactivada")
                : "Requiere cuenta",
            icono: bookingCache.enabled ? "checkmark.circle.fill" : "calendar.badge.clock",
            color: bookingCache.enabled ? TemaSalud.exito : TemaSalud.primario
        )
    }

    private var botonCopiarLink: some View {
        Button {
            UIPasteboard.general.string = urlPublica
            enlaceCopiado = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                enlaceCopiado = false
            }
        } label: {
            Label(enlaceCopiado ? "Copiado" : "Copiar enlace", systemImage: enlaceCopiado ? "checkmark" : "doc.on.doc")
        }
        .buttonStyle(SincroniaSecondaryButtonStyle(color: enlaceCopiado ? TemaSalud.exito : TemaSalud.primario, minHeight: 44, cornerRadius: 14, compacto: true))
    }

    @ViewBuilder
    private func botonConfigurar(primario: Bool) -> some View {
        if primario {
            Button(action: onConfigurar) {
                Label(
                    bookingCache.enabled ? "Configurar" : "Activar Agenda online",
                    systemImage: bookingCache.enabled ? "slider.horizontal.3" : "arrow.right.circle.fill"
                )
            }
            .buttonStyle(SincroniaPrimaryButtonStyle(minHeight: 48, cornerRadius: 14))
        } else {
            Button(action: onConfigurar) {
                Label(
                    bookingCache.enabled ? "Configurar" : "Activar Agenda online",
                    systemImage: bookingCache.enabled ? "slider.horizontal.3" : "arrow.right.circle.fill"
                )
            }
            .buttonStyle(SincroniaSecondaryButtonStyle(color: .primary, minHeight: 44, cornerRadius: 14, compacto: true))
        }
    }
}

// MARK: - Vista Completa de Configuración de Página de Agendamiento

private struct DraftNuevaPrestacionBookingSheet: Identifiable {
    let id = UUID()
    var item: WebBookingServiceItemDTO
}

struct SincroniaBookingConfigView: View {
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared
    @ObservedObject private var bookingCache = SincroniaBookingCache.shared
    @Environment(\.openURL) private var openURL

    @State private var draft: WebBookingSettingsDTO?
    @State private var cargando = false
    @State private var guardando = false
    @State private var hayCambios = false
    @State private var slugMensaje: (ok: Bool, texto: String)?
    @State private var errorMsg = ""
    @State private var avisoMsg = ""
    @State private var mostrarAviso = false
    @State private var mostrarAuthSheet = false
    @State private var nuevaPrestacionSheet: DraftNuevaPrestacionBookingSheet?

    @State private var horarioLocal: [String: [WebBookingTimeWindowDTO]] = SincroniaBookingCache.shared.localScheduleFallback
        ?? SincroniaBookingScheduleHelper.horarioEstandarSemana()
    @State private var metaHorasLocal: Double = AnaliticaConfigStorage.metaHorasSemanales

    private let zonasHorarias: [(id: String, nombre: String)] = [
        ("America/Santiago", "Hora de Chile continental"),
        ("America/Argentina/Buenos_Aires", "Argentina (Buenos Aires)"),
        ("America/Bogota", "Colombia (Bogotá)"),
        ("America/Lima", "Perú (Lima)"),
        ("America/Mexico_City", "México (CDMX)"),
        ("America/Montevideo", "Uruguay (Montevideo)"),
        ("Europe/Madrid", "España (Madrid)")
    ]

    var body: some View {
        Form {
            if !cloudManager.estaAutenticado {
                seccionCuentaRequerida
                seccionHorarioLocalOffline
            } else if cargando && draft == nil {
                Section {
                    HStack(spacing: 12) {
                        ProgressView()
                        Text("Cargando configuración de Agenda Pública...")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 8)
                }
            } else if let current = draft {
                formularioAgendaPublica(bindingDraft(current))
            } else {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(errorMsg.isEmpty ? "No se pudo cargar tu Agenda Pública." : errorMsg)
                            .font(.subheadline)
                            .foregroundStyle(TemaSalud.alerta)
                        Button {
                            Task { await cargarConfiguracion() }
                        } label: {
                            Label("Reintentar", systemImage: "arrow.clockwise")
                                .font(.subheadline.bold())
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("Sitio Personal de Reservas")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if cloudManager.estaAutenticado {
                await cargarConfiguracion()
            }
        }
        .sheet(isPresented: $mostrarAuthSheet) {
            SincroniaCuentaAuthSheetView {
                Task { await cargarConfiguracion() }
            }
        }
        .sheet(item: $nuevaPrestacionSheet) { borrador in
            NavigationStack {
                EditorPrestacionBookingView(
                    itemInicial: borrador.item,
                    esNueva: true,
                    puedeEliminar: false,
                    alGuardar: { nueva in
                        guard var copy = draft else { return }
                        copy.services.append(nueva)
                        draft = copy
                        hayCambios = true
                        Task { await guardarCambios() }
                    },
                    alEliminar: {}
                )
            }
        }
        .alert("Agenda Pública", isPresented: $mostrarAviso) {
            Button("Aceptar", role: .cancel) { }
        } message: {
            Text(avisoMsg)
        }
    }

    private var seccionCuentaRequerida: some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Image(systemName: "globe")
                        .font(.title2)
                        .foregroundStyle(TemaSalud.primario)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Publica tu Página Web de Reservas")
                            .font(.headline)
                        Text("Para generar tu enlace propio (appsincronia.cl/agendar/tu-nombre) y sincronizar horas libres en tiempo real, conecta tu Cuenta Sincronía.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Button {
                    mostrarAuthSheet = true
                } label: {
                    HStack {
                        Spacer()
                        Label("Iniciar Sesión o Crear Cuenta Gratis", systemImage: "person.crop.circle.badge.plus")
                            .font(.subheadline.bold())
                        Spacer()
                    }
                    .padding(.vertical, 10)
                    .background(TemaSalud.primario)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(.vertical, 4)
        }
    }

    private var seccionHorarioLocalOffline: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Text("Puedes preconfigurar tu horario semanal ahora; se usará en tu Tasa de Ocupación en Analítica y al activar tu página pública.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Stepper(value: $metaHorasLocal, in: 1...80, step: 1) {
                    HStack {
                        Text("Meta semanal referencial")
                            .font(.subheadline)
                        Spacer()
                        Text("\(Int(metaHorasLocal)) hrs/sem")
                            .font(.subheadline.bold())
                            .foregroundStyle(TemaSalud.primario)
                    }
                }
                .onChange(of: metaHorasLocal) { _, val in
                    AnaliticaConfigStorage.metaHorasSemanales = val
                }
            }

            HorarioSemanalAgendaEditor(schedule: $horarioLocal) {
                SincroniaBookingCache.shared.guardarHorarioLocal(horarioLocal)
            }
        } header: {
            Text("Horario Clínico Local (Offline y Analítica)")
        }
    }

    private func bindingDraft(_ fallback: WebBookingSettingsDTO) -> Binding<WebBookingSettingsDTO> {
        Binding(
            get: { draft ?? fallback },
            set: { nuevo in
                draft = nuevo
                hayCambios = true
            }
        )
    }

    @ViewBuilder
    private func formularioAgendaPublica(_ d: Binding<WebBookingSettingsDTO>) -> some View {
        Section {
            Toggle(isOn: Binding(
                get: { d.wrappedValue.enabled },
                set: { activo in
                    var next = d.wrappedValue
                    next.enabled = activo
                    if next.slug.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        next.slug = next.suggestedSlug
                    }
                    d.wrappedValue = next
                }
            )) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Activar Sitio Personal de Reservas")
                        .font(.subheadline.bold())
                    Text("Tus pacientes podrán elegir horario y modalidad directo según tu agenda libre.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .tint(TemaSalud.primario)

            VStack(alignment: .leading, spacing: 8) {
                Text("Enlace personalizado")
                    .font(.footnote.bold())
                    .foregroundStyle(.secondary)

                HStack(spacing: 6) {
                    Text("appsincronia.cl/agendar/")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    TextField(d.wrappedValue.suggestedSlug, text: Binding(
                        get: { d.wrappedValue.slug },
                        set: { val in
                            slugMensaje = nil
                            let filtrado = val.lowercased().replacingOccurrences(
                                of: "[^a-z0-9-]",
                                with: "-",
                                options: .regularExpression
                            )
                            var next = d.wrappedValue
                            next.slug = filtrado
                            d.wrappedValue = next
                        }
                    ))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.subheadline.bold())
                }
                .padding(10)
                .background(TemaSalud.fondoSuave)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        botonVerificarSlug(d.wrappedValue)
                        if !d.wrappedValue.publicUrl.isEmpty {
                            botonCopiarEnlacePublico(d.wrappedValue.publicUrl)
                            botonAbrirEnNavegador(d.wrappedValue)
                        }
                    }
                    VStack(spacing: 8) {
                        botonVerificarSlug(d.wrappedValue)
                        if !d.wrappedValue.publicUrl.isEmpty {
                            HStack(spacing: 8) {
                                botonCopiarEnlacePublico(d.wrappedValue.publicUrl)
                                botonAbrirEnNavegador(d.wrappedValue)
                            }
                        }
                    }
                }

                if let msg = slugMensaje {
                    Text(msg.texto)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(msg.ok ? TemaSalud.exito : TemaSalud.alerta)
                }
            }
            .padding(.vertical, 4)
        } header: {
            Text("Estado y Enlace Público")
        }

        Section("Presentación Profesional") {
            TextField("Especialidad / Subtítulo público", text: d.headline)
            VStack(alignment: .leading, spacing: 4) {
                Text("Bienvenida o indicaciones (opcional)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                TextField("Ej: Sesiones de 50 min presenciales u online...", text: d.bio, axis: .vertical)
                    .lineLimit(3...6)
            }
            Picker("Zona horaria", selection: d.timezone) {
                ForEach(zonasHorarias, id: \.id) { tz in
                    Text(tz.nombre).tag(tz.id)
                }
            }
        }

        Section("Modalidades y Prestaciones") {
            let modsBinding = d.modalities
            Toggle("Atención Online (Telemedicina)", isOn: Binding(
                get: { modsBinding.wrappedValue.contains("Online") },
                set: { on in toggleModality("Online", active: on, list: modsBinding) }
            ))
            Toggle("Atención Presencial", isOn: Binding(
                get: { modsBinding.wrappedValue.contains("Presencial") },
                set: { on in toggleModality("Presencial", active: on, list: modsBinding) }
            ))

            ForEach(Array(d.wrappedValue.services.enumerated()), id: \.element.id) { idx, item in
                NavigationLink {
                    EditorPrestacionBookingView(
                        itemInicial: item,
                        esNueva: false,
                        puedeEliminar: d.wrappedValue.services.count > 1,
                        alGuardar: { editada in
                            var copy = d.wrappedValue
                            if idx < copy.services.count {
                                copy.services[idx] = editada
                                d.wrappedValue = copy
                                Task { await guardarCambios() }
                            }
                        },
                        alEliminar: {
                            var copy = d.wrappedValue
                            if idx < copy.services.count && copy.services.count > 1 {
                                copy.services.remove(at: idx)
                                d.wrappedValue = copy
                                Task { await guardarCambios() }
                            }
                        }
                    )
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.nombre.isEmpty ? "Sesión sin nombre" : item.nombre)
                                .font(.subheadline.bold())
                            Text("\(item.duracion) min • \(formatearPesos(item.precio))")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 2)
                }
            }

            Button {
                let current = d.wrappedValue
                let n = current.services.count + 1
                nuevaPrestacionSheet = DraftNuevaPrestacionBookingSheet(
                    item: WebBookingServiceItemDTO(
                        id: "srv_\(Int(Date().timeIntervalSince1970))_\(n)",
                        nombre: "Sesión \(n)",
                        duracion: 50,
                        precio: 35000,
                        modalidades: current.modalities.isEmpty ? ["Online", "Presencial"] : current.modalities,
                        descripcion: ""
                    )
                )
            } label: {
                Label("Agregar prestación", systemImage: "plus.circle.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(TemaSalud.primario)
            }
        }

        Section("Horario Semanal de Atención") {
            HorarioSemanalAgendaEditor(schedule: d.weeklySchedule)
        }

        Section("Reglas y Preferencias de Reserva") {
            ReglaTiempoCarruselRow(
                titulo: "Intervalo entre inicios",
                valorTexto: "Cada \(d.wrappedValue.slotStepMinutes) min",
                seleccion: d.slotStepMinutes,
                valores: Array(1...120),
                etiquetaValor: { m in "Cada \(m) min" },
                alCambiar: {}
            )
            ReglaTiempoCarruselRow(
                titulo: "Descanso entre sesiones",
                valorTexto: d.wrappedValue.bufferMinutes == 0 ? "Sin pausa" : "\(d.wrappedValue.bufferMinutes) min",
                seleccion: d.bufferMinutes,
                valores: Array(0...120),
                etiquetaValor: { m in m == 0 ? "Sin pausa (0 min)" : "\(m) minutos" },
                alCambiar: {}
            )
            ReglaTiempoCarruselRow(
                titulo: "Anticipación mínima",
                valorTexto: d.wrappedValue.minNoticeHours == 0
                    ? "Sin mínimo"
                    : SincroniaFormato.plural(d.wrappedValue.minNoticeHours, "hora antes", "horas antes"),
                seleccion: d.minNoticeHours,
                valores: Array(0...168),
                etiquetaValor: { h in h == 0 ? "Sin mínimo" : SincroniaFormato.plural(h, "hora antes", "horas antes") },
                alCambiar: {}
            )
            ReglaTiempoCarruselRow(
                titulo: "Ventana futura visible",
                valorTexto: SincroniaFormato.plural(d.wrappedValue.maxAdvanceDays, "día", "días"),
                seleccion: d.maxAdvanceDays,
                valores: Array(1...365),
                etiquetaValor: { days in "Próximos \(SincroniaFormato.plural(days, "día", "días"))" },
                alCambiar: {}
            )
            ReglaTiempoCarruselRow(
                titulo: "Reagendar / cancelar online",
                valorTexto: d.wrappedValue.cancelNoticeHours < 0
                    ? "Deshabilitado"
                    : (d.wrappedValue.cancelNoticeHours == 0
                       ? "Sin mínimo"
                       : SincroniaFormato.plural(d.wrappedValue.cancelNoticeHours, "hora antes", "horas antes")),
                seleccion: d.cancelNoticeHours,
                valores: Array(-1...168),
                etiquetaValor: { h in
                    if h < 0 { return "Deshabilitar cambios online" }
                    if h == 0 { return "Sin anticipación (0 h)" }
                    return "Hasta \(SincroniaFormato.plural(h, "hora", "horas")) antes"
                },
                alCambiar: {}
            )

            Toggle("Exigir RUT chileno al reservar", isOn: d.requireRut)
            Toggle("Mostrar arancel referencial", isOn: d.showPrices)
            Toggle("Mostrar datos de transferencia al confirmar", isOn: d.showTransferDetails)
            Toggle("Mostrar redes sociales de mi perfil", isOn: d.showSocialLinks)
            Toggle("Avisarme por correo ante cada reserva/cambio", isOn: d.notifyEmail)
        }

        Section("Evaluaciones de Pacientes") {
            Toggle("Permitir evaluaciones (1 a 5 estrellas)", isOn: d.reviewsEnabled)
            if d.wrappedValue.reviewsEnabled {
                Toggle("Mostrar evaluaciones aprobadas en página pública", isOn: d.reviewsShowPublic)
                Toggle("Enviar invitación automática post-sesión", isOn: d.reviewsAutoEmail)
                if d.wrappedValue.reviewsAutoEmail {
                    Picker("Demora de invitación", selection: d.reviewsEmailDelayHours) {
                        Text("1 hora después").tag(1)
                        Text("2 horas después").tag(2)
                        Text("4 horas después").tag(4)
                        Text("12 horas después").tag(12)
                        Text("24 horas después").tag(24)
                    }
                }
            }

            if let reviews = d.wrappedValue.reviews, !reviews.isEmpty {
                NavigationLink {
                    ModeracionEvaluacionesBookingView(reviews: reviews) {
                        await cargarConfiguracion()
                    }
                } label: {
                    HStack {
                        Text("Moderar evaluaciones")
                        Spacer()
                        let pend = d.wrappedValue.reviewsStats?.pendingCount ?? 0
                        SincroniaPillBadge(
                            texto: pend > 0 ? "\(pend) pendiente(s)" : "\(reviews.count) total",
                            color: pend > 0 ? TemaSalud.advertencia : TemaSalud.exito
                        )
                    }
                }
            }
        }

        if let bookings = d.wrappedValue.bookings, !bookings.isEmpty {
            Section("Últimas Reservas Online (\(bookings.count))") {
                ForEach(bookings.prefix(6)) { b in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(b.patientName)
                                .font(.subheadline.bold())
                            Text(b.serviceName + (b.modalidad.map { " • \($0)" } ?? ""))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        SincroniaPillBadge(
                            texto: b.status == "cancelled" ? "Cancelada" : (b.status == "rescheduled" ? "Reagendada" : "Confirmada"),
                            color: b.status == "cancelled" ? TemaSalud.alerta : TemaSalud.exito
                        )
                    }
                    .padding(.vertical, 2)
                }
            }
        }

        Section {
            Button {
                Task { await guardarCambios() }
            } label: {
                HStack(spacing: 8) {
                    if guardando {
                        ProgressView().tint(.white)
                    }
                    Text(guardando ? "Guardando..." : (hayCambios ? "Guardar cambios" : "Configuración guardada"))
                }
            }
            .buttonStyle(SincroniaPrimaryButtonStyle())
            .disabled(guardando)
            .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
            .listRowBackground(Color.clear)
        }
    }

    private func toggleModality(_ mod: String, active: Bool, list: Binding<[String]>) {
        var current = list.wrappedValue
        if active {
            if !current.contains(mod) { current.append(mod) }
        } else if current.count > 1 {
            current.removeAll { $0 == mod }
        }
        list.wrappedValue = current
    }

    private func botonVerificarSlug(_ current: WebBookingSettingsDTO) -> some View {
        Button {
            Task { await verificarSlug(current.slug.isEmpty ? current.suggestedSlug : current.slug) }
        } label: {
            Label("Verificar", systemImage: "checkmark.shield")
                .font(.footnote.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .padding(.horizontal, 10)
                .background(TemaSalud.fondoSuave)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func botonCopiarEnlacePublico(_ url: String) -> some View {
        Button {
            UIPasteboard.general.string = url
            avisoMsg = "Enlace copiado: \(url)"
            mostrarAviso = true
        } label: {
            Label("Copiar link", systemImage: "doc.on.doc")
                .font(.footnote.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .padding(.horizontal, 10)
                .background(TemaSalud.primario.opacity(0.12))
                .foregroundStyle(TemaSalud.primario)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func botonAbrirEnNavegador(_ current: WebBookingSettingsDTO) -> some View {
        Button {
            Task {
                if hayCambios {
                    await guardarCambios()
                }
                let finalUrl = draft?.publicUrl ?? current.publicUrl
                if let url = URL(string: finalUrl) {
                    openURL(url)
                }
            }
        } label: {
            Label("Abrir", systemImage: "safari")
                .font(.footnote.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .padding(.horizontal, 10)
                .background(TemaSalud.indigo.opacity(0.12))
                .foregroundStyle(TemaSalud.indigo)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func cargarConfiguracion() async {
        cargando = true
        errorMsg = ""
        defer { cargando = false }
        do {
            let res = try await cloudManager.obtenerConfigAgendaPublica()
            draft = res
            hayCambios = false
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func verificarSlug(_ raw: String) async {
        do {
            let res = try await cloudManager.verificarSlugAgendaPublica(raw)
            slugMensaje = (res.available, res.message)
            if !res.slug.isEmpty, var cur = draft {
                cur.slug = res.slug
                if !res.publicUrl.isEmpty { cur.publicUrl = res.publicUrl }
                draft = cur
            }
        } catch {
            slugMensaje = (false, error.localizedDescription)
        }
    }

    private func guardarCambios() async {
        guard let current = draft else { return }
        guardando = true
        defer { guardando = false }
        do {
            let saved = try await cloudManager.guardarConfigAgendaPublica(current)
            draft = saved
            hayCambios = false
            avisoMsg = saved.enabled
                ? "Tu Sitio Personal de Reservas está activo en \(saved.publicUrl)."
                : "Configuración guardada correctamente."
            mostrarAviso = true
        } catch {
            avisoMsg = error.localizedDescription
            mostrarAviso = true
        }
    }
}

// MARK: - Subvistas Editor de Horario, Prestaciones y Moderación

enum SincroniaBookingScheduleHelper {
    static let diasSemana: [(key: String, label: String)] = [
        ("1", "Lunes"), ("2", "Martes"), ("3", "Miércoles"),
        ("4", "Jueves"), ("5", "Viernes"), ("6", "Sábado"), ("7", "Domingo")
    ]

    static func horarioEstandarSemana() -> [String: [WebBookingTimeWindowDTO]] {
        [
            "1": [.init(start: "09:00", end: "13:00"), .init(start: "15:00", end: "19:00")],
            "2": [.init(start: "09:00", end: "13:00"), .init(start: "15:00", end: "19:00")],
            "3": [.init(start: "09:00", end: "13:00"), .init(start: "15:00", end: "19:00")],
            "4": [.init(start: "09:00", end: "13:00"), .init(start: "15:00", end: "19:00")],
            "5": [.init(start: "09:00", end: "13:00"), .init(start: "15:00", end: "18:00")],
            "6": [],
            "7": []
        ]
    }
}

struct HorarioSemanalAgendaEditor: View {
    @Binding var schedule: [String: [WebBookingTimeWindowDTO]]
    var onChange: () -> Void = {}

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                presetBtn("Jornada continua") {
                    for d in SincroniaBookingScheduleHelper.diasSemana {
                        schedule[d.key] = ["1", "2", "3", "4", "5"].contains(d.key)
                            ? [.init(start: "08:00", end: "20:00")]
                            : []
                    }
                    onChange()
                }
                presetBtn("Mañana y tarde") {
                    schedule = SincroniaBookingScheduleHelper.horarioEstandarSemana()
                    onChange()
                }
                presetBtn("Copiar Lunes") {
                    let base = (schedule["1"] ?? []).isEmpty
                        ? [WebBookingTimeWindowDTO(start: "09:00", end: "18:00")]
                        : (schedule["1"] ?? [])
                    for d in SincroniaBookingScheduleHelper.diasSemana {
                        schedule[d.key] = base
                    }
                    onChange()
                }
            }
            .padding(.vertical, 2)
        }

        ForEach(SincroniaBookingScheduleHelper.diasSemana, id: \.key) { dia in
            let ventanas = schedule[dia.key] ?? []
            let activo = !ventanas.isEmpty
            VStack(alignment: .leading, spacing: 8) {
                Toggle(isOn: Binding(
                    get: { activo },
                    set: { on in
                        schedule[dia.key] = on
                            ? [.init(start: "09:00", end: "13:00"), .init(start: "15:00", end: "19:00")]
                            : []
                        onChange()
                    }
                )) {
                    HStack {
                        Text(dia.label)
                            .font(.subheadline.bold())
                        if !activo {
                            Text("No disponible")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .tint(TemaSalud.primario)

                if activo {
                    ForEach(Array(ventanas.enumerated()), id: \.offset) { idx, win in
                        BloqueHorarioCarruselRow(
                            titulo: "\(win.start) – \(win.end)",
                            inicio: bindingHora(dia: dia.key, idx: idx, esInicio: true),
                            fin: bindingHora(dia: dia.key, idx: idx, esInicio: false),
                            puedeEliminar: ventanas.count > 1,
                            alEliminar: {
                                var list = schedule[dia.key] ?? []
                                if idx < list.count {
                                    list.remove(at: idx)
                                    schedule[dia.key] = list
                                    onChange()
                                }
                            }
                        )
                    }

                    if ventanas.count < 4 {
                        Button {
                            var list = schedule[dia.key] ?? []
                            list.append(.init(start: "15:00", end: "19:00"))
                            schedule[dia.key] = list
                            onChange()
                        } label: {
                            Label("Agregar bloque", systemImage: "plus.circle")
                                .font(.footnote.bold())
                                .foregroundStyle(TemaSalud.primario)
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func presetBtn(_ titulo: String, action: @escaping () -> Void) -> some View {
        Button(titulo, action: action)
            .font(.footnote.bold())
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(TemaSalud.primario.opacity(0.12))
            .foregroundStyle(TemaSalud.primario)
            .clipShape(Capsule())
            .buttonStyle(.plain)
    }

    private func bindingHora(dia: String, idx: Int, esInicio: Bool) -> Binding<Date> {
        Binding(
            get: {
                let raw = esInicio
                    ? (schedule[dia]?[safe: idx]?.start ?? "09:00")
                    : (schedule[dia]?[safe: idx]?.end ?? "18:00")
                return dateFromHHMM(raw)
            },
            set: { newDate in
                var list = schedule[dia] ?? []
                guard idx < list.count else { return }
                let formatted = hhmmFromDate(newDate)
                if esInicio {
                    list[idx].start = formatted
                } else {
                    list[idx].end = formatted
                }
                schedule[dia] = list
                onChange()
            }
        )
    }

    private func dateFromHHMM(_ raw: String) -> Date {
        let parts = raw.split(separator: ":").compactMap { Int($0) }
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        comps.hour = parts.count == 2 ? parts[0] : 9
        comps.minute = parts.count == 2 ? parts[1] : 0
        return Calendar.current.date(from: comps) ?? Date()
    }

    private func hhmmFromDate(_ date: Date) -> String {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", comps.hour ?? 9, comps.minute ?? 0)
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

struct ReglaTiempoPreset: Identifiable, Hashable {
    let titulo: String
    let valor: Int
    var id: Int { valor }
}

struct ReglaTiempoCarruselRow: View {
    let titulo: String
    let valorTexto: String
    @Binding var seleccion: Int
    let valores: [Int]
    let etiquetaValor: (Int) -> String
    var presets: [ReglaTiempoPreset] = []
    var ejemplo: String? = nil
    var isExpandedExternal: Binding<Bool>? = nil
    var alCambiar: () -> Void = {}

    @State private var expandidoInterno = false

    private var expandidoBinding: Binding<Bool> {
        isExpandedExternal ?? $expandidoInterno
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            DisclosureGroup(isExpanded: expandidoBinding) {
                VStack(alignment: .leading, spacing: 8) {
                    if !presets.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(presets) { preset in
                                    let activo = seleccion == preset.valor
                                    Button {
                                        seleccion = preset.valor
                                        alCambiar()
                                    } label: {
                                        Text(preset.titulo)
                                            .font(.caption.weight(.semibold))
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(activo ? TemaSalud.primario : TemaSalud.fondoSuave)
                                            .foregroundStyle(activo ? .white : .primary)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    Picker(titulo, selection: Binding(
                        get: { seleccion },
                        set: { nuevo in
                            seleccion = nuevo
                            alCambiar()
                        }
                    )) {
                        ForEach(valores, id: \.self) { val in
                            Text(etiquetaValor(val)).tag(val)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(maxWidth: .infinity)
                    .frame(height: 145)
                    .clipped()
                }
            } label: {
                LabeledContent(titulo, value: valorTexto)
                    .contentShape(Rectangle())
            }

            if let ejemplo, !ejemplo.isEmpty {
                Text(ejemplo)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct BloqueHorarioCarruselRow: View {
    let titulo: String
    @Binding var inicio: Date
    @Binding var fin: Date
    let puedeEliminar: Bool
    let alEliminar: () -> Void

    @State private var expandido = false

    var body: some View {
        DisclosureGroup(isExpanded: $expandido) {
            VStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Inicio del bloque")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    DatePicker("Inicio", selection: $inicio, displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                        .frame(height: 120)
                        .clipped()
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Término del bloque")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    DatePicker("Término", selection: $fin, displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                        .frame(height: 120)
                        .clipped()
                }

                if puedeEliminar {
                    Button(role: .destructive) {
                        alEliminar()
                    } label: {
                        Label("Quitar este bloque", systemImage: "trash")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.borderless)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .padding(.vertical, 4)
        } label: {
            HStack {
                Text(titulo)
                    .font(.subheadline.weight(.medium).monospacedDigit())
                Spacer()
                Text("Elegir horas")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct EditorPrestacionBookingView: View {
    let esNueva: Bool
    let puedeEliminar: Bool
    let alGuardar: (WebBookingServiceItemDTO) -> Void
    let alEliminar: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var itemLocal: WebBookingServiceItemDTO

    init(
        itemInicial: WebBookingServiceItemDTO,
        esNueva: Bool,
        puedeEliminar: Bool,
        alGuardar: @escaping (WebBookingServiceItemDTO) -> Void,
        alEliminar: @escaping () -> Void
    ) {
        self.esNueva = esNueva
        self.puedeEliminar = puedeEliminar
        self.alGuardar = alGuardar
        self.alEliminar = alEliminar
        _itemLocal = State(initialValue: itemInicial)
    }

    private var nombreValido: Bool {
        !itemLocal.nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func confirmarGuardado() {
        guard nombreValido else { return }
        var final = itemLocal
        final.nombre = itemLocal.nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        final.descripcion = itemLocal.descripcion?.trimmingCharacters(in: .whitespacesAndNewlines)
        alGuardar(final)
        dismiss()
    }

    var body: some View {
        Form {
            Section("Detalle de la Prestación") {
                TextField("Nombre (ej: Sesión individual)", text: $itemLocal.nombre)
                Stepper("Duración: \(itemLocal.duracion) min", value: $itemLocal.duracion, in: 15...240, step: 5)
                HStack {
                    Text("Arancel (CLP)")
                    Spacer()
                    TextField("35000", value: $itemLocal.precio, format: .number)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                }
                TextField("Descripción opcional", text: Binding(
                    get: { itemLocal.descripcion ?? "" },
                    set: { itemLocal.descripcion = $0 }
                ), axis: .vertical)
            }

            Section {
                Button {
                    confirmarGuardado()
                } label: {
                    HStack {
                        Spacer()
                        Label(esNueva ? "Guardar nueva prestación" : "Guardar prestación", systemImage: "checkmark.circle.fill")
                            .font(.headline)
                        Spacer()
                    }
                    .foregroundStyle(.white)
                    .padding(.vertical, 6)
                }
                .listRowBackground(nombreValido ? TemaSalud.primario : Color.gray.opacity(0.4))
                .disabled(!nombreValido)
            }

            if puedeEliminar && !esNueva {
                Section {
                    Button("Eliminar prestación", role: .destructive) {
                        alEliminar()
                        dismiss()
                    }
                }
            }
        }
        .navigationTitle(esNueva ? "Nueva Prestación" : "Editar Prestación")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if esNueva {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Guardar") {
                    confirmarGuardado()
                }
                .bold()
                .disabled(!nombreValido)
            }
        }
    }
}

private struct ModeracionEvaluacionesBookingView: View {
    let reviews: [WebBookingReviewItemDTO]
    let onRefresh: () async -> Void

    @State private var replyDrafts: [String: String] = [:]
    @State private var procesandoId: String?

    var body: some View {
        List {
            ForEach(reviews) { rv in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(String(repeating: "★", count: max(1, min(5, rv.rating))))
                            .foregroundStyle(TemaSalud.advertencia)
                        Text(rv.patientName)
                            .font(.subheadline.bold())
                        Spacer()
                        SincroniaPillBadge(
                            texto: rv.status == "approved" ? "Publicada" : (rv.status == "pending" ? "Pendiente" : "Oculta"),
                            color: rv.status == "approved" ? TemaSalud.exito : (rv.status == "pending" ? TemaSalud.advertencia : .secondary)
                        )
                    }

                    if !rv.comment.isEmpty {
                        Text("“\(rv.comment)”")
                            .font(.footnote)
                    }
                    if !rv.privateFeedback.isEmpty {
                        Text("Feedback privado: \(rv.privateFeedback)")
                            .font(.footnote)
                            .foregroundStyle(TemaSalud.indigo)
                    }

                    TextField("Respuesta pública (opcional)", text: Binding(
                        get: { replyDrafts[rv.id] ?? rv.replyText },
                        set: { replyDrafts[rv.id] = $0 }
                    ), axis: .vertical)
                    .textFieldStyle(.roundedBorder)

                    HStack(spacing: 8) {
                        if rv.status != "approved" {
                            Button("Aprobar") {
                                moderar(rv.id, status: "approved", reply: replyDrafts[rv.id] ?? rv.replyText)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(TemaSalud.exito)
                        } else {
                            Button("Guardar resp.") {
                                moderar(rv.id, status: "approved", reply: replyDrafts[rv.id] ?? rv.replyText)
                            }
                            .buttonStyle(.bordered)
                        }
                        if rv.status != "rejected" {
                            Button("Ocultar") {
                                moderar(rv.id, status: "rejected", reply: replyDrafts[rv.id] ?? rv.replyText)
                            }
                            .buttonStyle(.bordered)
                        }
                        Button(role: .destructive) {
                            eliminar(rv.id)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.bordered)
                    }
                    .disabled(procesandoId == rv.id)
                }
                .padding(.vertical, 4)
            }
        }
        .navigationTitle("Evaluaciones")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func moderar(_ id: String, status: String?, reply: String?) {
        procesandoId = id
        Task {
            _ = try? await SincroniaCloudManager.shared.moderarEvaluacionAgendaPublica(
                id: id,
                status: status,
                replyText: reply
            )
            await onRefresh()
            procesandoId = nil
        }
    }

    private func eliminar(_ id: String) {
        procesandoId = id
        Task {
            _ = try? await SincroniaCloudManager.shared.eliminarEvaluacionAgendaPublica(id: id)
            await onRefresh()
            procesandoId = nil
        }
    }
}
