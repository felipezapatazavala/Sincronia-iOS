import SwiftUI
import SwiftData

// MARK: - Asistente Interactivo de Configuración Inicial (Onboarding Guiado)

struct PantallaBienvenidaOnboardingView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared
    @ObservedObject private var calendarManager = SincroniaCalendarManager.shared
    @ObservedObject private var bookingCache = SincroniaBookingCache.shared
    @ObservedObject private var demoManager = SincroniaDemoManager.shared

    var alFinalizar: () -> Void = {}

    @State private var mostrarGateBienvenida = true
    @State private var pasoActual = 0
    private let totalPasos = 5

    // Paso 2: Perfil y Modalidad
    @AppStorage("prof_nombre") private var nombre = ""
    @AppStorage("prof_profesion") private var profesion = ""
    @AppStorage("prof_direccion") private var direccionConsulta = ""
    @AppStorage("prof_link_virtual") private var linkReunionVirtual = ""
    @AppStorage("prof_telefono") private var telefono = ""
    @AppStorage("prof_correo") private var correo = ""

    // Paso 3: Capacidad semanal y Agenda Pública
    @State private var metaHorasSemanales: Double = AnaliticaConfigStorage.metaHorasSemanales
    @State private var activarAlertasSesiones: Bool = UserDefaults.standard.object(forKey: "alertas_proximas_sesiones") as? Bool ?? true

    // Paso 4: Bancarios y SII
    @AppStorage("prof_banco_titular") private var titularCuenta = ""
    @AppStorage("prof_banco_rut") private var rutBanco = ""
    @AppStorage("prof_banco_nombre") private var nombreBanco = "Banco Estado"
    @AppStorage("prof_banco_tipo") private var tipoCuenta = "Cuenta Corriente"
    @AppStorage("prof_banco_numero") private var numeroCuenta = ""
    @State private var tipoContribuyenteSII = PerfilStorage.tipoContribuyenteSII
    @State private var regimenBoletaSII = PerfilStorage.regimenBoletaSII
    @State private var rutSII = PerfilStorage.rutSII
    @State private var claveTributaria = PerfilStorage.claveTributaria
    @State private var mostrarClave = false

    // Paso 5: Apariencia y Modales auxiliares
    @AppStorage(AparienciaApp.defaultsKey) private var aparienciaRaw = AparienciaApp.system.rawValue
    @State private var mostrarLoginSheet = false
    @State private var mostrarCalendariosSheet = false
    @State private var mostrarBookingSheet = false
    @State private var mostrarNuevoPacienteSheet = false
    @State private var mostrarPegarExcelSheet = false
    @State private var mostrarPaywallSheet = false
    @State private var idsImportadosDummy: [UUID] = []

    @Query private var pacientes: [Paciente]

    var body: some View {
        NavigationStack {
            Group {
                if mostrarGateBienvenida {
                    vistaGateBienvenidaInicial
                } else {
                    VStack(spacing: 0) {
                        barraProgresoPaso

                        ScrollView(showsIndicators: false) {
                            VStack(alignment: .leading, spacing: 16) {
                                switch pasoActual {
                                case 0: pasoBienvenidaYCuenta
                                case 1: pasoPerfilYModalidad
                                case 2: pasoAgendaYBooking
                                case 3: pasoCobrosYSII
                                default: pasoPrimerosPasosYListo
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.top, 12)
                            .padding(.bottom, 28)
                        }

                        barraInferiorNavegacion
                    }
                    .background(TemaSalud.fondoSuave)
                    .navigationTitle("Asistente de Configuración")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Omitir") {
                                finalizarAsistente()
                            }
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .sheet(isPresented: $mostrarLoginSheet) {
                SincroniaCuentaAuthSheetView {
                    recargarDesdePerfil()
                }
            }
            .sheet(isPresented: $mostrarCalendariosSheet) {
                NavigationStack {
                    SincroniaConfiguracionCalendariosView()
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Listo") { mostrarCalendariosSheet = false }
                            }
                        }
                }
            }
            .sheet(isPresented: $mostrarBookingSheet) {
                NavigationStack {
                    SincroniaBookingConfigView()
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Listo") { mostrarBookingSheet = false }
                            }
                        }
                }
            }
            .sheet(isPresented: $mostrarNuevoPacienteSheet) {
                FormularioPacienteView()
            }
            .sheet(isPresented: $mostrarPegarExcelSheet) {
                PegarExcelView(idsGenerados: $idsImportadosDummy)
            }
            .sheet(isPresented: $mostrarPaywallSheet) {
                PantallaPaywallView()
            }
        }
        .onAppear {
            recargarDesdePerfil()
        }
    }

    private func recargarDesdePerfil() {
        tipoContribuyenteSII = PerfilStorage.tipoContribuyenteSII
        regimenBoletaSII = PerfilStorage.regimenBoletaSII
        rutSII = PerfilStorage.rutSII
        claveTributaria = PerfilStorage.claveTributaria
        if titularCuenta.isEmpty && !nombre.isEmpty {
            titularCuenta = nombre
        }
    }

    private var vistaGateBienvenidaInicial: some View {
        VStack(spacing: 24) {
            Spacer()

            VStack(spacing: 12) {
                Image(systemName: "infinity")
                    .font(.system(size: 56, weight: .bold))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [TemaSalud.primario, Color(red: 0.92, green: 0.28, blue: 0.60)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )

                Text("Bienvenido a Sincronía")
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.primary)

                Text("Todo lo que necesitas para administrar tu consulta.")
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12)
            }

            VStack(spacing: 14) {
                Button {
                    withAnimation(.snappy(duration: 0.24)) {
                        mostrarGateBienvenida = false
                    }
                } label: {
                    VStack(spacing: 4) {
                        Text("Configurar mi consulta")
                            .font(.headline.bold())
                            .foregroundStyle(.white)
                        Text("Comienza tu experiencia profesional")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.92))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .padding(.horizontal, 16)
                    .background(TemaSalud.gradienteSalud)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .shadow(color: TemaSalud.primario.opacity(0.28), radius: 10, y: 4)
                }
                .buttonStyle(.plain)

                Button {
                    demoManager.activarModoDemo()
                    finalizarAsistente()
                } label: {
                    VStack(spacing: 4) {
                        HStack(spacing: 7) {
                            Image(systemName: "play.circle.fill")
                                .font(.headline)
                            Text("Explorar modo demostración")
                                .font(.headline.bold())
                        }
                        .foregroundStyle(TemaSalud.primario)

                        Text("Conoce la aplicación con datos ficticios")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .padding(.horizontal, 16)
                    .background(TemaSalud.tarjeta)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Color.secondary.opacity(0.22), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }

            Text("Sin necesidad de ingresar datos de pacientes ni conectar tu cuenta SII para explorar.")
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 16)

            Spacer()
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(TemaSalud.fondoSuave)
        .toolbar(.hidden, for: .navigationBar)
    }

    private var barraProgresoPaso: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Paso \(pasoActual + 1) de \(totalPasos)")
                    .font(.footnote.bold())
                    .foregroundStyle(TemaSalud.primario)
                Spacer()
                Text(tituloPasoActual)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 6) {
                ForEach(0..<totalPasos, id: \.self) { idx in
                    Capsule()
                        .fill(idx <= pasoActual ? TemaSalud.primario : TemaSalud.primario.opacity(0.18))
                        .frame(height: 5)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(TemaSalud.tarjeta)
    }

    private var tituloPasoActual: String {
        switch pasoActual {
        case 0: return "Bienvenida y Cuenta"
        case 1: return "Tu Perfil Clínico"
        case 2: return "Agenda y Reservas"
        case 3: return "Cobros y SII"
        default: return "Pacientes y Listo"
        }
    }

    // MARK: - Paso 1: Bienvenida, Funciones Clave y Sincronización
    private var pasoBienvenidaYCuenta: some View {
        VStack(spacing: 16) {
            VStack(spacing: 10) {
                Image("AppIcon-Master")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .shadow(color: TemaSalud.primario.opacity(0.24), radius: 8, y: 3)

                Text("¡Hola! Configuremos tu consulta en minutos")
                    .font(.title3.bold())
                    .multilineTextAlignment(.center)

                Text("Te guiaremos por lo esencial para que tu agenda, cobros, boletas SII y reservas online queden listos desde el primer día.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 4)

            SincroniaSeccionCard {
                Text("Lo esencial primero (de mayor impacto)")
                    .font(.headline)

                itemGuia(
                    icono: "calendar.badge.clock",
                    color: TemaSalud.primario,
                    titulo: "1. Agenda sin topes y recordatorios",
                    detalle: "Organiza sesiones, bloquea horarios y envía recordatorios automáticos por WhatsApp o Correo."
                )
                itemGuia(
                    icono: "creditcard.fill",
                    color: TemaSalud.advertencia,
                    titulo: "2. Deuda efectiva vs Ingresos proyectados",
                    detalle: "Separa lo realizado pendiente de cobro de citas futuras y regulariza sesiones pasadas desde el aviso."
                )
                itemGuia(
                    icono: "doc.text.fill",
                    color: TemaSalud.exito,
                    titulo: "3. Boletas SII y control de envío",
                    detalle: "Emite BHE o e-Boletas en 1 clic, envía el PDF por Correo/WhatsApp y verifica qué documento ya fue entregado."
                )
                itemGuia(
                    icono: "globe",
                    color: TemaSalud.indigo,
                    titulo: "4. Sitio Personal de Reservas Online",
                    detalle: "Comparte tu enlace para que tus pacientes reserven hora directo según tu disponibilidad real."
                )
                itemGuia(
                    icono: "chart.bar.xaxis",
                    color: TemaSalud.primario,
                    titulo: "5. Analítica Clínica y Capacidad",
                    detalle: "Mide ocupación semanal de tus horas, ingreso promedio y tasa de cancelación."
                )
            }

            SincroniaSeccionCard {
                HStack(spacing: 10) {
                    Image(systemName: "sparkles.rectangle.stack.fill")
                        .font(.title3)
                        .foregroundStyle(TemaSalud.primario)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Explora primero en Modo Demo")
                            .font(.subheadline.bold())
                        Text("Prueba toda la app con pacientes y boletas ficticias antes de ingresar datos reales o clave SII. Separado 100% de tus registros.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                Button {
                    demoManager.activarModoDemo()
                    finalizarAsistente()
                } label: {
                    Label("Probar ahora en Modo Demo", systemImage: "play.circle.fill")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(TemaSalud.primario.opacity(0.14))
                        .foregroundStyle(TemaSalud.primario)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            SincroniaSeccionCard {
                if cloudManager.estaAutenticado {
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.title3)
                            .foregroundStyle(TemaSalud.exito)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Cuenta conectada: \(cloudManager.email)")
                                .font(.subheadline.bold())
                            Text("Tus datos de Sincronía Web se sincronizan automáticamente con este iPhone.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                } else {
                    Text("Sincroniza en iPhone y Web (Opcional)")
                        .font(.subheadline.bold())
                    Text("Puedes empezar sin cuenta y crearla cuando quieras desde Mi Consulta (incluye 30 días de prueba PRO sin costo al registrarte).")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Button {
                        mostrarLoginSheet = true
                    } label: {
                        Label("Iniciar Sesión / Crear Cuenta", systemImage: "person.crop.circle.badge.checkmark")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(TemaSalud.fondoSuave)
                            .foregroundStyle(TemaSalud.primario)
                            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Paso 2: Datos del Profesional y Modalidad
    private var pasoPerfilYModalidad: some View {
        VStack(spacing: 14) {
            SincroniaSeccionCard {
                Text("Tu Identidad Clínica")
                    .font(.headline)
                Text("Estos datos aparecen en tu firma de mensajes, recordatorios e historial.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                campoOnboarding("Nombre completo", placeholder: "Ej: Dra. Camila Rojas", text: $nombre)
                campoOnboarding("Especialidad / Profesión", placeholder: "Ej: Psicología Clínica, Fonoaudiología", text: $profesion)
                campoOnboarding("Teléfono / WhatsApp profesional", placeholder: "+56 9 ...", text: $telefono, keyboard: .phonePad)
                campoOnboarding("Correo profesional", placeholder: "contacto@tuconsulta.cl", text: $correo, keyboard: .emailAddress, autocap: .never)
            }

            SincroniaSeccionCard {
                Text("¿Cómo atiendes a tus pacientes?")
                    .font(.headline)
                Text("Las citas Presenciales nunca mostrarán tu enlace virtual; las Online incluirán automáticamente este link.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                campoOnboarding("Dirección de consulta (si atiendes presencial)", placeholder: "Ej: Providencia 1234, Of. 501", text: $direccionConsulta)
                campoOnboarding("Enlace habitual de videollamada (Meet / Zoom)", placeholder: "https://meet.google.com/xxx-xxxx-xxx", text: $linkReunionVirtual, keyboard: .URL, autocap: .never)
            }
        }
    }

    // MARK: - Paso 3: Capacidad Clínica, Calendarios y Página de Agendamiento
    private var pasoAgendaYBooking: some View {
        VStack(spacing: 14) {
            SincroniaSeccionCard {
                Text("Horario Clínico y Tasa de Ocupación")
                    .font(.headline)
                Text("Define cuántas horas a la semana atiendes normalmente. Si activas tu Sitio Personal de Reservas, Analítica usará ese horario exacto.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Stepper(value: $metaHorasSemanales, in: 1...80, step: 1) {
                    HStack {
                        Text("Capacidad semanal")
                            .font(.subheadline)
                        Spacer()
                        Text("\(Int(metaHorasSemanales)) hrs / sem")
                            .font(.subheadline.bold())
                            .foregroundStyle(TemaSalud.primario)
                    }
                }
                .onChange(of: metaHorasSemanales) { _, val in
                    AnaliticaConfigStorage.metaHorasSemanales = val
                }

                Toggle("Avisarme 15 min antes de cada sesión", isOn: $activarAlertasSesiones)
                    .font(.subheadline)
                    .tint(TemaSalud.primario)
                    .onChange(of: activarAlertasSesiones) { _, activa in
                        UserDefaults.standard.set(activa, forKey: "alertas_proximas_sesiones")
                        if activa { GestorNotificaciones.solicitarPermiso() }
                    }
            }

            SincroniaSeccionCard {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Calendarios Apple / Google")
                            .font(.subheadline.bold())
                        Text(calendarManager.cloudStatus?.googleConnected == true || calendarManager.appleCalendarEnabled
                             ? "Calendario externo conectado"
                             : "Evita topes horarios leyendo tus calendarios")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Configurar") {
                        mostrarCalendariosSheet = true
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(TemaSalud.primario)
                }
            }

            TarjetaDestacadaAgendaPublicaView(compacto: true) {
                mostrarBookingSheet = true
            }
        }
    }

    // MARK: - Paso 4: Datos Bancarios y SII
    private var pasoCobrosYSII: some View {
        VStack(spacing: 14) {
            SincroniaSeccionCard {
                Text("Datos de Transferencia (Opcional)")
                    .font(.headline)
                Text("Se insertan automáticamente cuando envías mensajes de cobro por WhatsApp o correo.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                campoOnboarding("Nombre del Titular", placeholder: "Tu nombre completo", text: $titularCuenta)
                campoOnboarding("RUT del Titular", placeholder: "12.345.678-9", text: Binding(
                    get: { rutBanco },
                    set: { rutBanco = ValidadorRUT.formatear($0) }
                ))
                HStack {
                    Text("Banco")
                        .font(.subheadline)
                    Spacer()
                    Picker("Banco", selection: $nombreBanco) {
                        ForEach(["Banco Estado", "Banco de Chile / Edwards", "Banco Santander", "Banco BCI", "Banco Scotiabank", "Banco Itaú", "Banco Falabella", "Mercado Pago", "Tenpo / Prepago"], id: \.self) { b in
                            Text(b).tag(b)
                        }
                    }
                }
                HStack {
                    Text("Tipo")
                        .font(.subheadline)
                    Spacer()
                    Picker("Tipo de cuenta", selection: $tipoCuenta) {
                        ForEach(["Cuenta Corriente", "Cuenta Vista / RUT", "Cuenta de Ahorro", "Cuenta Pro"], id: \.self) { t in
                            Text(t).tag(t)
                        }
                    }
                }
                campoOnboarding("Número de cuenta", placeholder: "00012345678", text: $numeroCuenta, keyboard: .numbersAndPunctuation)
            }

            SincroniaSeccionCard {
                Text("Emisión Oficial SII (Opcional)")
                    .font(.headline)
                Text("Configura tus datos tributarios para emitir boletas SII (incluido en tu prueba inicial de 30 días y planes PRO). Tu Clave Tributaria SII se cifra solo en el Keychain de este iPhone.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Picker("Contribuyente SII", selection: $tipoContribuyenteSII) {
                    ForEach(TipoContribuyenteSII.allCases) { tipo in
                        Text(tipo.titulo).tag(tipo.rawValue)
                    }
                }
                .pickerStyle(.menu)
                .onChange(of: tipoContribuyenteSII) { _, nuevo in
                    PerfilStorage.tipoContribuyenteSII = nuevo
                    if nuevo == TipoContribuyenteSII.empresaPrimeraCat.rawValue {
                        regimenBoletaSII = RegimenBoletaSII.eboletaExenta.rawValue
                    } else if regimenBoletaSII == RegimenBoletaSII.eboletaExenta.rawValue || regimenBoletaSII == RegimenBoletaSII.eboletaAfecta.rawValue {
                        regimenBoletaSII = nuevo == TipoContribuyenteSII.sociedadProfesionales.rawValue
                            ? RegimenBoletaSII.sinRetencion.rawValue
                            : RegimenBoletaSII.emisor.rawValue
                    }
                    PerfilStorage.regimenBoletaSII = regimenBoletaSII
                }

                campoOnboarding("RUT Emisor SII", placeholder: "12.345.678-9", text: Binding(
                    get: { rutSII },
                    set: {
                        let f = ValidadorRUT.formatear($0)
                        rutSII = f
                        PerfilStorage.rutSII = f
                    }
                ))

                VStack(alignment: .leading, spacing: 4) {
                    Text("Clave Tributaria SII")
                        .font(.footnote.bold())
                        .foregroundStyle(.secondary)
                    HStack {
                        if mostrarClave {
                            TextField("Tu clave SII (opcional ahora)", text: $claveTributaria)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        } else {
                            SecureField("Tu clave SII (opcional ahora)", text: $claveTributaria)
                        }
                        Button {
                            mostrarClave.toggle()
                        } label: {
                            Image(systemName: mostrarClave ? "eye.slash" : "eye")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(10)
                    .background(TemaSalud.fondoSuave)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .onChange(of: claveTributaria) { _, val in
                        PerfilStorage.claveTributaria = val
                    }
                }
            }
        }
    }

    // MARK: - Paso 5: Pacientes Iniciales, Apariencia y Resumen
    private var pasoPrimerosPasosYListo: some View {
        VStack(spacing: 14) {
            SincroniaSeccionCard {
                Text("Carga tus Primeros Pacientes")
                    .font(.headline)
                Text(pacientes.isEmpty
                     ? "Puedes crear un paciente ahora o pegar tu lista desde Excel/CSV."
                     : "Ya tienes \(pacientes.count) paciente(s) cargado(s) y listos para agendar.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        botonNuevoPacienteOnboarding
                        botonPegarExcelOnboarding
                    }
                    VStack(spacing: 8) {
                        botonNuevoPacienteOnboarding
                        botonPegarExcelOnboarding
                    }
                }
            }

            SincroniaSeccionCard {
                Text("Apariencia de la App")
                    .font(.headline)
                Picker("Apariencia", selection: $aparienciaRaw) {
                    ForEach(AparienciaApp.allCases) { ap in
                        Text(ap.titulo).tag(ap.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                Text("Puedes cambiar entre Modo Claro, Oscuro o Automático en cualquier momento desde Mi Consulta.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            SincroniaSeccionCard {
                HStack(spacing: 8) {
                    Image(systemName: "crown.fill")
                        .foregroundStyle(TemaSalud.indigo)
                    Text("30 días de prueba inicial incluidos")
                        .font(.subheadline.bold())
                }
                Text("Puedes usar agenda, pacientes y control de cobros desde ahora, o activar el Modo Demo con datos ficticios cuando quieras desde Mi Consulta.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Button {
                    demoManager.activarModoDemo()
                    finalizarAsistente()
                } label: {
                    Label("Explorar en Modo Demo", systemImage: "play.circle")
                        .font(.subheadline.bold())
                        .foregroundStyle(TemaSalud.primario)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var botonNuevoPacienteOnboarding: some View {
        Button {
            mostrarNuevoPacienteSheet = true
        } label: {
            Label("Crear Paciente", systemImage: "person.badge.plus")
                .font(.subheadline.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(TemaSalud.primario)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var botonPegarExcelOnboarding: some View {
        Button {
            mostrarPegarExcelSheet = true
        } label: {
            Label("Pegar desde Excel", systemImage: "doc.on.clipboard")
                .font(.subheadline.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(TemaSalud.primario.opacity(0.14))
                .foregroundStyle(TemaSalud.primario)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var barraInferiorNavegacion: some View {
        VStack(spacing: 6) {
            if pasoActual >= 1 && pasoActual < totalPasos - 1 {
                Button {
                    withAnimation(.snappy(duration: 0.22)) {
                        pasoActual += 1
                    }
                } label: {
                    Text("Omitir y configurar este paso después →")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 10) {
                if pasoActual > 0 {
                    Button {
                        withAnimation(.snappy(duration: 0.22)) {
                            pasoActual -= 1
                        }
                    } label: {
                        Label("Atrás", systemImage: "chevron.left")
                            .font(.subheadline.bold())
                            .padding(.horizontal, 16)
                            .padding(.vertical, 13)
                            .background(TemaSalud.tarjeta)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    if pasoActual < totalPasos - 1 {
                        withAnimation(.snappy(duration: 0.22)) {
                            pasoActual += 1
                        }
                    } else {
                        finalizarAsistente()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(pasoActual < totalPasos - 1 ? "Continuar" : "Finalizar y Comenzar")
                            .font(.headline)
                        Image(systemName: pasoActual < totalPasos - 1 ? "arrow.right" : "checkmark.circle.fill")
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(TemaSalud.gradienteSalud)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }

    private func itemGuia(icono: String, color: Color, titulo: String, detalle: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.14))
                    .frame(width: 36, height: 36)
                Image(systemName: icono)
                    .font(.subheadline.bold())
                    .foregroundStyle(color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(titulo)
                    .font(.subheadline.bold())
                Text(detalle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func campoOnboarding(
        _ titulo: String,
        placeholder: String,
        text: Binding<String>,
        keyboard: UIKeyboardType = .default,
        autocap: TextInputAutocapitalization = .sentences
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(titulo)
                .font(.footnote.bold())
                .foregroundStyle(.secondary)
            TextField(placeholder, text: text)
                .keyboardType(keyboard)
                .textInputAutocapitalization(autocap)
                .autocorrectionDisabled(keyboard == .emailAddress || keyboard == .URL)
                .padding(10)
                .background(TemaSalud.fondoSuave)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }

    private func finalizarAsistente() {
        AnaliticaConfigStorage.metaHorasSemanales = metaHorasSemanales
        alFinalizar()
        dismiss()
    }
}
