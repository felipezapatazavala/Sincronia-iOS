import SwiftUI
import SwiftData
import UIKit

enum ModoAgendaCalendario: String, CaseIterable, Identifiable {
    case mes = "Mes"
    case dia = "Día"
    var id: String { rawValue }
}

private struct BorradorNuevaCitaAgenda: Identifiable {
    let id = UUID()
    let fecha: Date
    let hora: String?
    var sugerirProximoDisponible: Bool = false
}

private enum ItemCronologicoDia: Identifiable {
    case sesionGrupo(BloqueHorarioAgrupado)
    case bloqueo(BloqueoAgenda)
    case externo(SincroniaExternalBusyEvent)

    var id: String {
        switch self {
        case .sesionGrupo(let g): return "g-\(g.id)"
        case .bloqueo(let b): return "b-\(b.id.uuidString)"
        case .externo(let e): return "e-\(e.id)"
        }
    }

    var inicio: Date {
        switch self {
        case .sesionGrupo(let g): return g.inicio
        case .bloqueo(let b): return b.fechaInicio
        case .externo(let e): return e.start
        }
    }
}

private struct ContextoBloqueoAgendaSheet: Identifiable {
    let id = UUID()
    let fecha: Date
    let hora: String?
    let bloqueoExistente: BloqueoAgenda?
}

// MARK: - Vista Principal de Agenda (§6)

