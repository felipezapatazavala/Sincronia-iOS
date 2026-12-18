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

    @ObservedObject private var router = SincroniaNavegacionRouter.shared
    @ObservedObject private var calendarManager = SincroniaCalendarManager.shared
    @ObservedObject private var demoManager = SincroniaDemoManager.shared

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

    private var hayCalendarioExternoActivo: Bool {
        calendarManager.appleCalendarEnabled || (calendarManager.cloudStatus?.googleConnected == true)
    }

    private var gruposDelDia: [BloqueHorarioAgrupado] {
        SincroniaAgendaDominio.agruparPorInicio(citasDelDia, calendario: cal)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                barraSuperiorAgenda
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    .padding(.bottom, 10)

                if modo == .mes {
                    vistaModoMes
                } else {
                    vistaModoDia
                }
            }
            .background(TemaSalud.fondoSuave)
            .navigationTitle("Agenda")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        mostrarCalendarios = true
                    } label: {
                        Image(systemName: hayCalendarioExternoActivo ? "calendar.badge.checkmark" : "calendar.badge.plus")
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
                FormularioCitaView(fechaInicial: borrador.fecha, horaInicial: borrador.hora)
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
                    modoDemo: demoManager.modoDemoActivo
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
            }
            .onReceive(router.$filtroAgendaPasadasSinConfirmar) { activar in
                if activar {
                    router.filtroAgendaPasadasSinConfirmar = false
                    mostrarConfirmarPasadas = true
                }
            }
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
        HStack(spacing: 10) {
            Button {
                borradorNuevaCita = BorradorNuevaCitaAgenda(fecha: fechaSeleccionada, hora: nil)
            } label: {
                Label("Agendar", systemImage: "calendar.badge.plus")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 42)
            }
            .buttonStyle(.borderedProminent)
            .tint(TemaSalud.primario)

            Button {
                contextoBloqueo = ContextoBloqueoAgendaSheet(fecha: fechaSeleccionada, hora: "13:00", bloqueoExistente: nil)
            } label: {
                Label("Bloquear horario", systemImage: "lock.fill")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 42)
            }
            .buttonStyle(.bordered)
            .tint(TemaSalud.indigo)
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

                if gruposDelDia.isEmpty && bloqueosDelDia.isEmpty && externosTimedDelDia.isEmpty {
                    SincroniaSeccionCard {
                        VStack(spacing: 8) {
                            Image(systemName: "calendar")
                                .font(.title2)
                                .foregroundStyle(.secondary)
                            Text("Día libre")
                                .font(.subheadline.weight(.semibold))
                            Text("No tienes sesiones ni bloqueos programados para este día.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                    }
                } else {
                    ForEach(gruposDelDia) { grupo in
                        tarjetaGrupoAgenda(grupo)
                    }
                    ForEach(bloqueosDelDia) { bloqueo in
                        tarjetaBloqueoAgenda(bloqueo)
                    }
                    ForEach(externosTimedDelDia) { ev in
                        tarjetaEventoExterno(ev)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 84)
        }
    }

    private var resumenDiaTexto: String {
        let s = citasDelDia.count
        let b = bloqueosDelDia.count
        if s == 0 && b == 0 { return "Sin actividades" }
        var partes: [String] = []
        if s > 0 { partes.append(SincroniaFormato.plural(s, "sesión", "sesiones")) }
        if b > 0 { partes.append(SincroniaFormato.plural(b, "bloqueo", "bloqueos")) }
        return partes.joined(separator: " · ")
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
                        .frame(width: 38, height: 38)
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
                        .frame(width: 38, height: 38)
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
                citasDelDia: citasDelDia,
                bloqueosDelDia: bloqueosDelDia,
                externosTimedDelDia: externosTimedDelDia,
                pacientes: pacientes,
                pagos: pagos,
                modoDemo: demoManager.modoDemoActivo,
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
            SincroniaSeccionCard {
                Button {
                    grupoSuperpuestoSeleccionado = grupo
                } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .center, spacing: 2) {
                            Text(SincroniaFormato.hora(grupo.inicio))
                                .font(.subheadline.bold().monospacedDigit())
                                .foregroundStyle(TemaSalud.primario)
                            Text("\(grupo.citas.count) ses.")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .frame(width: 56)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(SincroniaFormato.plural(grupo.citas.count, "sesión en este horario", "sesiones superpuestas"))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(grupo.citas.map(\.nombrePaciente).joined(separator: ", "))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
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
            modoDemo: demoManager.modoDemoActivo,
            ahora: Date()
        )

        SincroniaSeccionCard {
            Button {
                citaSeleccionada = cita
            } label: {
                HStack(spacing: 10) {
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
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        if let desambiguador {
                            Text(desambiguador)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Text(cita.modalidad.rawValue)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 6)

                    SincroniaPillBadge(texto: estadoOp.tituloCortoBadge, color: estadoOp.color)
                        .fixedSize()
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
                        Text("Bloqueo · \(bloqueo.motivo)")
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
                                SincroniaPillBadge(texto: estadoOp.tituloCortoBadge, color: estadoOp.color)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .navigationTitle("Sesiones superpuestas")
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

    private let cal = SincroniaFormato.calendarioConsulta
    private let altoPorHora: CGFloat = 68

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
        return minH...maxH
    }

    private var grupos: [BloqueHorarioAgrupado] {
        SincroniaAgendaDominio.agruparPorInicio(citasDelDia, calendario: cal)
    }

    var body: some View {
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
                    }
                }
                .padding(.horizontal, 16)

                // Bloqueos de horario
                GeometryReader { geo in
                    let anchoUtil = max(120, geo.size.width - 86)
                    let xInicio: CGFloat = 70

                    ForEach(bloqueosDelDia) { bloqueo in
                        let y = offsetY(para: bloqueo.fechaInicio)
                        let h = max(34, (CGFloat(bloqueo.duracionMinutos) / 60.0) * altoPorHora)
                        Button {
                            alTocarBloqueo(bloqueo)
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "lock.fill")
                                    .font(.caption)
                                Text("Bloqueo · \(bloqueo.motivo)")
                                    .font(.caption.weight(.semibold))
                                    .lineLimit(1)
                                Spacer()
                            }
                            .padding(.horizontal, 10)
                            .frame(width: anchoUtil, height: h, alignment: .leading)
                            .background(TemaSalud.indigo.opacity(0.14))
                            .foregroundStyle(TemaSalud.indigo)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(TemaSalud.indigo.opacity(0.35), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .offset(x: xInicio, y: y)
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
                    }

                    // Sesiones (simples o agrupadas)
                    ForEach(grupos) { grupo in
                        let y = offsetY(para: grupo.inicio)
                        if grupo.citas.count == 1, let cita = grupo.citas.first {
                            let h = max(48, (CGFloat(max(25, cita.duracion)) / 60.0) * altoPorHora)
                            eventoUnicoView(cita: cita, ancho: anchoUtil, alto: h)
                                .offset(x: xInicio, y: y)
                        } else if grupo.citas.count == 2 && permiteColumnasLadoALado {
                            let colW = (anchoUtil - 6) / 2
                            HStack(spacing: 6) {
                                ForEach(grupo.citas) { cita in
                                    let h = max(48, (CGFloat(max(25, cita.duracion)) / 60.0) * altoPorHora)
                                    eventoUnicoView(cita: cita, ancho: colW, alto: h)
                                }
                            }
                            .offset(x: xInicio, y: y)
                        } else {
                            // En pantallas compactas o >2 solapes: bloque único con lista de desambiguación
                            let maxDur = grupo.citas.map(\.duracion).max() ?? 50
                            let h = max(52, (CGFloat(max(30, maxDur)) / 60.0) * altoPorHora)
                            Button {
                                alTocarGrupoSuperpuesto(grupo)
                            } label: {
                                HStack(spacing: 8) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(SincroniaFormato.plural(grupo.citas.count, "sesión", "sesiones superpuestas"))
                                            .font(.caption.bold())
                                            .foregroundStyle(TemaSalud.primario)
                                        Text(grupo.citas.map(\.nombrePaciente).joined(separator: " · "))
                                            .font(.caption2)
                                            .foregroundStyle(.primary)
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.horizontal, 10)
                                .frame(width: anchoUtil, height: h, alignment: .leading)
                                .background(TemaSalud.primario.opacity(0.16))
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .strokeBorder(TemaSalud.primario, lineWidth: 1.5)
                                )
                            }
                            .buttonStyle(.plain)
                            .offset(x: xInicio, y: y)
                        }
                    }

                    // Línea de hora actual si es hoy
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
                        }
                    }
                }
            }
            .padding(.top, 14)
            .padding(.bottom, 88)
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
                        .frame(width: 36, height: 36)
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
                        .frame(width: 36, height: 36)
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
        let tieneCitas = citas.contains { cal.isDate($0.fecha, inSameDayAs: fecha) && $0.estado != .cancelada }
        let tieneBloqueo = bloqueos.contains { cal.isDate($0.fechaInicio, inSameDayAs: fecha) }

        Button {
            fechaSeleccionada = fecha
        } label: {
            VStack(spacing: 3) {
                Text("\(cal.component(.day, from: fecha))")
                    .font(.subheadline.weight(seleccionada || hoy ? .bold : .regular).monospacedDigit())
                    .foregroundStyle(seleccionada ? Color.white : (hoy ? TemaSalud.primario : .primary))

                Circle()
                    .fill(
                        seleccionada
                            ? Color.white
                            : (tieneCitas ? TemaSalud.primario : (tieneBloqueo ? TemaSalud.indigo : Color.clear))
                    )
                    .frame(width: 5, height: 5)
            }
            .frame(maxWidth: .infinity, minHeight: 38)
            .background(
                seleccionada
                    ? TemaSalud.primario
                    : (hoy ? TemaSalud.primario.opacity(0.12) : Color.clear)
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

    @State private var fecha: Date = Date()
    @State private var todoElDia = false
    @State private var horaInicioDate: Date = Date()
    @State private var horaFinDate: Date = Date()
    @State private var motivo: String = "Horario reservado"
    @State private var nota: String = ""
    @State private var guardando = false
    @State private var confirmacionEliminar = false

    private let cal = SincroniaFormato.calendarioConsulta

    private var duracionCalculada: Int {
        if todoElDia { return 16 * 60 }
        let diff = Int(round(horaFinDate.timeIntervalSince(horaInicioDate) / 60.0))
        return max(15, diff)
    }

    private var textoResumenRango: String {
        if todoElDia {
            return "Todo el día (\(SincroniaFormato.fechaLarga(fecha, capitalizarInicio: false)))"
        }
        return "De \(SincroniaFormato.hora(horaInicioDate)) a \(SincroniaFormato.hora(horaFinDate)) (\(duracionCalculada) min)"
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

                    Text(textoResumenRango)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(TemaSalud.indigo)
                }

                Section("Motivo") {
                    TextField("Ej. Almuerzo, Trámite personal", text: $motivo)
                    TextField("Nota opcional", text: $nota, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section {
                    Button {
                        guardar()
                    } label: {
                        HStack {
                            Spacer()
                            Text(bloqueoExistente == nil ? "Guardar bloqueo" : "Guardar cambios")
                                .font(.headline)
                            Spacer()
                        }
                    }
                    .disabled(guardando || motivo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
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
            motivo = b.motivo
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

    // Controles secundarios desplegables (§6)
    @State private var mostrarOpcionesAdicionales = false
    @State private var mostrarSelectorPaciente = false
    @State private var mostrarNuevoPaciente = false
    @State private var guardando = false
    @State private var yaInicializado = false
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
                                .buttonStyle(.bordered)
                                .controlSize(.small)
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

                    if pacientePreseleccionadoID == nil {
                        Button {
                            mostrarNuevoPaciente = true
                        } label: {
                            Label("Crear paciente nuevo", systemImage: "person.badge.plus")
                                .font(.subheadline)
                        }
                    }
                }

                Section("Fecha, hora y modalidad") {
                    DatePicker("Fecha y hora", selection: $fechaHora, displayedComponents: [.date, .hourAndMinute])

                    Picker("Duración", selection: $duracion) {
                        ForEach(1...90, id: \.self) { minutos in
                            Text("\(minutos) min").tag(minutos)
                        }
                    }
                    .pickerStyle(.menu)

                    Picker("Modalidad", selection: $modalidad) {
                        ForEach(ModalidadAtencion.allCases) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    DisclosureGroup("Repetición y enlace", isExpanded: $mostrarOpcionesAdicionales) {
                        Picker("Repetir semanalmente", selection: $repetirSemanas) {
                            Text("Solo esta sesión").tag(1)
                            ForEach(2...24, id: \.self) { semanas in
                                Text("\(semanas) semanas").tag(semanas)
                            }
                        }
                        .pickerStyle(.menu)

                        if modalidad == .online {
                            TextField("Enlace de videollamada (opcional)", text: $linkReunion)
                                .keyboardType(.URL)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        }
                    }
                }

                Section {
                    Button {
                        intentarGuardar(forzarSobrecupo: false)
                    } label: {
                        HStack {
                            Spacer()
                            if guardando {
                                ProgressView().padding(.trailing, 6)
                                Text("Agendando...")
                            } else {
                                Text(repetirSemanas > 1 ? "Agendar \(repetirSemanas) sesiones" : "Agendar sesión")
                            }
                            Spacer()
                        }
                        .font(.headline)
                    }
                    .disabled(pacienteSeleccionado == nil || guardando)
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
                SelectorPacienteAgendaSheet(pacientes: pacientes, seleccionadoID: $pacienteID)
            }
            .sheet(isPresented: $mostrarNuevoPaciente) {
                FormularioPacienteView(alGuardar: { nuevo in
                    // Preserva fechaHora y duracion elegidas por el profesional (§6)
                    pacienteID = nuevo.id
                    modalidad = nuevo.modalidad
                })
            }
            .onChange(of: pacienteID) { _, nuevoID in
                if let pid = nuevoID, let pac = pacientes.first(where: { $0.id == pid }) {
                    modalidad = pac.modalidad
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

    private func configurarValoresIniciales() {
        guard !yaInicializado else { return }
        yaInicializado = true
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
            GestorNotificaciones.programar(cita: nueva)
        }

        try? context.save()
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
        GestorNotificaciones.reprogramarRecordatorioInactividad(context: context)
        dismiss()
    }
}

private struct SelectorPacienteAgendaSheet: View {
    let pacientes: [Paciente]
    @Binding var seleccionadoID: UUID?
    @Environment(\.dismiss) private var dismiss
    @State private var busqueda = ""

    private var filtrados: [Paciente] {
        SincroniaPacientesDominio.filtrarYOrdenar(pacientes, query: busqueda, filtro: .activos, orden: .alfabetico)
    }

    var body: some View {
        NavigationStack {
            List {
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
    @ObservedObject private var router = SincroniaNavegacionRouter.shared
    @ObservedObject private var demoManager = SincroniaDemoManager.shared

    @Query private var pacientes: [Paciente]
    @Query private var pagos: [Pago]

    @State private var mostrarReagendar = false
    @State private var mostrarRepetirSemanal = false
    @State private var resultadoRepeticionMensaje: String? = nil
    @State private var mostrarFormularioPago = false
    @State private var pagoParaRevisionBoleta: Pago? = nil
    @State private var pagoParaDetalle: Pago? = nil
    @State private var pacienteParaCompletar: Paciente? = nil
    @State private var visorBoletaItem: VisorBoletaModalItem? = nil
    @State private var contextoCobroPreview: ContextoEnvioCobro? = nil
    @State private var mostrarPreviewRecordatorio = false
    @State private var textoRecordatorio = ""
    @State private var ultimoCambioDeshacer: SnapshotCambioCita? = nil
    @State private var mostrarOpcionesInasistencia = false
    @State private var confirmarEliminar = false
    @State private var mostrarPaywall = false
    @State private var yaCargadoDetalle = false
    @State private var duracionEditable: Int = 50
    @State private var modalidadEditable: ModalidadAtencion = .presencial
    @State private var linkEditable = ""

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
            modoDemo: demoManager.modoDemoActivo,
            ahora: Date()
        )
    }

    var body: some View {
        NavigationStack {
            List {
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

                // Cabecera clara + 1 solo badge
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(pacienteAsociado?.nombre ?? cita.nombrePaciente)
                                .font(.title3.bold())
                            Spacer()
                            SincroniaPillBadge(texto: estadoOp.tituloBadge, color: estadoOp.color)
                        }
                        Text("\(SincroniaFormato.fechaLarga(cita.fecha, capitalizarInicio: true)) · \(SincroniaFormato.rangoHorario(cita.fecha, duracionMinutos: cita.duracion))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(cita.modalidad.rawValue)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                // Acción principal según estado real (§3 y §6)
                seccionAccionPrioritaria

                // Estado y asistencia
                Section("Estado de la sesión") {
                    HStack(spacing: 8) {
                        botonEstadoCompacto("Realizada", estado: .realizada, color: TemaSalud.exito)
                        Button {
                            mostrarOpcionesInasistencia = true
                        } label: {
                            Text("No asistió")
                                .font(.caption.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 36)
                        }
                        .buttonStyle(.bordered)
                        .tint(cita.estado == .inasistencia ? TemaSalud.advertencia : .secondary)

                        botonEstadoCompacto("Cancelada", estado: .cancelada, color: .secondary)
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

                    Button {
                        prepararRecordatorio()
                    } label: {
                        Label("Enviar recordatorio por WhatsApp", systemImage: "message")
                    }

                    if cita.modalidad == .online, !cita.linkReunion.isEmpty {
                        Button {
                            UIPasteboard.general.string = cita.linkReunion
                        } label: {
                            Label("Copiar link de reunión", systemImage: "link")
                        }
                    }
                }

                // Detalles editables de la sesión
                Section("Detalles de la sesión") {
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
                    }
                }

                // Pago vinculado si existe
                if let pago = pagosCita.first {
                    Section("Pago asociado") {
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
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }

                Section {
                    Button("Eliminar sesión", role: .destructive) {
                        confirmarEliminar = true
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
                duracionEditable = min(90, max(1, cita.duracion))
                modalidadEditable = cita.modalidad
                linkEditable = cita.linkReunion
                yaCargadoDetalle = true
            }
            .confirmationDialog("Asistencia: No asistió", isPresented: $mostrarOpcionesInasistencia, titleVisibility: .visible) {
                Button("No asistió · Sin cobro") {
                    cambiarEstado(a: .inasistencia, cobrarInasistencia: false)
                }
                Button("No asistió · Con cobro acordado") {
                    cambiarEstado(a: .inasistencia, cobrarInasistencia: true)
                }
                Button("Cancelar", role: .cancel) {}
            }
            .confirmationDialog("¿Eliminar esta sesión?", isPresented: $confirmarEliminar, titleVisibility: .visible) {
                Button("Eliminar", role: .destructive) {
                    GestorNotificaciones.cancelar(citaID: cita.id)
                    context.delete(cita)
                    try? context.save()
                    SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
                    dismiss()
                }
                Button("Cancelar", role: .cancel) {}
            }
            .sheet(isPresented: $mostrarReagendar) {
                ReagendarCitaModalView(cita: cita) { _ in
                    duracionEditable = min(90, max(1, cita.duracion))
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
                    alEditarPaciente: { pac in pacienteParaCompletar = pac },
                    alCompletarPerfilSII: {
                        dismiss()
                        router.irAMiConsulta(.pagosYBoletas)
                    }
                )
            }
            .sheet(item: $pagoParaDetalle) { p in
                DetallePagoView(pago: p)
            }
            .sheet(item: $pacienteParaCompletar) { pac in
                FormularioPacienteView(pacienteAEditar: pac)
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

    @ViewBuilder
    private var seccionAccionPrioritaria: some View {
        switch estadoOp {
        case .enCurso, .asistenciaPorConfirmar, .pagadaAsistenciaPorConfirmar:
            Section("Siguiente paso: confirmar asistencia") {
                Button {
                    cambiarEstado(a: .realizada, cobrarInasistencia: false)
                } label: {
                    Label("Marcar como realizada", systemImage: "checkmark.circle.fill")
                        .font(.headline)
                        .foregroundStyle(TemaSalud.exito)
                }
            }

        case .porCobrar(let montoPendiente, _):
            Section("Siguiente paso: registrar cobro") {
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
                        esSaldoParcial: false
                    )
                    contextoCobroPreview = ContextoEnvioCobro(
                        paciente: pacienteAsociado,
                        nombreFallback: cita.nombrePaciente,
                        items: [item],
                        totalPendiente: montoPendiente
                    )
                } label: {
                    Label("Enviar cobro al paciente", systemImage: "paperplane")
                }
            }

        case .porEmitir:
            if let pago = pagosCita.first {
                Section("Siguiente paso: boleta SII") {
                    Button {
                        pagoParaRevisionBoleta = pago
                    } label: {
                        Label("Revisar y emitir boleta", systemImage: "doc.text.fill")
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
                Button("Completar datos") {
                    if faltantes.necesitaDatosEnPerfil {
                        dismiss()
                        SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                            router.irAMiConsulta(.pagosYBoletas)
                        }
                    } else if let pac = pacienteAsociado {
                        pacienteParaCompletar = pac
                    }
                }
            }

        default:
            EmptyView()
        }
    }

    @ViewBuilder
    private func botonEstadoCompacto(_ titulo: String, estado: EstadoCita, color: Color) -> some View {
        let activo = cita.estado == estado
        Button {
            cambiarEstado(a: estado, cobrarInasistencia: false)
        } label: {
            Text(titulo)
                .font(.caption.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 36)
        }
        .buttonStyle(.borderedProminent)
        .tint(activo ? color : color.opacity(0.18))
        .foregroundStyle(activo ? Color.white : Color.primary)
    }

    private func cambiarEstado(a nuevoEstado: EstadoCita, cobrarInasistencia: Bool) {
        let ant = cita.estado
        let cobAnt = cita.cobrarInasistencia
        cita.estado = nuevoEstado
        cita.cobrarInasistencia = cobrarInasistencia
        if nuevoEstado != .agendada {
            GestorNotificaciones.cancelar(citaID: cita.id)
        }
        try? context.save()
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
        ultimoCambioDeshacer = SnapshotCambioCita(
            cambios: [(citaID: cita.id, estadoAnterior: ant, cobrarAnterior: cobAnt)],
            resumen: "Estado cambiado a \(nuevoEstado == .inasistencia ? "No asistió" : nuevoEstado.rawValue)"
        )
    }

    private func deshacer(_ snap: SnapshotCambioCita) {
        for item in snap.cambios where item.citaID == cita.id {
            cita.estado = item.estadoAnterior
            cita.cobrarInasistencia = item.cobrarAnterior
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
                    Picker("Duración", selection: $nuevaDuracion) {
                        ForEach(1...90, id: \.self) { minutos in
                            Text("\(minutos) min").tag(minutos)
                        }
                    }
                    .pickerStyle(.menu)
                }

                Section {
                    Button("Guardar nuevo horario") {
                        guardar(forzar: false)
                    }
                    .font(.headline)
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
        cita.fecha = nuevaFecha
        cita.duracion = duracionFinal
        if cita.estado == .cancelada {
            cita.estado = .agendada
        }
        GestorNotificaciones.cancelar(citaID: cita.id)
        GestorNotificaciones.programar(cita: cita)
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
        citasDelDia.filter { $0.estado == .agendada }.sorted { $0.fecha < $1.fecha }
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
