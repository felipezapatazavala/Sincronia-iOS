import SwiftUI
import SwiftData
import UIKit

// MARK: - Hoja de Confirmación de Sesiones Pasadas (Unifica pagadas y no pagadas §3)

struct RegularizarCitasPasadasSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Cita.fecha) private var citas: [Cita]
    @Query private var pagos: [Pago]
    @Query private var pacientes: [Paciente]

    @State private var filtroSoloSinPago = false
    @State private var ultimoCambioDeshacer: SnapshotCambioCita? = nil
    @State private var detalleCita: Cita? = nil
    @State private var citaInasistenciaPendiente: Cita? = nil

    private var resumen: ResumenConsultaCompartido {
        let ahora = Date()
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
                if let snap = ultimoCambioDeshacer {
                    Section {
                        HStack {
                            Image(systemName: "arrow.uturn.backward.circle.fill")
                                .foregroundStyle(TemaSalud.primario)
                            Text(snap.resumen)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button("Deshacer") {
                                deshacer(snap)
                            }
                            .font(.caption.bold())
                        }
                    }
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
                            Text("Incluye sesiones ya pagadas anticipadamente que aún esperan confirmación de asistencia para habilitar su boleta SII.")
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
    private func filaConfirmarCita(_ cita: Cita) -> some View {
        let pac = pacientes.first(where: { $0.id == cita.pacienteID })
        let pagosCita = pagos.filter { $0.citaID == cita.id }
        let totalPagado = pagosCita.reduce(0) { $0 + $1.monto }
        let hayPago = !pagosCita.isEmpty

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
                    SincroniaPillBadge(
                        texto: hayPago ? "Pagada (\(SincroniaFormato.pesos(totalPagado)))" : "Sin pago",
                        color: hayPago ? TemaSalud.primario : TemaSalud.advertencia
                    )
                }
            }
            .buttonStyle(.plain)

            HStack(spacing: 8) {
                Button {
                    aplicarEstado(cita, nuevoEstado: .realizada, cobrarInasistencia: false)
                } label: {
                    Text("Realizada")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 34)
                }
                .buttonStyle(.borderedProminent)
                .tint(TemaSalud.exito)

                Button {
                    citaInasistenciaPendiente = cita
                } label: {
                    Text("No asistió")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 34)
                }
                .buttonStyle(.bordered)
                .tint(TemaSalud.advertencia)

                Button {
                    aplicarEstado(cita, nuevoEstado: .cancelada, cobrarInasistencia: false)
                } label: {
                    Text("Cancelada")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 34)
                }
                .buttonStyle(.bordered)
                .tint(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private func aplicarEstado(_ cita: Cita, nuevoEstado: EstadoCita, cobrarInasistencia: Bool) {
        let anterior = cita.estado
        let cobrarAnt = cita.cobrarInasistencia
        cita.estado = nuevoEstado
        cita.cobrarInasistencia = cobrarInasistencia
        if nuevoEstado != .agendada {
            GestorNotificaciones.cancelar(citaID: cita.id)
        }
        try? context.save()
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)

        ultimoCambioDeshacer = SnapshotCambioCita(
            cambios: [(citaID: cita.id, estadoAnterior: anterior, cobrarAnterior: cobrarAnt)],
            resumen: "\(cita.nombrePaciente): marcada como \(nuevoEstado == .inasistencia ? "No asistió" : nuevoEstado.rawValue)"
        )
    }

    private func deshacer(_ snap: SnapshotCambioCita) {
        for item in snap.cambios {
            if let cita = citas.first(where: { $0.id == item.citaID }) {
                cita.estado = item.estadoAnterior
                cita.cobrarInasistencia = item.cobrarAnterior
            }
        }
        try? context.save()
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
        ultimoCambioDeshacer = nil
    }
}

// MARK: - Vista Principal de Inicio (§5)

struct InicioView: View {
    var irAPestaña: (PestañaApp) -> Void = { _ in }

    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @ObservedObject private var router = SincroniaNavegacionRouter.shared
    @ObservedObject private var storeManager = SincroniaStoreManager.shared
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared
    @ObservedObject private var demoManager = SincroniaDemoManager.shared
    @ObservedObject private var bookingCache = SincroniaBookingCache.shared

    @Query private var pacientes: [Paciente]
    @Query(sort: \Cita.fecha) private var citas: [Cita]
    @Query(sort: \Pago.fecha, order: .reverse) private var pagos: [Pago]
    @Query private var bloqueos: [BloqueoAgenda]