struct AgendaView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @ObservedObject private var router = SincroniaNavegacionRouter.shared
    @ObservedObject private var calendarManager = SincroniaCalendarManager.shared

    @Query(sort: \Cita.fecha) private var citas: [Cita]
    @Query(sort: \BloqueoAgenda.fechaInicio) private var bloqueos: [BloqueoAgenda]
    @Query(sort: \Paciente.nombre) private var pacientes: [Paciente]
    @Query private var pagos: [Pago]

    @State private var modo: ModoAgendaCalendario = {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--demo-agenda-dia") { return .dia }
        #endif
        return .mes
    }()

    @State private var fechaSeleccionada: Date = Date()
    @State private var mesVisible: Date = Date()
    @State private var calendarioColapsado: Bool = false
    @State private var scrollHoyNonce: Int = 0

    // Hojas modales
    @State private var borradorNuevaCita: BorradorNuevaCitaAgenda? = nil
    @State private var contextoBloqueo: ContextoBloqueoAgendaSheet? = nil
    @State private var citaSeleccionada: Cita? = nil
    @State private var citaParaRepetir: Cita? = nil
    @State private var grupoSuperpuestoSeleccionado: BloqueHorarioAgrupado? = nil
    @State private var mostrarCalendarios = false
    @State private var mostrarRecordatoriosDia = false
    @State private var mostrarConfirmarPasadas = false

    private let cal = SincroniaFormato.calendarioConsulta

    private var citasDelDia: [Cita] {
        citas
            .filter { cal.isDate($0.fecha, inSameDayAs: fechaSeleccionada) && $0.estado != .cancelada }
            .sorted { $0.fecha < $1.fecha }
    }

    private var bloqueosDelDia: [BloqueoAgenda] {
        bloqueos
            .filter { cal.isDate($0.fechaInicio, inSameDayAs: fechaSeleccionada) }
            .sorted { $0.fechaInicio < $1.fechaInicio }
    }

    private var externosTimedDelDia: [SincroniaExternalBusyEvent] {
        calendarManager.externalBusyEvents
            .filter { !$0.allDay && $0.ocupaDia(fechaSeleccionada) }
            .sorted { $0.start < $1.start }
    }

    private var externosTodoElDia: [SincroniaExternalBusyEvent] {
        calendarManager.externalBusyEvents
            .filter { $0.allDay && $0.ocupaDia(fechaSeleccionada) }
    }

    private var actividadesDiaSeleccionado: SincroniaAgendaDominio.ActividadesVisiblesDia {
        SincroniaAgendaDominio.actividadesVisiblesEnDia(
            fechaSeleccionada,
            citas: citas,
            bloqueos: bloqueos,
            externos: calendarManager.externalBusyEvents,
            calendario: cal
        )
    }

    private var hayCalendarioExternoActivo: Bool {
        calendarManager.appleCalendarEnabled || (calendarManager.cloudStatus?.googleConnected == true)
    }

    private var gruposDelDia: [BloqueHorarioAgrupado] {
        SincroniaAgendaDominio.agruparPorInicio(citasDelDia, calendario: cal)
    }

    private var itemsCronologicosDelDia: [ItemCronologicoDia] {
        let g = gruposDelDia.map { ItemCronologicoDia.sesionGrupo($0) }
        let b = bloqueosDelDia.map { ItemCronologicoDia.bloqueo($0) }
        let e = externosTimedDelDia.map { ItemCronologicoDia.externo($0) }
        return (g + b + e).sorted { $0.inicio < $1.inicio }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                barraSuperiorAgenda
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    .padding(.bottom, 10)

                ZStack {
                    vistaModoMes
                        .opacity(modo == .mes ? 1 : 0)
                        .allowsHitTesting(modo == .mes)
                        .accessibilityHidden(modo != .mes)
                        .zIndex(modo == .mes ? 1 : 0)

                    vistaModoDia
                        .opacity(modo == .dia ? 1 : 0)
                        .allowsHitTesting(modo == .dia)
                        .accessibilityHidden(modo != .dia)
                        .zIndex(modo == .dia ? 1 : 0)
                }
            }
            .background(TemaSalud.fondoSuave)
            .navigationTitle("Agenda")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        mostrarCalendarios = true
                    } label: {
                        Image(systemName: hayCalendarioExternoActivo ? "calendar.badge.checkmark" : "calendar")
                    }
                    .tint(TemaSalud.indigo)
                    .accessibilityLabel("Calendarios conectados")
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Recordatorios de este día", systemImage: "bell.badge") {
                            mostrarRecordatoriosDia = true
                        }
                        Button("Confirmar sesiones pasadas", systemImage: "clock.badge.questionmark") {
                            mostrarConfirmarPasadas = true
                        }
                        if modo == .mes {
                            Button(calendarioColapsado ? "Mostrar calendario completo" : "Compactar calendario", systemImage: "calendar") {
                                withAnimation(.snappy(duration: 0.2)) {
                                    calendarioColapsado.toggle()
                                }
                            }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .accessibilityLabel("Más opciones de agenda")
                }
            }
            .safeAreaInset(edge: .bottom) {
                barraAccionesInferior
            }
            .sheet(item: $borradorNuevaCita) { borrador in
                FormularioCitaView(
                    fechaInicial: borrador.fecha,
                    horaInicial: borrador.hora,
                    sugerirProximoDisponible: borrador.sugerirProximoDisponible
                )
            }
            .sheet(item: $contextoBloqueo) { ctx in
                FormularioBloqueoAgendaView(
                    fechaInicial: ctx.fecha,
                    horaInicial: ctx.hora,
                    bloqueoExistente: ctx.bloqueoExistente
                )
            }
            .sheet(item: $citaSeleccionada) { cita in
                DetalleCitaView(cita: cita)
            }
            .sheet(item: $citaParaRepetir) { cita in
                RepetirCitaSemanalModalView(cita: cita)
            }
            .sheet(item: $grupoSuperpuestoSeleccionado) { grupo in
                ModalSesionesSuperpuestasSheet(
                    grupo: grupo,
                    pacientes: pacientes,
                    pagos: pagos,
                    modoDemo: false
                ) { citaElegida in
                    citaSeleccionada = citaElegida
                }
            }
            .sheet(isPresented: $mostrarCalendarios) {
                NavigationStack {
                    SincroniaConfiguracionCalendariosView()
                        .toolbar {
                            ToolbarItem(placement: .topBarLeading) {
                                Button("Cerrar") { mostrarCalendarios = false }
                            }
                        }
                }
            }
            .sheet(isPresented: $mostrarRecordatoriosDia) {
                AsistenteRecordatoriosDiaView(
                    fechaDia: fechaSeleccionada,
                    citasDelDia: citasDelDia,
                    pacientes: pacientes
                )
            }
            .sheet(isPresented: $mostrarConfirmarPasadas) {
                RegularizarCitasPasadasSheet()
            }
            .onAppear {
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("--demo-modal=cita-tope") {
                    borradorNuevaCita = BorradorNuevaCitaAgenda(fecha: fechaSeleccionada, hora: "11:00")
                } else if ProcessInfo.processInfo.arguments.contains("--demo-modal=bloqueo") {
                    contextoBloqueo = ContextoBloqueoAgendaSheet(fecha: fechaSeleccionada, hora: "13:00", bloqueoExistente: nil)
                } else if ProcessInfo.processInfo.arguments.contains("--demo-modal=calendarios") {
                    mostrarCalendarios = true
                }
                #endif
                aplicarNavegacionAgendaRouter()
            }
            .onReceive(router.$filtroAgendaPasadasSinConfirmar) { activar in
                if activar {
                    router.filtroAgendaPasadasSinConfirmar = false
                    mostrarConfirmarPasadas = true
                }
            }
            .onChange(of: router.agendaSolicitarDiaHoyNonce) { _, _ in
                withAnimation(.snappy(duration: 0.2)) {
                    modo = .dia
                    let hoy = Date()
                    fechaSeleccionada = hoy
                    mesVisible = hoy
                    scrollHoyNonce &+= 1
                }
            }
            .onChange(of: router.agendaFechaDestinoSolicitada) { _, _ in
                aplicarNavegacionAgendaRouter()
            }
        }
    }

    private func aplicarNavegacionAgendaRouter() {
        if let fechaDestino = router.agendaFechaDestinoSolicitada {
            router.agendaFechaDestinoSolicitada = nil
            withAnimation(.snappy(duration: 0.2)) {
                fechaSeleccionada = fechaDestino
                mesVisible = fechaDestino
                modo = .dia
            }
        }
        if let citaDestino = router.agendaCitaAbrirSolicitada {
            router.agendaCitaAbrirSolicitada = nil
            citaSeleccionada = citaDestino
        }
    }

    // MARK: Barra Superior Mes / Día + Hoy

    private var barraSuperiorAgenda: some View {
        HStack(spacing: 10) {
            Picker("Modo de agenda", selection: $modo) {
                ForEach(ModoAgendaCalendario.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: fechaSeleccionada) { _, nueva in
                if !cal.isDate(nueva, equalTo: mesVisible, toGranularity: .month) {
                    mesVisible = nueva
                }
            }

            Button("Hoy") {
                withAnimation(.snappy(duration: 0.2)) {
                    let hoy = Date()
                    fechaSeleccionada = hoy
                    mesVisible = hoy
                    scrollHoyNonce &+= 1
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .tint(TemaSalud.primario)
            .disabled(cal.isDateInToday(fechaSeleccionada))
        }
    }

    // MARK: Barra Única Inferior de Acción (§6)

    private var barraAccionesInferior: some View {
        let barLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))

        return barLayout {
            Button {
                borradorNuevaCita = BorradorNuevaCitaAgenda(fecha: fechaSeleccionada, hora: nil)
            } label: {
                Label("Agendar", systemImage: "calendar.badge.plus")
            }
            .buttonStyle(SincroniaPrimaryButtonStyle(minHeight: 48, cornerRadius: 14, compacto: true))

            Button {
                contextoBloqueo = ContextoBloqueoAgendaSheet(fecha: fechaSeleccionada, hora: "13:00", bloqueoExistente: nil)
            } label: {
                Label("Bloquear horario", systemImage: "lock.fill")
            }
            .buttonStyle(SincroniaSecondaryButtonStyle(color: TemaSalud.indigo, minHeight: 48, cornerRadius: 14, compacto: true))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    // MARK: Vista Modo Mes (Mismo fechaSeleccionada + Lista del Día)

    private var vistaModoMes: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                if !calendarioColapsado {
                    CalendarioMensualView(
                        mesVisible: $mesVisible,
                        fechaSeleccionada: $fechaSeleccionada,
                        citas: citas,
                        bloqueos: bloqueos,
                        externos: calendarManager.externalBusyEvents
                    )
                }

                // Cabecera del día elegido + acceso rápido a Día
                SincroniaSeccionCard {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(SincroniaFormato.fechaLarga(fechaSeleccionada, capitalizarInicio: true))
                                .font(.headline)
                            Text(resumenDiaTexto)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Ver horarios") {
                            modo = .dia
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }

                    if !externosTodoElDia.isEmpty {
                        ForEach(externosTodoElDia) { ev in
                            Label("\(ev.title) (\(ev.calendarName)) · Todo el día", systemImage: "calendar")
                                .font(.caption)
                                .foregroundStyle(TemaSalud.indigo)
                        }
                    }
                }

                if !itemsCronologicosDelDia.isEmpty {
                    ForEach(itemsCronologicosDelDia) { item in
                        switch item {
                        case .sesionGrupo(let grupo):
                            tarjetaGrupoAgenda(grupo)
                        case .bloqueo(let bloqueo):
                            tarjetaBloqueoAgenda(bloqueo)
                        case .externo(let ev):
                            tarjetaEventoExterno(ev)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 84)
        }
    }

    private var resumenDiaTexto: String {
        actividadesDiaSeleccionado.resumenSubtitulo
    }

    // MARK: Vista Modo Día (Navegación diaria + Timeline limpio)

    private var vistaModoDia: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                Button {
                    fechaSeleccionada = cal.date(byAdding: .day, value: -1, to: fechaSeleccionada) ?? fechaSeleccionada
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .background(TemaSalud.tarjeta)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Día anterior")

                VStack(spacing: 2) {
                    Text(SincroniaFormato.fechaLarga(fechaSeleccionada, capitalizarInicio: true))
                        .font(.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text(resumenDiaTexto)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)

                Button {
                    fechaSeleccionada = cal.date(byAdding: .day, value: 1, to: fechaSeleccionada) ?? fechaSeleccionada
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .background(TemaSalud.tarjeta)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Día siguiente")
            }
            .padding(.horizontal, 16)

            if !externosTodoElDia.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "calendar")
                        .foregroundStyle(TemaSalud.indigo)
                    Text(externosTodoElDia.map(\.title).joined(separator: " · "))
                        .font(.caption)
                        .lineLimit(1)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(TemaSalud.indigo.opacity(0.1))
                .clipShape(Capsule())
            }

            AgendaDiaTimelineView(
                fechaDia: fechaSeleccionada,
                estaVisible: modo == .dia,
                scrollHoyNonce: scrollHoyNonce,
                citasDelDia: citasDelDia,
                bloqueosDelDia: bloqueosDelDia,
                externosTimedDelDia: externosTimedDelDia,
                pacientes: pacientes,
                pagos: pagos,
                modoDemo: false,
                permiteColumnasLadoALado: sizeClass == .regular,
                alTocarCita: { cita in citaSeleccionada = cita },
                alRepetirCita: { cita in citaParaRepetir = cita },
                alTocarGrupoSuperpuesto: { grupo in grupoSuperpuestoSeleccionado = grupo },
                alTocarBloqueo: { bloqueo in
                    contextoBloqueo = ContextoBloqueoAgendaSheet(fecha: bloqueo.fechaInicio, hora: nil, bloqueoExistente: bloqueo)
                },
                alTocarHorarioLibre: { horaStr in
                    borradorNuevaCita = BorradorNuevaCitaAgenda(fecha: fechaSeleccionada, hora: horaStr)
                }
            )
        }
    }

    // MARK: Tarjetas Limpias de Día

    @ViewBuilder
    private func tarjetaGrupoAgenda(_ grupo: BloqueHorarioAgrupado) -> some View {
        if grupo.citas.count == 1, let cita = grupo.citas.first {
            tarjetaCitaUnica(cita)
        } else {
            let ordenadas = grupo.citas.sorted { $0.fecha < $1.fecha }
            let visibles = Array(ordenadas.prefix(2))
            let resumenAccesible = ordenadas.map { c in
                let nombre = pacientes.first(where: { $0.id == c.pacienteID })?.nombre ?? c.nombrePaciente
                return "\(SincroniaFormato.hora(c.fecha)) \(nombre)"
            }.joined(separator: ", ")

            SincroniaSeccionCard {
                Button {
                    grupoSuperpuestoSeleccionado = grupo
                } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(grupo.citas.count) sesiones coinciden en horario")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(TemaSalud.primario)

                            ForEach(visibles) { c in
                                let nombre = pacientes.first(where: { $0.id == c.pacienteID })?.nombre ?? c.nombrePaciente
                                Text("\(SincroniaFormato.hora(c.fecha)) · \(nombre)")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                            }

                            if ordenadas.count > 2 {
                                Text("Ver las \(ordenadas.count) sesiones")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(TemaSalud.primario)
                            }
                        }

                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(grupo.citas.count) sesiones coinciden en horario: \(resumenAccesible)")
            }
        }
    }

    @ViewBuilder
    private func tarjetaCitaUnica(_ cita: Cita) -> some View {
        let pac = pacientes.first(where: { $0.id == cita.pacienteID })
        let desambiguador = pac.flatMap { SincroniaPacientesDominio.desambiguadorSiHomomino($0, en: pacientes) }
        let pagosCita = pagos.filter { $0.citaID == cita.id }
        let estadoOp = SincroniaReglasSesion.resolverEstadoOperacion(
            cita: cita,
            pagosCita: pagosCita,
            paciente: pac,
            configSII: ConfiguracionSIIEvaluacion.actualDesdePerfil(),
            modoDemo: false,
            ahora: Date()
        )
        let badgeUnico: (texto: String, icono: String?, color: Color) = {
            if case .pagoAnticipado = estadoOp {
                return ("Anticipo", "creditcard.fill", TemaSalud.indigo)
            }
            return (estadoOp.tituloCortoBadge, estadoOp.icono, estadoOp.color)
        }()

        SincroniaSeccionCard {
            Button {
                citaSeleccionada = cita
            } label: {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .center, spacing: 2) {
                        Text(SincroniaFormato.hora(cita.fecha))
                            .font(.subheadline.bold().monospacedDigit())
                            .foregroundStyle(TemaSalud.primario)
                        Text("\(cita.duracion) min")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    .frame(width: 50)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(pac?.nombre ?? cita.nombrePaciente)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.9)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        if let desambiguador {
                            Text(desambiguador)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Text(cita.modalidad.rawValue)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)

                        if dynamicTypeSize.isAccessibilitySize {
                            SincroniaPillBadge(texto: badgeUnico.texto, icono: badgeUnico.icono, color: badgeUnico.color)
                                .padding(.top, 2)
                        }
                    }
                    .layoutPriority(1)

                    if !dynamicTypeSize.isAccessibilitySize {
                        SincroniaPillBadge(texto: badgeUnico.texto, icono: badgeUnico.icono, color: badgeUnico.color)
                            .lineLimit(1)
                            .fixedSize()
                    }
                }
            }
            .buttonStyle(.plain)
            .contextMenu {
                Button {
                    citaSeleccionada = cita
                } label: {
                    Label("Ver detalle", systemImage: "info.circle")
                }
                Button {
                    citaParaRepetir = cita
                } label: {
                    Label("Repetir semanalmente", systemImage: "repeat")
                }
            }
        }
    }

    private func tarjetaBloqueoAgenda(_ bloqueo: BloqueoAgenda) -> some View {
        SincroniaSeccionCard {
            Button {
                contextoBloqueo = ContextoBloqueoAgendaSheet(fecha: bloqueo.fechaInicio, hora: nil, bloqueoExistente: bloqueo)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "lock.fill")
                        .foregroundStyle(TemaSalud.indigo)
                        .frame(width: 28)

                    VStack(alignment: .leading, spacing: 2) {
                        let motivoLimpio = bloqueo.motivo.trimmingCharacters(in: .whitespacesAndNewlines)
                        let tituloBloqueo = (motivoLimpio.isEmpty || motivoLimpio == "Horario reservado" || motivoLimpio == "Horario bloqueado")
                            ? "Horario bloqueado"
                            : "Horario bloqueado · \(motivoLimpio)"
                        Text(tituloBloqueo)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(SincroniaFormato.rangoHorario(bloqueo.fechaInicio, duracionMinutos: bloqueo.duracionMinutos))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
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

    private func tarjetaEventoExterno(_ ev: SincroniaExternalBusyEvent) -> some View {
        SincroniaSeccionCard {
            HStack(spacing: 12) {
                Image(systemName: "calendar")
                    .foregroundStyle(.secondary)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(ev.title)
                        .font(.subheadline.weight(.medium))
                    Text("\(SincroniaFormato.hora(ev.start)) – \(SincroniaFormato.hora(ev.end)) · \(ev.calendarName)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
        }
    }
}

// MARK: - Modal de Desambiguación para Sesiones Superpuestas (§6)

private struct ModalSesionesSuperpuestasSheet: View {
    let grupo: BloqueHorarioAgrupado
    let pacientes: [Paciente]
    let pagos: [Pago]
    let modoDemo: Bool
    let alElegirCita: (Cita) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Sesiones a las \(SincroniaFormato.hora(grupo.inicio))") {
                    ForEach(grupo.citas) { cita in
                        let pac = pacientes.first(where: { $0.id == cita.pacienteID })
                        let pagosCita = pagos.filter { $0.citaID == cita.id }
                        let estadoOp = SincroniaReglasSesion.resolverEstadoOperacion(
                            cita: cita,
                            pagosCita: pagosCita,
                            paciente: pac,
                            configSII: ConfiguracionSIIEvaluacion.actualDesdePerfil(),
                            modoDemo: modoDemo,
                            ahora: Date()
                        )
                        Button {
                            dismiss()
                            alElegirCita(cita)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(pac?.nombre ?? cita.nombrePaciente)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Text("\(SincroniaFormato.rangoHorario(cita.fecha, duracionMinutos: cita.duracion)) · \(cita.modalidad.rawValue)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                SincroniaPillBadge(texto: estadoOp.tituloCortoBadge, icono: estadoOp.icono, color: estadoOp.color)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .navigationTitle("Sesiones que coinciden")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Timeline Diario Limpio (Sin Píldoras "Disponible" Repetidas §6)

private struct AgendaDiaTimelineView: View {
    let fechaDia: Date
    let estaVisible: Bool
    let scrollHoyNonce: Int
    let citasDelDia: [Cita]
    let bloqueosDelDia: [BloqueoAgenda]
    let externosTimedDelDia: [SincroniaExternalBusyEvent]
    let pacientes: [Paciente]
    let pagos: [Pago]
    let modoDemo: Bool
    let permiteColumnasLadoALado: Bool
    let alTocarCita: (Cita) -> Void
    let alRepetirCita: (Cita) -> Void
    let alTocarGrupoSuperpuesto: (BloqueHorarioAgrupado) -> Void
    let alTocarBloqueo: (BloqueoAgenda) -> Void
    let alTocarHorarioLibre: (String) -> Void

    @State private var diaYaPosicionado: Date? = nil
    @State private var diaPosicionadoTeniaEventos: Bool = false
    private let cal = SincroniaFormato.calendarioConsulta
    private let altoPorHora: CGFloat = 68

    private var cantidadEventosDia: Int {
        citasDelDia.count + bloqueosDelDia.count + externosTimedDelDia.count
    }

    private var horaFocoSugerida: Int {
        SincroniaAgendaDominio.horaFocoInicialDia(
            fechaDia: fechaDia,
            citasDelDia: citasDelDia,
            bloqueosDelDia: bloqueosDelDia,
            externosTimedDelDia: externosTimedDelDia,
            rangoHoras: rangoHoras,
            ahora: Date(),
            calendario: cal
        )
    }

    private var rangoHoras: ClosedRange<Int> {
        var minH = 8
        var maxH = 21
        for c in citasDelDia {
            let hIni = cal.component(.hour, from: c.fecha)
            let fin = SincroniaReglasSesion.fechaFin(c)
            let hFin = cal.component(.hour, from: fin) + 1
            minH = min(minH, hIni)
            maxH = max(maxH, min(23, hFin))
        }
        for b in bloqueosDelDia {
            let hIni = cal.component(.hour, from: b.fechaInicio)
            let fin = b.fechaInicio.addingTimeInterval(TimeInterval(max(15, b.duracionMinutos) * 60))
            let hFin = cal.component(.hour, from: fin) + 1
            minH = min(minH, hIni)
            maxH = max(maxH, min(23, hFin))
        }
        for ev in externosTimedDelDia {
            let hIni = cal.component(.hour, from: ev.start)
            let hFin = cal.component(.hour, from: ev.end) + 1
            minH = min(minH, hIni)
            maxH = max(maxH, min(23, hFin))
        }
        return minH...maxH
    }

    private var grupos: [BloqueHorarioAgrupado] {
        SincroniaAgendaDominio.agruparPorInicio(citasDelDia, calendario: cal)
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                ZStack(alignment: .topLeading) {
                    // Grilla limpia de horas tocables sin texto repetitivo "Disponible"
                    VStack(spacing: 0) {
                        ForEach(Array(rangoHoras), id: \.self) { hora in
                            let horaTexto = String(format: "%02d:00", hora)
                            HStack(alignment: .top, spacing: 10) {
                                Text(horaTexto)
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                                    .frame(width: 44, alignment: .trailing)
                                    .offset(y: -6)

                                VStack(spacing: 0) {
                                    Divider()
                                    Color.clear
                                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                                        .contentShape(Rectangle())
                                        .onTapGesture {
                                            alTocarHorarioLibre(horaTexto)
                                        }
                                        .accessibilityLabel("Espacio libre a las \(horaTexto)")
                                        .accessibilityHint("Toca dos veces para agendar una sesión")
                                }
                            }
                            .frame(height: altoPorHora)
                            .id("hora-\(hora)")
                        }
                    }
                    .padding(.horizontal, 16)

                    GeometryReader { geo in
                        let anchoUtil = max(120, geo.size.width - 86)
                        let xInicio: CGFloat = 70

                        // Línea de hora actual detrás de bloqueos y sesiones
                        if cal.isDateInToday(fechaDia) {
                            let ahora = Date()
                            let yNow = offsetY(para: ahora)
                            if yNow >= 0 {
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(TemaSalud.alerta)
                                        .frame(width: 8, height: 8)
                                    Rectangle()
                                        .fill(TemaSalud.alerta)
                                        .frame(height: 1.5)
                                }
                                .frame(width: anchoUtil + 16)
                                .offset(x: xInicio - 12, y: yNow - 4)
                                .zIndex(0)
                                .allowsHitTesting(false)
                            }
                        }

                        // Bloqueos de horario
                        ForEach(bloqueosDelDia) { bloqueo in
                            let y = offsetY(para: bloqueo.fechaInicio)
                            let h = max(34, (CGFloat(bloqueo.duracionMinutos) / 60.0) * altoPorHora)
                            let motivoLimpio = bloqueo.motivo.trimmingCharacters(in: .whitespacesAndNewlines)
                            let rangoTxt = SincroniaFormato.rangoHorario(bloqueo.fechaInicio, duracionMinutos: bloqueo.duracionMinutos)
                            let etiqueta = (motivoLimpio.isEmpty || motivoLimpio == "Horario reservado" || motivoLimpio == "Horario bloqueado")
                                ? "Horario bloqueado · \(rangoTxt)"
                                : "Bloqueo · \(motivoLimpio) · \(rangoTxt)"
                            Button {
                                alTocarBloqueo(bloqueo)
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "lock.fill")
                                        .font(.caption)
                                    Text(etiqueta)
                                        .font(.caption.weight(.semibold))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.85)
                                    Spacer()
                                }
                                .padding(.horizontal, 10)
                                .frame(width: anchoUtil, height: h, alignment: .leading)
                                .background(TemaSalud.indigo.opacity(0.16))
                                .foregroundStyle(TemaSalud.indigo)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .strokeBorder(TemaSalud.indigo.opacity(0.35), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                            .offset(x: xInicio, y: y)
                            .zIndex(1)
                        }

                        // Eventos externos
                        ForEach(externosTimedDelDia) { ev in
                            let y = offsetY(para: ev.start)
                            let h = max(30, (CGFloat(ev.duracionMinutos) / 60.0) * altoPorHora)
                            HStack(spacing: 6) {
                                Image(systemName: "calendar")
                                    .font(.caption2)
                                Text("\(ev.title) · \(ev.calendarName)")
                                    .font(.caption)
                                    .lineLimit(1)
                                Spacer()
                            }
                            .padding(.horizontal, 10)
                            .frame(width: anchoUtil, height: h, alignment: .leading)
                            .background(Color.secondary.opacity(0.14))
                            .foregroundStyle(.secondary)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .offset(x: xInicio, y: y)
                            .zIndex(1)
                        }

                        // Sesiones (simples o agrupadas)
                        ForEach(grupos) { grupo in
                            let y = offsetY(para: grupo.inicio)
                            if grupo.citas.count == 1, let cita = grupo.citas.first {
                                let h = max(48, (CGFloat(max(25, cita.duracion)) / 60.0) * altoPorHora)
                                eventoUnicoView(cita: cita, ancho: anchoUtil, alto: h)
                                    .offset(x: xInicio, y: y)
                                    .zIndex(2)
                            } else if grupo.citas.count == 2 && permiteColumnasLadoALado {
                                let colW = (anchoUtil - 6) / 2
                                HStack(spacing: 6) {
                                    ForEach(grupo.citas) { cita in
                                        let h = max(48, (CGFloat(max(25, cita.duracion)) / 60.0) * altoPorHora)
                                        eventoUnicoView(cita: cita, ancho: colW, alto: h)
                                    }
                                }
                                .offset(x: xInicio, y: y)
                                .zIndex(2)
                            } else {
                                // En pantallas compactas o >2 solapes: bloque único con resumen horario y acceso completo
                                let ordenadas = grupo.citas.sorted { $0.fecha < $1.fecha }
                                let finGrupo = ordenadas.map { SincroniaReglasSesion.fechaFin($0) }.max() ?? grupo.inicio.addingTimeInterval(3000)
                                let spanMinutos = max(30, Int(ceil(finGrupo.timeIntervalSince(grupo.inicio) / 60.0)))
                                let h = max(56, (CGFloat(spanMinutos) / 60.0) * altoPorHora)
                                let etiquetaAccesible = ordenadas.map { c in
                                    let nom = pacientes.first(where: { $0.id == c.pacienteID })?.nombre ?? c.nombrePaciente
                                    return "\(nom) de \(SincroniaFormato.rangoHorario(c.fecha, duracionMinutos: c.duracion))"
                                }.joined(separator: "; ")

                                Button {
                                    alTocarGrupoSuperpuesto(grupo)
                                } label: {
                                    HStack(spacing: 8) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("\(grupo.citas.count) sesiones coinciden en horario")
                                                .font(.caption.bold())
                                                .foregroundStyle(TemaSalud.primario)
                                            ForEach(ordenadas.prefix(2)) { c in
                                                let nom = pacientes.first(where: { $0.id == c.pacienteID })?.nombre ?? c.nombrePaciente
                                                Text("\(SincroniaFormato.hora(c.fecha)) · \(nom)")
                                                    .font(.caption2.monospacedDigit())
                                                    .foregroundStyle(.primary)
                                                    .lineLimit(1)
                                            }
                                            if ordenadas.count > 2 {
                                                Text("Ver las \(ordenadas.count) sesiones")
                                                    .font(.caption2.weight(.semibold))
                                                    .foregroundStyle(TemaSalud.primario)
                                            }
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .frame(width: anchoUtil, height: h, alignment: .leading)
                                    .background(TemaSalud.primario.opacity(0.16))
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(TemaSalud.primario, lineWidth: 1.5)
                                    )
                                }
                                .buttonStyle(.plain)
                                .accessibilityElement(children: .combine)
                                .accessibilityLabel("\(grupo.citas.count) sesiones coinciden: \(etiquetaAccesible)")
                                .offset(x: xInicio, y: y)
                                .zIndex(2)
                            }
                        }
                    }
                }
                .padding(.top, 14)
                .padding(.bottom, 88)
            }
            .onAppear {
                posicionarInicialSiCorresponde(proxy: proxy, forzarSiMismoDiaVacio: false)
            }
            .onChange(of: estaVisible) { _, visible in
                if visible {
                    posicionarInicialSiCorresponde(proxy: proxy, forzarSiMismoDiaVacio: true)
                }
            }
            .onChange(of: cal.startOfDay(for: fechaDia)) { _, _ in
                posicionarInicialSiCorresponde(proxy: proxy, forzarSiMismoDiaVacio: true)
            }
            .onChange(of: cantidadEventosDia) { _, nuevoCount in
                if estaVisible && !diaPosicionadoTeniaEventos && nuevoCount > 0 {
                    posicionarInicialSiCorresponde(proxy: proxy, forzarSiMismoDiaVacio: true)
                }
            }
            .onChange(of: scrollHoyNonce) { _, _ in
                let diaObjetivo = cal.startOfDay(for: fechaDia)
                diaYaPosicionado = diaObjetivo
                diaPosicionadoTeniaEventos = cantidadEventosDia > 0
                withAnimation(.snappy(duration: 0.25)) {
                    proxy.scrollTo("hora-\(horaFocoSugerida)", anchor: .top)
                }
            }
        }
    }

    private func posicionarInicialSiCorresponde(proxy: ScrollViewProxy, forzarSiMismoDiaVacio: Bool) {
        guard estaVisible else { return }
        let diaActual = cal.startOfDay(for: fechaDia)
        if let previo = diaYaPosicionado, cal.isDate(previo, inSameDayAs: diaActual) {
            if !(forzarSiMismoDiaVacio && !diaPosicionadoTeniaEventos && cantidadEventosDia > 0) {
                return
            }
        }
        diaYaPosicionado = diaActual
        diaPosicionadoTeniaEventos = cantidadEventosDia > 0
        let horaTarget = horaFocoSugerida
        DispatchQueue.main.async {
            proxy.scrollTo("hora-\(horaTarget)", anchor: .top)
        }
    }

    @ViewBuilder
    private func eventoUnicoView(cita: Cita, ancho: CGFloat, alto: CGFloat) -> some View {
        let pac = pacientes.first(where: { $0.id == cita.pacienteID })
        let pagosCita = pagos.filter { $0.citaID == cita.id }
        let estadoOp = SincroniaReglasSesion.resolverEstadoOperacion(
            cita: cita,
            pagosCita: pagosCita,
            paciente: pac,
            configSII: ConfiguracionSIIEvaluacion.actualDesdePerfil(),
            modoDemo: modoDemo,
            ahora: Date()
        )

        Button {
            alTocarCita(cita)
        } label: {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(estadoOp.color)
                    .frame(width: 4)
                    .padding(.vertical, 4)

                VStack(alignment: .leading, spacing: 2) {
                    Text(pac?.nombre ?? cita.nombrePaciente)
                        .font(.caption.bold())
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text("\(SincroniaFormato.hora(cita.fecha)) · \(cita.modalidad.rawValue) · \(estadoOp.tituloCortoBadge)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .frame(width: ancho, height: alto, alignment: .leading)
            .background(TemaSalud.tarjeta)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(estadoOp.color.opacity(0.45), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.04), radius: 2, y: 1)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(pac?.nombre ?? cita.nombrePaciente), \(SincroniaFormato.rangoHorario(cita.fecha, duracionMinutos: cita.duracion)), \(cita.modalidad.rawValue), \(estadoOp.tituloCortoBadge)")
        .contextMenu {
            Button {
                alTocarCita(cita)
            } label: {
                Label("Ver detalle", systemImage: "info.circle")
            }
            Button {
                alRepetirCita(cita)
            } label: {
                Label("Repetir semanalmente", systemImage: "repeat")
            }
        }
    }

    private func offsetY(para fecha: Date) -> CGFloat {
        let comps = cal.dateComponents([.hour, .minute], from: fecha)
        let h = Double(comps.hour ?? rangoHoras.lowerBound)
        let m = Double(comps.minute ?? 0)
        let horasDesdeInicio = max(0, (h + m / 60.0) - Double(rangoHoras.lowerBound))
        return CGFloat(horasDesdeInicio) * altoPorHora
    }
}

// MARK: - Calendario Mensual Limpio (Mes §6)

struct CalendarioMensualView: View {
    @Binding var mesVisible: Date
    @Binding var fechaSeleccionada: Date
    let citas: [Cita]
    var bloqueos: [BloqueoAgenda] = []
    var externos: [SincroniaExternalBusyEvent] = []

    private let cal = SincroniaFormato.calendarioConsulta
    private let diasSemana = ["Lun", "Mar", "Mié", "Jue", "Vie", "Sáb", "Dom"]

    private var diasGrilla: [Date?] {
        guard let intervaloMes = cal.dateInterval(of: .month, for: mesVisible) else { return [] }
        let primerDia = intervaloMes.start
        let weekday = cal.component(.weekday, from: primerDia) // 1=Dom, 2=Lun...
        let offset = (weekday - 2 + 7) % 7
        let cantidadDias = cal.range(of: .day, in: .month, for: mesVisible)?.count ?? 30

        var lista: [Date?] = Array(repeating: nil, count: offset)
        for d in 0..<cantidadDias {
            lista.append(cal.date(byAdding: .day, value: d, to: primerDia))
        }
        while lista.count % 7 != 0 {
            lista.append(nil)
        }
        return lista
    }

    var body: some View {
        SincroniaSeccionCard {
            HStack {
                Button {
                    mesVisible = cal.date(byAdding: .month, value: -1, to: mesVisible) ?? mesVisible
                } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Mes anterior")

                Spacer()
                Text(SincroniaFormato.mesAno(mesVisible))
                    .font(.headline)
                Spacer()

                Button {
                    mesVisible = cal.date(byAdding: .month, value: 1, to: mesVisible) ?? mesVisible
                } label: {
                    Image(systemName: "chevron.right")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Mes siguiente")
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 6) {
                ForEach(diasSemana, id: \.self) { dia in
                    Text(dia)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                ForEach(Array(diasGrilla.enumerated()), id: \.offset) { _, optFecha in
                    if let fecha = optFecha {
                        celdaDia(fecha)
                    } else {
                        Color.clear.frame(height: 36)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func celdaDia(_ fecha: Date) -> some View {
        let seleccionada = cal.isDate(fecha, inSameDayAs: fechaSeleccionada)
        let hoy = cal.isDateInToday(fecha)
        let actividad = SincroniaAgendaDominio.actividadesVisiblesEnDia(
            fecha,
            citas: citas,
            bloqueos: bloqueos,
            externos: externos,
            calendario: cal
        )
        let dotColor: Color = {
            guard actividad.tieneActividadVisible else { return Color.clear }
            if seleccionada { return Color.white }
            if actividad.tieneCitas { return TemaSalud.primario }
            return TemaSalud.indigo
        }()

        Button {
            fechaSeleccionada = fecha
        } label: {
            VStack(spacing: 3) {
                Text("\(cal.component(.day, from: fecha))")
                    .font(.subheadline.weight(seleccionada || hoy ? .bold : .regular).monospacedDigit())
                    .foregroundStyle(seleccionada ? Color.white : (hoy ? TemaSalud.primario : .primary))

                Circle()
                    .fill(dotColor)
                    .frame(width: 5, height: 5)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(
                seleccionada
                    ? TemaSalud.primarioFondo
                    : (hoy ? TemaSalud.primario.opacity(0.14) : Color.clear)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Formulario de Bloqueo de Horario (Rango Único Sin Contradicciones §6)

struct FormularioBloqueoAgendaView: View {
    var fechaInicial: Date = Date()
    var horaInicial: String? = "13:00"
    var bloqueoExistente: BloqueoAgenda? = nil

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var bloqueos: [BloqueoAgenda]
    @Query private var citas: [Cita]

    @State private var fecha: Date = Date()
    @State private var todoElDia = false
    @State private var horaInicioDate: Date = Date()
    @State private var horaFinDate: Date = Date()
    @State private var motivo: String = "Horario bloqueado"
    @State private var nota: String = ""
    @State private var guardando = false
    @State private var confirmacionEliminar = false

    private let cal = SincroniaFormato.calendarioConsulta

    private var rangoBloqueoCalculado: (inicio: Date, fin: Date) {
        let dayComps = cal.dateComponents([.year, .month, .day], from: fecha)
        let ini: Date
        let dur: Int
        if todoElDia {
            ini = cal.date(from: DateComponents(year: dayComps.year, month: dayComps.month, day: dayComps.day, hour: 7, minute: 0)) ?? fecha
            dur = 15 * 60
        } else {
            let hComps = cal.dateComponents([.hour, .minute], from: horaInicioDate)
            ini = cal.date(from: DateComponents(year: dayComps.year, month: dayComps.month, day: dayComps.day, hour: hComps.hour, minute: hComps.minute)) ?? fecha
            dur = max(15, Int(round(horaFinDate.timeIntervalSince(horaInicioDate) / 60.0)))
        }
        return (ini, ini.addingTimeInterval(TimeInterval(dur * 60)))
    }

    private var citasSolapadasConBloqueo: [Cita] {
        let rango = rangoBloqueoCalculado
        return citas.filter { c in
            c.estado != .cancelada &&
            cal.isDate(c.fecha, inSameDayAs: fecha) &&
            c.fecha < rango.fin &&
            SincroniaReglasSesion.fechaFin(c) > rango.inicio
        }
        .sorted { $0.fecha < $1.fecha }
    }

    private var duracionCalculada: Int {
        if todoElDia { return 16 * 60 }
        let diff = Int(round(horaFinDate.timeIntervalSince(horaInicioDate) / 60.0))
        return max(15, diff)
    }

    private var textoResumenRango: String? {
        if todoElDia { return nil }
        return SincroniaFormato.duracionBloqueo(duracionCalculada)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Horario a bloquear") {
                    DatePicker("Día", selection: $fecha, displayedComponents: .date)
                    Toggle("Todo el día", isOn: $todoElDia)
                        .tint(TemaSalud.indigo)

                    if !todoElDia {
                        DatePicker("Desde", selection: $horaInicioDate, displayedComponents: .hourAndMinute)
                            .onChange(of: horaInicioDate) { _, nuevo in
                                if horaFinDate <= nuevo {
                                    horaFinDate = nuevo.addingTimeInterval(60 * 60)
                                }
                            }
                        DatePicker("Hasta", selection: $horaFinDate, in: horaInicioDate.addingTimeInterval(15 * 60)..., displayedComponents: .hourAndMinute)
                    }

                    if let resumenDur = textoResumenRango {
                        Text(resumenDur)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(TemaSalud.indigo)
                    }
                }

                Section("Motivo") {
                    TextField("Ej. Almuerzo, Trámite personal", text: $motivo)
                    TextField("Nota opcional", text: $nota, axis: .vertical)
                        .lineLimit(2...4)
                }

                if !citasSolapadasConBloqueo.isEmpty {
                    Section("Sesiones existentes en ese horario") {
                        VStack(alignment: .leading, spacing: 6) {
                            Label(
                                "\(SincroniaFormato.plural(citasSolapadasConBloqueo.count, "sesión ya agendada", "sesiones ya agendadas")) en este tramo",
                                systemImage: "exclamationmark.triangle.fill"
                            )
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(TemaSalud.advertencia)
                            ForEach(citasSolapadasConBloqueo) { c in
                                Text("• \(c.nombrePaciente) · \(SincroniaFormato.rangoHorario(c.fecha, duracionMinutos: c.duracion))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Text("Guardar el bloqueo evitará nuevas reservas automáticas en ese tramo sin cancelar tus sesiones actuales.")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                    }
                }

                Section {
                    Button {
                        guardar()
                    } label: {
                        Text(bloqueoExistente == nil ? "Guardar bloqueo" : "Guardar cambios")
                    }
                    .buttonStyle(SincroniaPrimaryButtonStyle())
                    .disabled(guardando || motivo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    .listRowBackground(Color.clear)
                }

                if bloqueoExistente != nil {
                    Section {
                        Button("Eliminar bloqueo", role: .destructive) {
                            confirmacionEliminar = true
                        }
                    }
                }
            }
            .navigationTitle(bloqueoExistente == nil ? "Bloquear horario" : "Editar bloqueo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") { dismiss() }
                }
            }
            .onAppear { cargarEstadoInicial() }
            .confirmationDialog("¿Eliminar este bloqueo?", isPresented: $confirmacionEliminar, titleVisibility: .visible) {
                Button("Eliminar", role: .destructive) {
                    if let existing = bloqueoExistente {
                        context.delete(existing)
                        try? context.save()
                        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
                    }
                    dismiss()
                }
                Button("Cancelar", role: .cancel) {}
            }
        }
    }

    private func cargarEstadoInicial() {
        if let b = bloqueoExistente {
            fecha = b.fechaInicio
            motivo = b.motivo == "Horario reservado" ? "Horario bloqueado" : b.motivo
            nota = b.nota
            todoElDia = b.duracionMinutos >= 14 * 60
            horaInicioDate = b.fechaInicio
            horaFinDate = b.fechaInicio.addingTimeInterval(TimeInterval(max(15, b.duracionMinutos) * 60))
            return
        }
        fecha = fechaInicial
        let baseComps = cal.dateComponents([.year, .month, .day], from: fechaInicial)
        let partesHora = (horaInicial ?? "13:00").split(separator: ":")
        let h = Int(partesHora.first ?? "13") ?? 13
        let m = Int(partesHora.last ?? "0") ?? 0
        let ini = cal.date(from: DateComponents(year: baseComps.year, month: baseComps.month, day: baseComps.day, hour: h, minute: m)) ?? fechaInicial
        horaInicioDate = ini
        horaFinDate = ini.addingTimeInterval(60 * 60)
    }

    private func guardar() {
        guard !guardando else { return }
        guardando = true

        let inicioFinal: Date
        let duracionFinal: Int
        let dayComps = cal.dateComponents([.year, .month, .day], from: fecha)
        if todoElDia {
            inicioFinal = cal.date(from: DateComponents(year: dayComps.year, month: dayComps.month, day: dayComps.day, hour: 7, minute: 0)) ?? fecha
            duracionFinal = 15 * 60
        } else {
            let hComps = cal.dateComponents([.hour, .minute], from: horaInicioDate)
            inicioFinal = cal.date(from: DateComponents(year: dayComps.year, month: dayComps.month, day: dayComps.day, hour: hComps.hour, minute: hComps.minute)) ?? fecha
            duracionFinal = max(15, Int(round(horaFinDate.timeIntervalSince(horaInicioDate) / 60.0)))
        }

        let motivoLimpio = motivo.trimmingCharacters(in: .whitespacesAndNewlines)
        if let existing = bloqueoExistente {
            existing.fechaInicio = inicioFinal
            existing.duracionMinutos = duracionFinal
            existing.motivo = motivoLimpio
            existing.nota = nota.trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            let nuevo = BloqueoAgenda(
                fechaInicio: inicioFinal,
                duracionMinutos: duracionFinal,
                motivo: motivoLimpio,
                nota: nota.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            context.insert(nuevo)
        }
        try? context.save()
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
        dismiss()
    }
}

// MARK: - Formulario Nueva Cita (Preserva Fecha/Hora al Crear Paciente §6)

struct FormularioCitaView: View {
    var fechaInicial: Date = Date()
    var horaInicial: String? = nil
    var pacientePreseleccionadoID: UUID? = nil
    var sugerirProximoDisponible: Bool = false
    var alFinalizarGuardado: (() -> Void)? = nil

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Paciente.nombre) private var pacientes: [Paciente]
    @Query private var citas: [Cita]
    @Query private var bloqueos: [BloqueoAgenda]

    @State private var pacienteID: UUID? = nil
    @State private var fechaHora: Date = Date()
    @State private var duracion: Int = 50
    @State private var modalidad: ModalidadAtencion = .presencial
    @State private var linkReunion: String = ""
    @State private var repetirSemanas: Int = 1 // 1 = no repetir

    // Controles secundarios separados (§3.3)
    @State private var mostrarRepetirSesion = false
    @State private var modalidadEditadaManual = false
    @State private var duracionEditadaManual = false
    @State private var mostrarSelectorPaciente = false
    @State private var mostrarNuevoPaciente = false
    @State private var guardando = false
    @State private var yaInicializado = false
    @State private var avisoSinHorarioSugerido = false
    @State private var fechaSugeridaAplicada = false
    @State private var fechaSugeridaOriginal: Date? = nil
    @State private var alertaTope: TopeHorarioAgenda? = nil
    @State private var errorFormulario = ""
    @State private var mostrarError = false

    private let cal = SincroniaFormato.calendarioConsulta

    private var pacienteSeleccionado: Paciente? {
        guard let pid = pacienteID else { return nil }
        return pacientes.first(where: { $0.id == pid })
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Paciente") {
                    if let pac = pacienteSeleccionado {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(pac.nombre)
                                    .font(.body.weight(.semibold))
                                Text("\(pac.modalidad.rawValue) · \(SincroniaFormato.pesos(pac.valorSesion))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if pacientePreseleccionadoID == nil {
                                Button("Cambiar") {
                                    mostrarSelectorPaciente = true
                                }
                                .buttonStyle(SincroniaInlineChipButtonStyle())
                            }
                        }
                    } else {
                        Button {
                            mostrarSelectorPaciente = true
                        } label: {
                            HStack {
                                Text("Selecciona un paciente")
                                    .foregroundStyle(TemaSalud.primario)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                Section("Fecha, hora y modalidad") {
                    if avisoSinHorarioSugerido {
                        Text("No hay horarios libres próximos en tu disponibilidad; elige fecha y hora manualmente.")
                            .font(.caption)
                            .foregroundStyle(TemaSalud.advertencia)
                    } else if fechaSugeridaAplicada {
                        Text("Próximo horario disponible")
                            .font(.caption)
                            .foregroundStyle(TemaSalud.primario)
                    }

                    DatePicker("Fecha y hora", selection: $fechaHora, displayedComponents: [.date, .hourAndMinute])
                        .onChange(of: fechaHora) { _, nuevo in
                            if yaInicializado, let sug = fechaSugeridaOriginal, abs(nuevo.timeIntervalSince(sug)) >= 1 {
                                fechaSugeridaAplicada = false
                            }
                        }

                    SincroniaSelectorDuracionView(duracion: $duracion) {
                        duracionEditadaManual = true
                    }
                    .padding(.vertical, 2)

                    Picker("Modalidad", selection: $modalidad) {
                        ForEach(ModalidadAtencion.allCases) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: modalidad) { _, _ in
                        modalidadEditadaManual = true
                    }
                }

                Section {
                    DisclosureGroup("Repetir sesión", isExpanded: $mostrarRepetirSesion) {
                        Picker("Frecuencia semanal", selection: $repetirSemanas) {
                            Text("Solo esta sesión").tag(1)
                            ForEach(2...24, id: \.self) { semanas in
                                Text("\(semanas) semanas").tag(semanas)
                            }
                        }
                        .pickerStyle(.menu)
                    }
                }

                if modalidad == .online {
                    Section("Enlace de videollamada") {
                        TextField("https://... (opcional)", text: $linkReunion)
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                }

                Section {
                    Button {
                        intentarGuardar(forzarSobrecupo: false)
                    } label: {
                        HStack(spacing: 8) {
                            if guardando {
                                ProgressView().tint(.white)
                                Text("Agendando...")
                            } else {
                                Text(repetirSemanas > 1 ? "Agendar \(repetirSemanas) sesiones" : "Agendar sesión")
                            }
                        }
                    }
                    .buttonStyle(SincroniaPrimaryButtonStyle())
                    .disabled(pacienteSeleccionado == nil || guardando)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("Nueva sesión")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") { dismiss() }
                        .disabled(guardando)
                }
            }
            .onAppear { configurarValoresIniciales() }
            .sheet(isPresented: $mostrarSelectorPaciente) {
                SelectorPacienteAgendaSheet(
                    pacientes: pacientes,
                    seleccionadoID: $pacienteID,
                    alSolicitarNuevoPaciente: {
                        mostrarSelectorPaciente = false
                        SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                            mostrarNuevoPaciente = true
                        }
                    }
                )
            }
            .sheet(isPresented: $mostrarNuevoPaciente) {
                FormularioPacienteView(alGuardar: { nuevo in
                    // Preserva fechaHora, duracion y modalidad si ya fueron escogidas (§4.2)
                    pacienteID = nuevo.id
                    if !modalidadEditadaManual {
                        modalidad = nuevo.modalidad
                    }
                })
            }
            .onChange(of: pacienteID) { _, nuevoID in
                if let pid = nuevoID, let pac = pacientes.first(where: { $0.id == pid }) {
                    if !modalidadEditadaManual {
                        modalidad = pac.modalidad
                    }
                    if !duracionEditadaManual {
                        duracion = duracionHabitualInicial(paraPacienteID: pid)
                    }
                    if linkReunion.isEmpty {
                        linkReunion = PerfilStorage.linkReunionVirtual
                    }
                }
            }
            .alert(
                alertaTope?.tituloBanner ?? "Horario con tope",
                isPresented: Binding(
                    get: { alertaTope != nil },
                    set: { if !$0 { alertaTope = nil } }
                )
            ) {
                Button("Guardar de todas formas") {
                    intentarGuardar(forzarSobrecupo: true)
                }
                Button("Cambiar horario", role: .cancel) {
                    alertaTope = nil
                }
            } message: {
                Text(alertaTope?.mensajeAlertaSobrecupo ?? "")
            }
            .alert("No se pudo agendar", isPresented: $mostrarError) {
                Button("Entendido", role: .cancel) {}
            } message: {
                Text(errorFormulario)
            }
        }
    }

    private func duracionHabitualInicial(paraPacienteID pid: UUID?) -> Int {
        if let pid,
           let ultima = citas
            .filter({ $0.pacienteID == pid && $0.estado != .cancelada && (1...90).contains($0.duracion) })
            .sorted(by: { $0.fecha > $1.fecha })
            .first {
            return ultima.duracion
        }
        if let configConsulta = SincroniaBookingCache.shared.settings?.services.first?.duracion,
           (1...90).contains(configConsulta) {
            return configConsulta
        }
        return 50
    }

    private func configurarValoresIniciales() {
        guard !yaInicializado else { return }
        yaInicializado = true
        if !duracionEditadaManual {
            duracion = duracionHabitualInicial(paraPacienteID: pacientePreseleccionadoID)
        }
        if sugerirProximoDisponible {
            if let slot = SincroniaAgendaDominio.proximoHorarioDisponible(
                schedule: SincroniaBookingCache.shared.weeklyScheduleParaAnalitica ?? [:],
                duracionMin: duracion,
                citas: citas,
                bloqueos: bloqueos,
                externos: SincroniaCalendarManager.shared.externalBusyEvents,
                ahora: Date(),
                calendario: cal
            ) {
                fechaHora = slot
                fechaSugeridaOriginal = slot
                fechaSugeridaAplicada = true
                avisoSinHorarioSugerido = false
            } else {
                avisoSinHorarioSugerido = true
            }
        } else {
            let dayComps = cal.dateComponents([.year, .month, .day], from: fechaInicial)
            let hour: Int
            let minute: Int
            if let hStr = horaInicial {
                let partes = hStr.split(separator: ":")
                hour = Int(partes.first ?? "10") ?? 10
                minute = Int(partes.last ?? "0") ?? 0
            } else {
                let nowComps = cal.dateComponents([.hour], from: Date())
                hour = min(20, max(9, (nowComps.hour ?? 9) + 1))
                minute = 0
            }
            fechaHora = cal.date(from: DateComponents(year: dayComps.year, month: dayComps.month, day: dayComps.day, hour: hour, minute: minute)) ?? fechaInicial
        }

        if let pid = pacientePreseleccionadoID {
            pacienteID = pid
            if let pac = pacientes.first(where: { $0.id == pid }) {
                modalidad = pac.modalidad
            }
        }
        if linkReunion.isEmpty {
            linkReunion = PerfilStorage.linkReunionVirtual
        }
    }

    private func intentarGuardar(forzarSobrecupo: Bool) {
        guard !guardando, let pac = pacienteSeleccionado else { return }

        if !forzarSobrecupo {
            if let tope = encontrarTopeHorarioAgenda(
                en: citas,
                bloqueos: bloqueos,
                externos: SincroniaCalendarManager.shared.externalBusyEvents,
                inicio: fechaHora,
                duracionMinutos: duracion
            ) {
                alertaTope = tope
                return
            }
        }

        guardando = true
        let linkFinal = modalidad == .online ? linkReunion.trimmingCharacters(in: .whitespacesAndNewlines) : ""
        var insertadas: [Cita] = []

        for idx in 0..<max(1, repetirSemanas) {
            let fechaSesion = cal.date(byAdding: .weekOfYear, value: idx, to: fechaHora)
                ?? fechaHora.addingTimeInterval(TimeInterval(idx * 7 * 86400))
            let nueva = Cita(
                pacienteID: pac.id,
                nombrePaciente: pac.nombre,
                fecha: fechaSesion,
                duracion: min(90, max(1, duracion)),
                modalidad: modalidad,
                estado: .agendada,
                notas: "",
                linkReunion: linkFinal
            )
            context.insert(nueva)
            insertadas.append(nueva)
        }

        do {
            try context.save()
            for nueva in insertadas {
                GestorNotificaciones.programar(cita: nueva)
            }
            SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
            GestorNotificaciones.reprogramarRecordatorioInactividad(context: context)
            let correoDestino = pac.correoContacto.trimmingCharacters(in: .whitespacesAndNewlines)
            if correoDestino.contains("@"), correoDestino.contains(".") {
                var cuerpo = PlantillasMensajesStorage.generarConfirmacionCita(
                    paciente: pac,
                    fecha: fechaHora,
                    modalidad: modalidad,
                    linkVirtual: linkFinal
                )
                if insertadas.count > 1 {
                    let listaFechas = insertadas.map { c in
                        "• \(SincroniaFormato.fechaCompacta(c.fecha)) · \(SincroniaFormato.hora(c.fecha))"
                    }.joined(separator: "\n")
                    cuerpo += "\n\nSesiones programadas:\n\(listaFechas)"
                }
                let nombreProf = PerfilStorage.nombre.trimmingCharacters(in: .whitespacesAndNewlines)
                let asunto = nombreProf.isEmpty
                    ? "Confirmación de sesión · \(SincroniaFormato.fechaCompacta(fechaHora))"
                    : "Confirmación de sesión con \(nombreProf) · \(SincroniaFormato.fechaCompacta(fechaHora))"
                Task {
                    await SincroniaCloudManager.shared.enviarCorreoNotificacion(
                        a: correoDestino,
                        asunto: asunto,
                        mensaje: cuerpo
                    )
                }
            }
            alFinalizarGuardado?()
            dismiss()
        } catch {
            for nueva in insertadas {
                context.delete(nueva)
            }
            guardando = false
            errorFormulario = "No pudimos guardar la sesión. Inténtalo nuevamente."
            mostrarError = true
        }
    }
}

private struct SelectorPacienteAgendaSheet: View {
    let pacientes: [Paciente]
    @Binding var seleccionadoID: UUID?
    var alSolicitarNuevoPaciente: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss
    @State private var busqueda = ""

    private var filtrados: [Paciente] {
        SincroniaPacientesDominio.filtrarYOrdenar(pacientes, query: busqueda, filtro: .activos, orden: .alfabetico)
    }

    var body: some View {
        NavigationStack {
            List {
                if let alSolicitarNuevoPaciente {
                    Section {
                        Button {
                            alSolicitarNuevoPaciente()
                        } label: {
                            Label("Crear paciente nuevo", systemImage: "person.badge.plus")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(TemaSalud.primario)
                        }
                    }
                }

                if filtrados.isEmpty {
                    ContentUnavailableView(
                        "Sin pacientes",
                        systemImage: "person.slash",
                        description: Text("No hay pacientes activos con ese criterio.")
                    )
                } else {
                    ForEach(filtrados) { pac in
                        let desamb = SincroniaPacientesDominio.desambiguadorSiHomomino(pac, en: pacientes)
                        Button {
                            seleccionadoID = pac.id
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(pac.nombre)
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(.primary)
                                    if let desamb {
                                        Text(desamb)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                if seleccionadoID == pac.id {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(TemaSalud.primario)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .searchable(text: $busqueda, prompt: "Buscar por nombre o RUT")
            .navigationTitle("Seleccionar paciente")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Detalle de Sesión (Prioriza Siguiente Acción §6)

struct DetalleCitaView: View {
    let cita: Cita

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ObservedObject private var router = SincroniaNavegacionRouter.shared

    @Query private var pacientes: [Paciente]
    @Query private var pagos: [Pago]

    @State private var mostrarReagendar = false
    @State private var mostrarRepetirSemanal = false
    @State private var resultadoRepeticionMensaje: String? = nil
    @State private var mostrarFormularioPago = false
    @State private var pagoParaRevisionBoleta: Pago? = nil
    @State private var pagoParaDetalle: Pago? = nil
    @State private var pacienteParaCompletar: Paciente? = nil
    @State private var focoPacienteCompletar: CampoFocoFormularioPaciente? = nil
    @State private var pacienteParaVer: Paciente? = nil
    @State private var mostrarPerfilSIISheet = false
    @State private var mostrarNuevaCitaParaPaciente = false
    @State private var pagoPendienteReabrirRevision: Pago? = nil
    @State private var visorBoletaItem: VisorBoletaModalItem? = nil
    @State private var compartirPDFItem: ShareFileItem? = nil
    @State private var contextoCobroPreview: ContextoEnvioCobro? = nil
    @State private var mostrarPreviewRecordatorio = false
    @State private var textoRecordatorio = ""
    @State private var ultimoCambioDeshacer: SnapshotCambioCita? = nil
    @State private var mostrarOpcionesInasistencia = false
    @State private var confirmarCambioConPagos: (estado: EstadoCita, cobrar: Bool, mensaje: String)? = nil
    @State private var errorGuardadoDetalle: String? = nil
    @State private var confirmarEliminar = false
    @State private var mostrarPaywall = false
    @State private var yaCargadoDetalle = false
    @State private var relojAhora: Date = Date()
    @State private var duracionEditable: Int = 50
    @State private var modalidadEditable: ModalidadAtencion = .presencial
    @State private var linkEditable = ""
    @State private var mostrarCorregirAsistencia = false
    @State private var mostrarMasOpciones = false
    @State private var mostrarOtrasOpciones = false
    @State private var bannerReagendada: (mensaje: String, nuevaFecha: Date)? = nil

    @Environment(\.scenePhase) private var scenePhase

    private var pacienteAsociado: Paciente? {
        pacientes.first(where: { $0.id == cita.pacienteID })
    }

    private var pagosCita: [Pago] {
        pagos.filter { $0.citaID == cita.id }.sorted { $0.fecha > $1.fecha }
    }

    private var estadoOp: EstadoOperacionSesion {
        SincroniaReglasSesion.resolverEstadoOperacion(
            cita: cita,
            pagosCita: pagosCita,
            paciente: pacienteAsociado,
            configSII: ConfiguracionSIIEvaluacion.actualDesdePerfil(),
            modoDemo: false,
            ahora: relojAhora
        )
    }

    var body: some View {
        NavigationStack {
            List {
                if let reag = bannerReagendada {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(TemaSalud.exito)
                                Text(reag.mensaje)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.primary)
                            }
                            Button("Ver en Agenda") {
                                let fechaDestino = reag.nuevaFecha
                                dismiss()
                                SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                    router.irAAgenda(fecha: fechaDestino)
                                }
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(TemaSalud.primario)
                        }
                        .padding(.vertical, 4)
                    }
                }

                if let snap = ultimoCambioDeshacer {
                    Section {
                        HStack {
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

                if let msgRep = resultadoRepeticionMensaje {
                    Section {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(TemaSalud.exito)
                            Text(msgRep)
                                .font(.caption)
                                .foregroundStyle(.primary)
                        }
                    }
                }

                if let err = errorGuardadoDetalle {
                    Section {
                        Label(err, systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(TemaSalud.alerta)
                    }
                }

                // Cabecera clara + 1 solo badge con icono
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        let nombreHeader: some View = Group {
                            if let pac = pacienteAsociado {
                                Button {
                                    pacienteParaVer = pac
                                } label: {
                                    HStack(spacing: 6) {
                                        Text(pac.nombre)
                                            .font(.title3.bold())
                                            .foregroundStyle(.primary)
                                            .multilineTextAlignment(.leading)
                                        if !pac.esActivo {
                                            SincroniaPillBadge(texto: "Inactiva", color: .secondary)
                                                .fixedSize()
                                        }
                                        Image(systemName: "chevron.right")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .buttonStyle(.plain)
                            } else {
                                Text(cita.nombrePaciente)
                                    .font(.title3.bold())
                            }
                        }

                        let badgesHeader: some View = Group {
                            if case .pagoAnticipado = estadoOp {
                                HStack(spacing: 6) {
                                    SincroniaPillBadge(texto: "Agendada", icono: "calendar", color: TemaSalud.primario)
                                        .lineLimit(1)
                                        .fixedSize()
                                    SincroniaPillBadge(texto: "Anticipo", icono: "creditcard.fill", color: TemaSalud.indigo)
                                        .lineLimit(1)
                                        .fixedSize()
                                }
                            } else {
                                SincroniaPillBadge(texto: estadoOp.tituloBadge, icono: estadoOp.icono, color: estadoOp.color)
                                    .lineLimit(1)
                                    .fixedSize()
                            }
                        }

                        ViewThatFits(in: .horizontal) {
                            HStack(alignment: .top, spacing: 8) {
                                nombreHeader
                                    .fixedSize(horizontal: true, vertical: false)
                                Spacer(minLength: 6)
                                badgesHeader
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                nombreHeader
                                badgesHeader
                            }
                        }
                        Text("\(SincroniaFormato.fechaLarga(cita.fecha, capitalizarInicio: true)) · \(SincroniaFormato.rangoHorario(cita.fecha, duracionMinutos: cita.duracion))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(cita.modalidad.rawValue)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if pacienteAsociado == nil {
                            Text("Esta ficha ya no figura en tu directorio; se conserva el detalle histórico de la sesión.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                // Acción principal según estado real (§3 y §6)
                seccionAccionPrioritaria

                if esSesionFuturaEditable {
                    Section {
                        DisclosureGroup("Editar sesión", isExpanded: $mostrarMasOpciones) {
                            controlesEditarSesion(incluirRepetirSemanal: true)
                        }
                    }

                    if !pagosCita.isEmpty {
                        seccionPagosAsociados
                    }

                    Section {
                        DisclosureGroup("Otras opciones", isExpanded: $mostrarOtrasOpciones) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Cambiar estado")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                controlesCambioEstadoDetalle
                            }
                            .padding(.vertical, 2)

                            if pagosCita.isEmpty {
                                Button("Eliminar sesión", role: .destructive) {
                                    confirmarEliminar = true
                                }
                            } else {
                                Text("Esta sesión tiene pagos o boletas asociados; para conservar la trazabilidad no se puede eliminar.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .padding(.vertical, 2)
                            }
                        }
                    }
                } else {
                    // Corregir asistencia / estado solo cuando ya fue confirmada
                    if !requiereConfirmarAsistenciaAhora {
                        Section {
                            DisclosureGroup("Cambiar estado o asistencia", isExpanded: $mostrarCorregirAsistencia) {
                                controlesCambioEstadoDetalle
                            }
                        }
                    }

                    // Acciones de agenda
                    Section("Agenda y comunicación") {
                        Button {
                            mostrarReagendar = true
                        } label: {
                            Label("Reagendar sesión", systemImage: "calendar.badge.clock")
                        }

                        Button {
                            mostrarRepetirSemanal = true
                        } label: {
                            Label("Repetir semanalmente", systemImage: "repeat")
                        }

                        if SincroniaReglasSesion.esAgendadaVigente(cita, ahora: relojAhora) {
                            Button {
                                prepararRecordatorio()
                            } label: {
                                Label("Enviar recordatorio por WhatsApp", systemImage: "message")
                            }
                        }

                        if cita.modalidad == .online, !cita.linkReunion.isEmpty {
                            Button {
                                UIPasteboard.general.string = cita.linkReunion
                            } label: {
                                Label("Copiar link de reunión", systemImage: "link")
                            }
                        }
                    }

                    // Detalles editables bajo "Más opciones" para mantener la lectura enfocada
                    Section {
                        DisclosureGroup("Más opciones", isExpanded: $mostrarMasOpciones) {
                            controlesEditarSesion(incluirRepetirSemanal: false)
                        }
                    }

                    // Pagos vinculados si existen (soporta abonos múltiples)
                    if !pagosCita.isEmpty {
                        seccionPagosAsociados
                    }

                    Section {
                        if pagosCita.isEmpty {
                            Button("Eliminar sesión", role: .destructive) {
                                confirmarEliminar = true
                            }
                        } else {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Esta sesión tiene pagos o boletas asociados; para conservar la trazabilidad no se puede eliminar.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                if cita.estado != .cancelada {
                                    Button("Cancelar sesión") {
                                        solicitarCambioEstado(a: .cancelada, cobrarInasistencia: false)
                                    }
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(TemaSalud.advertencia)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
            }
            .navigationTitle("Sesión")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .onAppear {
                relojAhora = Date()
                duracionEditable = min(90, max(1, cita.duracion))
                modalidadEditable = cita.modalidad
                linkEditable = cita.linkReunion
                yaCargadoDetalle = true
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
            .confirmationDialog("Asistencia: No asistió", isPresented: $mostrarOpcionesInasistencia, titleVisibility: .visible) {
                Button("No asistió · Sin cobro") {
                    solicitarCambioEstado(a: .inasistencia, cobrarInasistencia: false)
                }
                Button("No asistió · Con cobro acordado") {
                    solicitarCambioEstado(a: .inasistencia, cobrarInasistencia: true)
                }
                Button("Cancelar", role: .cancel) {}
            }
            .confirmationDialog(
                "Cambio con pagos o boleta asociados",
                isPresented: Binding(
                    get: { confirmarCambioConPagos != nil },
                    set: { if !$0 { confirmarCambioConPagos = nil } }
                ),
                titleVisibility: .visible
            ) {
                if let cambio = confirmarCambioConPagos {
                    Button("Confirmar cambio de asistencia") {
                        cambiarEstado(a: cambio.estado, cobrarInasistencia: cambio.cobrar)
                        confirmarCambioConPagos = nil
                    }
                }
                Button("Mantener estado actual", role: .cancel) {
                    confirmarCambioConPagos = nil
                }
            } message: {
                Text(confirmarCambioConPagos?.mensaje ?? "")
            }
            .confirmationDialog("¿Eliminar esta sesión?", isPresented: $confirmarEliminar, titleVisibility: .visible) {
                Button("Eliminar sesión", role: .destructive) {
                    GestorNotificaciones.cancelar(citaID: cita.id)
                    context.delete(cita)
                    try? context.save()
                    SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
                    dismiss()
                }
                Button("Volver", role: .cancel) {}
            } message: {
                if pagosCita.contains(where: \.boletaEmitida) {
                    Text("Esta sesión tiene un pago y boleta emitida asociados. Al eliminar la sesión, el cobro y la boleta permanecerán en Finanzas sin sesión vinculada.")
                } else if !pagosCita.isEmpty {
                    let totalPagos = pagosCita.reduce(0) { $0 + $1.monto }
                    Text("Esta sesión tiene \(SincroniaFormato.pesos(totalPagos)) registrados en pagos. Al eliminar la sesión, esos pagos quedarán en Finanzas sin sesión asociada.")
                } else {
                    Text("Se quitará permanentemente de tu agenda.")
                }
            }
            .sheet(isPresented: $mostrarReagendar) {
                ReagendarCitaModalView(cita: cita) { nuevaFecha in
                    relojAhora = Date()
                    duracionEditable = min(90, max(1, cita.duracion))
                    bannerReagendada = (
                        "Sesión reagendada para el \(SincroniaFormato.fechaCompacta(nuevaFecha)) a las \(SincroniaFormato.hora(nuevaFecha))",
                        nuevaFecha
                    )
                }
            }
            .sheet(isPresented: $mostrarRepetirSemanal) {
                RepetirCitaSemanalModalView(cita: cita) { cantidadCreada in
                    resultadoRepeticionMensaje = "Se programaron \(SincroniaFormato.plural(cantidadCreada, "sesión semanal", "sesiones semanales"))."
                }
            }
            .sheet(isPresented: $mostrarFormularioPago) {
                FormularioPagoView(citaPreseleccionada: cita)
            }
            .sheet(item: $pagoParaRevisionBoleta) { pago in
                ModalRevisionEmisionBoletaView(
                    pago: pago,
                    paciente: pacienteAsociado,
                    cita: cita,
                    alEmitirConExito: { item in visorBoletaItem = item },
                    alRequerirPro: { mostrarPaywall = true },
                    alEditarPaciente: { pac in
                        pagoPendienteReabrirRevision = pago
                        focoPacienteCompletar = (ConfiguracionSIIEvaluacion.actualDesdePerfil().validarParaPaciente(pac)?.soloFaltaRutReceptor == true) ? .rutReceptor : .nombreReceptor
                        pacienteParaCompletar = pac
                    },
                    alCompletarPerfilSII: {
                        pagoPendienteReabrirRevision = pago
                        mostrarPerfilSIISheet = true
                    }
                )
            }
            .sheet(item: $pagoParaDetalle) { p in
                DetallePagoView(pago: p)
            }
            .sheet(item: $pacienteParaVer) { pac in
                DetallePacienteView(paciente: pac)
            }
            .sheet(item: $pacienteParaCompletar) { pac in
                FormularioPacienteView(
                    pacienteAEditar: pac,
                    focoInicial: focoPacienteCompletar,
                    alGuardar: { _ in
                    if let pendiente = pagoPendienteReabrirRevision {
                        pagoPendienteReabrirRevision = nil
                        SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                            pagoParaRevisionBoleta = pendiente
                        }
                    }
                    }
                )
            }
            .sheet(isPresented: $mostrarPerfilSIISheet) {
                NavigationStack {
                    MiPagosYBoletasSubvistaView()
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Listo") {
                                    mostrarPerfilSIISheet = false
                                    if let pendiente = pagoPendienteReabrirRevision {
                                        pagoPendienteReabrirRevision = nil
                                        SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                            pagoParaRevisionBoleta = pendiente
                                        }
                                    }
                                }
                            }
                        }
                }
            }
            .sheet(isPresented: $mostrarNuevaCitaParaPaciente) {
                FormularioCitaView(pacientePreseleccionadoID: cita.pacienteID)
            }
            .sheet(item: $compartirPDFItem) { item in
                ShareSheetModal(items: [item.url])
            }
            .sheet(item: $visorBoletaItem) { item in
                VisorBoletaSIIView(
                    pagoID: item.pagoID,
                    urlPDF: item.urlPDF,
                    folio: item.folio,
                    estadoEnvioCorreo: item.estadoEnvioCorreo,
                    correoExitoso: item.correoExitoso,
                    datosCorreo: item.datosCorreo
                )
            }
            .sheet(item: $contextoCobroPreview) { ctx in
                ModalEnviarCobroPreviewView(contexto: ctx) { pac in
                    pacienteParaCompletar = pac
                }
            }
            .sheet(isPresented: $mostrarPreviewRecordatorio) {
                NavigationStack {
                    Form {
                        Section("Destinatario") {
                            LabeledContent("Paciente", value: pacienteAsociado?.nombre ?? cita.nombrePaciente)
                            LabeledContent("WhatsApp", value: pacienteAsociado?.telefonoContacto ?? "No registrado")
                        }
                        Section("Mensaje") {
                            TextField("Mensaje", text: $textoRecordatorio, axis: .vertical)
                                .lineLimit(5...10)
                        }
                        Section {
                            Button("Abrir en WhatsApp") {
                                if let tel = pacienteAsociado?.telefonoContacto {
                                    GestorWhatsApp.enviarMensaje(telefono: tel, mensaje: textoRecordatorio)
                                }
                                mostrarPreviewRecordatorio = false
                            }
                            .disabled((pacienteAsociado?.telefonoContacto ?? "").isEmpty)
                        }
                    }
                    .navigationTitle("Enviar recordatorio")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Cancelar") { mostrarPreviewRecordatorio = false }
                        }
                    }
                }
            }
            .sheet(isPresented: $mostrarPaywall) {
                PantallaPaywallView()
            }
        }
    }

    private var esSesionFuturaEditable: Bool {
        !requiereConfirmarAsistenciaAhora && cita.estado == .agendada
    }

    private var saldoPendienteParaAnticipo: Int {
        if pagosCita.isEmpty { return max(1, pacienteAsociado?.valorSesion ?? 1) }
        return SincroniaReglasSesion.saldoCita(cita, pagosCita: pagosCita, paciente: pacienteAsociado).saldoPendiente
    }

    @ViewBuilder
    private var controlesCambioEstadoDetalle: some View {
        let permiteAsistencia = SincroniaReglasSesion.permiteRegistrarAsistencia(cita, ahora: relojAhora)
        let layoutCorr = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 8))
            : AnyLayout(HStackLayout(spacing: 8))
        layoutCorr {
            if permiteAsistencia {
                botonEstadoCompacto("Realizada", estado: .realizada, color: TemaSalud.exito)
                Button {
                    mostrarOpcionesInasistencia = true
                } label: {
                    Text("No asistió")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(cita.estado == .inasistencia ? TemaSalud.advertencia : Color.secondary.opacity(0.14))
                .foregroundStyle(cita.estado == .inasistencia ? Color.white : Color.primary)
            }

            botonEstadoCompacto("Cancelada", estado: .cancelada, color: Color.secondary)
        }
        .padding(.vertical, 4)

        if !permiteAsistencia {
            Text("La asistencia podrá registrarse a partir de la hora de inicio de la sesión.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }

        if cita.estado != .agendada {
            Button("Volver a Agendada") {
                solicitarCambioEstado(a: .agendada, cobrarInasistencia: false)
            }
            .font(.caption.weight(.semibold))
        }
    }

    @ViewBuilder
    private func controlesEditarSesion(incluirRepetirSemanal: Bool) -> some View {
        Picker("Duración", selection: $duracionEditable) {
            ForEach(1...90, id: \.self) { minutos in
                Text("\(minutos) min").tag(minutos)
            }
        }
        .pickerStyle(.menu)
        .onChange(of: duracionEditable) { _, nueva in
            guard yaCargadoDetalle, cita.duracion != nueva else { return }
            cita.duracion = nueva
            GestorNotificaciones.cancelar(citaID: cita.id)
            if cita.estado == .agendada {
                GestorNotificaciones.programar(cita: cita)
            }
            try? context.save()
            SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
        }

        Picker("Modalidad", selection: $modalidadEditable) {
            ForEach(ModalidadAtencion.allCases) { m in
                Text(m.rawValue).tag(m)
            }
        }
        .onChange(of: modalidadEditable) { _, nueva in
            guard yaCargadoDetalle, cita.modalidad != nueva else { return }
            cita.modalidad = nueva
            try? context.save()
            SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
        }

        if cita.modalidad == .online {
            TextField("Link de videollamada", text: $linkEditable)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .onChange(of: linkEditable) { _, nuevo in
                    guard yaCargadoDetalle, cita.linkReunion != nuevo else { return }
                    cita.linkReunion = nuevo
                    try? context.save()
                    SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
                }

            if incluirRepetirSemanal, !cita.linkReunion.isEmpty {
                Button {
                    UIPasteboard.general.string = cita.linkReunion
                } label: {
                    Label("Copiar link de reunión", systemImage: "link")
                }
            }
        }

        if incluirRepetirSemanal {
            Button {
                mostrarRepetirSemanal = true
            } label: {
                Label("Repetir semanalmente", systemImage: "repeat")
            }
        }
    }

    private var seccionPagosAsociados: some View {
        Section(pagosCita.count > 1 ? "Pagos asociados (\(pagosCita.count))" : "Pago asociado") {
            ForEach(pagosCita) { pago in
                Button {
                    pagoParaDetalle = pago
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(SincroniaFormato.pesos(pago.monto))
                                .font(.headline.monospacedDigit())
                                .foregroundStyle(.primary)
                            Text("\(pago.medio) · \(SincroniaFormato.fechaCompacta(pago.fecha))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if let folio = pago.folioBoleta, pago.boletaEmitida {
                            SincroniaPillBadge(texto: "Boleta N° \(folio)", color: TemaSalud.exito)
                        }
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var requiereConfirmarAsistenciaAhora: Bool {
        switch estadoOp {
        case .enCurso, .asistenciaPorConfirmar, .pagadaAsistenciaPorConfirmar:
            return true
        default:
            return false
        }
    }

    @ViewBuilder
    private var seccionAccionPrioritaria: some View {
        switch estadoOp {
        case .enCurso, .asistenciaPorConfirmar, .pagadaAsistenciaPorConfirmar:
            let totalPagado = pagosCita.reduce(0) { $0 + $1.monto }
            let arancel = max(0, pacienteAsociado?.valorSesion ?? 35000)
            let esAbono = totalPagado > 0 && arancel > 0 && totalPagado < arancel
            let asistenciaLayout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: 8))
                : AnyLayout(HStackLayout(spacing: 8))

            Section("¿Se realizó la sesión?") {
                if totalPagado > 0 {
                    HStack(spacing: 8) {
                        Image(systemName: "creditcard.fill")
                            .foregroundStyle(TemaSalud.primario)
                        Text(esAbono ? "Abono registrado (\(SincroniaFormato.pesos(totalPagado)))" : "Pagada por anticipado (\(SincroniaFormato.pesos(totalPagado)))")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(TemaSalud.primario)
                    }
                }
                asistenciaLayout {
                    Button {
                        cambiarEstado(a: .realizada, cobrarInasistencia: false)
                    } label: {
                        Text("Se realizó")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.secondary.opacity(0.14))
                    .foregroundStyle(Color.primary)

                    Button {
                        mostrarOpcionesInasistencia = true
                    } label: {
                        Text("No asistió")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.secondary.opacity(0.14))
                    .foregroundStyle(Color.primary)

                    Button {
                        solicitarCambioEstado(a: .cancelada, cobrarInasistencia: false)
                    } label: {
                        Text("Se canceló")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.secondary.opacity(0.14))
                    .foregroundStyle(Color.primary)
                }
                .padding(.vertical, 2)
            }

        case .agendada:
            Section("Sesión") {
                Button {
                    mostrarReagendar = true
                } label: {
                    Label("Reagendar sesión", systemImage: "calendar.badge.clock")
                        .font(.subheadline.weight(.semibold))
                }
                Button {
                    prepararRecordatorio()
                } label: {
                    Label("Enviar recordatorio", systemImage: "message")
                        .font(.subheadline.weight(.semibold))
                }
                if saldoPendienteParaAnticipo > 0 {
                    Button {
                        mostrarFormularioPago = true
                    } label: {
                        Label("Registrar anticipo", systemImage: "dollarsign.circle")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(TemaSalud.primario)
                    }
                }
            }

        case .pagoAnticipado(let montoPagado):
            let evalSII = ConfiguracionSIIEvaluacion.actualDesdePerfil()
            let pagoSinBoleta = pagosCita.first(where: { !$0.boletaEmitida })
            let pagoEmitido = pagosCita.first(where: { $0.boletaEmitida })
            if esSesionFuturaEditable {
                Section("Sesión") {
                    Button {
                        mostrarReagendar = true
                    } label: {
                        Label("Reagendar sesión", systemImage: "calendar.badge.clock")
                            .font(.subheadline.weight(.semibold))
                    }
                    Button {
                        prepararRecordatorio()
                    } label: {
                        Label("Enviar recordatorio", systemImage: "message")
                            .font(.subheadline.weight(.semibold))
                    }
                    if saldoPendienteParaAnticipo > 0 {
                        Button {
                            mostrarFormularioPago = true
                        } label: {
                            Label("Registrar anticipo", systemImage: "dollarsign.circle")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(TemaSalud.primario)
                        }
                    }
                }
            }
            Section("Pago anticipado") {
                Label("Anticipo registrado (\(SincroniaFormato.pesos(montoPagado))). La asistencia y la boleta son independientes.", systemImage: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(TemaSalud.primario)

                if let pagoSinBoleta {
                    if let falt = evalSII.validarParaPaciente(pacienteAsociado, modoDemo: false) {
                        Text(falt.resumenLegible)
                            .font(.caption)
                            .foregroundStyle(TemaSalud.advertencia)
                        if falt.necesitaDatosEnPerfil {
                            Button(falt.tituloAccionCorta) {
                                pagoPendienteReabrirRevision = pagoSinBoleta
                                mostrarPerfilSIISheet = true
                            }
                        } else if let pac = pacienteAsociado {
                            Button(falt.tituloAccionCorta) {
                                pagoPendienteReabrirRevision = pagoSinBoleta
                                focoPacienteCompletar = falt.soloFaltaRutReceptor ? .rutReceptor : .nombreReceptor
                                pacienteParaCompletar = pac
                            }
                        }
                    } else {
                        Button {
                            pagoParaRevisionBoleta = pagoSinBoleta
                        } label: {
                            Label("Revisar boleta", systemImage: "doc.text.fill")
                                .font(.headline)
                                .foregroundStyle(TemaSalud.primario)
                        }
                    }
                } else if let pagoEmitido {
                    Button {
                        if let item = VisorBoletaModalItem.crearDesdePago(
                            pagoEmitido,
                            paciente: pacienteAsociado,
                            fechaReferencia: cita.fecha,
                            modalidad: cita.modalidad.rawValue
                        ) {
                            visorBoletaItem = item
                        }
                    } label: {
                        Label("Ver boleta", systemImage: "doc.richtext")
                            .font(.subheadline.weight(.semibold))
                    }
                }
            }

        case .porCobrar(let montoPendiente, let esSaldoParcial):
            let saldoCalc = SincroniaReglasSesion.saldoCita(cita, pagosCita: pagosCita, paciente: pacienteAsociado)
            Section("Siguiente paso: registrar pago") {
                if saldoCalc.tieneAbonoParcial {
                    Text("Abonado \(SincroniaFormato.pesos(saldoCalc.totalPagado)) de \(SincroniaFormato.pesos(saldoCalc.arancelReferencia))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Button {
                    mostrarFormularioPago = true
                } label: {
                    Label("Registrar pago (\(SincroniaFormato.pesos(montoPendiente)))", systemImage: "dollarsign.circle.fill")
                        .font(.headline)
                        .foregroundStyle(TemaSalud.primario)
                }
                Button {
                    let item = ItemPorCobrar(
                        cita: cita,
                        paciente: pacienteAsociado,
                        totalPagado: pagosCita.reduce(0) { $0 + $1.monto },
                        montoPendiente: montoPendiente,
                        esSaldoParcial: esSaldoParcial
                    )
                    contextoCobroPreview = ContextoEnvioCobro(
                        paciente: pacienteAsociado,
                        nombreFallback: cita.nombrePaciente,
                        items: [item],
                        totalPendiente: montoPendiente
                    )
                } label: {
                    Label("Solicitar pago", systemImage: "paperplane")
                }
            }

        case .porEmitir:
            if let pago = pagosCita.first(where: { !$0.boletaEmitida }) {
                Section("Siguiente paso: boleta SII") {
                    Button {
                        pagoParaRevisionBoleta = pago
                    } label: {
                        Label("Revisar boleta", systemImage: "doc.text.fill")
                            .font(.headline)
                            .foregroundStyle(TemaSalud.primario)
                    }
                }
            }

        case .faltanDatosParaEmitir(let faltantes):
            Section("Faltan datos para emitir boleta") {
                Text(faltantes.resumenLegible)
                    .font(.subheadline)
                    .foregroundStyle(TemaSalud.advertencia)
                if faltantes.necesitaDatosEnPerfil {
                    Button(faltantes.tituloAccionCorta) {
                        pagoPendienteReabrirRevision = pagosCita.first(where: { !$0.boletaEmitida })
                        mostrarPerfilSIISheet = true
                    }
                } else if let pac = pacienteAsociado {
                    Button(faltantes.tituloAccionCorta) {
                        pagoPendienteReabrirRevision = pagosCita.first(where: { !$0.boletaEmitida })
                        focoPacienteCompletar = faltantes.soloFaltaRutReceptor ? .rutReceptor : .nombreReceptor
                        pacienteParaCompletar = pac
                    }
                } else {
                    Text("La ficha del paciente fue eliminada; no es posible completar datos faltantes del receptor desde aquí.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

        case .emitidaPendienteEnvio, .emitidaYEnviada:
            if let pagoEmitido = pagosCita.first(where: { $0.boletaEmitida }) {
                Section("Documento tributario") {
                    Button {
                        if let item = VisorBoletaModalItem.crearDesdePago(
                            pagoEmitido,
                            paciente: pacienteAsociado,
                            fechaReferencia: cita.fecha,
                            modalidad: cita.modalidad.rawValue
                        ) {
                            visorBoletaItem = item
                        }
                    } label: {
                        Label("Ver boleta", systemImage: "doc.richtext")
                            .font(.subheadline.weight(.semibold))
                    }

                    Button {
                        if let item = VisorBoletaModalItem.crearDesdePago(
                            pagoEmitido,
                            paciente: pacienteAsociado,
                            fechaReferencia: cita.fecha,
                            modalidad: cita.modalidad.rawValue
                        ) {
                            compartirPDFItem = ShareFileItem(pagoID: pagoEmitido.id, url: item.urlPDF)
                        }
                    } label: {
                        Label("Compartir boleta", systemImage: "square.and.arrow.up")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(TemaSalud.primario)
                    }
                }
            }

        case .cancelada(let pagada):
            Section("Resultado guardado") {
                Text(pagada
                     ? "Sesión cancelada. El pago registrado previamente se conserva en Finanzas."
                     : "Sesión cancelada.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if pacienteAsociado != nil {
                    Button("Agendar nueva sesión") {
                        mostrarNuevaCitaParaPaciente = true
                    }
                    .font(.subheadline.weight(.semibold))
                }
            }

        case .inasistenciaSinCobro:
            Section("Resultado guardado") {
                Text("El paciente no asistió (sin cobro).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if pacienteAsociado != nil {
                    Button("Agendar nueva sesión") {
                        mostrarNuevaCitaParaPaciente = true
                    }
                    .font(.subheadline.weight(.semibold))
                }
            }

        case .realizadaSinCobro:
            EmptyView()
        }
    }

    @ViewBuilder
    private func botonEstadoCompacto(_ titulo: String, estado: EstadoCita, color: Color) -> some View {
        let activo = cita.estado == estado
        Button {
            solicitarCambioEstado(a: estado, cobrarInasistencia: false)
        } label: {
            Text(titulo)
                .font(.caption.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.borderedProminent)
        .tint(activo ? color : Color.secondary.opacity(0.14))
        .foregroundStyle(activo ? Color.white : Color.primary)
    }

    private func solicitarCambioEstado(a nuevoEstado: EstadoCita, cobrarInasistencia: Bool) {
        let ahora = Date()
        relojAhora = ahora
        if (nuevoEstado == .realizada || nuevoEstado == .inasistencia),
           !SincroniaReglasSesion.permiteRegistrarAsistencia(cita, ahora: ahora) {
            errorGuardadoDetalle = SincroniaReglasSesion.ErrorCambioEstadoCita.sesionFuturaNoPermiteAsistencia.localizedDescription
            return
        }
        let tieneBoleta = pagosCita.contains(where: \.boletaEmitida)
        let tienePagos = !pagosCita.isEmpty
        if (tieneBoleta || tienePagos) && cita.estado != nuevoEstado && (nuevoEstado == .cancelada || nuevoEstado == .agendada || (nuevoEstado == .inasistencia && !cobrarInasistencia)) {
            let detalleDoc = tieneBoleta
                ? "Esta sesión ya tiene una boleta emitida y pagos asociados. Cambiar el estado no anula la boleta ante el SII ni borra los pagos registrados."
                : "Esta sesión ya tiene pagos registrados en Finanzas. Cambiar el estado no elimina ni recalcula esos cobros."
            confirmarCambioConPagos = (nuevoEstado, cobrarInasistencia, detalleDoc)
            return
        }
        cambiarEstado(a: nuevoEstado, cobrarInasistencia: cobrarInasistencia)
    }

    private func cambiarEstado(a nuevoEstado: EstadoCita, cobrarInasistencia: Bool) {
        errorGuardadoDetalle = nil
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
            ultimoCambioDeshacer = SnapshotCambioCita(
                cambios: [(citaID: cita.id, estadoAnterior: previo.estadoAnterior, cobrarAnterior: previo.cobrarAnterior)],
                resumen: "Estado cambiado a \(nuevoEstado == .inasistencia ? "No asistió" : nuevoEstado.rawValue)"
            )
        } catch let validErr as SincroniaReglasSesion.ErrorCambioEstadoCita {
            errorGuardadoDetalle = validErr.localizedDescription
        } catch {
            cita.estado = prevEstado
            cita.cobrarInasistencia = prevCobrar
            errorGuardadoDetalle = "No pudimos guardar el cambio de estado. Inténtalo nuevamente."
        }
    }

    private func deshacer(_ snap: SnapshotCambioCita) {
        for item in snap.cambios where item.citaID == cita.id {
            cita.estado = item.estadoAnterior
            cita.cobrarInasistencia = item.cobrarAnterior
            if item.estadoAnterior == .agendada {
                GestorNotificaciones.programar(cita: cita)
            } else {
                GestorNotificaciones.cancelar(citaID: cita.id)
            }
        }
        try? context.save()
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
        ultimoCambioDeshacer = nil
    }

    private func prepararRecordatorio() {
        textoRecordatorio = PlantillasMensajesStorage.generarRecordatorioSesion(cita: cita, paciente: pacienteAsociado)
        mostrarPreviewRecordatorio = true
    }
}

// MARK: - Reagendar Sesión y Recordatorios del Día

struct ReagendarCitaModalView: View {
    let cita: Cita
    var alReagendar: ((Date) -> Void)? = nil

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var citas: [Cita]
    @Query private var bloqueos: [BloqueoAgenda]
    @Query private var pacientes: [Paciente]

    @State private var nuevaFecha: Date = Date()
    @State private var nuevaDuracion: Int = 50
    @State private var avisoTope: TopeHorarioAgenda? = nil
    @State private var confirmarSinTope = false

    private var paciente: Paciente? {
        pacientes.first(where: { $0.id == cita.pacienteID })
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Sesión actual") {
                    LabeledContent("Paciente", value: paciente?.nombre ?? cita.nombrePaciente)
                    LabeledContent("Fecha actual", value: "\(SincroniaFormato.fechaCompacta(cita.fecha)) · \(SincroniaFormato.hora(cita.fecha))")
                }

                Section("Nuevo horario") {
                    DatePicker("Fecha y hora", selection: $nuevaFecha, displayedComponents: [.date, .hourAndMinute])
                    SincroniaSelectorDuracionView(duracion: $nuevaDuracion)
                        .padding(.vertical, 2)
                }

                Section {
                    Button {
                        guardar(forzar: false)
                    } label: {
                        Text("Guardar nuevo horario")
                    }
                    .buttonStyle(SincroniaPrimaryButtonStyle())
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("Reagendar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") { dismiss() }
                }
            }
            .onAppear {
                nuevaFecha = cita.fecha
                nuevaDuracion = min(90, max(1, cita.duracion))
            }
            .alert(
                avisoTope?.tituloBanner ?? "Tope de horario",
                isPresented: Binding(get: { avisoTope != nil }, set: { if !$0 { avisoTope = nil } })
            ) {
                Button("Guardar igual") { guardar(forzar: true) }
                Button("Volver", role: .cancel) { avisoTope = nil }
            } message: {
                Text(avisoTope?.mensajeAlertaSobrecupo ?? "")
            }
        }
    }

    private func guardar(forzar: Bool) {
        let duracionFinal = min(90, max(1, nuevaDuracion))
        if !forzar,
           let tope = encontrarTopeHorarioAgenda(
            en: citas,
            bloqueos: bloqueos,
            externos: SincroniaCalendarManager.shared.externalBusyEvents,
            inicio: nuevaFecha,
            duracionMinutos: duracionFinal,
            excluyendoCitaID: cita.id
           ) {
            avisoTope = tope
            return
        }
        if cita.estado == .inasistencia || cita.estado == .cancelada {
            // Preserva el registro histórico de inasistencia o cancelación y agenda una nueva sesión
            let nueva = Cita(
                pacienteID: cita.pacienteID,
                nombrePaciente: paciente?.nombre ?? cita.nombrePaciente,
                fecha: nuevaFecha,
                duracion: duracionFinal,
                modalidad: cita.modalidad,
                estado: .agendada,
                notas: "",
                linkReunion: cita.modalidad == .online ? cita.linkReunion : ""
            )
            context.insert(nueva)
            GestorNotificaciones.programar(cita: nueva)
        } else {
            cita.fecha = nuevaFecha
            cita.duracion = duracionFinal
            GestorNotificaciones.cancelar(citaID: cita.id)
            GestorNotificaciones.programar(cita: cita)
        }
        try? context.save()
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
        alReagendar?(nuevaFecha)
        dismiss()
    }
}

private struct OcurrenciaSemanalPlaneada: Identifiable {
    let id: Int
    let fecha: Date
    let yaAgendadaMismoPaciente: Bool
    let conflictoMensaje: String?

    var disponible: Bool {
        !yaAgendadaMismoPaciente && conflictoMensaje == nil
    }
}

struct RepetirCitaSemanalModalView: View {
    let cita: Cita
    var alRepetir: ((Int) -> Void)? = nil

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var citas: [Cita]
    @Query private var bloqueos: [BloqueoAgenda]
    @Query private var pacientes: [Paciente]

    @State private var cantidadSemanas: Int = 4
    @State private var comenzarDesdeProximaFutura: Bool = true
    @State private var omitirConTope: Bool = true
    @State private var guardando = false

    private let cal = SincroniaFormato.calendarioConsulta

    private var pacienteNombre: String {
        pacientes.first(where: { $0.id == cita.pacienteID })?.nombre ?? cita.nombrePaciente
    }

    private var semanaSiguienteEsPasada: Bool {
        guard let sig = cal.date(byAdding: .weekOfYear, value: 1, to: cita.fecha) else { return false }
        return sig < Date()
    }

    private var primeraFechaObjetivo: Date {
        let baseSiguiente = cal.date(byAdding: .weekOfYear, value: 1, to: cita.fecha)
            ?? cita.fecha.addingTimeInterval(7 * 86400)
        guard semanaSiguienteEsPasada && comenzarDesdeProximaFutura else {
            return baseSiguiente
        }
        let ahora = Date()
        var semanas = max(1, Int(floor(ahora.timeIntervalSince(cita.fecha) / (7 * 86400))))
        var candidata = cal.date(byAdding: .weekOfYear, value: semanas, to: cita.fecha) ?? baseSiguiente
        while candidata < ahora && semanas < 520 {
            semanas += 1
            candidata = cal.date(byAdding: .weekOfYear, value: semanas, to: cita.fecha) ?? candidata.addingTimeInterval(7 * 86400)
        }
        return candidata
    }

    private var ocurrenciasPlaneadas: [OcurrenciaSemanalPlaneada] {
        let duracionCita = max(1, cita.duracion)
        let externos = SincroniaCalendarManager.shared.externalBusyEvents
        let inicio = primeraFechaObjetivo
        return (0..<cantidadSemanas).map { idx in
            let fecha = cal.date(byAdding: .weekOfYear, value: idx, to: inicio)
                ?? inicio.addingTimeInterval(TimeInterval(idx * 7 * 86400))
            let yaMismo = citas.contains {
                $0.estado != .cancelada
                    && $0.pacienteID == cita.pacienteID
                    && abs($0.fecha.timeIntervalSince(fecha)) < 60
            }
            let topeMsg: String? = yaMismo
                ? "Ya existe una sesión agendada en este horario"
                : encontrarTopeHorarioAgenda(
                    en: citas,
                    bloqueos: bloqueos,
                    externos: externos,
                    inicio: fecha,
                    duracionMinutos: duracionCita
                )?.mensajeCorto
            return OcurrenciaSemanalPlaneada(
                id: idx,
                fecha: fecha,
                yaAgendadaMismoPaciente: yaMismo,
                conflictoMensaje: topeMsg
            )
        }
    }

    private var ocurrenciasACrear: [OcurrenciaSemanalPlaneada] {
        ocurrenciasPlaneadas.filter { item in
            if item.yaAgendadaMismoPaciente { return false }
            if omitirConTope && !item.disponible { return false }
            return true
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Sesión base") {
                    LabeledContent("Paciente", value: pacienteNombre)
                    LabeledContent(
                        "Horario semanal",
                        value: "\(SincroniaFormato.fechaCompacta(cita.fecha)) · \(SincroniaFormato.hora(cita.fecha))"
                    )
                    LabeledContent("Duración y modalidad", value: "\(cita.duracion) min · \(cita.modalidad.rawValue)")
                }

                Section("Configurar repetición") {
                    Picker("Semanas a agendar", selection: $cantidadSemanas) {
                        ForEach(1...24, id: \.self) { n in
                            Text(SincroniaFormato.plural(n, "semana", "semanas")).tag(n)
                        }
                    }
                    .pickerStyle(.menu)

                    if semanaSiguienteEsPasada {
                        Toggle("Comenzar desde próxima fecha futura", isOn: $comenzarDesdeProximaFutura)
                            .tint(TemaSalud.primario)
                    }

                    Toggle("Omitir fechas con tope de horario", isOn: $omitirConTope)
                        .tint(TemaSalud.primario)
                }

                Section("Fechas a programar (\(ocurrenciasACrear.count))") {
                    ForEach(ocurrenciasPlaneadas) { item in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: item.disponible ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .foregroundStyle(item.disponible ? TemaSalud.exito : TemaSalud.advertencia)
                                .padding(.top, 2)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(SincroniaFormato.fechaLarga(item.fecha, capitalizarInicio: true)) · \(SincroniaFormato.hora(item.fecha))")
                                    .font(.subheadline.weight(.medium))
                                if let conflicto = item.conflictoMensaje {
                                    Text(conflicto)
                                        .font(.caption)
                                        .foregroundStyle(TemaSalud.advertencia)
                                } else {
                                    Text("Horario disponible")
                                        .font(.caption)
                                        .foregroundStyle(TemaSalud.exito)
                                }
                            }
                        }
                    }
                }

                Section {
                    Button {
                        crearRepeticiones()
                    } label: {
                        HStack {
                            Spacer()
                            if guardando {
                                ProgressView().padding(.trailing, 6)
                                Text("Programando...")
                            } else {
                                Text("Programar \(SincroniaFormato.plural(ocurrenciasACrear.count, "sesión", "sesiones"))")
                            }
                            Spacer()
                        }
                        .font(.headline)
                    }
                    .disabled(guardando || ocurrenciasACrear.isEmpty)
                }
            }
            .navigationTitle("Repetir semanalmente")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") { dismiss() }
                        .disabled(guardando)
                }
            }
        }
    }

    private func crearRepeticiones() {
        guard !guardando else { return }
        let aCrear = ocurrenciasACrear
        guard !aCrear.isEmpty else { return }
        guardando = true

        let duracionFinal = max(1, cita.duracion)
        for item in aCrear {
            let nueva = Cita(
                pacienteID: cita.pacienteID,
                nombrePaciente: pacienteNombre,
                fecha: item.fecha,
                duracion: duracionFinal,
                modalidad: cita.modalidad,
                estado: .agendada,
                notas: "",
                linkReunion: cita.modalidad == .online ? cita.linkReunion : ""
            )
            context.insert(nueva)
            GestorNotificaciones.programar(cita: nueva)
        }

        try? context.save()
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
        GestorNotificaciones.reprogramarRecordatorioInactividad(context: context)
        alRepetir?(aCrear.count)
        dismiss()
    }
}

struct AsistenteRecordatoriosDiaView: View {
    let fechaDia: Date
    let citasDelDia: [Cita]
    let pacientes: [Paciente]

    @Environment(\.dismiss) private var dismiss

    private var futurasOAgen: [Cita] {
        let ahora = Date()
        return citasDelDia
            .filter { SincroniaReglasSesion.esAgendadaVigente($0, ahora: ahora) }
            .sorted { $0.fecha < $1.fecha }
    }

    var body: some View {
        NavigationStack {
            List {
                if futurasOAgen.isEmpty {
                    ContentUnavailableView(
                        "Sin recordatorios pendientes",
                        systemImage: "bell.slash",
                        description: Text("No hay sesiones agendadas para el \(SincroniaFormato.fechaLarga(fechaDia, capitalizarInicio: false)).")
                    )
                } else {
                    Section("Sesiones del \(SincroniaFormato.fechaCompacta(fechaDia))") {
                        ForEach(futurasOAgen) { cita in
                            let pac = pacientes.first(where: { $0.id == cita.pacienteID })
                            let tel = pac?.telefonoContacto ?? ""
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(pac?.nombre ?? cita.nombrePaciente)
                                        .font(.headline)
                                    Text("\(SincroniaFormato.hora(cita.fecha)) · \(cita.modalidad.rawValue)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button("WhatsApp") {
                                    let msg = PlantillasMensajesStorage.generarRecordatorioSesion(cita: cita, paciente: pac)
                                    GestorWhatsApp.enviarMensaje(telefono: tel, mensaje: msg)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                                .disabled(tel.isEmpty)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Recordatorios")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }
}

/// Selector uniforme de duración (C09): 1 fila de 5 si caben completos; si no, 2 filas equilibradas de 3 y 2; apilado en accesibilidad.
struct SincroniaSelectorDuracionView: View {
    @Binding var duracion: Int
    var alCambiarManual: (() -> Void)? = nil

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var mostrarHojaPersonalizada = false
    @State private var borradorPersonalizado: Int = 45
    @State private var ultimaDuracionPersonalizada: Int? = nil

    private let presets = [30, 45, 50, 60]

    private var estaEnOtra: Bool {
        !presets.contains(duracion)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Duración")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: 8) {
                    ForEach(presets, id: \.self) { mins in
                        botonPreset(mins, ajustarSoloTexto: false)
                    }
                    botonOtra(ajustarSoloTexto: false)
                }
            } else {
                ViewThatFits(in: .horizontal) {
                    // 1. Una sola fila si los 5 caben completos con ancho táctil adecuado
                    HStack(spacing: 8) {
                        ForEach(presets, id: \.self) { mins in
                            botonPreset(mins, ajustarSoloTexto: true)
                        }
                        botonOtra(ajustarSoloTexto: true)
                    }

                    // 2. Dos filas equilibradas de 3 y 2 en el mismo orden
                    VStack(spacing: 8) {
                        HStack(spacing: 8) {
                            ForEach(Array(presets.prefix(3)), id: \.self) { mins in
                                botonPreset(mins, ajustarSoloTexto: false)
                            }
                        }
                        HStack(spacing: 8) {
                            botonPreset(presets[3], ajustarSoloTexto: false)
                            botonOtra(ajustarSoloTexto: false)
                        }
                    }
                }
            }

            if estaEnOtra {
                Text("Duración personalizada: \(duracion) min")
                    .font(.caption)
                    .foregroundStyle(TemaSalud.primario)
            }
        }
        .onAppear {
            if !presets.contains(duracion) {
                ultimaDuracionPersonalizada = duracion
                borradorPersonalizado = duracion
            }
        }
        .sheet(isPresented: $mostrarHojaPersonalizada) {
            NavigationStack {
                VStack(spacing: 12) {
                    Picker("Duración (minutos)", selection: $borradorPersonalizado) {
                        ForEach(1...90, id: \.self) { mins in
                            Text("\(mins) min").tag(mins)
                        }
                    }
                    .pickerStyle(.wheel)
                    .labelsHidden()
                }
                .navigationTitle("Otra duración")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Cancelar") {
                            mostrarHojaPersonalizada = false
                        }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Confirmar") {
                            let final = min(90, max(1, borradorPersonalizado))
                            ultimaDuracionPersonalizada = final
                            duracion = final
                            alCambiarManual?()
                            mostrarHojaPersonalizada = false
                        }
                        .fontWeight(.semibold)
                    }
                }
            }
            .presentationDetents([.height(300)])
        }
    }

    @ViewBuilder
    private func botonPreset(_ mins: Int, ajustarSoloTexto: Bool) -> some View {
        let activo = duracion == mins
        Button {
            duracion = mins
            alCambiarManual?()
        } label: {
            Text("\(mins) min")
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .fixedSize(horizontal: ajustarSoloTexto, vertical: false)
                .padding(.horizontal, ajustarSoloTexto ? 10 : 8)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(activo ? TemaSalud.primarioFondo : TemaSalud.fondoSuave)
                .foregroundStyle(activo ? Color.white : Color.primary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func botonOtra(ajustarSoloTexto: Bool) -> some View {
        let activo = estaEnOtra
        Button {
            borradorPersonalizado = estaEnOtra ? duracion : (ultimaDuracionPersonalizada ?? duracion)
            mostrarHojaPersonalizada = true
        } label: {
            Text("Otra")
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .fixedSize(horizontal: ajustarSoloTexto, vertical: false)
                .padding(.horizontal, ajustarSoloTexto ? 12 : 8)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(activo ? TemaSalud.primarioFondo : TemaSalud.fondoSuave)
                .foregroundStyle(activo ? Color.white : Color.primary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(estaEnOtra ? "Otra duración, \(duracion) minutos" : "Otra duración")
    }
}
