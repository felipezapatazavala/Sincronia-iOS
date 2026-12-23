import SwiftUI
import SwiftData
import UIKit

// MARK: - Hoja de Confirmación de Sesiones Pasadas (Unifica pagadas y no pagadas §3)

struct RegularizarCitasPasadasSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase

    @Query(sort: \Cita.fecha) private var citas: [Cita]
    @Query private var pagos: [Pago]
    @Query private var pacientes: [Paciente]

    @State private var relojAhora: Date = Date()
    @State private var filtroSoloSinPago = false
    @State private var ultimoCambioDeshacer: SnapshotCambioCita? = nil
    @State private var citaRecienRealizada: Cita? = nil
    @State private var detalleCita: Cita? = nil
    @State private var citaParaPagoDirecto: Cita? = nil
    @State private var pagoParaBoletaDirecta: Pago? = nil
    @State private var pacienteParaCompletarRUT: Paciente? = nil
    @State private var mostrarPerfilSIIDesdeSheet = false
    @State private var visorBoleta: VisorBoletaModalItem? = nil
    @State private var errorGuardado: String? = nil
    @State private var citaInasistenciaPendiente: Cita? = nil
    @State private var pagoPendienteReabrirTrasEdicion: Pago? = nil
    @State private var mostrarPaywall = false

    private var resumen: ResumenConsultaCompartido {
        let ahora = relojAhora
        let rango = SincroniaMetricasConsulta.rangoPeriodo(modo: .mes, fechaAncla: ahora)
        return SincroniaMetricasConsulta.calcular(
            citas: citas,
            pagos: pagos,
            pacientes: pacientes,
            bloqueos: [],
            inicioPeriodo: rango.inicio,
            finExclusivoPeriodo: rango.finExclusivo,
            ahora: ahora
        )
    }

    private var citasMostrar: [Cita] {
        if !filtroSoloSinPago {
            return resumen.pasadasPorConfirmar
        }
        let idsPagadas = Set(pagos.compactMap(\.citaID))
        return resumen.pasadasPorConfirmar.filter { !idsPagadas.contains($0.id) }
    }

    var body: some View {
        NavigationStack {
            List {
                if let err = errorGuardado {
                    Section {
                        Label(err, systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline)
                            .foregroundStyle(TemaSalud.alerta)
                    }
                }

                if let snap = ultimoCambioDeshacer {
                    Section {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(TemaSalud.exito)
                            Text(snap.resumen)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.primary)
                            Spacer()
                            Button("Deshacer") {
                                deshacer(snap)
                            }
                            .font(.caption.bold())
                        }
                    }
                }

                if let citaSig = citaRecienRealizada, citaSig.estado == .realizada {
                    seccionSiguientePasoTrasConfirmar(citaSig)
                }

                if resumen.pasadasPorConfirmar.isEmpty {
                    Section {
                        VStack(spacing: 10) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(TemaSalud.exito)
                            Text("Todo confirmado")
                                .font(.headline)
                            Text("No quedan sesiones pasadas pendientes de confirmación.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20)
                    }
                } else {
                    if resumen.pasadasPorConfirmarConPagoCount > 0 {
                        Section {
                            Toggle("Mostrar solo sesiones sin pago", isOn: $filtroSoloSinPago)
                                .tint(TemaSalud.primario)
                        } footer: {
                            Text("Incluye sesiones ya pagadas por anticipado que esperan confirmación de asistencia para habilitar su boleta.")
                        }
                    }

                    Section("\(SincroniaFormato.plural(citasMostrar.count, "sesión por confirmar", "sesiones por confirmar"))") {
                        ForEach(citasMostrar) { cita in
                            filaConfirmarCita(cita)
                        }
                    }
                }
            }
            .navigationTitle("Confirmar sesiones")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .sheet(item: $detalleCita) { c in
                DetalleCitaView(cita: c)
            }
            .sheet(item: $citaParaPagoDirecto) { c in
                FormularioPagoView(citaPreseleccionada: c)
            }
            .sheet(item: $pagoParaBoletaDirecta) { pago in
                let citaRel = citas.first(where: { $0.id == pago.citaID })
                let pacRel = pacientes.first(where: { $0.id == pago.pacienteID })
                ModalRevisionEmisionBoletaView(
                    pago: pago,
                    paciente: pacRel,
                    cita: citaRel,
                    alEmitirConExito: { item in
                        citaRecienRealizada = nil
                        visorBoleta = item
                    },
                    alRequerirPro: {
                        mostrarPaywall = true
                    },
                    alEditarPaciente: { pac in
                        pagoPendienteReabrirTrasEdicion = pago
                        pacienteParaCompletarRUT = pac
                    },
                    alCompletarPerfilSII: {
                        pagoPendienteReabrirTrasEdicion = pago
                        mostrarPerfilSIIDesdeSheet = true
                    }
                )
            }
            .sheet(item: $pacienteParaCompletarRUT) { pac in
                FormularioPacienteView(
                    pacienteAEditar: pac,
                    focoInicial: .rutReceptor,
                    alGuardar: { _ in
                    if let pendiente = pagoPendienteReabrirTrasEdicion {
                        pagoPendienteReabrirTrasEdicion = nil
                        SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                            pagoParaBoletaDirecta = pendiente
                        }
                    }
                    }
                )
            }
            .sheet(isPresented: $mostrarPerfilSIIDesdeSheet) {
                NavigationStack {
                    MiPagosYBoletasSubvistaView()
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Listo") {
                                    mostrarPerfilSIIDesdeSheet = false
                                    if let pendiente = pagoPendienteReabrirTrasEdicion {
                                        pagoPendienteReabrirTrasEdicion = nil
                                        SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                            pagoParaBoletaDirecta = pendiente
                                        }
                                    }
                                }
                            }
                        }
                }
            }
            .sheet(item: $visorBoleta) { item in
                VisorBoletaSIIView(
                    pagoID: item.pagoID,
                    urlPDF: item.urlPDF,
                    folio: item.folio,
                    estadoEnvioCorreo: item.estadoEnvioCorreo,
                    correoExitoso: item.correoExitoso,
                    datosCorreo: item.datosCorreo
                )
            }
            .sheet(isPresented: $mostrarPaywall) {
                PantallaPaywallView()
            }
            .onAppear {
                relojAhora = Date()
            }
            .onChange(of: scenePhase) { _, fase in
                if fase == .active {
                    relojAhora = Date()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                relojAhora = Date()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                relojAhora = Date()
            }
            .confirmationDialog(
                "Inasistencia de \(citaInasistenciaPendiente?.nombrePaciente ?? "")",
                isPresented: Binding(
                    get: { citaInasistenciaPendiente != nil },
                    set: { if !$0 { citaInasistenciaPendiente = nil } }
                ),
                titleVisibility: .visible
            ) {
                if let target = citaInasistenciaPendiente {
                    Button("No asistió · Sin cobro") {
                        aplicarEstado(target, nuevoEstado: .inasistencia, cobrarInasistencia: false)
                    }
                    Button("No asistió · Con cobro acordado") {
                        aplicarEstado(target, nuevoEstado: .inasistencia, cobrarInasistencia: true)
                    }
                }
                Button("Cancelar", role: .cancel) { citaInasistenciaPendiente = nil }
            } message: {
                Text("Elige si esta inasistencia genera cobro pendiente o queda sin cobro.")
            }
        }
    }

    @ViewBuilder
    private func seccionSiguientePasoTrasConfirmar(_ cita: Cita) -> some View {
        let pac = pacientes.first(where: { $0.id == cita.pacienteID })
        let pagosCita = pagos.filter { $0.citaID == cita.id }
        let estadoOp = SincroniaReglasSesion.resolverEstadoOperacion(
            cita: cita,
            pagosCita: pagosCita,
            paciente: pac,
            configSII: ConfiguracionSIIEvaluacion.actualDesdePerfil(),
            ahora: Date()
        )
        let saldo = SincroniaReglasSesion.saldoCita(cita, pagosCita: pagosCita, paciente: pac)

        Section("Siguiente paso para \(pac?.nombre ?? cita.nombrePaciente)") {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: estadoOp.icono)
                        .foregroundStyle(estadoOp.color)
                    Text(estadoOp.tituloBadge)
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                }

                switch estadoOp {
                case .porCobrar:
                    Button {
                        citaParaPagoDirecto = cita
                    } label: {
                        Label("Registrar pago · \(SincroniaFormato.pesos(saldo.saldoPendiente))", systemImage: "dollarsign.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(TemaSalud.primario)

                case .porEmitir:
                    if let pago = pagosCita.first(where: { !$0.boletaEmitida }) {
                        Button {
                            pagoParaBoletaDirecta = pago
                        } label: {
                            Label("Revisar boleta", systemImage: "doc.text.fill")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(TemaSalud.primario)
                    }

                case .faltanDatosParaEmitir(let falt):
                    Text(falt.resumenLegible)
                        .font(.caption)
                        .foregroundStyle(TemaSalud.advertencia)
                    Button {
                        if falt.necesitaDatosEnPerfil {
                            pagoPendienteReabrirTrasEdicion = pagosCita.first(where: { !$0.boletaEmitida })
                            mostrarPerfilSIIDesdeSheet = true
                        } else if let pac {
                            pagoPendienteReabrirTrasEdicion = pagosCita.first(where: { !$0.boletaEmitida })
                            pacienteParaCompletarRUT = pac
                        }
                    } label: {
                        Label(falt.tituloAccionCorta, systemImage: "exclamationmark.circle")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(TemaSalud.advertencia)

                case .emitidaPendienteEnvio, .emitidaYEnviada:
                    if let pago = pagosCita.first(where: { $0.boletaEmitida }),
                       let item = VisorBoletaModalItem.crearDesdePago(pago, paciente: pac, fechaReferencia: cita.fecha, modalidad: cita.modalidad.rawValue) {
                        Button {
                            visorBoleta = item
                        } label: {
                            Label("Ver boleta", systemImage: "doc.richtext")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.bordered)
                    }

                default:
                    EmptyView()
                }
            }
            .padding(.vertical, 4)
        }
    }

    @ViewBuilder
    private func filaConfirmarCita(_ cita: Cita) -> some View {
        let pac = pacientes.first(where: { $0.id == cita.pacienteID })
        let pagosCita = pagos.filter { $0.citaID == cita.id }
        let totalPagado = pagosCita.reduce(0) { $0 + $1.monto }
        let arancel = max(0, pac?.valorSesion ?? 35000)
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 8))

        VStack(alignment: .leading, spacing: 10) {
            Button {
                detalleCita = cita
            } label: {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(pac?.nombre ?? cita.nombrePaciente)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text("\(SincroniaFormato.fechaCompacta(cita.fecha)) · \(SincroniaFormato.hora(cita.fecha)) · \(cita.modalidad.rawValue)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if totalPagado > 0 {
                        let esAbono = arancel > 0 && totalPagado < arancel
                        SincroniaPillBadge(
                            texto: esAbono ? "Abono registrado" : "Pagada por anticipado",
                            color: TemaSalud.primario
                        )
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Text("¿Se realizó la sesión?")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            layout {
                if SincroniaReglasSesion.permiteRegistrarAsistencia(cita, ahora: relojAhora) {
                    botonDecisionNeutra("Se realizó") {
                        aplicarEstado(cita, nuevoEstado: .realizada, cobrarInasistencia: false)
                    }
                    botonDecisionNeutra("No asistió") {
                        citaInasistenciaPendiente = cita
                    }
                }
                botonDecisionNeutra("Se canceló") {
                    aplicarEstado(cita, nuevoEstado: .cancelada, cobrarInasistencia: false)
                }
            }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func botonDecisionNeutra(_ titulo: String, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            Text(titulo)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(.horizontal, 8)
                .background(Color.secondary.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func aplicarEstado(_ cita: Cita, nuevoEstado: EstadoCita, cobrarInasistencia: Bool) {
        errorGuardado = nil
        let ahora = Date()
        relojAhora = ahora
        let prevEstado = cita.estado
        let prevCobrar = cita.cobrarInasistencia
        do {
            let previo = try SincroniaReglasSesion.validarYAplicarEstado(
                cita,
                nuevoEstado: nuevoEstado,
                cobrarInasistencia: cobrarInasistencia,
                ahora: ahora
            )
            if nuevoEstado != .agendada {
                GestorNotificaciones.cancelar(citaID: cita.id)
            }
            try context.save()
            SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
            citaRecienRealizada = (nuevoEstado == .realizada) ? cita : nil
            ultimoCambioDeshacer = SnapshotCambioCita(
                cambios: [(citaID: cita.id, estadoAnterior: previo.estadoAnterior, cobrarAnterior: previo.cobrarAnterior)],
                resumen: "\(cita.nombrePaciente): marcada como \(nuevoEstado == .inasistencia ? "No asistió" : (nuevoEstado == .cancelada ? "Se canceló" : "Realizada"))"
            )
        } catch let validErr as SincroniaReglasSesion.ErrorCambioEstadoCita {
            errorGuardado = validErr.localizedDescription
        } catch {
            cita.estado = prevEstado
            cita.cobrarInasistencia = prevCobrar
            errorGuardado = "No pudimos guardar el estado de la sesión. Inténtalo nuevamente."
        }
    }

    private func deshacer(_ snap: SnapshotCambioCita) {
        for item in snap.cambios {
            if let cita = citas.first(where: { $0.id == item.citaID }) {
                cita.estado = item.estadoAnterior
                cita.cobrarInasistencia = item.cobrarAnterior
                if item.estadoAnterior == .agendada {
                    GestorNotificaciones.programar(cita: cita)
                } else {
                    GestorNotificaciones.cancelar(citaID: cita.id)
                }
            }
        }
        do {
            try context.save()
            SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
            ultimoCambioDeshacer = nil
            citaRecienRealizada = nil
        } catch {
            errorGuardado = "No pudimos deshacer el cambio en este momento."
        }
    }
}

// MARK: - Vista Principal de Inicio (§5)

struct InicioView: View {
    var irAPestaña: (PestañaApp) -> Void = { _ in }

    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase

    @ObservedObject private var router = SincroniaNavegacionRouter.shared
    @ObservedObject private var storeManager = SincroniaStoreManager.shared
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared
    @ObservedObject private var bookingCache = SincroniaBookingCache.shared
    @ObservedObject private var avatarManager = SincroniaPerfilAvatarManager.shared

    @Query private var pacientes: [Paciente]
    @Query(sort: \Cita.fecha) private var citas: [Cita]
    @Query(sort: \Pago.fecha, order: .reverse) private var pagos: [Pago]
    @Query private var bloqueos: [BloqueoAgenda]

    @AppStorage("prof_nombre") private var nombrePerfil = ""
    @AppStorage("inicio_bienvenida_hoy_vista_v1") private var bienvenidaHoyVista = false
    @AppStorage(AnaliticaConfigStorage.keyMetaHorasSemanales)
    private var metaHorasSemanales: Double = AnaliticaConfigStorage.defaultMetaHorasSemanales

    private enum ModalInicio: Identifiable {
        case nuevaCita
        case nuevoPago
        case nuevoPaciente
        case regularizar
        case detalleCita(Cita)
        case paywall
        case editarPerfil
        case cuentaSync
        case configAgendaOnline

        var id: String {
            switch self {
            case .nuevaCita: return "nuevaCita"
            case .nuevoPago: return "nuevoPago"
            case .nuevoPaciente: return "nuevoPaciente"
            case .regularizar: return "regularizar"
            case .detalleCita(let c): return "detalleCita-\(c.id.uuidString)"
            case .paywall: return "paywall"
            case .editarPerfil: return "editarPerfil"
            case .cuentaSync: return "cuentaSync"
            case .configAgendaOnline: return "configAgendaOnline"
            }
        }
    }

    @State private var relojAhora: Date = Date()
    @State private var modalActivo: ModalInicio? = nil
    @State private var linkCopiadoConfirmacion = false
    @State private var expandirActividadesHoy = false

    private var resumen: ResumenConsultaCompartido {
        let cal = SincroniaFormato.calendarioConsulta
        let now = relojAhora
        let rango = SincroniaMetricasConsulta.rangoPeriodo(modo: .mes, fechaAncla: now, calendario: cal)
        return SincroniaMetricasConsulta.calcular(
            citas: citas,
            pagos: pagos,
            pacientes: pacientes,
            bloqueos: bloqueos,
            inicioPeriodo: rango.inicio,
            finExclusivoPeriodo: rango.finExclusivo,
            horarioSemanalAgendaPublica: bookingCache.weeklyScheduleParaAnalitica,
            metaSemanalManual: metaHorasSemanales,
            configSII: ConfiguracionSIIEvaluacion.actualDesdePerfil(),
            modoDemo: false,
            ahora: now
        )
    }

    private var saludoTitulo: String {
        let primer = SincroniaFormato.primerNombre(nombrePerfil)
        return primer.isEmpty ? "Hola" : "Hola, \(primer)"
    }

    private var citasDeHoyTodasNoCanceladas: [Cita] {
        let cal = SincroniaFormato.calendarioConsulta
        let now = relojAhora
        return citas
            .filter { cal.isDate($0.fecha, inSameDayAs: now) && $0.estado != .cancelada }
            .sorted { a, b in
                let aCurso = SincroniaReglasSesion.estaEnCurso(a, ahora: now)
                let bCurso = SincroniaReglasSesion.estaEnCurso(b, ahora: now)
                if aCurso != bCurso { return aCurso }
                return a.fecha < b.fecha
            }
    }

    private var canceladasHoy: [Cita] {
        let cal = SincroniaFormato.calendarioConsulta
        let now = relojAhora
        return citas.filter { cal.isDate($0.fecha, inSameDayAs: now) && $0.estado == .cancelada }
    }

    private var bloqueosHoy: [BloqueoAgenda] {
        let cal = SincroniaFormato.calendarioConsulta
        let now = relojAhora
        return bloqueos.filter { cal.isDate($0.fechaInicio, inSameDayAs: now) }
    }

    private var pasadasHoySinConfirmar: [Cita] {
        citasDeHoyTodasNoCanceladas.filter { SincroniaReglasSesion.esPasadaSinConfirmar($0, ahora: relojAhora) }
    }

    /// Sesiones en curso o próximas de hoy (lo accionable en la jornada).
    private var citasHoyEnCursoOFuturas: [Cita] {
        let now = relojAhora
        return citasDeHoyTodasNoCanceladas.filter {
            SincroniaReglasSesion.estaEnCurso($0, ahora: now) || SincroniaReglasSesion.esAgendadaVigente($0, ahora: now)
        }
    }

    private var citasHoyResueltas: [Cita] {
        citasDeHoyTodasNoCanceladas.filter { $0.estado == .realizada || $0.estado == .inasistencia }
    }

    private var esCuentaNuevaSinActividad: Bool {
        pacientes.isEmpty
            && citas.isEmpty
            && pagos.isEmpty
            && bloqueos.isEmpty
            && !bienvenidaHoyVista
            && !estaCargandoCuentaNueva
            && !falloCargaCuentaVacia
    }

    private var estaCargandoCuentaNueva: Bool {
        cloudManager.estaAutenticado
            && cloudManager.sincronizando
            && pacientes.isEmpty
            && citas.isEmpty
            && pagos.isEmpty
            && cloudManager.ultimaSincronizacion == nil
    }

    private var falloCargaCuentaVacia: Bool {
        cloudManager.estaAutenticado
            && !cloudManager.sincronizando
            && cloudManager.ultimoError != nil
            && pacientes.isEmpty
            && citas.isEmpty
            && pagos.isEmpty
            && cloudManager.ultimaSincronizacion == nil
    }

    private var proximaSesionFutura: ItemProximaSesion? {
        resumen.futurasDesdeAhora.first
    }

    private var avisoTrialUrgente: Int? {
        if case .proPruebaGratuita(let dias) = storeManager.planEfectivo,
           let d = dias, d > 0 && d <= 5 {
            return d
        }
        return nil
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16) {
                    cabeceraSaludo

                    if let diasRestantes = avisoTrialUrgente {
                        avisoPruebaPorVencer(dias: diasRestantes)
                    }

                    accionesRapidas

                    bloqueHoy

                    bloquePendientes

                    bloqueEsteMes

                    bloqueAgendaOnlineDiscreto
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 28)
            }
            .background(TemaSalud.fondoSuave)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $modalActivo) { modal in
                switch modal {
                case .nuevaCita:
                    FormularioCitaView(sugerirProximoDisponible: true)
                case .nuevoPago:
                    FormularioPagoView()
                case .nuevoPaciente:
                    FormularioPacienteView()
                case .regularizar:
                    RegularizarCitasPasadasSheet()
                case .detalleCita(let cita):
                    DetalleCitaView(cita: cita)
                case .paywall:
                    PantallaPaywallView()
                case .editarPerfil:
                    NavigationStack {
                        MiPerfilSubvistaView(esModal: true)
                    }
                case .cuentaSync:
                    NavigationStack {
                        MiCuentaYSincronizacionSubvistaView()
                            .toolbar {
                                ToolbarItem(placement: .topBarLeading) {
                                    Button("Cerrar") { modalActivo = nil }
                                }
                            }
                    }
                case .configAgendaOnline:
                    NavigationStack {
                        SincroniaAgendaOnlineModularView(mostrarBotonCerrar: true)
                    }
                }
            }
            .onAppear {
                relojAhora = Date()
                avatarManager.sincronizarDesdeAlmacenamiento()
                if !pacientes.isEmpty || !citas.isEmpty || !pagos.isEmpty || !bloqueos.isEmpty {
                    bienvenidaHoyVista = true
                }
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("--demo-modal=cita") {
                    modalActivo = .nuevaCita
                } else if ProcessInfo.processInfo.arguments.contains("--demo-modal=pago") {
                    modalActivo = .nuevoPago
                } else if ProcessInfo.processInfo.arguments.contains("--demo-modal=paywall") {
                    modalActivo = .paywall
                } else if ProcessInfo.processInfo.arguments.contains("--demo-modal=regularizar") {
                    modalActivo = .regularizar
                } else if ProcessInfo.processInfo.arguments.contains("--demo-modal=perfil") {
                    modalActivo = .editarPerfil
                }
                #endif
            }
            .onChange(of: scenePhase) { _, fase in
                if fase == .active {
                    relojAhora = Date()
                    avatarManager.sincronizarDesdeAlmacenamiento()
                }
            }
            .onChange(of: citas.count) { _, nuevo in
                if nuevo > 0 { bienvenidaHoyVista = true }
            }
            .onChange(of: pacientes.count) { _, nuevo in
                if nuevo > 0 { bienvenidaHoyVista = true }
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                relojAhora = Date()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                relojAhora = Date()
            }
        }
    }

    // MARK: Cabecera Personal (§1.1)

    private var estadoNubeAccesible: String {
        if cloudManager.sincronizando {
            return "Cuenta y sincronización: sincronizando"
        }
        if cloudManager.ultimoError != nil {
            return "Cuenta y sincronización: con error de sincronización"
        }
        if cloudManager.estaAutenticado {
            return "Cuenta y sincronización: conectada y al día"
        }
        return "Cuenta y sincronización: sin conectar"
    }

    private var cabeceraSaludo: some View {
        let fechaTexto = SincroniaFormato.fechaLarga(relojAhora, capitalizarInicio: true)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 12) {
                Button {
                    modalActivo = .editarPerfil
                } label: {
                    SincroniaAvatarPerfilView(
                        miniatura: avatarManager.miniaturaActual,
                        nombre: nombrePerfil,
                        size: 46
                    )
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Abrir mi perfil")

                VStack(alignment: .leading, spacing: 3) {
                    Text(saludoTitulo)
                        .font(.largeTitle.bold())
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)

                    if !dynamicTypeSize.isAccessibilitySize {
                        Text(fechaTexto)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(dynamicTypeSize.isAccessibilitySize ? saludoTitulo : "\(saludoTitulo). \(fechaTexto)")

                Button {
                    modalActivo = .cuentaSync
                } label: {
                    Image(systemName: cloudManager.sincronizando
                          ? "arrow.triangle.2.circlepath.circle.fill"
                          : (cloudManager.estaAutenticado ? "icloud.fill" : "icloud"))
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(
                            cloudManager.ultimoError != nil
                                ? TemaSalud.advertencia
                                : (cloudManager.estaAutenticado ? TemaSalud.exito : Color.secondary)
                        )
                        .frame(width: 44, height: 44)
                        .background(TemaSalud.tarjeta)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(estadoNubeAccesible)
            }

            if dynamicTypeSize.isAccessibilitySize {
                Text(fechaTexto)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.leading, 4)
            }
        }
    }

    private func avisoPruebaPorVencer(dias: Int) -> some View {
        SincroniaSeccionCard {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tu prueba PRO termina en \(SincroniaFormato.plural(dias, "día", "días"))")
                        .font(.subheadline.weight(.semibold))
                    Text("Si eliges no contratar, seguirás en el plan Esencial sin costo.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Ver planes") {
                    modalActivo = .paywall
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
    }

    // MARK: Tres Acciones Rápidas

    private var accionesRapidas: some View {
        let cols = Array(
            repeating: GridItem(.flexible(), spacing: 12),
            count: dynamicTypeSize.isAccessibilitySize ? 1 : 3
        )
        return LazyVGrid(columns: cols, spacing: 12) {
            botonAccionRapida(
                titulo: "Agendar",
                icono: "calendar.badge.plus",
                color: TemaSalud.primario
            ) {
                modalActivo = .nuevaCita
            }
            botonAccionRapida(
                titulo: "Registrar pago",
                icono: "dollarsign.circle.fill",
                color: TemaSalud.exito
            ) {
                modalActivo = .nuevoPago
            }
            botonAccionRapida(
                titulo: "Nuevo paciente",
                icono: "person.badge.plus",
                color: TemaSalud.indigo
            ) {
                modalActivo = .nuevoPaciente
            }
        }
    }

    @ViewBuilder
    private func botonAccionRapida(
        titulo: String,
        icono: String,
        color: Color,
        accion: @escaping () -> Void
    ) -> some View {
        Button(action: accion) {
            VStack(spacing: 6) {
                Image(systemName: icono)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(color)
                    .accessibilityHidden(true)
                Text(titulo)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity, minHeight: 74, maxHeight: .infinity)
            .padding(.horizontal, 6)
            .padding(.vertical, 8)
            .background(TemaSalud.tarjeta)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: Hoy (Sincronizado con Vista Día §1.3)

    private var bloqueHoy: some View {
        SincroniaSeccionCard {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("Hoy")
                        .font(.headline)
                    Spacer(minLength: 8)
                    Button {
                        router.irAAgendaHoyDia()
                    } label: {
                        SincroniaEnlaceTarjetaLabel(titulo: "Ver agenda")
                    }
                    .buttonStyle(.plain)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Hoy")
                        .font(.headline)
                    Button {
                        router.irAAgendaHoyDia()
                    } label: {
                        SincroniaEnlaceTarjetaLabel(titulo: "Ver agenda")
                    }
                    .buttonStyle(.plain)
                }
            }

            if estaCargandoCuentaNueva {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Cargando tu agenda...")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            } else if falloCargaCuentaVacia {
                VStack(alignment: .leading, spacing: 8) {
                    Text("No pudimos cargar tu información en este momento.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button("Reintentar") {
                        Task {
                            try? await cloudManager.sincronizarAhora(context: context, silencioso: false)
                        }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .tint(TemaSalud.primario)
                }
            } else if esCuentaNuevaSinActividad {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Te damos la bienvenida a Sincronía")
                        .font(.subheadline.weight(.semibold))
                    Text("Usa los accesos rápidos de arriba para agregar tu primer paciente o agendar una sesión.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else if !citasDeHoyTodasNoCanceladas.isEmpty {
                let sesionesOrdenadasHoy: [Cita] = {
                    let enCursoOFuturas = citasHoyEnCursoOFuturas
                    let ids = Set(enCursoOFuturas.map(\.id))
                    let anteriores = citasDeHoyTodasNoCanceladas.filter { !ids.contains($0.id) }
                    return enCursoOFuturas + anteriores
                }()

                if let primera = sesionesOrdenadasHoy.first {
                    filaSesionInicio(primera)
                }

                if sesionesOrdenadasHoy.count > 1 {
                    let restantes = Array(sesionesOrdenadasHoy.dropFirst())
                    DisclosureGroup(isExpanded: $expandirActividadesHoy) {
                        VStack(spacing: 4) {
                            ForEach(restantes) { cita in
                                filaSesionInicio(cita)
                            }
                        }
                        .padding(.top, 4)
                    } label: {
                        Text(restantes.count == 1 ? "Ver 1 sesión más de hoy" : "Ver \(restantes.count) sesiones más de hoy")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(TemaSalud.primario)
                    }
                    .tint(TemaSalud.primario)
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Sin sesiones programadas para hoy")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    if let prox = proximaSesionFutura {
                        Divider()
                        filaProximaSesion(prox)
                    }
                }
            }

            if !falloCargaCuentaVacia && cloudManager.estaAutenticado && cloudManager.ultimoError != nil {
                Divider()
                HStack {
                    Label("Error al sincronizar últimos cambios", systemImage: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(TemaSalud.advertencia)
                    Spacer()
                    Button("Reintentar") {
                        Task {
                            try? await cloudManager.sincronizarAhora(context: context, silencioso: false)
                        }
                    }
                    .font(.caption.weight(.semibold))
                }
            }
        }
    }

    @ViewBuilder
    private func filaProximaSesion(_ prox: ItemProximaSesion) -> some View {
        Button {
            modalActivo = .detalleCita(prox.cita)
        } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Próxima sesión")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(TemaSalud.primario)
                    Text("\(SincroniaFormato.fechaCompacta(prox.cita.fecha)) · \(SincroniaFormato.hora(prox.cita.fecha)) · \(prox.paciente?.nombre ?? prox.cita.nombrePaciente)")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func filaSesionInicio(_ cita: Cita) -> some View {
        let pac = pacientes.first(where: { $0.id == cita.pacienteID })
        let pagosCita = pagos.filter { $0.citaID == cita.id }
        let estadoOp = SincroniaReglasSesion.resolverEstadoOperacion(
            cita: cita,
            pagosCita: pagosCita,
            paciente: pac,
            configSII: ConfiguracionSIIEvaluacion.actualDesdePerfil(),
            modoDemo: false,
            ahora: relojAhora
        )

        Button {
            modalActivo = .detalleCita(cita)
        } label: {
            HStack(spacing: 10) {
                Text(SincroniaFormato.hora(cita.fecha))
                    .font(.subheadline.bold().monospacedDigit())
                    .foregroundStyle(estadoOp == .enCurso(pagada: false) || estadoOp == .enCurso(pagada: true) ? TemaSalud.indigo : TemaSalud.primario)
                    .frame(width: 50, alignment: .leading)

                Text(pac?.nombre ?? cita.nombrePaciente)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Spacer(minLength: 6)

                SincroniaPillBadge(texto: estadoOp.tituloCortoBadge, icono: estadoOp.icono, color: estadoOp.color)
            }
            .padding(.vertical, 6)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    // MARK: Pendientes Accionables (Todas las tareas > 0, sin truncar)

    private var bloquePendientes: some View {
        let cantConfirmar = resumen.pasadasPorConfirmar.count
        let cantCobros = resumen.itemsPorCobrarGlobal.count
        let cantEmitir = resumen.boletasListasParaEmitir.count
        let cantEnviar = resumen.boletasEmitidasSinEnviar.count

        var filas: [(id: String, icono: String, color: Color, texto: String, accion: () -> Void)] = []
        if cantConfirmar > 0 {
            filas.append((
                "confirmar",
                "clock.badge.questionmark",
                TemaSalud.advertencia,
                SincroniaFormato.plural(cantConfirmar, "sesión por confirmar", "sesiones por confirmar"),
                { modalActivo = .regularizar }
            ))
        }
        if cantCobros > 0 {
            filas.append((
                "cobros",
                "dollarsign.circle.fill",
                TemaSalud.advertencia,
                "\(SincroniaFormato.plural(cantCobros, "cobro pendiente", "cobros pendientes")) · \(SincroniaFormato.pesos(resumen.montoPorCobrarGlobal))",
                { router.irAFinanzas(.porCobrar, desdeInicio: true) }
            ))
        }
        if cantEmitir > 0 {
            filas.append((
                "emitir",
                "doc.text.fill",
                TemaSalud.pagadoSinBoleta,
                SincroniaFormato.plural(cantEmitir, "boleta por emitir", "boletas por emitir"),
                { router.irAFinanzas(.boletas, desdeInicio: true) }
            ))
        }
        if cantEnviar > 0 {
            filas.append((
                "enviar",
                "paperplane.circle.fill",
                TemaSalud.exito,
                SincroniaFormato.plural(cantEnviar, "boleta emitida sin enviar", "boletas emitidas sin enviar"),
                { router.irABoletasEmitidasPendientesEnvio(desdeInicio: true) }
            ))
        }

        let esCarga = estaCargandoCuentaNueva
        let esError = falloCargaCuentaVacia || (cloudManager.estaAutenticado && cloudManager.ultimoError != nil && filas.isEmpty)
        let sinTareas = !esCarga && !esError && filas.isEmpty

        return SincroniaSeccionCard {
            if !sinTareas {
                Text("Pendientes")
                    .font(.headline)
            }

            if esCarga {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("Sincronizando pendientes...")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } else if esError {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(TemaSalud.advertencia)
                        .accessibilityHidden(true)
                    Text("No pudimos verificar tus pendientes todavía.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } else if filas.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(TemaSalud.exito)
                        .frame(width: 24, height: 24, alignment: .center)
                        .accessibilityHidden(true)
                    Text("Estás al día")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .accessibilityElement(children: .combine)
            } else {
                ForEach(filas, id: \.id) { item in
                    filaPendiente(
                        icono: item.icono,
                        color: item.color,
                        texto: item.texto,
                        accion: item.accion
                    )
                }
            }
        }
    }

    @ViewBuilder
    private func filaPendiente(
        icono: String,
        color: Color,
        texto: String,
        accion: @escaping () -> Void
    ) -> some View {
        Button(action: accion) {
            HStack(spacing: 10) {
                Image(systemName: icono)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(color)
                    .frame(width: 24)
                Text(texto)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 6)
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 6)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    // MARK: Finanzas del Mes (Solo 2 Cifras Claras y Alineadas)

    private var bloqueEsteMes: some View {
        SincroniaSeccionCard {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("Finanzas del mes")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Spacer(minLength: 8)
                    Button {
                        router.irAFinanzas(.estadisticas, desdeInicio: true)
                    } label: {
                        SincroniaEnlaceTarjetaLabel(titulo: "Ver estadísticas")
                    }
                    .buttonStyle(.plain)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Finanzas del mes")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Button {
                        router.irAFinanzas(.estadisticas, desdeInicio: true)
                    } label: {
                        SincroniaEnlaceTarjetaLabel(titulo: "Ver estadísticas")
                    }
                    .buttonStyle(.plain)
                }
            }

            Button {
                router.irAFinanzas(.estadisticas, desdeInicio: true)
            } label: {
                HStack(alignment: .top, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Ingresos recibidos")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Text(SincroniaFormato.pesos(resumen.ingresosRecibidosBruto))
                            .font(.title3.bold().monospacedDigit())
                            .foregroundStyle(TemaSalud.exito)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Divider()

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Sesiones realizadas")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Text("\(resumen.realizadasPeriodo.count)")
                            .font(.title3.bold().monospacedDigit())
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.top, 2)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: Agenda Online Discreta (§1.3 & A07)

    @ViewBuilder
    private var bloqueAgendaOnlineDiscreto: some View {
        let activa = cloudManager.estaAutenticado && bookingCache.enabled && !bookingCache.publicUrl.isEmpty

        if activa {
            SincroniaSeccionCard {
                let menuCompartir = Menu {
                    Button("Copiar enlace", systemImage: "doc.on.doc") {
                        UIPasteboard.general.string = bookingCache.publicUrl
                        linkCopiadoConfirmacion = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                            linkCopiadoConfirmacion = false
                        }
                    }
                    if let url = URL(string: bookingCache.publicUrl) {
                        ShareLink("Compartir mi agenda", item: url)
                        Button("Ver mi página", systemImage: "safari") {
                            openURL(url)
                        }
                    }
                    Divider()
                    Button("Configurar agenda online", systemImage: "slider.horizontal.3") {
                        modalActivo = .configAgendaOnline
                    }
                } label: {
                    SincroniaEnlaceTarjetaLabel(titulo: "Compartir mi agenda")
                }

                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 10) {
                            Image(systemName: "globe")
                                .foregroundStyle(TemaSalud.exito)
                                .accessibilityHidden(true)
                            Text("Agenda online")
                                .font(.subheadline.weight(.semibold))
                        }
                        if linkCopiadoConfirmacion {
                            Text("Enlace copiado")
                                .font(.caption)
                                .foregroundStyle(TemaSalud.exito)
                        }
                        menuCompartir
                    }
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Image(systemName: "globe")
                            .foregroundStyle(TemaSalud.exito)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Agenda online")
                                .font(.subheadline.weight(.semibold))
                            if linkCopiadoConfirmacion {
                                Text("Enlace copiado")
                                    .font(.caption)
                                    .foregroundStyle(TemaSalud.exito)
                            }
                        }
                        Spacer(minLength: 8)
                        menuCompartir
                    }
                }
            }
        } else {
            SincroniaSeccionCard {
                Button {
                    modalActivo = .configAgendaOnline
                } label: {
                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 10) {
                                Image(systemName: "globe")
                                    .foregroundStyle(TemaSalud.primario)
                                    .accessibilityHidden(true)
                                Text("Agenda online")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                            }
                            Text(cloudManager.estaAutenticado
                                 ? "Tu página está desactivada · Actívala para compartirla"
                                 : "Configura tu página pública de reservas")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            SincroniaEnlaceTarjetaLabel(titulo: "Configurar")
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    } else {
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Image(systemName: "globe")
                                .foregroundStyle(TemaSalud.primario)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Agenda online")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text(cloudManager.estaAutenticado
                                     ? "Tu página está desactivada · Actívala para compartirla"
                                     : "Configura tu página pública de reservas")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            Spacer(minLength: 8)
                            SincroniaEnlaceTarjetaLabel(titulo: "Configurar")
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
}