    @AppStorage("inicio_ocultar_aviso_config") private var ocultarAvisoConfig = false
    @AppStorage(AnaliticaConfigStorage.keyMetaHorasSemanales)
    private var metaHorasSemanales: Double = AnaliticaConfigStorage.defaultMetaHorasSemanales

    @State private var mostrarNuevaCita = false
    @State private var mostrarNuevoPago = false
    @State private var mostrarNuevoPaciente = false
    @State private var mostrarRegularizar = false
    @State private var mostrarPaywall = false
    @State private var mostrarOnboarding = false
    @State private var citaSeleccionada: Cita? = nil
    @State private var compartirAgendaItem: ShareFileItem? = nil
    @State private var linkCopiadoConfirmacion = false

    private var ahora: Date { Date() }

    private var resumen: ResumenConsultaCompartido {
        let cal = SincroniaFormato.calendarioConsulta
        let now = Date()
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
            modoDemo: demoManager.modoDemoActivo,
            ahora: now
        )
    }

    private var saludoTitulo: String {
        let primer = SincroniaFormato.primerNombre(PerfilStorage.nombre)
        return primer.isEmpty ? "Hola" : "Hola, \(primer)"
    }

    private var citasDeHoyTodas: [Cita] {
        let cal = SincroniaFormato.calendarioConsulta
        let now = Date()
        return citas
            .filter { cal.isDate($0.fecha, inSameDayAs: now) && $0.estado != .cancelada }
            .sorted { a, b in
                let aCurso = SincroniaReglasSesion.estaEnCurso(a, ahora: now)
                let bCurso = SincroniaReglasSesion.estaEnCurso(b, ahora: now)
                if aCurso != bCurso { return aCurso }
                return a.fecha < b.fecha
            }
    }

    /// Sesiones en curso o próximas de hoy (lo accionable en la jornada).
    private var citasHoyEnCursoOFuturas: [Cita] {
        let now = Date()
        return citasDeHoyTodas.filter {
            SincroniaReglasSesion.estaEnCurso($0, ahora: now) || SincroniaReglasSesion.esAgendadaVigente($0, ahora: now)
        }
    }

    private var completadasHoyCount: Int {
        citasDeHoyTodas.filter { $0.estado == .realizada }.count
    }

    private var proximaSesionFutura: ItemProximaSesion? {
        resumen.futurasDesdeAhora.first
    }

    private var necesitaConfigInicial: Bool {
        guard !demoManager.modoDemoActivo, !ocultarAvisoConfig else { return false }
        let faltaNombre = PerfilStorage.nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return faltaNombre && pacientes.isEmpty && citas.isEmpty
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

                    if necesitaConfigInicial {
                        avisoConfigInicial
                    }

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
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(TemaSalud.fondoSuave)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $mostrarNuevaCita) {
                FormularioCitaView()
            }
            .sheet(isPresented: $mostrarNuevoPago) {
                FormularioPagoView()
            }
            .sheet(isPresented: $mostrarNuevoPaciente) {
                FormularioPacienteView()
            }
            .sheet(isPresented: $mostrarRegularizar) {
                RegularizarCitasPasadasSheet()
            }
            .sheet(item: $citaSeleccionada) { cita in
                DetalleCitaView(cita: cita)
            }
            .sheet(isPresented: $mostrarPaywall) {
                PantallaPaywallView()
            }
            .sheet(isPresented: $mostrarOnboarding) {
                PantallaBienvenidaOnboardingView(alFinalizar: {})
            }
            .onAppear {
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("--demo-modal=cita") {
                    mostrarNuevaCita = true
                } else if ProcessInfo.processInfo.arguments.contains("--demo-modal=pago") {
                    mostrarNuevoPago = true
                } else if ProcessInfo.processInfo.arguments.contains("--demo-modal=paywall") {
                    mostrarPaywall = true
                }
                #endif
            }
        }
    }

    // MARK: Cabecera Simple

    private var cabeceraSaludo: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(saludoTitulo)
                    .font(.largeTitle.bold())
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text(SincroniaFormato.fechaLarga(Date(), capitalizarInicio: false))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            if cloudManager.estaAutenticado {
                Button {
                    router.irAMiConsulta(.cuentaYSincronizacion)
                } label: {
                    Image(systemName: cloudManager.sincronizando ? "arrow.triangle.2.circlepath.circle.fill" : "icloud.fill")
                        .font(.title3)
                        .foregroundStyle(cloudManager.ultimoError == nil ? TemaSalud.exito : TemaSalud.advertencia)
                        .frame(width: 40, height: 40)
                        .background(TemaSalud.tarjeta)
                        .clipShape(Circle())
                }
                .accessibilityLabel("Estado de sincronización en la nube")
            }
        }
    }

    // MARK: Avisos Discretos Solo Cuando Aplica

    private var avisoConfigInicial: some View {
        SincroniaSeccionCard {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "wand.and.stars")
                    .font(.title3)
                    .foregroundStyle(TemaSalud.primario)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Completa tu consulta")
                        .font(.subheadline.weight(.semibold))
                    Text("Agrega tu nombre profesional y datos de boletas cuando estés listo para atender.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 10) {
                        Button("Configurar") { mostrarOnboarding = true }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                            .tint(TemaSalud.primario)
                        Button("Ocultar") { ocultarAvisoConfig = true }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                    }
                    .padding(.top, 2)
                }
                Spacer(minLength: 0)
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
                    mostrarPaywall = true
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
    }

    // MARK: Tres Acciones Rápidas

    private var accionesRapidas: some View {
        let cols = Array(
            repeating: GridItem(.flexible(), spacing: 10),
            count: dynamicTypeSize.isAccessibilitySize ? 1 : 3
        )
        return LazyVGrid(columns: cols, spacing: 10) {
            botonAccionRapida(
                titulo: "Agendar",
                icono: "calendar.badge.plus",
                color: TemaSalud.primario
            ) {
                mostrarNuevaCita = true
            }
            botonAccionRapida(
                titulo: "Registrar pago",
                icono: "dollarsign.circle.fill",
                color: TemaSalud.exito
            ) {
                mostrarNuevoPago = true
            }
            botonAccionRapida(
                titulo: "Nuevo paciente",
                icono: "person.badge.plus",
                color: TemaSalud.indigo
            ) {
                mostrarNuevoPaciente = true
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
                Text(titulo)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity, minHeight: 74)
            .padding(.horizontal, 6)
            .padding(.vertical, 8)
            .background(TemaSalud.tarjeta)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: Hoy (En curso o Próximas sesiones)

    private var bloqueHoy: some View {
        SincroniaSeccionCard {
            HStack {
                Text("Hoy")
                    .font(.headline)
                Spacer()
                Button("Ver Agenda") {
                    irAPestaña(.agenda)
                }
                .font(.subheadline.weight(.medium))
            }

            if !citasHoyEnCursoOFuturas.isEmpty {
                ForEach(citasHoyEnCursoOFuturas) { cita in
                    filaSesionInicio(cita)
                }

                if completadasHoyCount > 0 {
                    Button {
                        irAPestaña(.agenda)
                    } label: {
                        Text("\(SincroniaFormato.plural(completadasHoyCount, "sesión completada", "sesiones completadas")) más temprano hoy · Ver todas")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text(
                        completadasHoyCount > 0
                            ? "Hoy completaste \(SincroniaFormato.plural(completadasHoyCount, "sesión", "sesiones"))."
                            : "Hoy no tienes sesiones por delante."
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                    if let prox = proximaSesionFutura {
                        Divider()
                        Button {
                            citaSeleccionada = prox.cita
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
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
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
            modoDemo: demoManager.modoDemoActivo,
            ahora: Date()
        )

        Button {
            citaSeleccionada = cita
        } label: {
            HStack(spacing: 10) {
                Text(SincroniaFormato.hora(cita.fecha))
                    .font(.subheadline.bold().monospacedDigit())
                    .foregroundStyle(estadoOp == .enCurso(pagada: false) || estadoOp == .enCurso(pagada: true) ? TemaSalud.indigo : TemaSalud.primario)
                    .frame(width: 50, alignment: .leading)

                VStack(alignment: .leading, spacing: 2) {
                    Text(pac?.nombre ?? cita.nombrePaciente)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(cita.modalidad.rawValue)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 6)

                SincroniaPillBadge(texto: estadoOp.tituloCortoBadge, color: estadoOp.color)
            }
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: Pendientes Accionables (Cero ocultando ceros + Cuentas idénticas a Finanzas)

    private var bloquePendientes: some View {
        let cantConfirmar = resumen.pasadasPorConfirmar.count
        let cantCobros = resumen.itemsPorCobrarGlobal.count
        let cantEmitir = resumen.boletasListasParaEmitir.count
        let cantEnviar = resumen.boletasEmitidasSinEnviar.count
        let todoAlDia = cantConfirmar == 0 && cantCobros == 0 && cantEmitir == 0 && cantEnviar == 0

        return SincroniaSeccionCard {
            Text("Pendientes")
                .font(.headline)

            if todoAlDia {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(TemaSalud.exito)
                    Text("Estás al día. No tienes sesiones por confirmar, cobros ni boletas pendientes.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } else {
                if cantConfirmar > 0 {
                    filaPendiente(
                        icono: "clock.badge.questionmark",
                        color: TemaSalud.advertencia,
                        texto: SincroniaFormato.plural(cantConfirmar, "sesión por confirmar", "sesiones por confirmar"),
                        detalle: "Confirmar asistencia"
                    ) {
                        mostrarRegularizar = true
                    }
                }

                if cantCobros > 0 {
                    filaPendiente(
                        icono: "dollarsign.circle.fill",
                        color: TemaSalud.advertencia,
                        texto: "\(SincroniaFormato.plural(cantCobros, "cobro pendiente", "cobros pendientes")) · \(SincroniaFormato.pesos(resumen.montoPorCobrarGlobal))",
                        detalle: "Por cobrar"
                    ) {
                        router.irAFinanzas(.porCobrar)
                    }
                }

                if cantEmitir > 0 {
                    filaPendiente(
                        icono: "doc.text.fill",
                        color: TemaSalud.pagadoSinBoleta,
                        texto: SincroniaFormato.plural(cantEmitir, "boleta por emitir", "boletas por emitir"),
                        detalle: "Boletas"
                    ) {
                        router.irAFinanzas(.boletas)
                    }
                }

                if cantEnviar > 0 {
                    filaPendiente(
                        icono: "paperplane.circle.fill",
                        color: TemaSalud.exito,
                        texto: SincroniaFormato.plural(cantEnviar, "boleta emitida sin enviar", "boletas emitidas sin enviar"),
                        detalle: "Enviar"
                    ) {
                        router.irABoletasEmitidasPendientesEnvio()
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func filaPendiente(
        icono: String,
        color: Color,
        texto: String,
        detalle: String,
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
                Text(detalle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(color)
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: Este Mes (Solo 2 Cifras Claras)

    private var bloqueEsteMes: some View {
        Button {
            router.irAFinanzas(.estadisticas)
        } label: {
            SincroniaSeccionCard {
                HStack {
                    Text("Este mes")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Spacer()
                    Label("Estadísticas", systemImage: "chevron.right")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Ingresos")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(SincroniaFormato.pesos(resumen.ingresosRecibidosBruto))
                            .font(.title3.bold().monospacedDigit())
                            .foregroundStyle(TemaSalud.exito)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Divider()

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Por cobrar")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(SincroniaFormato.pesos(resumen.montoPorCobrarGlobal))
                            .font(.title3.bold().monospacedDigit())
                            .foregroundStyle(resumen.montoPorCobrarGlobal > 0 ? TemaSalud.advertencia : .primary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: Agenda Online Discreta (§5)

    @ViewBuilder
    private var bloqueAgendaOnlineDiscreto: some View {
        let activa = cloudManager.estaAutenticado && bookingCache.enabled && !bookingCache.publicUrl.isEmpty
        let intencionalmenteDesactivada = cloudManager.estaAutenticado && (bookingCache.settings?.enabled == false)

        if activa {
            SincroniaSeccionCard {
                HStack(spacing: 10) {
                    Image(systemName: "globe")
                        .foregroundStyle(TemaSalud.exito)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Agenda online")
                            .font(.subheadline.weight(.semibold))
                        Text(linkCopiadoConfirmacion ? "Enlace copiado" : bookingCache.publicUrl.replacingOccurrences(of: "https://", with: ""))
                            .font(.caption)
                            .foregroundStyle(linkCopiadoConfirmacion ? TemaSalud.exito : .secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    Spacer()

                    Menu("Compartir mi agenda") {
                        Button("Copiar enlace", systemImage: "doc.on.doc") {
                            UIPasteboard.general.string = bookingCache.publicUrl
                            linkCopiadoConfirmacion = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                                linkCopiadoConfirmacion = false
                            }
                        }
                        if let url = URL(string: bookingCache.publicUrl) {
                            ShareLink("Enviar enlace", item: url)
                            Button("Abrir vista pública", systemImage: "safari") {
                                openURL(url)
                            }
                        }
                        Divider()
                        Button("Configurar agenda online", systemImage: "slider.horizontal.3") {
                            router.irAMiConsulta(.agendaOnline)
                        }
                    }
                    .font(.subheadline.weight(.semibold))
                }
            }
        } else if !intencionalmenteDesactivada {
            SincroniaSeccionCard {
                Button {
                    router.irAMiConsulta(.agendaOnline)
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "globe")
                            .foregroundStyle(TemaSalud.primario)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Agenda online")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text("Activa tu enlace de reservas en línea")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("Configurar")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(TemaSalud.primario)
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
}
