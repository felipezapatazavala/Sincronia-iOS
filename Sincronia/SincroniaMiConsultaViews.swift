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
    @ObservedObject private var avatarManager = SincroniaPerfilAvatarManager.shared
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var mostrarPerfilModal = false
    @State private var path: [MiConsultaSubdestino] = []
    @State private var confirmarCerrarSesion = false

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
            VStack(spacing: 0) {
                HStack(alignment: .center, spacing: 10) {
                    Text("Mi consulta")
                        .font(.largeTitle.bold())
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 8)
                    SincroniaBrandMark(mostrarTitulo: !dynamicTypeSize.isAccessibilitySize, size: 24)
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 6)
                .background(Color(.systemGroupedBackground))

                List {
                // Cabecera única de Mi perfil (tocar abre modal Cancelar/Guardar §05 y §11)
                Section {
                    Button {
                        mostrarPerfilModal = true
                    } label: {
                        HStack(spacing: 14) {
                            SincroniaAvatarPerfilView(
                                miniatura: avatarManager.miniaturaActual,
                                nombre: nombre,
                                size: 56
                            )

                            VStack(alignment: .leading, spacing: 3) {
                                Text(tituloProfesional)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Text(subtituloEspecialidad)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text("Editar mi perfil")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(TemaSalud.primario)
                            }
                            Spacer(minLength: 4)
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)
                        }
                        .padding(.vertical, 4)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Mi perfil, \(tituloProfesional), Editar mi perfil")
                }

                // Secciones ordenadas y limpias (§9)
                Section("Consulta y agenda") {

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
                        subtitulo: "Datos para recibir pagos y emitir boletas",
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

                if cloudManager.estaAutenticado {
                    Section {
                        Button(role: .destructive) {
                            confirmarCerrarSesion = true
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(TemaSalud.alerta)
                                    .frame(width: 28, height: 28)
                                    .background(TemaSalud.alerta.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                Text("Cerrar sesión")
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(TemaSalud.alerta)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .contentMargins(.top, 4, for: .scrollContent)
            }
            .navigationTitle("Mi consulta")
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: MiConsultaSubdestino.self) { destino in
                vistaDestino(destino)
            }
            .sheet(isPresented: $mostrarPerfilModal) {
                NavigationStack {
                    MiPerfilSubvistaView(esModal: true)
                }
            }
            .confirmationDialog("¿Cerrar sesión en Sincronía?", isPresented: $confirmarCerrarSesion, titleVisibility: .visible) {
                Button("Cerrar sesión", role: .destructive) {
                    cloudManager.cerrarSesion(conservarDatosLocales: true)
                }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Los datos guardados en este iPhone se mantendrán, pero dejarán de sincronizarse con la nube hasta que vuelvas a iniciar sesión.")
            }
            .onAppear {
                avatarManager.sincronizarDesdeAlmacenamiento()
                aplicarDestinoPendienteRouter()
            }
            .onChange(of: fotoData) { _, _ in
                avatarManager.sincronizarDesdeAlmacenamiento()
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
        SincroniaAvatarPerfilView(
            miniatura: avatarManager.miniaturaActual,
            nombre: nombre,
            size: 56
        )
        .overlay(alignment: .bottomTrailing) {
            Circle()
                .fill(Color(.systemBackground))
                .frame(width: 22, height: 22)
                .overlay {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(TemaSalud.primario)
                }
                .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
                .accessibilityHidden(true)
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
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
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

struct SincroniaFotoPerfilControl: View {
    let miniatura: UIImage?
    let nombre: String
    let tieneFoto: Bool
    @Binding var itemFotoSeleccionada: PhotosPickerItem?
    let alQuitarFoto: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 14))

        layout {
            SincroniaAvatarPerfilView(
                miniatura: miniatura,
                nombre: nombre,
                size: 64
            )

            VStack(alignment: .leading, spacing: 4) {
                PhotosPicker(selection: $itemFotoSeleccionada, matching: .images) {
                    HStack(spacing: 8) {
                        Image(systemName: "photo")
                            .font(.subheadline.weight(.semibold))
                            .frame(width: 24, height: 24, alignment: .center)
                        Text(tieneFoto ? "Cambiar foto" : "Agregar foto")
                            .font(.subheadline.weight(.semibold))
                            .multilineTextAlignment(.leading)
                    }
                    .foregroundStyle(TemaSalud.primario)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if tieneFoto {
                    Button(role: .destructive, action: alQuitarFoto) {
                        HStack(spacing: 8) {
                            Image(systemName: "trash")
                                .font(.subheadline.weight(.semibold))
                                .frame(width: 24, height: 24, alignment: .center)
                            Text("Quitar foto")
                                .font(.subheadline.weight(.semibold))
                                .multilineTextAlignment(.leading)
                        }
                        .foregroundStyle(TemaSalud.alerta)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - 9.1 Mi Perfil (Datos de contacto y redes sociales)

struct MiPerfilSubvistaView: View {
    var esModal: Bool = false
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var avatarManager = SincroniaPerfilAvatarManager.shared

    @State private var draftNombre = ""
    @State private var draftProfesion = ""
    @State private var draftCorreo = ""
    @State private var draftTelefono = ""
    @State private var draftDireccionConsulta = ""
    @State private var draftLinkReunionVirtual = ""
    @State private var draftInstagram = ""
    @State private var draftTiktok = ""
    @State private var draftFacebook = ""
    @State private var draftRedX = ""
    @State private var draftFotoData: Data? = nil
    @State private var draftMiniatura: UIImage? = nil
    @State private var itemFotoSeleccionada: PhotosPickerItem? = nil
    @State private var mensajeErrorFoto: String? = nil
    @State private var cargadoInicialmente = false

    @State private var expandirRedes = false

    private var tieneAlgunaRed: Bool {
        ![draftInstagram, draftTiktok, draftFacebook, draftRedX].allSatisfy {
            $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    var body: some View {
        Form {
            Section {
                SincroniaFotoPerfilControl(
                    miniatura: draftMiniatura,
                    nombre: draftNombre,
                    tieneFoto: draftFotoData != nil || draftMiniatura != nil,
                    itemFotoSeleccionada: $itemFotoSeleccionada,
                    alQuitarFoto: {
                        draftFotoData = nil
                        draftMiniatura = nil
                        mensajeErrorFoto = nil
                    }
                )
                .padding(.vertical, 4)

                if let mensajeErrorFoto {
                    Text(mensajeErrorFoto)
                        .font(.caption)
                        .foregroundStyle(TemaSalud.alerta)
                }
            } header: {
                Text("Foto de perfil")
            } footer: {
                Text("Visible solo para ti en Inicio y Mi consulta. Los cambios se aplican al guardar.")
            }

            Section("Identidad profesional") {
                TextField("Nombre completo (ej. Dra. Camila Valenzuela)", text: $draftNombre)
                    .textContentType(.name)
                TextField("Profesión o especialidad (ej. Psicología Clínica)", text: $draftProfesion)
            }

            Section {
                TextField("Correo de la consulta", text: $draftCorreo)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                TextField("WhatsApp profesional", text: $draftTelefono)
                    .keyboardType(.phonePad)
                TextField("Dirección de atención presencial", text: $draftDireccionConsulta)
                TextField("Enlace de videollamada", text: $draftLinkReunionVirtual)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            } header: {
                Text("Datos de contacto")
            } footer: {
                Text("Se usa en confirmaciones, recordatorios y en el encabezado de tus boletas.")
            }

            Section {
                DisclosureGroup(
                    tieneAlgunaRed ? "Redes sociales" : "Agregar redes sociales",
                    isExpanded: Binding(
                        get: { expandirRedes || tieneAlgunaRed },
                        set: { expandirRedes = $0 }
                    )
                ) {
                    TextField("Instagram (ej. @tucuenta)", text: $draftInstagram)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("TikTok (opcional)", text: $draftTiktok)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Facebook (opcional)", text: $draftFacebook)
                        .textInputAutocapitalization(.never)
                    TextField("X (opcional)", text: $draftRedX)
                        .textInputAutocapitalization(.never)
                }
            } footer: {
                Text("Opcional. Puedes mostrar estas redes en tu firma de mensajes y en tu Agenda online.")
            }
        }
        .navigationTitle("Mi perfil")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Cancelar") {
                    dismiss()
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Guardar") {
                    persistirCambios()
                    dismiss()
                }
                .fontWeight(.semibold)
            }
        }
        .onAppear {
            cargarDesdeAlmacenamiento()
        }
        .onChange(of: itemFotoSeleccionada) { _, nuevoItem in
            guard let nuevoItem else { return }
            Task {
                guard let data = try? await nuevoItem.loadTransferable(type: Data.self),
                      let comprimida = SincroniaPerfilAvatarManager.comprimirParaPerfil(data),
                      let miniatura = SincroniaPerfilAvatarManager.generarMiniatura(desde: comprimida, maxPixelSize: 192) else {
                    await MainActor.run {
                        mensajeErrorFoto = "No pudimos leer la imagen elegida. Prueba con otra foto."
                    }
                    return
                }
                await MainActor.run {
                    mensajeErrorFoto = nil
                    draftFotoData = comprimida
                    draftMiniatura = miniatura
                }
            }
        }
    }

    private func cargarDesdeAlmacenamiento() {
        let defaults = UserDefaults.standard
        draftNombre = defaults.string(forKey: "prof_nombre") ?? ""
        draftProfesion = PerfilStorage.profesion
        draftCorreo = defaults.string(forKey: "prof_correo") ?? ""
        draftTelefono = defaults.string(forKey: "prof_telefono") ?? ""
        draftDireccionConsulta = PerfilStorage.direccionConsulta
        draftLinkReunionVirtual = defaults.string(forKey: "prof_link_virtual") ?? ""
        draftInstagram = defaults.string(forKey: "prof_instagram") ?? ""
        draftTiktok = defaults.string(forKey: "prof_tiktok") ?? ""
        draftFacebook = defaults.string(forKey: "prof_facebook") ?? ""
        draftRedX = defaults.string(forKey: "prof_x") ?? ""
        draftFotoData = defaults.data(forKey: "prof_foto_data")
        if let raw = draftFotoData, !raw.isEmpty {
            draftMiniatura = SincroniaPerfilAvatarManager.generarMiniatura(desde: raw, maxPixelSize: 192)
            if draftMiniatura == nil {
                mensajeErrorFoto = "La foto guardada anteriormente no se pudo abrir. Puedes elegir una nueva o quitarla."
            }
        } else {
            draftMiniatura = nil
        }
        cargadoInicialmente = true
    }

    private func persistirSiEsModoPush() {
        guard !esModal, cargadoInicialmente else { return }
        persistirCambios()
    }

    private func persistirCambios() {
        let defaults = UserDefaults.standard
        defaults.set(draftNombre, forKey: "prof_nombre")
        defaults.set(draftProfesion, forKey: "prof_profesion")
        defaults.set(draftCorreo, forKey: "prof_correo")
        defaults.set(draftTelefono, forKey: "prof_telefono")
        defaults.set(draftDireccionConsulta, forKey: "prof_direccion")
        defaults.set(draftLinkReunionVirtual, forKey: "prof_link_virtual")
        defaults.set(draftInstagram, forKey: "prof_instagram")
        defaults.set(draftTiktok, forKey: "prof_tiktok")
        defaults.set(draftFacebook, forKey: "prof_facebook")
        defaults.set(draftRedX, forKey: "prof_x")
        if let draftFotoData {
            defaults.set(draftFotoData, forKey: "prof_foto_data")
        } else {
            defaults.removeObject(forKey: "prof_foto_data")
        }
        avatarManager.sincronizarDesdeAlmacenamiento()
    }
}

// MARK: - 9.2 Agenda Online Modular (Reducir Densidad + Agrupación de Horarios + Reglas Claras)

struct SincroniaAgendaOnlineModularView: View {
    var mostrarBotonCerrar: Bool = false
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared
    @ObservedObject private var bookingCache = SincroniaBookingCache.shared
    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var draft: WebBookingSettingsDTO? = nil
    @State private var cargando = false
    @State private var guardando = false
    @State private var hayCambios = false
    @State private var cambiosGuardadosToast = false
    @State private var errorMsg = ""
    @State private var mostrarAuth = false
    @State private var enlaceCopiado = false
    @State private var confirmarSalidaSinGuardar = false
    @State private var mostrarHorariosDisponibles = false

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
            } else if draft == nil {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("No pudimos cargar tu Agenda online.", systemImage: "wifi.exclamationmark")
                            .font(.subheadline.bold())
                            .foregroundStyle(TemaSalud.alerta)
                        Text(errorMsg.isEmpty ? "Revisa tu conexión e inténtalo nuevamente." : errorMsg)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Button("Reintentar") {
                            Task { await cargar() }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(TemaSalud.primario)
                    }
                    .padding(.vertical, 4)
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

                    if !current.enabled {
                        Label(
                            "Al desactivar tu Agenda online, tu enlace deja de aceptar nuevas reservas hasta que vuelvas a activarlo y guardes.",
                            systemImage: "pause.circle"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }

                    let enlaceSinPublicar = current.publicUrl.isEmpty
                        || (bookingCache.settings != nil && current.slug != bookingCache.settings?.slug && hayCambios)
                    let enlaceActivoPublicado = !current.publicUrl.isEmpty ? current.publicUrl : urlPublica

                    if current.enabled && !enlaceSinPublicar && !enlaceActivoPublicado.isEmpty,
                       let url = URL(string: enlaceActivoPublicado) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Tu enlace de reservas")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(enlaceActivoPublicado.replacingOccurrences(of: "https://", with: ""))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(TemaSalud.primario)
                                .lineLimit(2)

                            ShareLink(item: url) {
                                Label("Compartir mi agenda", systemImage: "square.and.arrow.up")
                            }
                            .buttonStyle(SincroniaPrimaryButtonStyle(minHeight: 48, cornerRadius: 14))

                            let accionesEnlaceLayout = dynamicTypeSize.isAccessibilitySize
                                ? AnyLayout(VStackLayout(spacing: 12))
                                : AnyLayout(HStackLayout(spacing: 12))
                            accionesEnlaceLayout {
                                Button {
                                    UIPasteboard.general.string = enlaceActivoPublicado
                                    enlaceCopiado = true
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { enlaceCopiado = false }
                                } label: {
                                    Label(
                                        enlaceCopiado ? "Copiado" : "Copiar enlace",
                                        systemImage: enlaceCopiado ? "checkmark" : "doc.on.doc"
                                    )
                                }
                                .buttonStyle(SincroniaSecondaryButtonStyle(color: enlaceCopiado ? TemaSalud.exito : TemaSalud.primario, minHeight: 44, cornerRadius: 14, compacto: true))

                                Button {
                                    openURL(url)
                                } label: {
                                    Label("Ver mi página", systemImage: "safari")
                                }
                                .buttonStyle(SincroniaSecondaryButtonStyle(minHeight: 44, cornerRadius: 14, compacto: true))
                            }
                        }
                        .padding(.top, 2)
                    } else if current.enabled && enlaceSinPublicar && !urlPublica.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Vista previa del enlace")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(urlPublica.replacingOccurrences(of: "https://", with: ""))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                            Text("Guarda los cambios para publicar este enlace y poder compartirlo.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                    }

                    Button {
                        mostrarHorariosDisponibles = true
                    } label: {
                        Label("Ver horarios disponibles", systemImage: "calendar.badge.clock")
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
                        SubvistaReglasReservaBookingView(
                            draft: bindingDraft(),
                            hayCambios: $hayCambios,
                            alAbrirVistaPrevia: { mostrarHorariosDisponibles = true }
                        )
                    } label: {
                        let avisoTexto = current.minNoticeHours == 0
                            ? "Sin anticipación mínima"
                            : "Con \(current.minNoticeHours) h de anticipación"
                        LabeledContent("Reglas de reserva", value: "\(avisoTexto) · Hasta \(current.maxAdvanceDays) días")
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
                        HStack(spacing: 8) {
                            if guardando {
                                ProgressView().tint(.white)
                                Text("Guardando...")
                            } else if cambiosGuardadosToast {
                                Label("Cambios guardados", systemImage: "checkmark.circle.fill")
                            } else {
                                Text("Guardar")
                            }
                        }
                    }
                    .buttonStyle(SincroniaPrimaryButtonStyle(color: cambiosGuardadosToast ? TemaSalud.exito : TemaSalud.primario))
                    .disabled(guardando || !hayCambios)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    .listRowBackground(Color.clear)
                }
            }
        }
        .navigationTitle("Agenda online")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(hayCambios || mostrarBotonCerrar)
        .toolbar {
            if hayCambios {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        confirmarSalidaSinGuardar = true
                    } label: {
                        Label("Atrás", systemImage: "chevron.left")
                    }
                }
            } else if mostrarBotonCerrar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cerrar") {
                        dismiss()
                    }
                }
            }
        }
        .confirmationDialog("Cambios sin guardar", isPresented: $confirmarSalidaSinGuardar, titleVisibility: .visible) {
            Button("Guardar cambios") {
                Task {
                    let ok = await guardar()
                    if ok { dismiss() }
                }
            }
            Button("Descartar cambios", role: .destructive) {
                hayCambios = false
                dismiss()
            }
            Button("Seguir editando", role: .cancel) {}
        } message: {
            Text("Tienes ajustes sin guardar en tu Agenda online.")
        }
        .task {
            if cloudManager.estaAutenticado && draft == nil {
                await cargar()
            }
        }
        .sheet(isPresented: $mostrarHorariosDisponibles) {
            VistaPreviaHorariosDisponiblesSheet(
                draft: draft ?? bookingCache.settings,
                horarioLocal: horarioLocal
            )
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

    @discardableResult
    private func guardar() async -> Bool {
        guard let actual = draft else { return false }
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
            return true
        } catch {
            errorMsg = error.localizedDescription
            return false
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

    @ViewBuilder
    private func etiquetaAccionEnlace(titulo: String, icono: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icono)
                .font(.caption.weight(.semibold))
            Text(titulo)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 36)
        .padding(.horizontal, 6)
        .background(TemaSalud.primario.opacity(0.12))
        .foregroundStyle(TemaSalud.primario)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .contentShape(Rectangle())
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
    var alAbrirVistaPrevia: () -> Void = {}

    @State private var reglaExpandida: String? = nil

    private func expandBinding(_ key: String) -> Binding<Bool> {
        Binding(
            get: { reglaExpandida == key },
            set: { nuevo in reglaExpandida = nuevo ? key : nil }
        )
    }

    private var ejemploAnticipacion: String {
        if draft.minNoticeHours == 0 {
            return "Pueden reservar de inmediato cualquier bloque abierto."
        }
        return "Ej.: si son las 10:00, verán horarios desde las \(String(format: "%02d:00", (10 + draft.minNoticeHours) % 24))."
    }

    var body: some View {
        Form {
            Section {
                ReglaTiempoCarruselRow(
                    titulo: "Anticipación mínima",
                    valorTexto: draft.minNoticeHours == 0
                        ? "Sin anticipación mínima"
                        : SincroniaFormato.plural(draft.minNoticeHours, "hora antes", "horas antes"),
                    seleccion: Binding(get: { draft.minNoticeHours }, set: { draft.minNoticeHours = $0 }),
                    valores: Array(0...168),
                    etiquetaValor: { h in
                        h == 0 ? "Sin anticipación mínima" : SincroniaFormato.plural(h, "hora antes", "horas antes")
                    },
                    presets: [
                        ReglaTiempoPreset(titulo: "Sin mínimo", valor: 0),
                        ReglaTiempoPreset(titulo: "2h", valor: 2),
                        ReglaTiempoPreset(titulo: "4h", valor: 4),
                        ReglaTiempoPreset(titulo: "12h", valor: 12),
                        ReglaTiempoPreset(titulo: "24h", valor: 24)
                    ],
                    ejemplo: ejemploAnticipacion,
                    isExpandedExternal: expandBinding("minNotice"),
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
                    presets: [
                        ReglaTiempoPreset(titulo: "7 días", valor: 7),
                        ReglaTiempoPreset(titulo: "15 días", valor: 15),
                        ReglaTiempoPreset(titulo: "30 días", valor: 30),
                        ReglaTiempoPreset(titulo: "60 días", valor: 60),
                        ReglaTiempoPreset(titulo: "90 días", valor: 90)
                    ],
                    ejemplo: "Los pacientes pueden agendar hasta \(SincroniaFormato.plural(draft.maxAdvanceDays, "día", "días")) hacia adelante.",
                    isExpandedExternal: expandBinding("maxAdvance"),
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
                    presets: [
                        ReglaTiempoPreset(titulo: "No permitir", valor: -1),
                        ReglaTiempoPreset(titulo: "Sin límite", valor: 0),
                        ReglaTiempoPreset(titulo: "12h", valor: 12),
                        ReglaTiempoPreset(titulo: "24h", valor: 24),
                        ReglaTiempoPreset(titulo: "48h", valor: 48)
                    ],
                    ejemplo: "Se reflejará automáticamente en el correo de confirmación.",
                    isExpandedExternal: expandBinding("cancelNotice"),
                    alCambiar: { hayCambios = true }
                )
            } header: {
                Text("Tiempos de reserva")
            }

            Section("Bloques de la agenda") {
                ReglaTiempoCarruselRow(
                    titulo: "Intervalo entre horarios",
                    valorTexto: "Cada \(draft.slotStepMinutes) min",
                    seleccion: Binding(get: { draft.slotStepMinutes }, set: { draft.slotStepMinutes = $0 }),
                    valores: Array(5...120),
                    etiquetaValor: { m in "Cada \(m) min" },
                    presets: [
                        ReglaTiempoPreset(titulo: "15 min", valor: 15),
                        ReglaTiempoPreset(titulo: "30 min", valor: 30),
                        ReglaTiempoPreset(titulo: "45 min", valor: 45),
                        ReglaTiempoPreset(titulo: "60 min", valor: 60)
                    ],
                    ejemplo: "Ej.: con intervalo de \(draft.slotStepMinutes) min se ofrecen turnos desde las 09:00 cada \(draft.slotStepMinutes) min.",
                    isExpandedExternal: expandBinding("slotStep"),
                    alCambiar: { hayCambios = true }
                )

                ReglaTiempoCarruselRow(
                    titulo: "Pausa entre sesiones",
                    valorTexto: draft.bufferMinutes == 0 ? "Sin pausa" : "\(draft.bufferMinutes) min",
                    seleccion: Binding(get: { draft.bufferMinutes }, set: { draft.bufferMinutes = $0 }),
                    valores: Array(0...120),
                    etiquetaValor: { m in m == 0 ? "Sin pausa (0 min)" : "\(m) min" },
                    presets: [
                        ReglaTiempoPreset(titulo: "Sin pausa", valor: 0),
                        ReglaTiempoPreset(titulo: "5 min", valor: 5),
                        ReglaTiempoPreset(titulo: "10 min", valor: 10),
                        ReglaTiempoPreset(titulo: "15 min", valor: 15)
                    ],
                    ejemplo: draft.bufferMinutes == 0 ? "Las sesiones pueden quedar seguidas." : "Deja \(draft.bufferMinutes) min libres al terminar cada cita.",
                    isExpandedExternal: expandBinding("buffer"),
                    alCambiar: { hayCambios = true }
                )
            }

            Section {
                Button {
                    alAbrirVistaPrevia()
                } label: {
                    Label("Ver horarios disponibles", systemImage: "eye")
                }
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

enum SincroniaHorariosDisponiblesCalculator {
    struct DiaDisponible: Identifiable {
        let fecha: Date
        let slots: [Date]
        var id: Date { fecha }
    }

    static func proximosDias(
        schedule: [String: [WebBookingTimeWindowDTO]],
        duracionServicioMin: Int,
        slotStepMin: Int,
        bufferMin: Int,
        minNoticeHours: Int,
        maxAdvanceDays: Int,
        citas: [Cita],
        bloqueos: [BloqueoAgenda],
        externos: [SincroniaExternalBusyEvent] = [],
        ahora: Date = Date(),
        diasMostrar: Int = 7
    ) -> [DiaDisponible] {
        let cal = SincroniaFormato.calendarioConsulta
        let inicioHoy = cal.startOfDay(for: ahora)
        let limiteMinimoReserva = ahora.addingTimeInterval(TimeInterval(max(0, minNoticeHours) * 3600))
        let limiteMaximoDia = cal.date(byAdding: .day, value: max(1, maxAdvanceDays), to: inicioHoy) ?? ahora
        let duracion = max(15, duracionServicioMin)
        let paso = max(5, slotStepMin)
        let pausa = max(0, bufferMin)

        var dias: [DiaDisponible] = []
        let totalDias = min(max(1, diasMostrar), max(1, maxAdvanceDays) + 1)

        for offset in 0..<totalDias {
            guard let dia = cal.date(byAdding: .day, value: offset, to: inicioHoy),
                  dia <= limiteMaximoDia else { continue }
            let weekdayApple = cal.component(.weekday, from: dia) // 1=Dom .. 7=Sab
            let claveDia = String(weekdayApple == 1 ? 7 : weekdayApple - 1) // 1=Lun .. 7=Dom
            let ventanas = schedule[claveDia] ?? []
            guard !ventanas.isEmpty else { continue }

            var slotsDia: [Date] = []
            for v in ventanas {
                let p1 = v.start.split(separator: ":").compactMap { Int($0) }
                let p2 = v.end.split(separator: ":").compactMap { Int($0) }
                guard p1.count == 2, p2.count == 2 else { continue }
                let startMin = p1[0] * 60 + p1[1]
                let endMin = (p2[0] == 23 && p2[1] == 59) ? 1440 : (p2[0] * 60 + p2[1])
                var curMin = startMin
                while curMin + duracion <= endMin {
                    if let slotStart = cal.date(byAdding: .minute, value: curMin, to: dia) {
                        let slotEnd = slotStart.addingTimeInterval(TimeInterval((duracion + pausa) * 60))
                        let slotRealEnd = slotStart.addingTimeInterval(TimeInterval(duracion * 60))
                        if slotStart >= limiteMinimoReserva {
                            let chocaCita = citas.contains { c in
                                guard c.estado != .cancelada else { return false }
                                let cFin = SincroniaReglasSesion.fechaFin(c).addingTimeInterval(TimeInterval(pausa * 60))
                                return c.fecha < slotRealEnd && slotEnd > c.fecha && slotStart < cFin
                            }
                            let chocaBloqueo = bloqueos.contains { b in
                                let bFin = b.fechaInicio.addingTimeInterval(TimeInterval(max(15, b.duracionMinutos) * 60))
                                return b.fechaInicio < slotRealEnd && bFin > slotStart
                            }
                            let chocaExterno = externos.contains { ev in
                                guard !ev.allDay else { return ev.ocupaDia(dia) }
                                return ev.start < slotRealEnd && ev.end > slotStart
                            }
                            if !chocaCita && !chocaBloqueo && !chocaExterno {
                                slotsDia.append(slotStart)
                            }
                        }
                    }
                    curMin += paso
                }
            }
            if !slotsDia.isEmpty {
                dias.append(DiaDisponible(fecha: dia, slots: slotsDia))
            }
        }
        return dias
    }
}

private struct VistaPreviaHorariosDisponiblesSheet: View {
    let draft: WebBookingSettingsDTO?
    let horarioLocal: [String: [WebBookingTimeWindowDTO]]

    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var calendarManager = SincroniaCalendarManager.shared
    @Query private var citas: [Cita]
    @Query private var bloqueos: [BloqueoAgenda]

    private var diasDisponibles: [SincroniaHorariosDisponiblesCalculator.DiaDisponible] {
        let sched = draft?.weeklySchedule ?? horarioLocal
        let dur = draft?.services.first?.duracion ?? 50
        return SincroniaHorariosDisponiblesCalculator.proximosDias(
            schedule: sched,
            duracionServicioMin: dur,
            slotStepMin: draft?.slotStepMinutes ?? 30,
            bufferMin: draft?.bufferMinutes ?? 10,
            minNoticeHours: draft?.minNoticeHours ?? 4,
            maxAdvanceDays: draft?.maxAdvanceDays ?? 30,
            citas: citas,
            bloqueos: bloqueos,
            externos: calendarManager.externalBusyEvents,
            ahora: Date(),
            diasMostrar: 7
        )
    }

    var body: some View {
        NavigationStack {
            List {
                if diasDisponibles.isEmpty {
                    ContentUnavailableView(
                        "Sin horarios disponibles en los próximos 7 días",
                        systemImage: "calendar.badge.exclamationmark",
                        description: Text("Revisa tus horarios semanales, bloqueos o la anticipación mínima configurada.")
                    )
                } else {
                    ForEach(diasDisponibles) { dia in
                        Section(SincroniaFormato.fechaLarga(dia.fecha, capitalizarInicio: true)) {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 8)], spacing: 8) {
                                ForEach(dia.slots, id: \.self) { slot in
                                    Text(SincroniaFormato.hora(slot))
                                        .font(.caption.weight(.semibold).monospacedDigit())
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .frame(maxWidth: .infinity)
                                        .background(TemaSalud.primario.opacity(0.12))
                                        .foregroundStyle(TemaSalud.primario)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
            .navigationTitle("Horarios disponibles")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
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

struct MiPagosYBoletasSubvistaView: View {
    @AppStorage("prof_correo") private var correoProfesional = ""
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
                Picker("¿Quién emite la boleta?", selection: $tipoContribuyenteSII) {
                    Text("A mi nombre").tag(TipoContribuyenteSII.personaNatural.rawValue)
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

                TextField("RUT de quien emite", text: $rutSII)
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

                let tasaBps = CalculadoraHonorarios.tasaRetencionBasisPoints(para: Date())
                let tasaPctTexto = CalculadoraHonorarios.formatearTasaPorcentaje(tasaBps)
                Picker("¿Quién se encarga de la retención?", selection: $regimenBoletaSII) {
                    if tipoContribuyenteEnum == .empresaPrimeraCat {
                        Text("e-Boleta Exenta IVA").tag(RegimenBoletaSII.eboletaExenta.rawValue)
                        Text("e-Boleta Afecta 19 % IVA").tag(RegimenBoletaSII.eboletaAfecta.rawValue)
                    } else {
                        Text("Yo me encargo de la retención").tag(RegimenBoletaSII.emisor.rawValue)
                        Text("El receptor se encarga de la retención").tag(RegimenBoletaSII.receptor.rawValue)
                        if tipoContribuyenteEnum == .sociedadProfesionales {
                            Text("Sin retención").tag(RegimenBoletaSII.sinRetencion.rawValue)
                        }
                    }
                }
                .onChange(of: tipoContribuyenteSII) { _, nuevo in
                    if nuevo == TipoContribuyenteSII.personaNatural.rawValue,
                       regimenBoletaSII == RegimenBoletaSII.sinRetencion.rawValue || regimenBoletaSII == RegimenBoletaSII.eboletaExenta.rawValue || regimenBoletaSII == RegimenBoletaSII.eboletaAfecta.rawValue {
                        regimenBoletaSII = RegimenBoletaSII.emisor.rawValue
                    } else if nuevo == TipoContribuyenteSII.sociedadProfesionales.rawValue,
                              regimenBoletaSII == RegimenBoletaSII.eboletaExenta.rawValue || regimenBoletaSII == RegimenBoletaSII.eboletaAfecta.rawValue {
                        regimenBoletaSII = RegimenBoletaSII.sinRetencion.rawValue
                    } else if nuevo == TipoContribuyenteSII.empresaPrimeraCat.rawValue,
                              regimenBoletaSII != RegimenBoletaSII.eboletaExenta.rawValue && regimenBoletaSII != RegimenBoletaSII.eboletaAfecta.rawValue {
                        regimenBoletaSII = RegimenBoletaSII.eboletaExenta.rawValue
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    if tipoContribuyenteEnum == .personaNatural {
                        Text("Emitirás Boleta de Honorarios Electrónica (BHE) con tu RUT personal.")
                    } else if tipoContribuyenteEnum == .sociedadProfesionales {
                        Text("Emitirás BHE con el RUT de tu sociedad de profesionales.")
                    } else {
                        Text("Emitirás e-Boleta de Primera Categoría (exenta o afecta a 19% IVA).")
                    }
                    if tipoContribuyenteEnum != .empresaPrimeraCat {
                        if regimenBoletaSII == RegimenBoletaSII.emisor.rawValue {
                            Text("Efecto: se retiene y declara el \(tasaPctTexto) con cargo a tu boleta (pagado antes del 12 del mes siguiente).")
                        } else if regimenBoletaSII == RegimenBoletaSII.receptor.rawValue {
                            Text("Efecto: el receptor (empresa o paciente habilitado) retiene el \(tasaPctTexto) y recibes el monto líquido.")
                        } else {
                            Text("Efecto: emisión sin retención (0 %) para sociedad de profesionales acogida.")
                        }
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)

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
                    LabeledContent("Descripción habitual de la sesión", value: descripcionPrestacionMostrada)
                }
                Text("Descripción que aparecerá en la boleta emitida.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                LabeledContent("Nombre del titular") {
                    TextField("Tu nombre completo", text: $titularCuenta)
                        .multilineTextAlignment(.trailing)
                }
                LabeledContent("RUT del titular") {
                    TextField("12.345.678-9", text: $rutBanco)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.asciiCapable)
                        .onChange(of: rutBanco) { _, nuevo in
                            let fmt = ValidadorRUT.formatear(nuevo)
                            if fmt != nuevo { rutBanco = fmt }
                        }
                }
                Picker("Banco", selection: $nombreBanco) {
                    ForEach(CatalogosBancariosChile.bancos, id: \.self) { b in Text(b).tag(b) }
                }
                Picker("Tipo de cuenta", selection: $tipoCuenta) {
                    ForEach(CatalogosBancariosChile.tiposCuenta, id: \.self) { t in Text(t).tag(t) }
                }
                LabeledContent("Número de cuenta") {
                    TextField("00012345678", text: $numeroCuenta)
                        .multilineTextAlignment(.trailing)
                        .monospacedDigit()
                        .keyboardType(.asciiCapable)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Correo de avisos")
                        .font(.body)
                        .foregroundStyle(.primary)
                    TextField("correo@ejemplo.cl", text: $correoProfesional, axis: .vertical)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                        .lineLimit(1...4)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                .padding(.vertical, 2)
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
    @AppStorage("incluir_pie_sincronia_mensajes") private var incluirPieSincronia = true
    @State private var abrirEditorDemo = false

    var body: some View {
        List {
            Section("Agenda y citas") {
                NavigationLink(isActive: $abrirEditorDemo) {
                    EditorPlantillaView(tipo: .confirmacionCita)
                } label: {
                    Label("Confirmación de sesión", systemImage: "calendar.badge.checkmark")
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
                    Label("Solicitud de pago por WhatsApp", systemImage: "message")
                }
                NavigationLink {
                    EditorPlantillaView(tipo: .cobroCorreo)
                } label: {
                    Label("Solicitud de pago por correo", systemImage: "envelope")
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
                    Label("Envío de boleta", systemImage: "doc.text")
                }
            }

            Section {
                Toggle("Incluir firma 'Enviado desde Sincronía'", isOn: $incluirPieSincronia)
                    .tint(TemaSalud.primario)
            } footer: {
                Text("Puedes desactivarlo si prefieres firmar únicamente con tus datos profesionales.")
            }
        }
        .navigationTitle("Mensajes")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("--demo-editor-mensaje") {
                abrirEditorDemo = true
            }
            #endif
        }
    }
}

struct EditorPlantillaView: View {
    let tipo: TipoPlantillaMensaje
    @State private var textoPlantillaVisual: String = ""
    @State private var textoInicialAlCargar: String = ""
    @State private var cargoTextoInicial = false
    @State private var expandirEditor = false
    @State private var confirmarRestablecer = false
    @State private var mostrarCambiosGuardados = false
    @State private var tareaDebouncedGuardado: Task<Void, Never>? = nil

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

            // Personalización colapsada con datos legibles (sin llaves crudas §11)
            Section {
                DisclosureGroup("Personalizar mensaje", isExpanded: $expandirEditor) {
                    TextField("Mensaje", text: $textoPlantillaVisual, axis: .vertical)
                        .lineLimit(5...12)
                        .onChange(of: textoPlantillaVisual) { _, nuevoVisual in
                            let rawSerializado = TipoPlantillaMensaje.serializarDesdeEdicion(nuevoVisual)
                            PlantillasMensajesStorage.guardarTexto(rawSerializado, para: tipo)
                            guard cargoTextoInicial else { return }
                            programarConfirmacionGuardado(textoActual: nuevoVisual)
                        }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Insertar dato")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(tipo.variablesDisponibles, id: \.self) { token in
                                    let label = TipoPlantillaMensaje.etiquetaAmigable(para: token)
                                    Button {
                                        let chip = "[\(label)]"
                                        let sep = (textoPlantillaVisual.isEmpty || textoPlantillaVisual.hasSuffix(" ") || textoPlantillaVisual.hasSuffix("\n")) ? "" : " "
                                        textoPlantillaVisual += "\(sep)\(chip)"
                                        let raw = TipoPlantillaMensaje.serializarDesdeEdicion(textoPlantillaVisual)
                                        PlantillasMensajesStorage.guardarTexto(raw, para: tipo)
                                    } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: "plus.circle.fill")
                                                .font(.caption2)
                                            Text(label)
                                                .font(.caption.weight(.semibold))
                                        }
                                        .padding(.horizontal, 10)
                                        .frame(minHeight: 34)
                                        .background(TemaSalud.primario.opacity(0.12))
                                        .foregroundStyle(TemaSalud.primario)
                                        .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Insertar dato \(label)")
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }

                    if mostrarCambiosGuardados {
                        Label("Cambios guardados", systemImage: "checkmark.circle.fill")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(TemaSalud.exito)
                    }

                    Button("Restablecer mensaje original", role: .destructive) {
                        confirmarRestablecer = true
                    }
                }
            }
        }
        .navigationTitle(tipo.titulo)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("¿Restablecer el mensaje original?", isPresented: $confirmarRestablecer, titleVisibility: .visible) {
            Button("Restablecer", role: .destructive) {
                PlantillasMensajesStorage.restablecer(tipo: tipo)
                let restablecido = TipoPlantillaMensaje.visualizarTokensParaEdicion(PlantillasMensajesStorage.obtenerTexto(para: tipo))
                cargoTextoInicial = false
                textoPlantillaVisual = restablecido
                textoInicialAlCargar = restablecido
                cargoTextoInicial = true
                mostrarCambiosGuardados = false
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Se perderán las personalizaciones guardadas para esta plantilla.")
        }
        .onAppear {
            let inicial = TipoPlantillaMensaje.visualizarTokensParaEdicion(PlantillasMensajesStorage.obtenerTexto(para: tipo))
            cargoTextoInicial = false
            textoInicialAlCargar = inicial
            textoPlantillaVisual = inicial
            mostrarCambiosGuardados = false
            DispatchQueue.main.async {
                cargoTextoInicial = true
            }
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("--demo-editor-mensaje") {
                expandirEditor = true
            }
            #endif
        }
        .onDisappear {
            tareaDebouncedGuardado?.cancel()
        }
    }

    private func programarConfirmacionGuardado(textoActual: String) {
        tareaDebouncedGuardado?.cancel()
        guard textoActual != textoInicialAlCargar else {
            mostrarCambiosGuardados = false
            return
        }
        mostrarCambiosGuardados = false
        tareaDebouncedGuardado = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 700_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.2)) {
                mostrarCambiosGuardados = true
            }
            textoInicialAlCargar = textoActual
        }
    }
}

// MARK: - 9.6 Cuenta y Sincronización (Separa Cambios Recientes de Total Real §3 #9)

struct MiCuentaYSincronizacionSubvistaView: View {
    @Environment(\.modelContext) private var context
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared

    @Query private var pacientes: [Paciente]
    @Query private var citas: [Cita]
    @Query private var pagos: [Pago]

    @State private var mostrarAuth = false
    @State private var expandirDetallesSync = false
    @State private var sincronizandoAhora = false
    @State private var confirmarCerrarSesion = false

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
                        let fechaTxt = SincroniaFormato.calendarioConsulta.isDateInToday(fecha)
                            ? "Hoy, \(SincroniaFormato.hora(fecha))"
                            : "\(SincroniaFormato.fechaCompacta(fecha)), \(SincroniaFormato.hora(fecha))"
                        LabeledContent("Última sincronización correcta", value: fechaTxt)
                    } else {
                        LabeledContent("Última sincronización correcta", value: "Aún sin sincronizar")
                    }
                    if let err = cloudManager.ultimoError, !err.isEmpty {
                        Text("Error en el último intento: \(err)")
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
                        confirmarCerrarSesion = true
                    }
                }
            }
        }
        .navigationTitle("Cuenta y sincronización")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $mostrarAuth) {
            SincroniaCuentaAuthSheetView()
        }
        .confirmationDialog("¿Cerrar sesión en Sincronía?", isPresented: $confirmarCerrarSesion, titleVisibility: .visible) {
            Button("Cerrar sesión", role: .destructive) {
                cloudManager.cerrarSesion(conservarDatosLocales: true)
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Los datos guardados en este iPhone se mantendrán, pero dejarán de sincronizarse con la nube hasta que vuelvas a iniciar sesión.")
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
                Toggle("Recordarme si paso 48 horas sin abrir la app", isOn: $alertasInactividad)
                    .tint(TemaSalud.primario)
                    .onChange(of: alertasInactividad) { _, _ in
                        GestorNotificaciones.reprogramarRecordatorioInactividad(context: context)
                    }
            }

            Section("Correo y comunicación") {
                Toggle("Usar Gmail para preparar correos", isOn: $preferirGmail)
                    .tint(TemaSalud.primario)
            }

            Section("Respaldo de datos") {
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
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared
    @ObservedObject private var router = SincroniaNavegacionRouter.shared
    @State private var mostrarOnboarding = false

    private var versionTexto: String {
        let ver = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.3"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
        return build.isEmpty ? ver : "\(ver) (\(build))"
    }

    var body: some View {
        List {
            Section("Primeros pasos") {
                Button {
                    mostrarOnboarding = true
                } label: {
                    Label("Ver primeros pasos", systemImage: "wand.and.stars")
                }
            }

            Section("Revisar configuración") {
                Button {
                    dismiss()
                    router.irAMiConsulta(.agendaOnline)
                } label: {
                    Label("Agenda online", systemImage: "globe")
                }
                Button {
                    dismiss()
                    router.irAMiConsulta(.pagosYBoletas)
                } label: {
                    Label("Pagos y boletas", systemImage: "building.columns")
                }
                Button {
                    dismiss()
                    router.irAMiConsulta(.calendarios)
                } label: {
                    Label("Calendarios conectados", systemImage: "calendar.badge.checkmark")
                }
                Button {
                    dismiss()
                    router.irAMiConsulta(.mensajesYRecordatorios)
                } label: {
                    Label("Mensajes y recordatorios", systemImage: "text.bubble")
                }
                if !cloudManager.estaAutenticado {
                    Button {
                        dismiss()
                        router.irAMiConsulta(.cuentaYSincronizacion)
                    } label: {
                        Label("Conectar cuenta Sincronía", systemImage: "icloud")
                    }
                }
            }

            Section {
                if let urlSoporte = URL(string: "https://www.appsincronia.cl/soporte#soporte") {
                    Link(destination: urlSoporte) {
                        Label("Contactar a soporte", systemImage: "safari")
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
