import SwiftUI
import SwiftData
import Charts
import UIKit

// MARK: - Helper Compartido para Campos en Pesos (Sin Saltos de Cursor)

struct CampoPesosChileno: View {
    let titulo: String
    @Binding var monto: Int
    @State private var textoDigitos: String = ""
    @FocusState private var enfocado: Bool

    var body: some View {
        HStack(spacing: 8) {
            Text("$")
                .font(.body.weight(.semibold))
                .foregroundStyle(.secondary)
            TextField(titulo, text: $textoDigitos)
                .keyboardType(.numberPad)
                .monospacedDigit()
                .focused($enfocado)
                .onAppear {
                    textoDigitos = monto > 0 ? String(monto) : ""
                }
                .onChange(of: textoDigitos) { _, nuevo in
                    let soloDigitos = nuevo.filter(\.isNumber)
                    if soloDigitos != nuevo {
                        textoDigitos = soloDigitos
                    }
                    monto = Int(soloDigitos) ?? 0
                }
                .onChange(of: monto) { _, nuevo in
                    if !enfocado {
                        let esperado = nuevo > 0 ? String(nuevo) : ""
                        if textoDigitos != esperado {
                            textoDigitos = esperado
                        }
                    }
                }
            if monto > 0 {
                Text(SincroniaFormato.pesos(monto))
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Vista Principal de Finanzas (§8)

struct PagosView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @ObservedObject private var router = SincroniaNavegacionRouter.shared
    @ObservedObject private var storeManager = SincroniaStoreManager.shared
    @ObservedObject private var demoManager = SincroniaDemoManager.shared
    @ObservedObject private var cloudManager = SincroniaCloudManager.shared
    @ObservedObject private var bookingCache = SincroniaBookingCache.shared

    @Query(sort: \Cita.fecha, order: .reverse) private var citas: [Cita]
    @Query(sort: \Pago.fecha, order: .reverse) private var pagos: [Pago]
    @Query private var pacientes: [Paciente]
    @Query private var bloqueos: [BloqueoAgenda]

    // Modales principales
    @State private var mostrarNuevoPago = false
    @State private var citaParaCobrar: Cita? = nil
    @State private var pagoParaEditar: Pago? = nil
    @State private var pagoParaDetalle: Pago? = nil
    @State private var pagoParaRevisionBoleta: Pago? = nil
    @State private var pacienteParaCompletarDatos: Paciente? = nil
    @State private var mostrarRegularizarPasadas = false
    @State private var mostrarPagosRecibidos = false
    @State private var mostrarGlosasBoleta = false
    @State private var mostrarPaywall = false

    // Preview de cobro y envío
    @State private var contextoCobroPreview: ContextoEnvioCobro? = nil
    @State private var contextoEnvioBoleta: Pago? = nil
    @State private var visorBoletaItem: VisorBoletaModalItem? = nil
    @State private var shareFileItem: ShareFileItem? = nil
    @State private var datosCorreoBoleta: DatosCorreoBoleta? = nil
    @State private var mensajeAlerta = ""
    @State private var mostrarAlerta = false

    // Filtro en Boletas
    enum FiltroBoletas: String, CaseIterable, Identifiable {
        case porEmitir = "Por emitir"
        case emitidas = "Emitidas"
        var id: String { rawValue }
    }
    enum FiltroEmitidas: String, CaseIterable, Identifiable {
        case todas = "Todas"
        case envioPendiente = "Envío pendiente"
        case enviadas = "Enviadas"
        var id: String { rawValue }
    }
    @State private var filtroBoletas: FiltroBoletas = .porEmitir
    @State private var filtroEmitidas: FiltroEmitidas = .todas
    @State private var busquedaBoletas = ""
    @State private var mostrarEsperaAnticipados = false
    @State private var mostrarSinSesionAsociada = false

    // Estadísticas compartidas
    @AppStorage(AnaliticaConfigStorage.keyMetaHorasSemanales)
    private var metaHorasSemanales: Double = AnaliticaConfigStorage.defaultMetaHorasSemanales

    private var resumen: ResumenConsultaCompartido {
        let ahora = Date()
        let rango = SincroniaMetricasConsulta.rangoPeriodo(modo: .mes, fechaAncla: ahora)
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
            ahora: ahora
        )
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                selectorSubtabFinanzas
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    .padding(.bottom, 10)

                switch router.finanzasSubtab {
                case .porCobrar:
                    vistaPorCobrar
                case .boletas:
                    vistaBoletas
                case .estadisticas:
                    VistaGraficosIngresos(
                        alAbrirPorCobrar: { router.finanzasSubtab = .porCobrar },
                        alRegularizarPasadas: { mostrarRegularizarPasadas = true }
                    )
                }
            }
            .background(TemaSalud.fondoSuave)
            .navigationTitle("Finanzas")
            .toolbar {
                if router.finanzasSubtab == .boletas {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            mostrarGlosasBoleta = true
                        } label: {
                            Label("Texto de boleta", systemImage: "slider.horizontal.3")
                                .labelStyle(.iconOnly)
                        }
                        .accessibilityLabel("Personalizar descripción de boleta")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        mostrarNuevoPago = true
                    } label: {
                        Label("Registrar pago", systemImage: "plus.circle.fill")
                            .font(.subheadline.weight(.semibold))
                    }
                    .accessibilityLabel("Registrar pago")
                }
            }
            .sheet(isPresented: $mostrarNuevoPago) {
                FormularioPagoView()
            }
            .sheet(item: $citaParaCobrar) { cita in
                FormularioPagoView(citaPreseleccionada: cita)
            }
            .sheet(item: $pagoParaDetalle) { pago in
                DetallePagoView(pago: pago)
            }
            .sheet(item: $pagoParaRevisionBoleta) { pago in
                ModalRevisionEmisionBoletaView(
                    pago: pago,
                    paciente: pacientes.first(where: { $0.id == pago.pacienteID }),
                    cita: citas.first(where: { $0.id == pago.citaID }),
                    alEmitirConExito: { itemVisor in
                        visorBoletaItem = itemVisor
                    },
                    alRequerirPro: {
                        mostrarPaywall = true
                    },
                    alEditarPaciente: { pac in
                        pacienteParaCompletarDatos = pac
                    },
                    alCompletarPerfilSII: {
                        router.irAMiConsulta(.pagosYBoletas)
                    }
                )
            }
            .sheet(item: $pacienteParaCompletarDatos) { pac in
                FormularioPacienteView(pacienteAEditar: pac)
            }
            .sheet(isPresented: $mostrarRegularizarPasadas) {
                RegularizarCitasPasadasSheet()
            }
            .sheet(isPresented: $mostrarPagosRecibidos) {
                HistorialPagosRecibidosSheet { pagoSeleccionado in
                    pagoParaDetalle = pagoSeleccionado
                }
            }
            .sheet(isPresented: $mostrarGlosasBoleta) {
                NavigationStack {
                    ConfigurarGlosasBoletaView()
                        .toolbar {
                            ToolbarItem(placement: .topBarLeading) {
                                Button("Cerrar") { mostrarGlosasBoleta = false }
                            }
                        }
                }
            }
            .sheet(item: $contextoCobroPreview) { contextoCobro in
                ModalEnviarCobroPreviewView(contexto: contextoCobro) { pac in
                    pacienteParaCompletarDatos = pac
                }
            }
            .sheet(item: $contextoEnvioBoleta) { pago in
                ModalEnviarBoletaEmitidaView(
                    pago: pago,
                    paciente: pacientes.first(where: { $0.id == pago.pacienteID }),
                    cita: citas.first(where: { $0.id == pago.citaID }),
                    alAbrirCorreo: { datos in datosCorreoBoleta = datos },
                    alCompartirPDF: { item in shareFileItem = item },
                    alCompletarDatos: { pac in pacienteParaCompletarDatos = pac }
                )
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
            .sheet(item: $shareFileItem) { item in
                ShareSheetModal(items: [item.url]) { activityType in
                    guard let targetID = item.pagoID else { return }
                    let canal = (activityType?.rawValue.localizedCaseInsensitiveContains("whatsapp") == true)
                        ? "WhatsApp"
                        : "Compartir"
                    if let p = pagos.first(where: { $0.id == targetID }) {
                        p.registrarEnvioDocumento(canal: canal)
                        try? context.save()
                    }
                }
            }
            .sheet(isPresented: $mostrarPaywall) {
                PantallaPaywallView()
            }
            .modifier(CorreoBoletaPresenterModifier(datosCorreo: $datosCorreoBoleta))
            .alert("Aviso de Finanzas", isPresented: $mostrarAlerta) {
                Button("Entendido", role: .cancel) {}
            } message: {
                Text(mensajeAlerta)
            }
            .onReceive(router.$pagoParaEmitirBoletaID) { targetID in
                guard let id = targetID,
                      let pago = pagos.first(where: { $0.id == id }) else { return }
                router.pagoParaEmitirBoletaID = nil
                pagoParaRevisionBoleta = pago
            }
            .onAppear { aplicarNavegacionBoletasPendientesEnvio() }
            .onChange(of: router.boletasIrAEmitidasSinEnviar) { _, _ in
                aplicarNavegacionBoletasPendientesEnvio()
            }
        }
    }

    private func aplicarNavegacionBoletasPendientesEnvio() {
        guard router.boletasIrAEmitidasSinEnviar else { return }
        Task { @MainActor in
            router.boletasIrAEmitidasSinEnviar = false
            filtroBoletas = .emitidas
            filtroEmitidas = .envioPendiente
        }
    }

    // MARK: Selector Compacto Superior (§8)

    @ViewBuilder
    private var selectorSubtabFinanzas: some View {
        if dynamicTypeSize.isAccessibilitySize {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(FinanzasSubtab.allCases) { tab in
                        let activo = router.finanzasSubtab == tab
                        Button {
                            router.finanzasSubtab = tab
                        } label: {
                            Text(tab.titulo)
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(activo ? TemaSalud.primario : TemaSalud.tarjeta)
                                .foregroundStyle(activo ? Color.white : Color.primary)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        } else {
            Picker("Sección de Finanzas", selection: $router.finanzasSubtab) {
                ForEach(FinanzasSubtab.allCases) { tab in
                    Text(tab.titulo).tag(tab)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    // MARK: 8.1 Por Cobrar

    private struct GrupoCobroPaciente: Identifiable {
        let pacienteID: UUID
        let nombrePaciente: String
        let paciente: Paciente?
        let items: [ItemPorCobrar]
        var totalPendiente: Int { items.reduce(0) { $0 + $1.montoPendiente } }
        var id: UUID { pacienteID }
    }

    private var gruposPorCobrar: [GrupoCobroPaciente] {
        let agrupado = Dictionary(grouping: resumen.itemsPorCobrarGlobal) { $0.cita.pacienteID }
        return agrupado.map { pid, items in
            let ordenados = items.sorted { $0.cita.fecha > $1.cita.fecha }
            let nombre = ordenados.first?.paciente?.nombre ?? ordenados.first?.cita.nombrePaciente ?? "Paciente"
            return GrupoCobroPaciente(
                pacienteID: pid,
                nombrePaciente: nombre,
                paciente: ordenados.first?.paciente,
                items: ordenados
            )
        }.sorted { $0.totalPendiente > $1.totalPendiente }
    }

    private var vistaPorCobrar: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                // Tarjeta resumen limpia e inequívoca
                SincroniaSeccionCard {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Por cobrar")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.secondary)
                            Text(SincroniaFormato.pesos(resumen.montoPorCobrarGlobal))
                                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(resumen.montoPorCobrarGlobal > 0 ? TemaSalud.advertencia : TemaSalud.exito)
                            Text(
                                resumen.itemsPorCobrarGlobal.isEmpty
                                    ? "Sin pagos pendientes al día de hoy"
                                    : SincroniaFormato.plural(resumen.itemsPorCobrarGlobal.count, "sesión con pago pendiente", "sesiones con pago pendiente")
                            )
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 8)
                    }

                    let accionesLayout = dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(spacing: 10))
                        : AnyLayout(HStackLayout(spacing: 10))
                    accionesLayout {
                        Button {
                            mostrarNuevoPago = true
                        } label: {
                            Label("Registrar pago", systemImage: "plus.circle.fill")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 40)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(TemaSalud.primario)

                        Button {
                            mostrarPagosRecibidos = true
                        } label: {
                            Label("Pagos recibidos", systemImage: "list.bullet.rectangle")
                                .font(.subheadline.weight(.medium))
                                .frame(maxWidth: .infinity, minHeight: 40)
                        }
                        .buttonStyle(.bordered)
                    }
                }

                // Aviso secundario contextual si hay sesiones pasadas sin confirmar
                if !resumen.pasadasPorConfirmar.isEmpty {
                    SincroniaSeccionCard {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "clock.badge.questionmark")
                                .font(.title3)
                                .foregroundStyle(TemaSalud.primario)
                                .frame(width: 28)

                            VStack(alignment: .leading, spacing: 4) {
                                Text(SincroniaFormato.plural(resumen.pasadasPorConfirmar.count, "sesión pasada sin confirmar", "sesiones pasadas sin confirmar"))
                                    .font(.subheadline.weight(.semibold))
                                if resumen.pasadasPorConfirmarConPagoCount > 0 {
                                    Text("\(resumen.pasadasPorConfirmarConPagoCount) pagadas anticipadamente y \(resumen.pasadasPorConfirmarSinPagoCount) sin pago. Confirma asistencia para actualizar cobros o boletas.")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                } else {
                                    Text("No se incluyen como deuda hasta que confirmes si fueron realizadas.")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer(minLength: 4)
                            Button("Revisar") {
                                mostrarRegularizarPasadas = true
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                    }
                }

                if gruposPorCobrar.isEmpty {
                    SincroniaSeccionCard {
                        VStack(spacing: 10) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(TemaSalud.exito)
                            Text("Estás al día")
                                .font(.headline)
                            Text("No tienes pagos pendientes.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20)
                    }
                } else {
                    ForEach(gruposPorCobrar) { grupo in
                        tarjetaGrupoPorCobrar(grupo)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
    }

    @ViewBuilder
    private func tarjetaGrupoPorCobrar(_ grupo: GrupoCobroPaciente) -> some View {
        let desambiguador = grupo.paciente.flatMap { SincroniaPacientesDominio.desambiguadorSiHomomino($0, en: pacientes) }

        SincroniaSeccionCard {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(grupo.nombrePaciente)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    if let desambiguador {
                        Text(desambiguador)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Text(SincroniaFormato.plural(grupo.items.count, "sesión pendiente", "sesiones pendientes"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Text(SincroniaFormato.pesos(grupo.totalPendiente))
                    .font(.title3.bold().monospacedDigit())
                    .foregroundStyle(TemaSalud.advertencia)
            }

            Divider()

            ForEach(grupo.items) { item in
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(SincroniaFormato.fechaCompacta(item.cita.fecha)) · \(SincroniaFormato.hora(item.cita.fecha))")
                            .font(.subheadline.weight(.medium))
                        HStack(spacing: 6) {
                            Text(item.cita.modalidad.rawValue)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if item.esSaldoParcial {
                                Text("· Saldo pendiente (abonado \(SincroniaFormato.pesos(item.totalPagado)))")
                                    .font(.caption)
                                    .foregroundStyle(TemaSalud.advertencia)
                            }
                        }
                    }

                    Spacer(minLength: 6)

                    Text(SincroniaFormato.pesos(item.montoPendiente))
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(.primary)

                    Button("Cobrar") {
                        citaParaCobrar = item.cita
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .tint(TemaSalud.primario)
                }
                .padding(.vertical, 4)
            }

            Button {
                contextoCobroPreview = ContextoEnvioCobro(
                    paciente: grupo.paciente,
                    nombreFallback: grupo.nombrePaciente,
                    items: grupo.items,
                    totalPendiente: grupo.totalPendiente
                )
            } label: {
                Label("Enviar cobro", systemImage: "paperplane")
                    .font(.subheadline.weight(.medium))
                    .frame(maxWidth: .infinity, minHeight: 38)
            }
            .buttonStyle(.bordered)
            .tint(TemaSalud.indigo)
        }
    }

    // MARK: 8.3 Boletas

    private var vistaBoletas: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack(spacing: 8) {
                    ForEach(FiltroBoletas.allCases) { opcion in
                        let cantidad = opcion == .porEmitir
                            ? resumen.boletasListasParaEmitir.count
                            : resumen.boletasEmitidas.count
                        let activo = filtroBoletas == opcion
                        Button {
                            withAnimation(.snappy(duration: 0.2)) {
                                filtroBoletas = opcion
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Text(opcion.rawValue)
                                Text("\(cantidad)")
                                    .font(.caption.bold().monospacedDigit())
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(activo ? Color.white.opacity(0.24) : Color.secondary.opacity(0.14))
                                    .clipShape(Capsule())
                            }
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .background(activo ? TemaSalud.primario : TemaSalud.tarjeta)
                            .foregroundStyle(activo ? Color.white : Color.primary)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }

                if filtroBoletas == .porEmitir {
                    LazyVStack(spacing: 14) {
                        contenidoBoletasPorEmitir
                    }
                    .id("boletas-por-emitir")
                } else {
                    LazyVStack(spacing: 14) {
                        contenidoBoletasEmitidas
                    }
                    .id("boletas-emitidas")
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
    }

    @ViewBuilder
    private var contenidoBoletasPorEmitir: some View {
        let readyItems = resumen.boletasListasParaEmitir
        let anticipados = resumen.pagosAnticipadosEnEsperaBoleta
        let sinSesion = resumen.pagosSinCitaSinBoleta

        if readyItems.isEmpty && anticipados.isEmpty && sinSesion.isEmpty {
            SincroniaSeccionCard {
                VStack(spacing: 10) {
                    Image(systemName: "doc.badge.checkmark")
                        .font(.system(size: 38))
                        .foregroundStyle(TemaSalud.exito)
                    Text("No tienes boletas por emitir")
                        .font(.headline)
                    Text("Cuando registres pagos de sesiones realizadas aparecerán aquí listas para revisar y emitir.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    if !resumen.boletasEmitidas.isEmpty {
                        Button("Ver emitidas (\(resumen.boletasEmitidas.count))") {
                            filtroBoletas = .emitidas
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
            }
        } else {
            if readyItems.isEmpty {
                SincroniaSeccionCard {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Sin sesiones realizadas listas para boleta")
                            .font(.subheadline.weight(.semibold))
                        Text("Los pagos anticipados o sin sesión asociada aparecen abajo para que decidas cuándo emitirlos.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                ForEach(readyItems) { item in
                    tarjetaBoletaPorEmitir(item)
                }
            }

            if !anticipados.isEmpty {
                DisclosureGroup(
                    isExpanded: $mostrarEsperaAnticipados,
                    content: {
                        VStack(spacing: 10) {
                            Text("Se habilitan automáticamente cuando confirmas la asistencia de la sesión.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.top, 4)

                            ForEach(anticipados) { item in
                                filaPagoEnEsperaBoleta(item, esAnticipado: true)
                            }
                        }
                        .padding(.top, 6)
                    },
                    label: {
                        HStack {
                            Image(systemName: "clock.badge.checkmark")
                                .foregroundStyle(TemaSalud.primario)
                            Text("Pagos anticipados esperando sesión (\(anticipados.count))")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                        }
                    }
                )
                .padding(14)
                .background(TemaSalud.tarjeta)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }

            if !sinSesion.isEmpty {
                DisclosureGroup(
                    isExpanded: $mostrarSinSesionAsociada,
                    content: {
                        VStack(spacing: 10) {
                            Text("Pagos registrados sin cita vinculada. Puedes revisarlos para emitir una boleta o abrir su detalle.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.top, 4)

                            ForEach(sinSesion) { item in
                                filaPagoEnEsperaBoleta(item, esAnticipado: false)
                            }
                        }
                        .padding(.top, 6)
                    },
                    label: {
                        HStack {
                            Image(systemName: "doc.text.magnifyingglass")
                                .foregroundStyle(.secondary)
                            Text("Pagos sin sesión asociada (\(sinSesion.count))")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                        }
                    }
                )
                .padding(14)
                .background(TemaSalud.tarjeta)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }

        // Aviso discreto al pie solo si aplica límite de plan Esencial
        if !storeManager.planEfectivo.esProInterfaz {
            let restantes = GestorBoletas.boletasRestantesMes
            SincroniaSeccionCard {
                HStack(spacing: 10) {
                    Image(systemName: restantes > 0 ? "info.circle.fill" : "exclamationmark.circle.fill")
                        .foregroundStyle(restantes > 0 ? TemaSalud.primario : TemaSalud.advertencia)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(
                            restantes > 0
                                ? "Plan Esencial: \(SincroniaFormato.plural(restantes, "boleta gratuita disponible", "boletas gratuitas disponibles")) este mes"
                                : "Emisión automática SII con Sincronía PRO"
                        )
                        .font(.caption.weight(.semibold))
                        Text("Puedes registrar cobros y usar modo asistido; Sincronía PRO libera la emisión directa ilimitada.")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if restantes == 0 {
                        Button("Ver PRO") { mostrarPaywall = true }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func tarjetaBoletaPorEmitir(_ item: ItemBoletaPendiente) -> some View {
        let pac = item.paciente
        let nombreDisplay = pac?.nombre ?? item.pago.nombrePaciente
        let receptor = pac?.receptorFiscal
        let faltantes = item.faltantes
        let faltaDatos = faltantes != nil

        SincroniaSeccionCard {
            Button {
                pagoParaDetalle = item.pago
            } label: {
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(nombreDisplay)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        if let rec = receptor, rec.esApoderado, !rec.nombre.isEmpty {
                            Text("Receptor: \(rec.nombre)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Text("\(SincroniaFormato.fechaCompacta(item.cita?.fecha ?? item.pago.fecha)) · \(item.pago.medio)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 8)

                    VStack(alignment: .trailing, spacing: 5) {
                        Text(SincroniaFormato.pesos(item.pago.monto))
                            .font(.title3.bold().monospacedDigit())
                            .foregroundStyle(.primary)

                        SincroniaPillBadge(
                            texto: faltaDatos ? "Faltan datos" : "Por emitir",
                            color: faltaDatos ? TemaSalud.advertencia : TemaSalud.pagadoSinBoleta
                        )
                    }
                }
            }
            .buttonStyle(.plain)

            if let falt = faltantes {
                Text(falt.resumenLegible)
                    .font(.caption)
                    .foregroundStyle(TemaSalud.advertencia)

                Button {
                    if falt.necesitaDatosEnPerfil {
                        router.irAMiConsulta(.pagosYBoletas)
                    } else if let pac {
                        pacienteParaCompletarDatos = pac
                    } else {
                        pagoParaDetalle = item.pago
                    }
                } label: {
                    Label("Completar datos", systemImage: "exclamationmark.circle")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(.borderedProminent)
                .tint(TemaSalud.advertencia)
            } else {
                Button {
                    pagoParaRevisionBoleta = item.pago
                } label: {
                    Label("Revisar y emitir", systemImage: "doc.text.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(.borderedProminent)
                .tint(TemaSalud.primario)
            }
        }
    }

    @ViewBuilder
    private func filaPagoEnEsperaBoleta(_ item: ItemBoletaPendiente, esAnticipado: Bool) -> some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.paciente?.nombre ?? item.pago.nombrePaciente)
                    .font(.subheadline.weight(.semibold))
                Text("\(SincroniaFormato.fechaCompacta(item.cita?.fecha ?? item.pago.fecha)) · \(item.pago.medio)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 6)
            Text(SincroniaFormato.pesos(item.pago.monto))
                .font(.subheadline.bold().monospacedDigit())

            if esAnticipado {
                Button("Confirmar") {
                    mostrarRegularizarPasadas = true
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            } else {
                Button("Revisar") {
                    pagoParaRevisionBoleta = item.pago
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(10)
        .background(TemaSalud.fondoSuave)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    @ViewBuilder
    private var contenidoBoletasEmitidas: some View {
        let baseEmitidas = resumen.boletasEmitidas
        let filtradas = baseEmitidas.filter { pago in
            switch filtroEmitidas {
            case .todas: break
            case .envioPendiente: if pago.documentoEnviado { return false }
            case .enviadas: if !pago.documentoEnviado { return false }
            }
            let q = SincroniaFormato.normalizarParaBusqueda(busquedaBoletas)
            guard !q.isEmpty else { return true }
            let folioMatch = pago.folioBoleta.map { String($0).contains(q) } ?? false
            let nombreMatch = SincroniaFormato.normalizarParaBusqueda(pago.nombrePaciente).contains(q)
            return folioMatch || nombreMatch
        }

        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(FiltroEmitidas.allCases) { f in
                    let activo = filtroEmitidas == f
                    Button {
                        filtroEmitidas = f
                    } label: {
                        Text(f.rawValue)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(activo ? TemaSalud.primario : TemaSalud.tarjeta)
                            .foregroundStyle(activo ? Color.white : Color.primary)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }

        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("Buscar por paciente o folio", text: $busquedaBoletas)
                .textFieldStyle(.plain)
            if !busquedaBoletas.isEmpty {
                Button {
                    busquedaBoletas = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .accessibilityLabel("Limpiar búsqueda")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

        if filtradas.isEmpty {
            SincroniaSeccionCard {
                VStack(spacing: 8) {
                    Text(baseEmitidas.isEmpty ? "Aún no tienes boletas emitidas" : "No hay boletas con ese filtro")
                        .font(.subheadline.weight(.semibold))
                    if !baseEmitidas.isEmpty {
                        Button("Mostrar todas") {
                            filtroEmitidas = .todas
                            busquedaBoletas = ""
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
            }
        } else {
            ForEach(filtradas) { pago in
                tarjetaBoletaEmitida(pago)
            }
        }
    }

    @ViewBuilder
    private func tarjetaBoletaEmitida(_ pago: Pago) -> some View {
        let pac = pacientes.first(where: { $0.id == pago.pacienteID })
        let cita = citas.first(where: { $0.id == pago.citaID })
        let nombreDisplay = pac?.nombre ?? pago.nombrePaciente
        let folioTxt = pago.folioBoleta.map { "N° \($0)" } ?? "Emitida"
        let estadoBadge = pago.documentoEnviado ? "Enviada" : "Emitida · Envío pendiente"

        SincroniaSeccionCard {
            Button {
                pagoParaDetalle = pago
            } label: {
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(folioTxt)
                                .font(.caption.bold().monospacedDigit())
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(TemaSalud.exito.opacity(0.14))
                                .foregroundStyle(TemaSalud.exito)
                                .clipShape(Capsule())
                            Text(SincroniaFormato.fechaCompacta(cita?.fecha ?? pago.fecha))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Text(nombreDisplay)
                            .font(.headline)
                            .foregroundStyle(.primary)

                        Text(pago.documentoEnviado && !pago.documentoEnviadoCanal.isEmpty ? "Enviada por \(pago.documentoEnviadoCanal)" : "Toca para ver detalles o PDF")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 8)

                    VStack(alignment: .trailing, spacing: 5) {
                        Text(SincroniaFormato.pesos(pago.monto))
                            .font(.title3.bold().monospacedDigit())
                            .foregroundStyle(.primary)
                        SincroniaPillBadge(
                            texto: estadoBadge,
                            color: pago.documentoEnviado ? TemaSalud.exito : TemaSalud.advertencia
                        )
                    }
                }
            }
            .buttonStyle(.plain)

            HStack(spacing: 10) {
                Button {
                    if let item = VisorBoletaModalItem.crearDesdePago(
                        pago,
                        paciente: pac,
                        fechaReferencia: cita?.fecha ?? pago.fecha,
                        modalidad: cita?.modalidad.rawValue ?? "Atención"
                    ) {
                        visorBoletaItem = item
                    } else {
                        mensajeAlerta = "No se pudo generar el PDF de esta boleta todavía."
                        mostrarAlerta = true
                    }
                } label: {
                    Label("Ver PDF", systemImage: "doc.richtext")
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity, minHeight: 38)
                }
                .buttonStyle(.bordered)

                Button {
                    contextoEnvioBoleta = pago
                } label: {
                    Label(pago.documentoEnviado ? "Compartir" : "Enviar", systemImage: pago.documentoEnviado ? "square.and.arrow.up" : "paperplane.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 38)
                }
                .buttonStyle(.borderedProminent)
                .tint(pago.documentoEnviado ? TemaSalud.exito : TemaSalud.primario)
            }
        }
    }
}

// MARK: - Modal de Revisión Previa y Emisión Oficial SII (§8.3)

struct ModalRevisionEmisionBoletaView: View {
    let pago: Pago
    let paciente: Paciente?
    let cita: Cita?
    let alEmitirConExito: (VisorBoletaModalItem) -> Void
    let alRequerirPro: () -> Void
    let alEditarPaciente: (Paciente) -> Void
    let alCompletarPerfilSII: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var glosaEditada: String = ""
    @State private var enviarPorCorreo = true
    @State private var emitiendo = false
    @State private var errorEmision: String? = nil
    @State private var datosAsistidoLocal: DatosEmisionSIILocal? = nil

    private var modalidadTexto: String {
        cita?.modalidad.rawValue ?? "Atención profesional"
    }

    private var fechaServicio: Date {
        cita?.fecha ?? pago.fecha
    }

    private var receptor: ReceptorFiscal {
        paciente?.receptorFiscal ?? ReceptorFiscal(
            nombre: pago.nombrePaciente,
            rut: "",
            correo: "",
            direccion: "Santiago",
            esApoderado: false
        )
    }

    private var regimen: RegimenBoletaSII {
        PerfilStorage.regimenActivo
    }

    private var desglose: (bruto: Int, retencion: Int, liquido: Int) {
        let c = CalculadoraHonorarios.calcularDesglose(
            desdeBruto: max(0, pago.monto),
            tipoDocumento: regimen.tipoDocumentoAPI,
            tipoRetencion: regimen.tipoRetencionAPI
        )
        return (c.bruto, c.retencion, c.liquido)
    }

    private var faltantes: FaltantesDatosBoleta? {
        ConfiguracionSIIEvaluacion.actualDesdePerfil().validarParaPaciente(
            paciente,
            modoDemo: SincroniaDemoManager.shared.modoDemoActivo
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                if let err = errorEmision {
                    Section {
                        VStack(alignment: .leading, spacing: 6) {
                            Label("No se pudo emitir la boleta", systemImage: "exclamationmark.triangle.fill")
                                .font(.subheadline.bold())
                                .foregroundStyle(TemaSalud.alerta)
                            Text("El pago quedó guardado. \(err)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }

                if let falt = faltantes {
                    Section("Faltan datos para emitir") {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(falt.resumenLegible)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(TemaSalud.advertencia)

                            if falt.necesitaDatosEnPerfil {
                                Button("Completar mis datos SII en Mi consulta") {
                                    dismiss()
                                    SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                        alCompletarPerfilSII()
                                    }
                                }
                            }
                            if falt.necesitaDatosEnPaciente, let pac = paciente {
                                Button("Completar RUT del receptor en su ficha") {
                                    dismiss()
                                    SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                        alEditarPaciente(pac)
                                    }
                                }
                            }
                        }
                    }
                }

                Section("Emisor") {
                    LabeledContent("Nombre o razón social", value: PerfilStorage.nombreEmisorTributario.isEmpty ? "Profesional" : PerfilStorage.nombreEmisorTributario)
                    LabeledContent("RUT SII", value: PerfilStorage.rutSII.isEmpty ? "Sin configurar" : PerfilStorage.rutSII)
                    LabeledContent("Documento", value: regimen.titulo)
                }

                Section("Receptor") {
                    LabeledContent("Nombre", value: receptor.nombre.isEmpty ? pago.nombrePaciente : receptor.nombre)
                    if receptor.esApoderado {
                        Text("Se emitirá a nombre del adulto responsable / empresa configurada en la ficha.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    LabeledContent("RUT receptor", value: receptor.rut.isEmpty ? "Sin RUT" : receptor.rut)
                    LabeledContent("Correo", value: receptor.correo.isEmpty ? "Sin correo registrado" : receptor.correo)
                }

                Section("Montos y fecha") {
                    LabeledContent("Fecha de atención", value: SincroniaFormato.fechaLarga(fechaServicio, capitalizarInicio: true))
                    LabeledContent("Total boleta (bruto)", value: SincroniaFormato.pesos(desglose.bruto))
                    if desglose.retencion > 0 {
                        LabeledContent("Retención SII", value: SincroniaFormato.pesos(desglose.retencion))
                        LabeledContent("Líquido estimado", value: SincroniaFormato.pesos(desglose.liquido))
                    }
                }

                Section {
                    TextField("Descripción de la prestación", text: $glosaEditada, axis: .vertical)
                        .lineLimit(2...4)
                } header: {
                    Text("Descripción en la boleta")
                } footer: {
                    Text("Este texto se enviará al SII. Puedes ajustarlo solo para esta boleta o definir la plantilla por defecto en Mi consulta.")
                }

                if !receptor.correo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Section {
                        Toggle("Enviar PDF por correo al emitir", isOn: $enviarPorCorreo)
                            .tint(TemaSalud.primario)
                    } footer: {
                        Text("Se enviará a \(receptor.correo)")
                    }
                }

                Section {
                    Button {
                        emitirAhora()
                    } label: {
                        HStack {
                            Spacer()
                            if emitiendo {
                                ProgressView().padding(.trailing, 6)
                                Text("Emitiendo ante SII...")
                            } else {
                                Label(
                                    enviarPorCorreo && !receptor.correo.isEmpty ? "Emitir y enviar boleta" : "Emitir boleta",
                                    systemImage: "checkmark.seal.fill"
                                )
                            }
                            Spacer()
                        }
                        .font(.headline)
                        .padding(.vertical, 4)
                    }
                    .disabled(emitiendo || faltantes != nil)

                    if !SincroniaDemoManager.shared.modoDemoActivo {
                        Button("Emitir en modo asistido (sii.cl)") {
                            abrirModoAsistido()
                        }
                        .disabled(emitiendo || faltantes != nil)
                    }
                }
            }
            .navigationTitle("Revisar boleta")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") { dismiss() }
                        .disabled(emitiendo)
                }
            }
            .onAppear {
                if glosaEditada.isEmpty {
                    glosaEditada = GlosasBoletaStorage.construirGlosa(modalidad: modalidadTexto, fecha: fechaServicio)
                }
                if receptor.correo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    enviarPorCorreo = false
                }
            }
            .sheet(item: $datosAsistidoLocal) { datos in
                EmisionBoletaSIILocalModal(datos: datos) { folioOficial, urlPDFOficial in
                    let d = desglose
                    pago.boletaEmitida = true
                    pago.folioBoleta = folioOficial
                    pago.urlPdfBoleta = urlPDFOficial.path
                    pago.montoBruto = d.bruto
                    pago.retencionSII = d.retencion
                    pago.tipoDocumento = regimen.tipoDocumentoAPI
                    pago.tipoRetencion = regimen.tipoRetencionAPI
                    _ = GestorBoletas.registrarEmision()
                    try? context.save()
                    let item = VisorBoletaModalItem.crearConArchivo(
                        urlPDF: urlPDFOficial,
                        folio: folioOficial,
                        pago: pago,
                        paciente: paciente,
                        modalidad: modalidadTexto
                    )
                    dismiss()
                    alEmitirConExito(item)
                }
            }
        }
    }

    private func emitirAhora() {
        guard !emitiendo else { return }
        errorEmision = nil
        emitiendo = true

        let recFinal = ReceptorFiscal(
            nombre: receptor.nombre,
            rut: receptor.rut,
            correo: enviarPorCorreo ? receptor.correo : "",
            direccion: receptor.direccion,
            esApoderado: receptor.esApoderado
        )
        let glosaFinal = glosaEditada.trimmingCharacters(in: .whitespacesAndNewlines)
        let glosaParaEnviar = glosaFinal.isEmpty
            ? GlosasBoletaStorage.construirGlosa(modalidad: modalidadTexto, fecha: fechaServicio)
            : glosaFinal

        SincroniaBHEService.shared.ejecutarEmisionDesdeVista(
            pago: pago,
            pacienteNombre: paciente?.nombre ?? pago.nombrePaciente,
            receptor: recFinal,
            glosa: glosaParaEnviar,
            context: context,
            alCompletar: { correoExitoso, estadoCorreo in
                emitiendo = false
                if let item = VisorBoletaModalItem.crearDesdePago(
                    pago,
                    paciente: paciente,
                    fechaReferencia: fechaServicio,
                    modalidad: modalidadTexto,
                    estadoEnvioCorreo: estadoCorreo,
                    correoExitoso: correoExitoso
                ) {
                    dismiss()
                    alEmitirConExito(item)
                } else {
                    dismiss()
                }
            },
            alFallar: { msg in
                emitiendo = false
                #if DEBUG
                if SincroniaStoreManager.shared.estaSimulandoProDebug && !SincroniaStoreManager.shared.tieneSuscripcionAppStoreActiva {
                    errorEmision = "Simular PRO solo desbloquea la interfaz local.\n\nRespuesta del servidor: \(msg)"
                    return
                }
                #endif
                errorEmision = msg
            },
            alRequerirPro: {
                emitiendo = false
                dismiss()
                alRequerirPro()
            }
        )
    }

    private func abrirModoAsistido() {
        let glosaFinal = glosaEditada.trimmingCharacters(in: .whitespacesAndNewlines)
        datosAsistidoLocal = DatosEmisionSIILocal(
            rutEmisor: PerfilStorage.rutSII,
            claveTributaria: PerfilStorage.claveTributaria,
            rutReceptor: receptor.rut,
            nombreReceptor: receptor.nombre,
            direccionReceptor: receptor.direccion,
            correoReceptor: receptor.correo,
            glosaPrestacion: glosaFinal.isEmpty ? GlosasBoletaStorage.construirGlosa(modalidad: modalidadTexto, fecha: fechaServicio) : glosaFinal,
            monto: max(1, pago.monto),
            modalidad: modalidadTexto,
            nombrePaciente: paciente?.nombre ?? pago.nombrePaciente
        )
    }
}

// MARK: - Vista Previa de Cobro y Envío de Boleta Emitida

struct ContextoEnvioCobro: Identifiable {
    let id = UUID()
    let paciente: Paciente?
    let nombreFallback: String
    let items: [ItemPorCobrar]
    let totalPendiente: Int
}

struct ModalEnviarCobroPreviewView: View {
    let contexto: ContextoEnvioCobro
    let alCompletarPaciente: (Paciente) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var canal: CanalCobro = .whatsapp
    @State private var mensajeEditable: String = ""

    enum CanalCobro: String, CaseIterable, Identifiable {
        case whatsapp = "WhatsApp"
        case correo = "Correo"
        var id: String { rawValue }
    }

    private var telefonoDisponible: String {
        contexto.paciente?.telefonoContacto.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    private var correoDisponible: String {
        contexto.paciente?.receptorFiscal.correo.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Destinatario y monto") {
                    LabeledContent("Paciente", value: contexto.paciente?.nombre ?? contexto.nombreFallback)
                    if let rec = contexto.paciente?.receptorFiscal, rec.esApoderado {
                        LabeledContent("Apoderado / Receptor", value: rec.nombre)
                    }
                    LabeledContent("Total a cobrar", value: SincroniaFormato.pesos(contexto.totalPendiente))
                    LabeledContent("Sesiones", value: SincroniaFormato.plural(contexto.items.count, "sesión", "sesiones"))
                }

                Section("Canal") {
                    Picker("Canal de envío", selection: $canal) {
                        ForEach(CanalCobro.allCases) { c in
                            Text(c.rawValue).tag(c)
                        }
                    }
                    .pickerStyle(.segmented)

                    if canal == .whatsapp {
                        LabeledContent("Teléfono", value: telefonoDisponible.isEmpty ? "No registrado" : telefonoDisponible)
                    } else {
                        LabeledContent("Correo", value: correoDisponible.isEmpty ? "No registrado" : correoDisponible)
                    }
                }

                Section("Vista previa del mensaje") {
                    TextField("Mensaje", text: $mensajeEditable, axis: .vertical)
                        .lineLimit(5...12)
                }

                Section {
                    if (canal == .whatsapp && telefonoDisponible.isEmpty) || (canal == .correo && correoDisponible.isEmpty) {
                        if let pac = contexto.paciente {
                            Button("Agregar dato de contacto en su ficha") {
                                dismiss()
                                SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                    alCompletarPaciente(pac)
                                }
                            }
                        }
                    } else {
                        Button {
                            enviar()
                        } label: {
                            HStack {
                                Spacer()
                                Label(
                                    canal == .whatsapp ? "Abrir en WhatsApp" : "Preparar correo",
                                    systemImage: canal == .whatsapp ? "message.fill" : "envelope.fill"
                                )
                                Spacer()
                            }
                            .font(.headline)
                        }
                    }
                }
            }
            .navigationTitle("Enviar cobro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") { dismiss() }
                }
            }
            .onAppear { actualizarMensaje() }
            .onChange(of: canal) { _, _ in actualizarMensaje() }
        }
    }

    private func actualizarMensaje() {
        guard let pac = contexto.paciente else {
            mensajeEditable = "Hola, te recuerdo que tienes un saldo pendiente de \(SincroniaFormato.pesos(contexto.totalPendiente))."
            return
        }
        let citasOrdenadas = contexto.items.map(\.cita).sorted { $0.fecha < $1.fecha }
        if citasOrdenadas.count == 1, let unica = citasOrdenadas.first {
            let monto = contexto.items.first?.montoPendiente ?? contexto.totalPendiente
            mensajeEditable = canal == .whatsapp
                ? PlantillasMensajesStorage.generarCobroWhatsApp(cita: unica, paciente: pac, monto: monto)
                : PlantillasMensajesStorage.generarCobroCorreo(cita: unica, paciente: pac, monto: monto)
        } else {
            let lista = contexto.items.sorted { $0.cita.fecha < $1.cita.fecha }.map { item in
                "• \(SincroniaFormato.fechaLarga(item.cita.fecha)) (\(SincroniaFormato.hora(item.cita.fecha))): \(SincroniaFormato.pesos(item.montoPendiente))"
            }.joined(separator: "\n")
            mensajeEditable = "Hola \(pac.receptorFiscal.nombre), te envío el resumen de tus \(SincroniaFormato.plural(contexto.items.count, "sesión pendiente", "sesiones pendientes")):\n\n\(lista)\n\nTotal: \(SincroniaFormato.pesos(contexto.totalPendiente))\n\(PerfilStorage.generarBloqueBancario())"
        }
    }

    private func enviar() {
        if canal == .whatsapp {
            GestorWhatsApp.enviarMensaje(telefono: telefonoDisponible, mensaje: mensajeEditable)
        } else {
            let asunto = "Cobro de atención — \(PerfilStorage.nombre.isEmpty ? "Sincronía" : PerfilStorage.nombre)"
            let preferirGmail = UserDefaults.standard.bool(forKey: "preferir_gmail_envio")
            GestorCorreo.enviar(
                a: correoDisponible,
                cc: PerfilStorage.correo,
                asunto: asunto,
                cuerpo: mensajeEditable,
                preferirGmail: preferirGmail
            )
        }
        dismiss()
    }
}

struct ModalEnviarBoletaEmitidaView: View {
    let pago: Pago
    let paciente: Paciente?
    let cita: Cita?
    let alAbrirCorreo: (DatosCorreoBoleta) -> Void
    let alCompartirPDF: (ShareFileItem) -> Void
    let alCompletarDatos: (Paciente) -> Void

    @Environment(\.dismiss) private var dismiss

    private var correoReceptor: String {
        paciente?.receptorFiscal.correo.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    private var telefonoContacto: String {
        paciente?.telefonoContacto.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    private var pdfURL: URL? {
        SincroniaBHEService.obtenerOGenerarPDF(
            para: pago,
            paciente: paciente,
            receptor: paciente?.receptorFiscal ?? ReceptorFiscal(nombre: pago.nombrePaciente, rut: "", correo: "", direccion: "", esApoderado: false),
            fechaReferencia: cita?.fecha ?? pago.fecha,
            modalidad: cita?.modalidad.rawValue
        )
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Boleta N° \(pago.folioBoleta ?? 1)") {
                    LabeledContent("Paciente", value: paciente?.nombre ?? pago.nombrePaciente)
                    LabeledContent("Monto", value: SincroniaFormato.pesos(pago.monto))
                    LabeledContent("Correo receptor", value: correoReceptor.isEmpty ? "No registrado" : correoReceptor)
                    LabeledContent("WhatsApp", value: telefonoContacto.isEmpty ? "No registrado" : telefonoContacto)
                }

                Section("Elige cómo enviarla") {
                    if let pac = paciente, !correoReceptor.isEmpty, let url = pdfURL {
                        Button {
                            let datos = SincroniaBHEService.construirDatosCorreoBoleta(
                                pago: pago,
                                paciente: pac,
                                receptor: pac.receptorFiscal,
                                modalidad: cita?.modalidad.rawValue ?? "Atención",
                                archivoURL: url
                            )
                            dismiss()
                            SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                alAbrirCorreo(datos)
                            }
                        } label: {
                            Label("Enviar por correo a \(correoReceptor)", systemImage: "envelope.fill")
                        }
                    }

                    if let url = pdfURL {
                        Button {
                            dismiss()
                            SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                alCompartirPDF(ShareFileItem(pagoID: pago.id, url: url))
                            }
                        } label: {
                            Label(
                                telefonoContacto.isEmpty ? "Compartir PDF (WhatsApp, Archivos, Mail)" : "Compartir PDF (WhatsApp / Otros)",
                                systemImage: "square.and.arrow.up"
                            )
                        }
                    }

                    if let pac = paciente, correoReceptor.isEmpty || telefonoContacto.isEmpty {
                        Button("Agregar correo o teléfono del receptor") {
                            dismiss()
                            SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                alCompletarDatos(pac)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Enviar boleta")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Historial de Pagos Recibidos (Accesible sin saturar Por Cobrar)

struct HistorialPagosRecibidosSheet: View {
    let alSeleccionarPago: (Pago) -> Void
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Pago.fecha, order: .reverse) private var pagos: [Pago]
    @State private var busqueda = ""

    private var filtrados: [Pago] {
        let q = SincroniaFormato.normalizarParaBusqueda(busqueda)
        guard !q.isEmpty else { return pagos }
        return pagos.filter { p in
            SincroniaFormato.normalizarParaBusqueda(p.nombrePaciente).contains(q)
                || SincroniaFormato.normalizarParaBusqueda(p.medio).contains(q)
                || (p.folioBoleta.map { String($0).contains(q) } ?? false)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if filtrados.isEmpty {
                    ContentUnavailableView(
                        "Sin pagos registrados",
                        systemImage: "dollarsign.circle",
                        description: Text("Aquí aparecerán los pagos conforme los registres.")
                    )
                } else {
                    ForEach(filtrados) { pago in
                        Button {
                            dismiss()
                            alSeleccionarPago(pago)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(pago.nombrePaciente)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text("\(SincroniaFormato.fechaCompacta(pago.fecha)) · \(pago.medio)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 3) {
                                    Text(SincroniaFormato.pesos(pago.monto))
                                        .font(.subheadline.bold().monospacedDigit())
                                        .foregroundStyle(.primary)
                                    Text(pago.boletaEmitida ? (pago.folioBoleta.map { "Boleta N° \($0)" } ?? "Emitida") : "Sin boleta")
                                        .font(.caption2)
                                        .foregroundStyle(pago.boletaEmitida ? TemaSalud.exito : .secondary)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .searchable(text: $busqueda, prompt: "Buscar por paciente, medio o folio")
            .navigationTitle("Pagos recibidos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }
}

// MARK: - 8.2 Formulario de Registro de Pago (Máquina de estados limpia + Confirmación posterior)

struct FormularioPagoView: View {
    var citaPreseleccionada: Cita? = nil
    var pacientePreseleccionadoID: UUID? = nil

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Paciente.nombre) private var pacientes: [Paciente]
    @Query(sort: \Cita.fecha, order: .reverse) private var citas: [Cita]
    @Query(sort: \Pago.fecha, order: .reverse) private var pagos: [Pago]

    @State private var pacienteID: UUID? = nil
    @State private var citaSeleccionadaID: UUID? = nil
    @State private var fechaPago: Date = Date()
    @State private var monto: Int = 0
    @State private var medioPago: String = "Transferencia bancaria"
    @State private var observacion: String = ""
    @State private var cerrarSaldoSiEsMenor = false
    @State private var guardando = false
    @State private var mostrarSelectorPaciente = false

    // Estado post-guardado inequívoco
    @State private var pagoGuardado: Pago? = nil
    @State private var pagoParaEmitirBoleta: Pago? = nil
    @State private var visorBoletaItem: VisorBoletaModalItem? = nil
    @State private var mostrarPaywall = false
    @State private var pacienteParaCompletar: Paciente? = nil

    private let mediosDisponibles = [
        "Transferencia bancaria",
        "Efectivo",
        "Tarjeta de débito",
        "Tarjeta de crédito",
        "Otro"
    ]

    private var pacienteSeleccionado: Paciente? {
        guard let pid = pacienteID else { return nil }
        return pacientes.first(where: { $0.id == pid })
    }

    private var pagosPorCita: [UUID: [Pago]] {
        var dict: [UUID: [Pago]] = [:]
        for p in pagos {
            if let cid = p.citaID { dict[cid, default: []].append(p) }
        }
        return dict
    }

    /// Sesiones realizadas o con cobro acordado que tienen saldo pendiente > 0 para el paciente actual.
    private var citasPendientesDePago: [ItemPorCobrar] {
        guard let pac = pacienteSeleccionado else { return [] }
        return citas
            .filter { $0.pacienteID == pac.id && $0.habilitaCobroYBoleta }
            .compactMap { c -> ItemPorCobrar? in
                let saldo = SincroniaReglasSesion.saldoCita(c, pagosCita: pagosPorCita[c.id] ?? [], paciente: pac)
                guard saldo.saldoPendiente > 0 else { return nil }
                return ItemPorCobrar(
                    cita: c,
                    paciente: pac,
                    totalPagado: saldo.totalPagado,
                    montoPendiente: saldo.saldoPendiente,
                    esSaldoParcial: saldo.tieneAbonoParcial
                )
            }
            .sorted { $0.cita.fecha > $1.cita.fecha }
    }

    /// Sesiones futuras agendadas aún sin pago (permite pago anticipado explícito).
    private var citasFuturasSinPago: [Cita] {
        guard let pac = pacienteSeleccionado else { return [] }
        let ahora = Date()
        return citas
            .filter {
                $0.pacienteID == pac.id
                    && SincroniaReglasSesion.esAgendadaVigente($0, ahora: ahora)
                    && (pagosPorCita[$0.id]?.isEmpty ?? true)
            }
            .sorted { $0.fecha < $1.fecha }
    }

    private var citaElegida: Cita? {
        guard let cid = citaSeleccionadaID else { return nil }
        return citas.first(where: { $0.id == cid })
    }

    private var saldoEsperadoCitaElegida: Int? {
        guard let cita = citaElegida, cita.habilitaCobroYBoleta else { return nil }
        let saldo = SincroniaReglasSesion.saldoCita(cita, pagosCita: pagosPorCita[cita.id] ?? [], paciente: pacienteSeleccionado)
        return saldo.saldoPendiente
    }

    private var puedeGuardar: Bool {
        pacienteSeleccionado != nil && monto > 0 && !guardando
    }

    var body: some View {
        NavigationStack {
            Group {
                if let pago = pagoGuardado {
                    vistaConfirmacionPostGuardado(pago)
                } else {
                    formularioRegistro
                }
            }
            .navigationTitle(pagoGuardado == nil ? "Registrar pago" : "Pago registrado")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(pagoGuardado == nil ? "Cancelar" : "Cerrar") {
                        dismiss()
                    }
                    .disabled(guardando)
                }
            }
            .onAppear {
                precargarEstadoInicial()
            }
            .sheet(isPresented: $mostrarSelectorPaciente) {
                SelectorPacientePagoSheet(pacientes: pacientes, seleccionadoID: $pacienteID)
            }
            .sheet(item: $pagoParaEmitirBoleta) { pago in
                ModalRevisionEmisionBoletaView(
                    pago: pago,
                    paciente: pacientes.first(where: { $0.id == pago.pacienteID }),
                    cita: citas.first(where: { $0.id == pago.citaID }),
                    alEmitirConExito: { itemVisor in
                        visorBoletaItem = itemVisor
                    },
                    alRequerirPro: {
                        mostrarPaywall = true
                    },
                    alEditarPaciente: { pac in
                        pacienteParaCompletar = pac
                    },
                    alCompletarPerfilSII: {
                        dismiss()
                        SincroniaNavegacionRouter.shared.irAMiConsulta(.pagosYBoletas)
                    }
                )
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
            .sheet(item: $pacienteParaCompletar) { pac in
                FormularioPacienteView(pacienteAEditar: pac)
            }
            .sheet(isPresented: $mostrarPaywall) {
                PantallaPaywallView()
            }
        }
    }

    private var formularioRegistro: some View {
        Form {
            Section("1. Paciente") {
                if let pac = pacienteSeleccionado {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pac.nombre)
                                .font(.body.weight(.semibold))
                            Text("Valor habitual: \(SincroniaFormato.pesos(pac.valorSesion))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if citaPreseleccionada == nil {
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
            }

            if pacienteSeleccionado == nil {
                Section {
                    Label("Primero selecciona un paciente para ver sus sesiones por cobrar o registrar un pago anticipado.", systemImage: "person.crop.circle.badge.questionmark")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } else {
                Section("2. Sesión asociada") {
                    Picker("Sesión", selection: $citaSeleccionadaID) {
                        Text("Pago sin sesión asociada").tag(UUID?.none)

                        if !citasPendientesDePago.isEmpty {
                            Section("Sesiones por cobrar") {
                                ForEach(citasPendientesDePago) { item in
                                    Text("\(SincroniaFormato.fechaCompacta(item.cita.fecha)) · \(SincroniaFormato.hora(item.cita.fecha)) (\(SincroniaFormato.pesos(item.montoPendiente)))")
                                        .tag(Optional(item.cita.id))
                                }
                            }
                        }

                        if !citasFuturasSinPago.isEmpty {
                            Section("Sesiones futuras (pago anticipado)") {
                                ForEach(citasFuturasSinPago) { c in
                                    Text("\(SincroniaFormato.fechaCompacta(c.fecha)) · \(SincroniaFormato.hora(c.fecha)) · Agendada")
                                        .tag(Optional(c.id))
                                }
                            }
                        }
                    }
                    .onChange(of: citaSeleccionadaID) { _, nuevoID in
                        cerrarSaldoSiEsMenor = false
                        if let cid = nuevoID,
                           let match = citasPendientesDePago.first(where: { $0.cita.id == cid }) {
                            monto = match.montoPendiente
                        } else if let pac = pacienteSeleccionado {
                            monto = pac.valorSesion
                        }
                    }

                    if let c = citaElegida, SincroniaReglasSesion.esAgendadaVigente(c) {
                        Text("Se registrará como pago anticipado hasta que confirmes la asistencia de la sesión.")
                            .font(.caption)
                            .foregroundStyle(TemaSalud.primario)
                    }
                }

                Section("3. Detalle del pago") {
                    CampoPesosChileno(titulo: "Monto en pesos", monto: $monto)

                    if let esperado = saldoEsperadoCitaElegida, monto > 0 && monto < esperado {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Este monto es menor al saldo pendiente (\(SincroniaFormato.pesos(esperado))).")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(TemaSalud.advertencia)

                            Toggle("Cerrar sesión con este monto (precio acordado)", isOn: $cerrarSaldoSiEsMenor)
                                .font(.subheadline)
                                .tint(TemaSalud.primario)

                            Text(
                                cerrarSaldoSiEsMenor
                                    ? "La sesión quedará pagada por completo y lista para boleta."
                                    : "Se registrará como abono parcial y seguirá pendiente \(SincroniaFormato.pesos(esperado - monto))."
                            )
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }

                    Picker("Medio de pago", selection: $medioPago) {
                        ForEach(mediosDisponibles, id: \.self) { m in
                            Text(m).tag(m)
                        }
                    }

                    DatePicker("Fecha del pago", selection: $fechaPago, displayedComponents: [.date, .hourAndMinute])

                    TextField("Nota opcional (ej. transferencia banco)", text: $observacion)
                }

                Section {
                    Button {
                        guardarPago()
                    } label: {
                        HStack {
                            Spacer()
                            if guardando {
                                ProgressView().padding(.trailing, 6)
                                Text("Guardando pago...")
                            } else {
                                Text("Guardar pago")
                            }
                            Spacer()
                        }
                        .font(.headline)
                        .padding(.vertical, 4)
                    }
                    .disabled(!puedeGuardar)
                }
            }
        }
        .onChange(of: pacienteID) { _, nuevoPID in
            // Invalida cualquier selección previa de otro paciente
            cerrarSaldoSiEsMenor = false
            guard let pid = nuevoPID, let pac = pacientes.first(where: { $0.id == pid }) else {
                citaSeleccionadaID = nil
                monto = 0
                return
            }
            if let pre = citaPreseleccionada, pre.pacienteID == pid {
                citaSeleccionadaID = pre.id
                let saldo = SincroniaReglasSesion.saldoCita(pre, pagosCita: pagosPorCita[pre.id] ?? [], paciente: pac)
                monto = saldo.saldoPendiente > 0 ? saldo.saldoPendiente : pac.valorSesion
            } else if let unicaPendiente = citasPendientesDePago.first, citasPendientesDePago.count == 1 {
                citaSeleccionadaID = unicaPendiente.cita.id
                monto = unicaPendiente.montoPendiente
            } else {
                citaSeleccionadaID = nil
                monto = pac.valorSesion
            }
        }
    }

    @ViewBuilder
    private func vistaConfirmacionPostGuardado(_ pago: Pago) -> some View {
        let pac = pacientes.first(where: { $0.id == pago.pacienteID })
        let cita = citas.first(where: { $0.id == pago.citaID })
        let esAnticipado = cita.map { $0.estado == .agendada } ?? false
        let habilitaBoletaDirecta: Bool = {
            guard let c = cita else { return false }
            let saldo = SincroniaReglasSesion.saldoCita(c, pagosCita: [pago], paciente: pac)
            return c.habilitaCobroYBoleta && saldo.saldoPendiente == 0
        }()

        ScrollView {
            VStack(spacing: 18) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(TemaSalud.exito)
                    .padding(.top, 20)

                Text(esAnticipado ? "Pago anticipado registrado" : "Pago guardado")
                    .font(.title2.bold())

                SincroniaSeccionCard {
                    LabeledContent("Paciente", value: pac?.nombre ?? pago.nombrePaciente)
                    LabeledContent("Monto", value: SincroniaFormato.pesos(pago.monto))
                    LabeledContent("Medio", value: pago.medio)
                    if let c = cita {
                        LabeledContent("Sesión", value: "\(SincroniaFormato.fechaCompacta(c.fecha)) · \(SincroniaFormato.hora(c.fecha))")
                    } else {
                        LabeledContent("Sesión", value: "Sin sesión asociada")
                    }
                }

                if habilitaBoletaDirecta {
                    SincroniaSeccionCard {
                        Text("¿Quieres emitir la boleta ahora?")
                            .font(.headline)
                        Text("Puedes revisar todos los datos fiscales antes de enviarla al SII, o hacerlo después desde Finanzas › Boletas.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Button {
                            pagoParaEmitirBoleta = pago
                        } label: {
                            Label("Revisar y emitir", systemImage: "doc.text.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity, minHeight: 46)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(TemaSalud.primario)

                        Button("Más tarde") {
                            dismiss()
                        }
                        .buttonStyle(.bordered)
                        .frame(maxWidth: .infinity, minHeight: 42)
                    }
                } else if esAnticipado {
                    SincroniaSeccionCard {
                        Text("En espera de confirmación de asistencia")
                            .font(.subheadline.weight(.semibold))
                        Text("Cuando marques esta sesión como realizada, aparecerá automáticamente en Boletas por emitir.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Button("Listo") {
                            dismiss()
                        }
                        .buttonStyle(.borderedProminent)
                        .frame(maxWidth: .infinity, minHeight: 44)
                    }
                } else {
                    SincroniaSeccionCard {
                        if let c = cita,
                           !SincroniaReglasSesion.saldoCita(c, pagosCita: (pagosPorCita[c.id] ?? []), paciente: pac).estaPagadaCompleta {
                            Text("Abono parcial registrado")
                                .font(.subheadline.weight(.semibold))
                            Text("Cuando completes el saldo pendiente podrás emitir la boleta por el total.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        } else {
                            Text("Disponible en Finanzas › Boletas")
                                .font(.subheadline.weight(.semibold))
                            Text("Encontrarás este movimiento dentro de Pagos sin sesión asociada por si deseas emitir una boleta manual.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }

                        if cita == nil {
                            Button {
                                pagoParaEmitirBoleta = pago
                            } label: {
                                Label("Revisar boleta igualmente", systemImage: "doc.text")
                                    .frame(maxWidth: .infinity, minHeight: 42)
                            }
                            .buttonStyle(.bordered)
                        }

                        Button("Listo") {
                            dismiss()
                        }
                        .buttonStyle(.borderedProminent)
                        .frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
            }
            .padding(20)
        }
        .background(TemaSalud.fondoSuave)
    }

    private func precargarEstadoInicial() {
        guard pacienteID == nil else { return }
        if let pre = citaPreseleccionada {
            pacienteID = pre.pacienteID
            citaSeleccionadaID = pre.id
            let pac = pacientes.first(where: { $0.id == pre.pacienteID })
            let saldo = SincroniaReglasSesion.saldoCita(pre, pagosCita: pagosPorCita[pre.id] ?? [], paciente: pac)
            monto = saldo.saldoPendiente > 0 ? saldo.saldoPendiente : (pac?.valorSesion ?? 35000)
        } else if let pid = pacientePreseleccionadoID {
            pacienteID = pid
        }
    }

    private func guardarPago() {
        guard puedeGuardar, let pac = pacienteSeleccionado else { return }
        guardando = true

        var obsLimpia = observacion.trimmingCharacters(in: .whitespacesAndNewlines)
        if let cita = citaElegida, cerrarSaldoSiEsMenor {
            SincroniaCierreSaldoStorage.marcarSaldoCerrado(citaID: cita.id)
            if !obsLimpia.localizedCaseInsensitiveContains("acordado") {
                obsLimpia = obsLimpia.isEmpty ? "Precio acordado (saldo cerrado)" : "\(obsLimpia) · Precio acordado"
            }
        }

        let nuevoPago = Pago(
            pacienteID: pac.id,
            nombrePaciente: pac.nombre,
            citaID: citaSeleccionadaID,
            fecha: fechaPago,
            monto: max(1, monto),
            medio: medioPago,
            observacion: obsLimpia
        )
        context.insert(nuevoPago)
        try? context.save()
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
        GestorNotificaciones.reprogramarRecordatorioInactividad(context: context)

        guardando = false
        pagoGuardado = nuevoPago
    }
}

private struct SelectorPacientePagoSheet: View {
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
                        "Sin coincidencias",
                        systemImage: "person.slash",
                        description: Text("No encontramos pacientes activos con esa búsqueda.")
                    )
                } else {
                    ForEach(filtrados) { pac in
                        let desambiguador = SincroniaPacientesDominio.desambiguadorSiHomomino(pac, en: pacientes)
                        Button {
                            seleccionadoID = pac.id
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(pac.nombre)
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(.primary)
                                    if let desambiguador {
                                        Text(desambiguador)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                Text(SincroniaFormato.pesos(pac.valorSesion))
                                    .font(.subheadline.monospacedDigit())
                                    .foregroundStyle(.secondary)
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
            .searchable(text: $busqueda, prompt: "Buscar paciente por nombre o RUT")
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

// MARK: - Detalle de Pago y Boleta (Único lugar con Anular Boleta seguro §8.3)

struct DetallePagoView: View {
    let pago: Pago

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var pacientes: [Paciente]
    @Query private var citas: [Cita]

    @State private var mostrarRevisionEmision = false
    @State private var mostrarAnularConfirmacion = false
    @State private var mostrarAnularBoleta = false
    @State private var mostrarEnviarBoleta = false
    @State private var mostrarPaywall = false
    @State private var pacienteParaCompletar: Paciente? = nil
    @State private var visorBoletaItem: VisorBoletaModalItem? = nil
    @State private var shareFileItem: ShareFileItem? = nil
    @State private var datosCorreoBoleta: DatosCorreoBoleta? = nil
    @State private var mostrarAlerta = false
    @State private var mensajeAlerta = ""
    @State private var confirmacionEliminarPago = false

    private var pacienteAsociado: Paciente? {
        pacientes.first(where: { $0.id == pago.pacienteID })
    }

    private var citaAsociada: Cita? {
        guard let cid = pago.citaID else { return nil }
        return citas.first(where: { $0.id == cid })
    }

    private var desglose: (bruto: Int, retencion: Int, liquido: Int) {
        pago.desgloseTributario
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Pago") {
                    LabeledContent("Paciente", value: pacienteAsociado?.nombre ?? pago.nombrePaciente)
                    LabeledContent("Monto total", value: SincroniaFormato.pesos(pago.monto))
                    if desglose.retencion > 0 {
                        LabeledContent("Retención SII", value: SincroniaFormato.pesos(desglose.retencion))
                        LabeledContent("Líquido", value: SincroniaFormato.pesos(desglose.liquido))
                    }
                    LabeledContent("Medio de pago", value: pago.medio)
                    LabeledContent("Fecha de pago", value: SincroniaFormato.fechaCompacta(pago.fecha))
                    if let c = citaAsociada {
                        LabeledContent("Sesión asociada", value: "\(SincroniaFormato.fechaCompacta(c.fecha)) · \(SincroniaFormato.hora(c.fecha)) (\(c.estado.rawValue))")
                    } else {
                        LabeledContent("Sesión asociada", value: "Sin sesión asociada")
                    }
                    if !pago.observacion.isEmpty {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Nota")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(pago.observacion)
                                .font(.subheadline)
                        }
                    }
                }

                Section("Boleta electrónica SII") {
                    if pago.boletaEmitida {
                        LabeledContent("Estado", value: pago.documentoEnviado ? "Enviada" : "Emitida · Envío pendiente")
                        if let folio = pago.folioBoleta {
                            LabeledContent("Folio SII", value: "N° \(folio)")
                        }
                        if pago.documentoEnviado && !pago.documentoEnviadoCanal.isEmpty {
                            LabeledContent("Canal de envío", value: pago.documentoEnviadoCanal)
                        }

                        Button {
                            abrirPDF()
                        } label: {
                            Label("Ver PDF oficial", systemImage: "doc.richtext")
                        }

                        Button {
                            mostrarEnviarBoleta = true
                        } label: {
                            Label(pago.documentoEnviado ? "Compartir o reenviar" : "Enviar al paciente", systemImage: "paperplane.fill")
                        }
                    } else {
                        LabeledContent("Estado", value: "Pendiente de emisión")
                        Button {
                            mostrarRevisionEmision = true
                        } label: {
                            Label("Revisar y emitir boleta", systemImage: "doc.text.fill")
                        }
                    }
                }

                if pago.boletaEmitida {
                    Section {
                        Button(role: .destructive) {
                            mostrarAnularConfirmacion = true
                        } label: {
                            Label("Anular boleta SII", systemImage: "xmark.shield")
                        }
                    } footer: {
                        Text("Anular una boleta la revoca ante el SII y deja este pago disponible para reemitir si corresponde.")
                    }
                } else {
                    Section {
                        Button(role: .destructive) {
                            confirmacionEliminarPago = true
                        } label: {
                            Label("Eliminar registro de pago", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle("Detalle de pago")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .confirmationDialog(
                "¿Seguro que deseas anular la boleta?",
                isPresented: $mostrarAnularConfirmacion,
                titleVisibility: .visible
            ) {
                Button("Continuar con anulación", role: .destructive) {
                    mostrarAnularBoleta = true
                }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Se abrirá el asistente para confirmar el motivo oficial ante el SII.")
            }
            .confirmationDialog(
                "¿Eliminar este pago?",
                isPresented: $confirmacionEliminarPago,
                titleVisibility: .visible
            ) {
                Button("Eliminar pago", role: .destructive) {
                    if let cid = pago.citaID {
                        SincroniaCierreSaldoStorage.desmarcarSaldoCerrado(citaID: cid)
                    }
                    context.delete(pago)
                    try? context.save()
                    SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
                    dismiss()
                }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Esta acción elimina el pago local de Sincronía.")
            }
            .sheet(isPresented: $mostrarAnularBoleta) {
                ModalAnularBoletaView(pago: pago, paciente: pacienteAsociado) { resultado in
                    mensajeAlerta = resultado.mensaje
                    mostrarAlerta = true
                }
            }
            .sheet(isPresented: $mostrarRevisionEmision) {
                ModalRevisionEmisionBoletaView(
                    pago: pago,
                    paciente: pacienteAsociado,
                    cita: citaAsociada,
                    alEmitirConExito: { itemVisor in visorBoletaItem = itemVisor },
                    alRequerirPro: { mostrarPaywall = true },
                    alEditarPaciente: { pac in pacienteParaCompletar = pac },
                    alCompletarPerfilSII: {
                        dismiss()
                        SincroniaNavegacionRouter.shared.irAMiConsulta(.pagosYBoletas)
                    }
                )
            }
            .sheet(isPresented: $mostrarEnviarBoleta) {
                ModalEnviarBoletaEmitidaView(
                    pago: pago,
                    paciente: pacienteAsociado,
                    cita: citaAsociada,
                    alAbrirCorreo: { datos in datosCorreoBoleta = datos },
                    alCompartirPDF: { item in shareFileItem = item },
                    alCompletarDatos: { pac in pacienteParaCompletar = pac }
                )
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
            .sheet(item: $shareFileItem) { item in
                ShareSheetModal(items: [item.url]) { activityType in
                    let canal = (activityType?.rawValue.localizedCaseInsensitiveContains("whatsapp") == true)
                        ? "WhatsApp"
                        : "Compartir"
                    pago.registrarEnvioDocumento(canal: canal)
                    try? context.save()
                }
            }
            .sheet(item: $pacienteParaCompletar) { pac in
                FormularioPacienteView(pacienteAEditar: pac)
            }
            .sheet(isPresented: $mostrarPaywall) {
                PantallaPaywallView()
            }
            .modifier(CorreoBoletaPresenterModifier(datosCorreo: $datosCorreoBoleta))
            .alert("Estado SII", isPresented: $mostrarAlerta) {
                Button("Entendido", role: .cancel) {}
            } message: {
                Text(mensajeAlerta)
            }
        }
    }

    private func abrirPDF() {
        let pac = pacienteAsociado
        let fechaRef = citaAsociada?.fecha ?? pago.fecha
        let mod = citaAsociada?.modalidad.rawValue ?? "Atención"
        if let item = VisorBoletaModalItem.crearDesdePago(pago, paciente: pac, fechaReferencia: fechaRef, modalidad: mod) {
            visorBoletaItem = item
        } else {
            mensajeAlerta = "No se pudo abrir o reconstruir el PDF de esta boleta."
            mostrarAlerta = true
        }
    }
}

// MARK: - 8.4 Estadísticas Financieras y Actividad Clínica (Reconstruida limpia)

struct VistaGraficosIngresos: View {
    var alAbrirPorCobrar: (() -> Void)? = nil
    var alRegularizarPasadas: (() -> Void)? = nil

    @ObservedObject private var router = SincroniaNavegacionRouter.shared
    @ObservedObject private var demoManager = SincroniaDemoManager.shared
    @ObservedObject private var bookingCache = SincroniaBookingCache.shared

    @Query(sort: \Pago.fecha, order: .reverse) private var pagos: [Pago]
    @Query(sort: \Cita.fecha, order: .reverse) private var citas: [Cita]
    @Query private var pacientes: [Paciente]
    @Query private var bloqueos: [BloqueoAgenda]

    @AppStorage(AnaliticaConfigStorage.keyMetaHorasSemanales)
    private var metaHorasSemanales: Double = AnaliticaConfigStorage.defaultMetaHorasSemanales

    @State private var modoPeriodo: PeriodoEstadisticasFinanzas = .mes
    @State private var fechaAncla: Date = Date()
    @State private var barraSeleccionada: PuntoSerieIngresos? = nil
    @State private var mostrarDetallePromedio = false
    @State private var mostrarCapacidad = false
    @State private var reporteExportar: ContextoReporteAnalitica? = nil

    // Grupos desplegables colapsados por defecto (§8.4)
    @State private var expandirMasEstadisticas = false
    @State private var expandirDetalleTributario = false
    @State private var expandirExportar = false

    private var rangoActual: (inicio: Date, finExclusivo: Date, titulo: String) {
        SincroniaMetricasConsulta.rangoPeriodo(modo: modoPeriodo, fechaAncla: fechaAncla)
    }

    private var resumen: ResumenConsultaCompartido {
        SincroniaMetricasConsulta.calcular(
            citas: citas,
            pagos: pagos,
            pacientes: pacientes,
            bloqueos: bloqueos,
            inicioPeriodo: rangoActual.inicio,
            finExclusivoPeriodo: rangoActual.finExclusivo,
            horarioSemanalAgendaPublica: bookingCache.weeklyScheduleParaAnalitica,
            metaSemanalManual: metaHorasSemanales,
            configSII: ConfiguracionSIIEvaluacion.actualDesdePerfil(),
            modoDemo: demoManager.modoDemoActivo,
            ahora: Date()
        )
    }

    private var puntosSerie: [PuntoSerieIngresos] {
        SincroniaMetricasConsulta.serieIngresos(pagos: pagos, modo: modoPeriodo, fechaAncla: fechaAncla)
    }

    private var hayDatosEnSerie: Bool {
        puntosSerie.contains { $0.bruto > 0 || $0.cantidadPagos > 0 }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                barraPeriodoCompacta
                grillaResumen2x2
                tarjetaGraficoIngresos
                lineaIngresosPrevistos

                // Secciones secundarias expandibles (§8.4)
                grupoMasEstadisticas
                grupoDetalleTributario
                grupoExportarInforme
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
        .sheet(item: $reporteExportar) { contexto in
            ExportarReporteAnaliticasView(contexto: contexto)
        }
        .sheet(isPresented: $mostrarCapacidad) {
            ModalCapacidadHorariaCompactoView(metaHorasSemanales: $metaHorasSemanales)
        }
        .alert("Cómo se calcula el promedio", isPresented: $mostrarDetallePromedio) {
            Button("Entendido", role: .cancel) {}
        } message: {
            if let promedio = resumen.promedioPorSesionRealizada {
                Text("Se calcula dividiendo el valor total de las \(SincroniaFormato.plural(resumen.realizadasPeriodo.count, "sesión realizada", "sesiones realizadas")) en el período (\(SincroniaFormato.pesos(resumen.valorProducidoRealizadasPeriodo))) entre \(resumen.realizadasPeriodo.count): \(SincroniaFormato.pesos(promedio)). Los pagos anticipados sin sesión realizada no distorsionan este cálculo.")
            } else {
                Text("No hay sesiones realizadas registradas en \(rangoActual.titulo). Cuando existan sesiones confirmadas se calculará el promedio sobre ellas.")
            }
        }
    }

    // MARK: Navegador Compacto de Período

    private var barraPeriodoCompacta: some View {
        HStack(spacing: 8) {
            Button {
                barraSeleccionada = nil
                fechaAncla = SincroniaMetricasConsulta.desplazarAncla(modo: modoPeriodo, fechaAncla: fechaAncla, paso: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 40, height: 38)
                    .background(TemaSalud.tarjeta)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Período anterior")

            Menu {
                ForEach(PeriodoEstadisticasFinanzas.allCases) { modo in
                    Button {
                        modoPeriodo = modo
                        barraSeleccionada = nil
                    } label: {
                        HStack {
                            Text("Ver por \(modo.rawValue.lowercased())")
                            if modo == modoPeriodo {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
                Divider()
                Button("Ir al período actual") {
                    fechaAncla = Date()
                    barraSeleccionada = nil
                }
            } label: {
                HStack(spacing: 6) {
                    Text(rangoActual.titulo)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Image(systemName: "chevron.down")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 38)
                .padding(.horizontal, 12)
                .background(TemaSalud.tarjeta)
                .clipShape(Capsule())
            }

            Button {
                barraSeleccionada = nil
                fechaAncla = SincroniaMetricasConsulta.desplazarAncla(modo: modoPeriodo, fechaAncla: fechaAncla, paso: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 40, height: 38)
                    .background(TemaSalud.tarjeta)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Período siguiente")
        }
    }

    // MARK: Grilla 2x2 de Indicadores Clave

    private var grillaResumen2x2: some View {
        let cols = [
            GridItem(.flexible(), spacing: 10),
            GridItem(.flexible(), spacing: 10)
        ]

        return LazyVGrid(columns: cols, spacing: 10) {
            // 1. Ingresos
            tarjetaIndicador(
                titulo: "Ingresos",
                valor: SincroniaFormato.pesos(resumen.ingresosRecibidosBruto),
                subtitulo: "\(SincroniaFormato.plural(resumen.pagosPeriodo.count, "pago", "pagos")) · \(SincroniaFormato.pesos(resumen.ingresosRecibidosLiquido)) líquido",
                colorValor: TemaSalud.exito,
                icono: "banknote.fill"
            )

            // 2. Por cobrar
            Button {
                alAbrirPorCobrar?()
            } label: {
                tarjetaIndicador(
                    titulo: "Por cobrar",
                    valor: SincroniaFormato.pesos(resumen.montoPorCobrarGlobal),
                    subtitulo: resumen.itemsPorCobrarGlobal.isEmpty
                        ? "Sin pendientes"
                        : SincroniaFormato.plural(resumen.itemsPorCobrarGlobal.count, "sesión al día de hoy", "sesiones al día de hoy"),
                    colorValor: resumen.montoPorCobrarGlobal > 0 ? TemaSalud.advertencia : .primary,
                    icono: "dollarsign.circle.fill"
                )
            }
            .buttonStyle(.plain)

            // 3. Sesiones realizadas
            Button {
                if resumen.pasadasPorConfirmar.isEmpty == false {
                    alRegularizarPasadas?()
                }
            } label: {
                let horasTxt = "\(AnaliticaClinicaCalculator.formatearHoras(resumen.analiticaClinica.horasRealizadas)) hrs"
                let sub = resumen.pasadasSinConfirmarPeriodoCount > 0
                    ? "\(horasTxt) · \(SincroniaFormato.plural(resumen.pasadasSinConfirmarPeriodoCount, "por confirmar", "por confirmar"))"
                    : horasTxt
                tarjetaIndicador(
                    titulo: "Sesiones realizadas",
                    valor: "\(resumen.realizadasPeriodo.count)",
                    subtitulo: sub,
                    colorValor: .primary,
                    icono: "checkmark.circle.fill"
                )
            }
            .buttonStyle(.plain)

            // 4. Promedio por sesión
            Button {
                mostrarDetallePromedio = true
            } label: {
                let valorProm = resumen.promedioPorSesionRealizada.map { SincroniaFormato.pesos($0) } ?? "Sin datos"
                let sub = resumen.promedioPorSesionRealizada != nil
                    ? "Sobre \(SincroniaFormato.plural(resumen.realizadasPeriodo.count, "sesión", "sesiones")) · Info"
                    : "Sin sesiones realizadas"
                tarjetaIndicador(
                    titulo: "Promedio por sesión",
                    valor: valorProm,
                    subtitulo: sub,
                    colorValor: resumen.promedioPorSesionRealizada != nil ? TemaSalud.primario : .secondary,
                    icono: "divide.circle.fill"
                )
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func tarjetaIndicador(
        titulo: String,
        valor: String,
        subtitulo: String,
        colorValor: Color,
        icono: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: icono)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(colorValor)
                Text(titulo)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Text(valor)
                .font(.title3.bold().monospacedDigit())
                .foregroundStyle(colorValor)
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Text(subtitulo)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: Gráfico Principal de Ingresos

    private var tarjetaGraficoIngresos: some View {
        SincroniaSeccionCard {
            HStack {
                Text("Ingresos del período")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                if let punto = barraSeleccionada {
                    Text("\(punto.etiqueta): \(SincroniaFormato.pesos(punto.bruto)) (\(SincroniaFormato.plural(punto.cantidadPagos, "pago", "pagos")))")
                        .font(.caption.weight(.medium).monospacedDigit())
                        .foregroundStyle(TemaSalud.primario)
                }
            }

            if !hayDatosEnSerie {
                VStack(spacing: 8) {
                    Image(systemName: "chart.bar")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    Text("Sin ingresos en este período")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 130)
            } else {
                Chart(puntosSerie) { punto in
                    BarMark(
                        x: .value("Tramo", punto.etiqueta),
                        y: .value("Ingresos", punto.bruto)
                    )
                    .foregroundStyle(
                        barraSeleccionada?.id == punto.id ? TemaSalud.indigo : TemaSalud.primario
                    )
                    .cornerRadius(6)
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisGridLine()
                        AxisValueLabel {
                            if let intVal = value.as(Int.self) {
                                Text(SincroniaFormato.pesos(intVal))
                                    .font(.caption2.monospacedDigit())
                            }
                        }
                    }
                }
                .frame(height: 170)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Gráfico de ingresos de \(rangoActual.titulo). Total \(SincroniaFormato.pesos(resumen.ingresosRecibidosBruto)).")

                // Selector táctil accesible por punto (solo tramos con ingresos para evitar recorte visual)
                let puntosActivos = puntosSerie.filter { $0.bruto > 0 }
                if !puntosActivos.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(puntosActivos) { punto in
                                let activo = barraSeleccionada?.id == punto.id
                                Button {
                                    barraSeleccionada = activo ? nil : punto
                                } label: {
                                    Text("\(punto.etiqueta): \(SincroniaFormato.pesos(punto.bruto))")
                                        .font(.caption2.monospacedDigit())
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 5)
                                        .background(activo ? TemaSalud.primario.opacity(0.15) : TemaSalud.fondoSuave)
                                        .foregroundStyle(activo ? TemaSalud.primario : .secondary)
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }

            if resumen.pagosAnticipadosCount > 0 {
                Text("Incluye \(SincroniaFormato.pesos(resumen.pagosAnticipadosMonto)) de \(SincroniaFormato.plural(resumen.pagosAnticipadosCount, "pago anticipado", "pagos anticipados")).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Línea Secundaria de Ingresos Previstos

    private var lineaIngresosPrevistos: some View {
        SincroniaSeccionCard {
            HStack(spacing: 10) {
                Image(systemName: "calendar.badge.clock")
                    .foregroundStyle(TemaSalud.primario)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ingresos previstos en \(rangoActual.titulo.lowercased())")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Text("\(SincroniaFormato.pesos(resumen.montoIngresosPrevistosPeriodo)) · \(SincroniaFormato.plural(resumen.futurasPendientesPagoPeriodoCount, "sesión agendada por cobrar", "sesiones agendadas por cobrar"))")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                }
                Spacer()
            }
        }
    }

    // MARK: Secciones Desplegables Colapsadas (§8.4)

    private var grupoMasEstadisticas: some View {
        DisclosureGroup(
            isExpanded: $expandirMasEstadisticas,
            content: {
                VStack(alignment: .leading, spacing: 12) {
                    Divider()
                    let a = resumen.analiticaClinica
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Actividad de la consulta")
                                .font(.subheadline.weight(.semibold))
                            Text("\(AnaliticaClinicaCalculator.formatearHoras(a.horasRealizadas)) hrs realizadas de \(AnaliticaClinicaCalculator.formatearHoras(a.horasDisponiblesPeriodoTotal)) hrs disponibles · Ocupación \(AnaliticaClinicaCalculator.formatearPorcentaje(a.ocupacionEfectivaPct))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Meta") {
                            mostrarCapacidad = true
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }

                    HStack {
                        Text("Cancelaciones e inasistencias")
                            .font(.subheadline)
                        Spacer()
                        Text("\(resumen.canceladasPeriodoCount + resumen.inasistenciasPeriodoCount) (\(AnaliticaClinicaCalculator.formatearPorcentaje(a.tasaCancelacionPct)))")
                            .font(.subheadline.weight(.medium).monospacedDigit())
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Modalidad de sesiones realizadas")
                            .font(.subheadline.weight(.medium))
                        HStack(spacing: 16) {
                            Label("Presencial: \(resumen.realizadasPresencialesPeriodo)", systemImage: "building.2.crop.circle")
                            Label("Online: \(resumen.realizadasOnlinePeriodo)", systemImage: "video.circle")
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Próximas sesiones del período (\(resumen.futurasPeriodo.count))")
                            .font(.subheadline.weight(.medium))
                        if resumen.futurasPeriodo.isEmpty {
                            Text("No hay sesiones futuras agendadas en este período.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(resumen.futurasPeriodo.prefix(8)) { item in
                                HStack {
                                    Text("\(SincroniaFormato.fechaCompacta(item.cita.fecha)) · \(SincroniaFormato.hora(item.cita.fecha))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Text(item.paciente?.nombre ?? item.cita.nombrePaciente)
                                        .font(.caption.weight(.medium))
                                        .lineLimit(1)
                                    Spacer()
                                    Text(item.yaPagada ? "Pagada" : SincroniaFormato.pesos(item.montoPrevisto))
                                        .font(.caption.bold().monospacedDigit())
                                        .foregroundStyle(item.yaPagada ? TemaSalud.exito : .secondary)
                                }
                            }
                        }
                    }
                }
                .padding(.top, 6)
            },
            label: {
                Label("Más estadísticas", systemImage: "chart.line.uptrend.xyaxis")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
            }
        )
        .padding(14)
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var grupoDetalleTributario: some View {
        DisclosureGroup(
            isExpanded: $expandirDetalleTributario,
            content: {
                VStack(alignment: .leading, spacing: 8) {
                    Divider()
                    LabeledContent("Total bruto recibido", value: SincroniaFormato.pesos(resumen.ingresosRecibidosBruto))
                    LabeledContent("Retención SII", value: SincroniaFormato.pesos(resumen.retencionSIITotal))
                    LabeledContent("Ingresos líquidos", value: SincroniaFormato.pesos(resumen.ingresosRecibidosLiquido))
                    LabeledContent("Boletas emitidas (período)", value: "\(resumen.boletasEmitidasPeriodoCount)")
                    LabeledContent("Pagos del período sin boleta", value: "\(resumen.boletasPendientesEnPagosPeriodoCount)")
                    if resumen.boletasListasParaEmitir.count > 0 {
                        Button("Ir a boletas por emitir (\(resumen.boletasListasParaEmitir.count))") {
                            router.finanzasSubtab = .boletas
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
                .padding(.top, 6)
            },
            label: {
                Label("Detalle tributario", systemImage: "building.columns")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
            }
        )
        .padding(14)
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var grupoExportarInforme: some View {
        DisclosureGroup(
            isExpanded: $expandirExportar,
            content: {
                VStack(alignment: .leading, spacing: 10) {
                    Divider()
                    Text("Genera un resumen en PDF o Excel para \(rangoActual.titulo).")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button {
                        reporteExportar = construirContextoExportacion()
                    } label: {
                        Label("Exportar informe de \(rangoActual.titulo)", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity, minHeight: 40)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(TemaSalud.primario)
                }
                .padding(.top, 6)
            },
            label: {
                Label("Exportar informe", systemImage: "doc.badge.arrow.up")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
            }
        )
        .padding(14)
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func construirContextoExportacion() -> ContextoReporteAnalitica {
        let a = resumen.analiticaClinica
        let evolucion = puntosSerie.map { p in
            EntradaEvolucionAnalitica(etiqueta: p.etiqueta, montoLiquido: p.bruto, cantidadPagos: p.cantidadPagos)
        }
        let agrupadoPend = Dictionary(grouping: resumen.itemsPorCobrarGlobal) { $0.cita.pacienteID }
        let entriesPend: [EntradaPendienteAnalitica] = agrupadoPend.map { _, items in
            let nombre = items.first?.paciente?.nombre ?? items.first?.cita.nombrePaciente ?? "Paciente"
            return EntradaPendienteAnalitica(
                nombrePaciente: nombre,
                sesionesRealizadas: items.count,
                montoRealizadas: items.reduce(0) { $0 + $1.montoPendiente },
                sesionesAgendadas: 0,
                montoAgendadas: 0
            )
        }
        return ContextoReporteAnalitica(
            tituloPeriodo: rangoActual.titulo,
            granularidadTitulo: modoPeriodo.rawValue,
            totalLiquido: resumen.ingresosRecibidosLiquido,
            totalRetencion: resumen.retencionSIITotal,
            totalBruto: resumen.ingresosRecibidosBruto,
            boletasEmitidas: resumen.boletasEmitidasPeriodoCount,
            totalPagosPeriodo: resumen.pagosPeriodo.count,
            tituloPromedio: "Promedio por sesión realizada",
            valorPromedio: resumen.promedioPorSesionRealizada ?? 0,
            evolucion: evolucion,
            pendientes: entriesPend,
            montoPendienteRealizadas: resumen.montoPorCobrarGlobal,
            montoPendienteAgendadas: resumen.montoIngresosPrevistosPeriodo,
            sesionesPresenciales: resumen.realizadasPresencialesPeriodo,
            sesionesOnline: resumen.realizadasOnlinePeriodo,
            pagosPeriodo: resumen.pagosPeriodo,
            pacientes: pacientes,
            sesionesRealizadas: resumen.realizadasPeriodo.count,
            horasRealizadas: a.horasRealizadas,
            horasDisponibles: a.horasDisponiblesPeriodoTotal,
            ocupacionPct: a.ocupacionEfectivaPct,
            sesionesCanceladas: resumen.canceladasPeriodoCount + resumen.inasistenciasPeriodoCount,
            tasaCancelacionPct: a.tasaCancelacionPct,
            promedioBrutoPorSesion: resumen.promedioPorSesionRealizada ?? 0
        )
    }
}

private struct ModalCapacidadHorariaCompactoView: View {
    @Binding var metaHorasSemanales: Double
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Horas semanales disponibles") {
                    Stepper(value: $metaHorasSemanales, in: 1...80, step: 1) {
                        Text("\(Int(metaHorasSemanales)) horas por semana")
                            .font(.headline.monospacedDigit())
                    }
                    Text("Si tienes tu horario semanal configurado en Mi consulta › Agenda online, Sincronía usará ese horario real automáticamente.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Capacidad semanal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Listo") { dismiss() }
                }
            }
        }
    }
}
