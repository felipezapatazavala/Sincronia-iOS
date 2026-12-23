import SwiftUI
import SwiftData
import Charts
import UIKit

// MARK: - Helper Compartido para Campos en Pesos (Formato Único + Cursor Preservado §4.2)

struct CampoPesosChileno: View {
    let titulo: String
    @Binding var monto: Int
    var estaVacio: Binding<Bool>? = nil
    var placeholder: String = "$35.000"
    var alEditarManualmente: (() -> Void)? = nil

    @State private var vacioInterno = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(titulo)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            CampoPesosUITextFieldRepresentable(
                monto: $monto,
                estaVacio: Binding(
                    get: { estaVacio?.wrappedValue ?? vacioInterno },
                    set: { nuevo in
                        vacioInterno = nuevo
                        estaVacio?.wrappedValue = nuevo
                    }
                ),
                placeholder: placeholder,
                alEditarManualmente: alEditarManualmente
            )
            .frame(minHeight: 30)
            .accessibilityLabel(titulo)
        }
        .padding(.vertical, 2)
    }
}

private struct CampoPesosUITextFieldRepresentable: UIViewRepresentable {
    @Binding var monto: Int
    @Binding var estaVacio: Bool
    let placeholder: String
    var alEditarManualmente: (() -> Void)? = nil

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> UITextField {
        let tf = UITextField()
        tf.keyboardType = .numberPad
        tf.borderStyle = .none
        tf.placeholder = placeholder
        let baseFont = UIFont.preferredFont(forTextStyle: .body)
        tf.font = UIFont.monospacedDigitSystemFont(ofSize: baseFont.pointSize, weight: .semibold)
        tf.adjustsFontForContentSizeCategory = true
        tf.delegate = context.coordinator
        tf.clearButtonMode = .never
        tf.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        tf.text = estaVacio ? "" : SincroniaFormato.pesos(monto)
        context.coordinator.ultimoMontoSincronizado = monto
        context.coordinator.ultimoVacioSincronizado = estaVacio
        return tf
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        context.coordinator.parent = self
        if !uiView.isFirstResponder {
            let esperado = estaVacio ? "" : SincroniaFormato.pesos(monto)
            if uiView.text != esperado {
                uiView.text = esperado
            }
            context.coordinator.ultimoMontoSincronizado = monto
            context.coordinator.ultimoVacioSincronizado = estaVacio
        } else if context.coordinator.ultimoMontoSincronizado != monto || context.coordinator.ultimoVacioSincronizado != estaVacio {
            let esperado = estaVacio ? "" : SincroniaFormato.pesos(monto)
            if uiView.text != esperado {
                uiView.text = esperado
            }
            context.coordinator.ultimoMontoSincronizado = monto
            context.coordinator.ultimoVacioSincronizado = estaVacio
        }
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: CampoPesosUITextFieldRepresentable
        var ultimoMontoSincronizado: Int = 0
        var ultimoVacioSincronizado: Bool = false

        init(_ parent: CampoPesosUITextFieldRepresentable) {
            self.parent = parent
        }

        func textField(
            _ textField: UITextField,
            shouldChangeCharactersIn range: NSRange,
            replacementString string: String
        ) -> Bool {
            let actual = textField.text ?? ""
            let res = SincroniaFormato.procesarEdicionPesos(
                textoActual: actual,
                rango: range,
                reemplazo: string
            )
            textField.text = res.textoFormateado
            ultimoMontoSincronizado = res.valor
            ultimoVacioSincronizado = res.estaVacio
            if let pos = textField.position(from: textField.beginningOfDocument, offset: res.indiceCursorUTF16) {
                textField.selectedTextRange = textField.textRange(from: pos, to: pos)
            }
            DispatchQueue.main.async {
                self.parent.estaVacio = res.estaVacio
                self.parent.monto = res.valor
                self.parent.alEditarManualmente?()
            }
            return false
        }
    }
}

// MARK: - Vista Principal de Finanzas (§8)

struct PagosView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @ObservedObject private var router = SincroniaNavegacionRouter.shared
    @ObservedObject private var storeManager = SincroniaStoreManager.shared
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
    @State private var pagoPendienteReabrirRevision: Pago? = nil
    @State private var pacienteParaCompletarDatos: Paciente? = nil
    @State private var focoPacienteCompletar: CampoFocoFormularioPaciente? = nil
    @State private var pacienteParaVer: Paciente? = nil
    @State private var mostrarPerfilSIISheet = false
    @State private var mostrarRegularizarPasadas = false
    @State private var mostrarPagosRecibidos = false
    @State private var mostrarGlosasBoleta = false
    @State private var mostrarPaywall = false
    @State private var gruposPorCobrarExpandidos: Set<UUID> = []
    @State private var toastPorCobrar: String? = nil
    @State private var citaParaVerDetalle: Cita? = nil
    @State private var grupoAnticipoParaDetalle: GrupoAnticipoCita? = nil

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
    @State private var mostrarAbonosParciales = false
    @State private var mostrarSinSesionAsociada = false
    @State private var mostrarCanceladasSinBoleta = false
    @State private var yaInicializoAnticipos = false

    struct GrupoAnticipoCita: Identifiable {
        let id: UUID
        let cita: Cita?
        let paciente: Paciente?
        let nombrePaciente: String
        let fechaSesion: Date
        let pagos: [Pago]
        var totalMonto: Int { pagos.reduce(0) { $0 + max(0, $1.monto) } }
    }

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
            modoDemo: false,
            ahora: ahora
        )
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if router.retornoDesdeInicio {
                    HStack {
                        Button {
                            router.volverAInicioSiCorresponde()
                        } label: {
                            Label("Volver a Inicio", systemImage: "chevron.left")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(TemaSalud.primario.opacity(0.12))
                                .foregroundStyle(TemaSalud.primario)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                }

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
            }
            .sheet(isPresented: $mostrarNuevoPago) {
                FormularioPagoView(alFinalizarConMensaje: { msg in
                    mostrarToastBreve(msg)
                })
            }
            .sheet(item: $citaParaCobrar) { cita in
                FormularioPagoView(citaPreseleccionada: cita, alFinalizarConMensaje: { msg in
                    mostrarToastBreve(msg)
                })
            }
            .sheet(item: $pagoParaDetalle) { pago in
                DetallePagoView(pago: pago)
            }
            .sheet(item: $pacienteParaVer) { pac in
                DetallePacienteView(paciente: pac)
            }
            .sheet(item: $citaParaVerDetalle) { cita in
                DetalleCitaView(cita: cita)
            }
            .sheet(item: $grupoAnticipoParaDetalle) { grupo in
                DetalleAnticipoAgrupadoSheet(
                    grupo: grupo,
                    alVerSesion: { cita in
                        grupoAnticipoParaDetalle = nil
                        SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                            citaParaVerDetalle = cita
                        }
                    },
                    alVerPago: { pago in
                        grupoAnticipoParaDetalle = nil
                        SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                            pagoParaDetalle = pago
                        }
                    },
                    alRevisarBoleta: { pago in
                        grupoAnticipoParaDetalle = nil
                        SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                            pagoParaRevisionBoleta = pago
                        }
                    }
                )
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
                        pagoPendienteReabrirRevision = pago
                        focoPacienteCompletar = (ConfiguracionSIIEvaluacion.actualDesdePerfil().validarParaPaciente(pac)?.soloFaltaRutReceptor == true) ? .rutReceptor : .nombreReceptor
                        pacienteParaCompletarDatos = pac
                    },
                    alCompletarPerfilSII: {
                        pagoPendienteReabrirRevision = pago
                        mostrarPerfilSIISheet = true
                    }
                )
            }
            .sheet(item: $pacienteParaCompletarDatos) { pac in
                FormularioPacienteView(
                    pacienteAEditar: pac,
                    focoInicial: focoPacienteCompletar,
                    alGuardar: { _ in
                    focoPacienteCompletar = nil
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
                // Abrir el menú del sistema para compartir no acredita entrega al destinatario.
                ShareSheetModal(items: [item.url])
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
            .onAppear {
                aplicarNavegacionBoletasPendientesEnvio()
                aplicarNavegacionFiltroPeriodoBoletas()
            }
            .onChange(of: router.boletasIrAEmitidasSinEnviar) { _, _ in
                aplicarNavegacionBoletasPendientesEnvio()
            }
            .onChange(of: router.filtroPeriodoBoletas?.titulo) { _, _ in
                aplicarNavegacionFiltroPeriodoBoletas()
            }
            .onChange(of: router.irABoletasPorEmitirNonce) { _, _ in
                filtroBoletas = .porEmitir
                busquedaBoletas = ""
            }
        }
    }

    private func mostrarToastBreve(_ texto: String) {
        withAnimation(.snappy(duration: 0.2)) {
            toastPorCobrar = texto
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) {
            withAnimation(.snappy(duration: 0.2)) {
                if toastPorCobrar == texto {
                    toastPorCobrar = nil
                }
            }
        }
    }

    private func aplicarNavegacionFiltroPeriodoBoletas() {
        guard router.filtroPeriodoBoletas != nil else { return }
        filtroBoletas = .porEmitir
        busquedaBoletas = ""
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
                                .background(activo ? TemaSalud.primarioFondo : TemaSalud.tarjeta)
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
                if let toast = toastPorCobrar {
                    SincroniaSeccionCard {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(TemaSalud.exito)
                            Text(toast)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.primary)
                            Spacer()
                        }
                    }
                }

                // Tarjeta resumen limpia e inequívoca (cuando está vacío no duplica bloque abajo)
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
                                gruposPorCobrar.isEmpty
                                    ? "Estás al día"
                                    : "\(SincroniaFormato.plural(resumen.itemsPorCobrarGlobal.count, "sesión pendiente", "sesiones pendientes")) · Todas las fechas"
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
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(TemaSalud.primario)

                        Button {
                            mostrarPagosRecibidos = true
                        } label: {
                            Label("Pagos recibidos", systemImage: "list.bullet.rectangle")
                                .font(.subheadline.weight(.medium))
                                .frame(maxWidth: .infinity, minHeight: 44)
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

                ForEach(gruposPorCobrar) { grupo in
                    tarjetaGrupoPorCobrar(grupo)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
    }

    @ViewBuilder
    private func tarjetaGrupoPorCobrar(_ grupo: GrupoCobroPaciente) -> some View {
        let desambiguador = grupo.paciente.flatMap { SincroniaPacientesDominio.desambiguadorSiHomomino($0, en: pacientes) }
        let expandido = Binding<Bool>(
            get: { gruposPorCobrarExpandidos.contains(grupo.id) },
            set: { nuevo in
                if nuevo {
                    gruposPorCobrarExpandidos.insert(grupo.id)
                } else {
                    gruposPorCobrarExpandidos.remove(grupo.id)
                }
            }
        )

        return SincroniaSeccionCard {
            DisclosureGroup(isExpanded: expandido) {
                VStack(alignment: .leading, spacing: 10) {
                    Divider()

                    if let desambiguador {
                        Text(desambiguador)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if let pac = grupo.paciente {
                        HStack {
                            if !pac.esActivo {
                                SincroniaPillBadge(texto: "Inactiva", color: .secondary)
                            }
                            Spacer()
                            Button("Ver ficha de paciente") {
                                pacienteParaVer = pac
                            }
                            .font(.caption.weight(.semibold))
                        }
                    } else {
                        Text("Esta ficha fue eliminada del directorio; se conservan los saldos históricos.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    ForEach(grupo.items) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(alignment: .center, spacing: 10) {
                                Text("\(SincroniaFormato.fechaCompacta(item.cita.fecha)) · \(SincroniaFormato.hora(item.cita.fecha))")
                                    .font(.subheadline.weight(.medium))

                                Spacer(minLength: 6)

                                Text("\(SincroniaFormato.pesos(item.montoPendiente)) por cobrar")
                                    .font(.subheadline.weight(.bold).monospacedDigit())
                                    .foregroundStyle(.primary)
                            }

                            if item.esSaldoParcial && item.totalPagado > 0 {
                                Text("Abonado \(SincroniaFormato.pesos(item.totalPagado)) de \(SincroniaFormato.pesos(item.totalPagado + item.montoPendiente))")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }

                            Button {
                                citaParaCobrar = item.cita
                            } label: {
                                Text("Registrar pago")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(TemaSalud.primario)
                            .padding(.top, 2)
                        }
                        .padding(.vertical, 3)
                    }

                    Button {
                        contextoCobroPreview = ContextoEnvioCobro(
                            paciente: grupo.paciente,
                            nombreFallback: grupo.nombrePaciente,
                            items: grupo.items,
                            totalPendiente: grupo.totalPendiente
                        )
                    } label: {
                        Label("Solicitar pago", systemImage: "paperplane")
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                    .tint(TemaSalud.indigo)
                }
                .padding(.top, 4)
            } label: {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(grupo.nombrePaciente)
                                .font(.headline)
                                .foregroundStyle(.primary)
                            if grupo.paciente?.esActivo == false {
                                SincroniaPillBadge(texto: "Inactiva", color: .secondary)
                            }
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
            }
        }
    }

    // MARK: 8.3 Boletas

    private var todosSinBoletaEnPeriodoActivo: [ItemBoletaPendiente] {
        guard let fp = router.filtroPeriodoBoletas else { return [] }
        let mapaPac = Dictionary(pacientes.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let mapaCitas = Dictionary(citas.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let evalSII = ConfiguracionSIIEvaluacion.actualDesdePerfil()
        return pagos
            .filter { !$0.boletaEmitida && $0.fecha >= fp.inicio && $0.fecha < fp.finExclusivo }
            .sorted { $0.fecha > $1.fecha }
            .map { pago in
                let pac = mapaPac[pago.pacienteID]
                let cita = pago.citaID.flatMap { mapaCitas[$0] }
                let falt = evalSII.validarParaPaciente(pac, modoDemo: false)
                return ItemBoletaPendiente(
                    pago: pago,
                    cita: cita,
                    paciente: pac,
                    categoria: .listaParaEmitir,
                    faltantes: falt
                )
            }
    }

    private var vistaBoletas: some View {
        let totalPorEmitirGlobal = resumen.boletasListasParaEmitir.count
            + resumen.pagosAnticipadosEnEsperaBoleta.count
            + resumen.pagosAbonoParcialEnEsperaBoleta.count
            + resumen.pagosSinCitaSinBoleta.count
            + resumen.pagosCanceladasSinBoleta.count
        let countPorEmitirPildora = router.filtroPeriodoBoletas != nil
            ? todosSinBoletaEnPeriodoActivo.count
            : resumen.boletasListasParaEmitir.count

        return ScrollView {
            VStack(spacing: 14) {
                if let fp = router.filtroPeriodoBoletas {
                    SincroniaSeccionCard {
                        HStack(alignment: .center, spacing: 8) {
                            Image(systemName: "line.3.horizontal.decrease.circle.fill")
                                .foregroundStyle(TemaSalud.primario)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Pagos sin boleta · \(fp.titulo)")
                                    .font(.subheadline.weight(.semibold))
                                Text("Mostrando \(todosSinBoletaEnPeriodoActivo.count) de \(totalPorEmitirGlobal) pagos sin boleta")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        HStack(spacing: 10) {
                            Button("Ver todas las fechas") {
                                router.filtroPeriodoBoletas = nil
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)

                            if router.retornoDesdeEstadisticasEnBoletas {
                                Button("Volver a Estadísticas") {
                                    router.volverAEstadisticasDesdeBoletas()
                                }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)
                                .tint(TemaSalud.primario)
                            }
                        }
                    }
                }

                HStack(spacing: 8) {
                    ForEach(FiltroBoletas.allCases) { opcion in
                        let cantidad = opcion == .porEmitir
                            ? countPorEmitirPildora
                            : resumen.boletasEmitidas.count
                        let activo = filtroBoletas == opcion
                        Button {
                            withAnimation(.snappy(duration: 0.2)) {
                                filtroBoletas = opcion
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Text(opcion.rawValue)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                                Text("\(cantidad)")
                                    .font(.caption.bold().monospacedDigit())
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(activo ? Color.white.opacity(0.24) : Color.secondary.opacity(0.14))
                                    .clipShape(Capsule())
                            }
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(activo ? TemaSalud.primarioFondo : TemaSalud.tarjeta)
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
        if router.filtroPeriodoBoletas != nil {
            let itemsPeriodo = todosSinBoletaEnPeriodoActivo
            if itemsPeriodo.isEmpty {
                SincroniaSeccionCard {
                    VStack(spacing: 10) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 36))
                            .foregroundStyle(TemaSalud.exito)
                        Text("Todos los pagos de este período tienen boleta")
                            .font(.headline)
                            .multilineTextAlignment(.center)
                        Button("Ver todas las fechas") {
                            router.filtroPeriodoBoletas = nil
                        }
                        .buttonStyle(.bordered)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                }
            } else {
                ForEach(itemsPeriodo) { item in
                    tarjetaBoletaPorEmitir(item)
                }
            }
        } else {
            let readyItems = resumen.boletasListasParaEmitir
            let anticipados = resumen.pagosAnticipadosEnEsperaBoleta
            let abonosParciales = resumen.pagosAbonoParcialEnEsperaBoleta
            let sinSesion = resumen.pagosSinCitaSinBoleta
            let canceladas = resumen.pagosCanceladasSinBoleta

            // Agrupar anticipos por citaID y ordenar por próxima fecha de sesión ascendente (§06)
            let mapaGruposAnticipos: [UUID: [ItemBoletaPendiente]] = Dictionary(grouping: anticipados) {
                $0.cita?.id ?? $0.pago.citaID ?? $0.pago.id
            }
            let gruposAnticipos: [GrupoAnticipoCita] = mapaGruposAnticipos.map { key, items in
                let ordenadosPorPago = items.sorted { $0.pago.fecha < $1.pago.fecha }
                let cita = ordenadosPorPago.compactMap(\.cita).first
                let pac = ordenadosPorPago.compactMap(\.paciente).first
                let nombre = pac?.nombre ?? ordenadosPorPago.first?.pago.nombrePaciente ?? "Paciente"
                let fechaSes = cita?.fecha ?? ordenadosPorPago.first?.pago.fecha ?? Date()
                return GrupoAnticipoCita(
                    id: key,
                    cita: cita,
                    paciente: pac,
                    nombrePaciente: nombre,
                    fechaSesion: fechaSes,
                    pagos: ordenadosPorPago.map(\.pago)
                )
            }.sorted { $0.fechaSesion < $1.fechaSesion }
            let totalAnticiposMonto = gruposAnticipos.reduce(0) { $0 + $1.totalMonto }

            if readyItems.isEmpty && anticipados.isEmpty && abonosParciales.isEmpty && sinSesion.isEmpty && canceladas.isEmpty {
                SincroniaSeccionCard {
                    VStack(spacing: 10) {
                        Image(systemName: "doc.badge.checkmark")
                            .font(.system(size: 38))
                            .foregroundStyle(TemaSalud.exito)
                        Text("No hay boletas pendientes")
                            .font(.headline)
                        Text("Cuando registres pagos aparecerán aquí listos para revisar y emitir.")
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
                        Text("No hay boletas pendientes de sesiones realizadas")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    ForEach(readyItems) { item in
                        tarjetaBoletaPorEmitir(item)
                    }
                }

                if !abonosParciales.isEmpty {
                    DisclosureGroup(
                        isExpanded: $mostrarAbonosParciales,
                        content: {
                            VStack(spacing: 0) {
                                Text("Abonos parciales. Al completar el saldo total se habilita la boleta de la sesión realizada.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 6)

                                ForEach(Array(abonosParciales.enumerated()), id: \.element.id) { idx, item in
                                    filaPagoEnEsperaBoleta(item, modo: .abonoParcial)
                                    if idx < abonosParciales.count - 1 {
                                        Divider()
                                    }
                                }
                            }
                        },
                        label: {
                            HStack {
                                Image(systemName: "percent")
                                    .foregroundStyle(TemaSalud.advertencia)
                                Text("Abonos con saldo pendiente (\(abonosParciales.count))")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                            }
                        }
                    )
                    .padding(14)
                    .background(TemaSalud.tarjeta)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }

                if !gruposAnticipos.isEmpty {
                    DisclosureGroup(
                        isExpanded: $mostrarEsperaAnticipados,
                        content: {
                            VStack(spacing: 0) {
                                ForEach(Array(gruposAnticipos.enumerated()), id: \.element.id) { idx, grupo in
                                    Button {
                                        if grupo.pagos.count == 1, let unicoPago = grupo.pagos.first {
                                            pagoParaDetalle = unicoPago
                                        } else {
                                            grupoAnticipoParaDetalle = grupo
                                        }
                                    } label: {
                                        let subBase = "Sesión del \(SincroniaFormato.fechaCompacta(grupo.fechaSesion)) · \(SincroniaFormato.hora(grupo.fechaSesion))"
                                        let textoSub = grupo.pagos.count > 1 ? "\(subBase) · \(grupo.pagos.count) pagos" : subBase
                                        Group {
                                            if dynamicTypeSize.isAccessibilitySize {
                                                VStack(alignment: .leading, spacing: 4) {
                                                    Text(grupo.nombrePaciente)
                                                        .font(.subheadline.weight(.semibold))
                                                        .foregroundStyle(.primary)
                                                        .multilineTextAlignment(.leading)
                                                    Text(textoSub)
                                                        .font(.subheadline)
                                                        .foregroundStyle(.secondary)
                                                        .multilineTextAlignment(.leading)
                                                    HStack {
                                                        Text(SincroniaFormato.pesos(grupo.totalMonto))
                                                            .font(.subheadline.bold().monospacedDigit())
                                                            .foregroundStyle(.primary)
                                                            .lineLimit(1)
                                                        Spacer(minLength: 4)
                                                        Image(systemName: "chevron.right")
                                                            .font(.caption.weight(.semibold))
                                                            .foregroundStyle(.tertiary)
                                                    }
                                                }
                                            } else {
                                                HStack(alignment: .center, spacing: 10) {
                                                    VStack(alignment: .leading, spacing: 2) {
                                                        Text(grupo.nombrePaciente)
                                                            .font(.subheadline.weight(.semibold))
                                                            .foregroundStyle(.primary)
                                                            .lineLimit(2)
                                                            .multilineTextAlignment(.leading)

                                                        Text(textoSub)
                                                            .font(.subheadline)
                                                            .foregroundStyle(.secondary)
                                                            .multilineTextAlignment(.leading)
                                                    }
                                                    Spacer(minLength: 8)
                                                    Text(SincroniaFormato.pesos(grupo.totalMonto))
                                                        .font(.subheadline.bold().monospacedDigit())
                                                        .foregroundStyle(.primary)
                                                        .lineLimit(1)
                                                        .fixedSize(horizontal: true, vertical: false)
                                                    Image(systemName: "chevron.right")
                                                        .font(.caption.weight(.semibold))
                                                        .foregroundStyle(.tertiary)
                                                }
                                            }
                                        }
                                        .padding(.vertical, 10)
                                        .frame(minHeight: 44)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)

                                    if idx < gruposAnticipos.count - 1 {
                                        Divider()
                                    }
                                }
                            }
                            .padding(.top, 4)
                        },
                        label: {
                            if dynamicTypeSize.isAccessibilitySize {
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Image(systemName: "calendar.badge.clock")
                                            .foregroundStyle(TemaSalud.primario)
                                        Text("Anticipos de próximas sesiones (\(gruposAnticipos.count))")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.primary)
                                            .multilineTextAlignment(.leading)
                                    }
                                    Text("\(SincroniaFormato.pesos(totalAnticiposMonto)) recibidos")
                                        .font(.caption.weight(.semibold).monospacedDigit())
                                        .foregroundStyle(.secondary)
                                        .multilineTextAlignment(.leading)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            } else {
                                HStack(spacing: 6) {
                                    Image(systemName: "calendar.badge.clock")
                                        .foregroundStyle(TemaSalud.primario)
                                    Text("Anticipos de próximas sesiones (\(gruposAnticipos.count))")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                        .multilineTextAlignment(.leading)
                                    Spacer(minLength: 6)
                                    Text("\(SincroniaFormato.pesos(totalAnticiposMonto)) recibidos")
                                        .font(.caption.weight(.semibold).monospacedDigit())
                                        .foregroundStyle(.secondary)
                                        .multilineTextAlignment(.trailing)
                                }
                            }
                        }
                    )
                    .padding(14)
                    .background(TemaSalud.tarjeta)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .onAppear {
                        if !yaInicializoAnticipos {
                            yaInicializoAnticipos = true
                            #if DEBUG
                            if readyItems.isEmpty || ProcessInfo.processInfo.arguments.contains("--demo-anticipos") {
                                mostrarEsperaAnticipados = true
                            }
                            #else
                            if readyItems.isEmpty {
                                mostrarEsperaAnticipados = true
                            }
                            #endif
                        }
                    }
                }

                if !sinSesion.isEmpty {
                    DisclosureGroup(
                        isExpanded: $mostrarSinSesionAsociada,
                        content: {
                            VStack(spacing: 0) {
                                Text("Pagos sin sesión asociada. Toca uno para vincularlo a una sesión o revisar su boleta.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 6)

                                ForEach(Array(sinSesion.enumerated()), id: \.element.id) { idx, item in
                                    filaPagoEnEsperaBoleta(item, modo: .sinSesion)
                                    if idx < sinSesion.count - 1 {
                                        Divider()
                                    }
                                }
                            }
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

                if !canceladas.isEmpty {
                    DisclosureGroup(
                        isExpanded: $mostrarCanceladasSinBoleta,
                        content: {
                            VStack(spacing: 0) {
                                Text("Pagos registrados en sesiones canceladas o sin cobro.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 6)

                                ForEach(Array(canceladas.enumerated()), id: \.element.id) { idx, item in
                                    filaPagoEnEsperaBoleta(item, modo: .sinSesion)
                                    if idx < canceladas.count - 1 {
                                        Divider()
                                    }
                                }
                            }
                        },
                        label: {
                            HStack {
                                Image(systemName: "xmark.circle")
                                    .foregroundStyle(.secondary)
                                Text("Sesiones canceladas con pago (\(canceladas.count))")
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
        }
    }

    @ViewBuilder
    private func tarjetaBoletaPorEmitir(_ item: ItemBoletaPendiente) -> some View {
        let pac = item.paciente
        let nombreDisplay = pac?.nombre ?? item.pago.nombrePaciente
        let receptor = pac?.receptorFiscal
        let faltantes = item.faltantes

        SincroniaSeccionCard {
            Button {
                pagoParaDetalle = item.pago
            } label: {
                Group {
                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 6) {
                                Text(nombreDisplay)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                    .multilineTextAlignment(.leading)
                                if pac?.esActivo == false {
                                    SincroniaPillBadge(texto: "Inactiva", color: .secondary)
                                }
                            }
                            Text(SincroniaFormato.pesos(item.pago.monto))
                                .font(.title3.bold().monospacedDigit())
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                            if let rec = receptor, rec.esApoderado, !rec.nombre.isEmpty {
                                Text("Receptor: \(rec.nombre)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Text("\(SincroniaFormato.fechaCompacta(item.cita?.fecha ?? item.pago.fecha)) · \(item.pago.medio)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        HStack(alignment: .top, spacing: 10) {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    Text(nombreDisplay)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                        .multilineTextAlignment(.leading)
                                    if pac?.esActivo == false {
                                        SincroniaPillBadge(texto: "Inactiva", color: .secondary)
                                    }
                                }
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

                            Text(SincroniaFormato.pesos(item.pago.monto))
                                .font(.title3.bold().monospacedDigit())
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if let pac {
                Button("Ver ficha de paciente") {
                    pacienteParaVer = pac
                }
                .font(.caption.weight(.semibold))
            } else {
                Text("Ficha de paciente no disponible; se conserva el detalle del pago.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let falt = faltantes {
                Text(falt.resumenLegible)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(TemaSalud.advertencia)

                if falt.necesitaDatosEnPerfil {
                    Button {
                        pagoPendienteReabrirRevision = item.pago
                        mostrarPerfilSIISheet = true
                    } label: {
                        Label(falt.tituloAccionCorta, systemImage: "exclamationmark.circle")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(TemaSalud.advertencia)
                } else if let pac {
                    Button {
                        pagoPendienteReabrirRevision = item.pago
                        focoPacienteCompletar = falt.soloFaltaRutReceptor ? .rutReceptor : .nombreReceptor
                        pacienteParaCompletarDatos = pac
                    } label: {
                        Label(falt.tituloAccionCorta, systemImage: "exclamationmark.circle")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(TemaSalud.advertencia)
                }
            } else {
                Button {
                    if storeManager.planEfectivo.esProInterfaz {
                        pagoParaRevisionBoleta = item.pago
                    } else {
                        mostrarPaywall = true
                    }
                } label: {
                    Label("Revisar boleta", systemImage: "doc.text.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(TemaSalud.primario)
            }
        }
    }

    private enum ModoPagoEnEspera {
        case anticipado
        case abonoParcial
        case sinSesion
    }

    @ViewBuilder
    private func filaPagoEnEsperaBoleta(_ item: ItemBoletaPendiente, modo: ModoPagoEnEspera) -> some View {
        HStack(alignment: .center, spacing: 10) {
            Button {
                pagoParaDetalle = item.pago
            } label: {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(item.paciente?.nombre ?? item.pago.nombrePaciente)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                                .lineLimit(2)
                            if item.paciente?.esActivo == false {
                                SincroniaPillBadge(texto: "Inactiva", color: .secondary)
                            }
                        }
                        Text("\(SincroniaFormato.fechaCompacta(item.cita?.fecha ?? item.pago.fecha)) · \(item.pago.medio)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 6)
                    Text(SincroniaFormato.pesos(item.pago.monto))
                        .font(.subheadline.bold().monospacedDigit())
                        .foregroundStyle(.primary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            switch modo {
            case .anticipado:
                Button("Revisar boleta") {
                    pagoParaRevisionBoleta = item.pago
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            case .abonoParcial:
                if let c = item.cita {
                    Button("Registrar saldo") {
                        citaParaCobrar = c
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            case .sinSesion:
                Button("Revisar boleta") {
                    pagoParaRevisionBoleta = item.pago
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(.vertical, 10)
        .frame(minHeight: 44)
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
        let hayFiltroEmitidasActivo = filtroEmitidas != .todas || !busquedaBoletas.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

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
                            .padding(.vertical, 8)
                            .frame(minHeight: 38)
                            .background(activo ? TemaSalud.primarioFondo : TemaSalud.tarjeta)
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

        if hayFiltroEmitidasActivo && !baseEmitidas.isEmpty {
            HStack {
                Text("Mostrando \(filtradas.count) de \(baseEmitidas.count)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Quitar filtros") {
                    filtroEmitidas = .todas
                    busquedaBoletas = ""
                }
                .font(.caption.weight(.semibold))
            }
            .padding(.horizontal, 4)
        }

        if filtradas.isEmpty {
            SincroniaSeccionCard {
                VStack(spacing: 8) {
                    Text(baseEmitidas.isEmpty ? "Aún no tienes boletas emitidas" : "No hay boletas con ese filtro")
                        .font(.subheadline.weight(.semibold))
                    if !baseEmitidas.isEmpty {
                        Button("Quitar filtros") {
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
        let folioTxt = pago.folioBoleta.map { "N° \(String($0))" } ?? "Emitida"
        let estadoBadge = pago.documentoEnviado ? "Enviada" : "Emitida · Envío pendiente"
        let accionesLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 8))
            : AnyLayout(HStackLayout(spacing: 10))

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

                        HStack(spacing: 6) {
                            Text(nombreDisplay)
                                .font(.headline)
                                .foregroundStyle(.primary)
                            if pac?.esActivo == false {
                                SincroniaPillBadge(texto: "Inactiva", color: .secondary)
                            }
                        }

                        if pago.documentoEnviado && !pago.documentoEnviadoCanal.isEmpty {
                            Text("Canal: \(pago.documentoEnviadoCanal)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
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

            accionesLayout {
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
                    Label("Ver boleta", systemImage: "doc.richtext")
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)

                Button {
                    contextoEnvioBoleta = pago
                } label: {
                    Label("Compartir boleta", systemImage: "square.and.arrow.up")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(pago.documentoEnviado ? TemaSalud.exito : TemaSalud.primario)
            }
        }
    }
}

// MARK: - Modal de Revisión Previa y Emisión Oficial SII (§8.3)

private enum ModalRevisionBoleta: Identifiable {
    case asistido(DatosEmisionSIILocal)
    case paywall

    var id: String {
        switch self {
        case .asistido(let datos): return "asistido-\(datos.id.uuidString)"
        case .paywall: return "paywall"
        }
    }
}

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

    @ObservedObject private var storeManager = SincroniaStoreManager.shared

    @State private var glosaEditada: String = ""
    @State private var enviarPorCorreo = false
    @State private var emitiendo = false
    @State private var falloEmision: SincroniaBHEService.ClasificacionErrorEmision? = nil
    @State private var pendienteVerificacion: SincroniaBHEService.EmisionPendienteRegistro? = nil
    @State private var modalActivo: ModalRevisionBoleta? = nil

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

    private var tasaRetencionActualBps: Int {
        (regimen == .emisor || regimen == .receptor)
            ? CalculadoraHonorarios.tasaRetencionBasisPoints(para: Date())
            : 0
    }

    private var desglose: (bruto: Int, retencion: Int, liquido: Int, neto: Int, iva: Int) {
        CalculadoraHonorarios.calcularDesglose(
            desdeBruto: max(0, pago.monto),
            tipoDocumento: regimen.tipoDocumentoAPI,
            tipoRetencion: regimen.tipoRetencionAPI,
            fecha: Date(),
            tasaBasisPointsExplicitos: tasaRetencionActualBps
        )
    }

    private var etiquetaImpuestoRevision: String {
        let tasaTxt = tasaRetencionActualBps > 0
            ? " (\(CalculadoraHonorarios.formatearTasaPorcentaje(tasaRetencionActualBps)))"
            : ""
        switch regimen {
        case .receptor:
            return "Retención estimada\(tasaTxt)"
        case .emisor:
            return "Pago provisional estimado\(tasaTxt)"
        case .sinRetencion, .eboletaExenta, .eboletaAfecta:
            return "Retención SII"
        }
    }

    private var faltantes: FaltantesDatosBoleta? {
        ConfiguracionSIIEvaluacion.actualDesdePerfil().validarParaPaciente(
            paciente,
            modoDemo: false
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                if let fallo = falloEmision {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Label(
                                fallo.titulo,
                                systemImage: fallo.requierePro
                                    ? "crown.fill"
                                    : (fallo.esPorVerificar ? "clock.badge.exclamationmark" : "exclamationmark.triangle.fill")
                            )
                            .font(.subheadline.bold())
                            .foregroundStyle(
                                fallo.requierePro
                                    ? TemaSalud.primario
                                    : (fallo.esPorVerificar ? TemaSalud.advertencia : TemaSalud.alerta)
                            )
                            Text(fallo.mensaje)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if let detalle = fallo.detalleTecnico, !detalle.isEmpty {
                                Text(detalle)
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                            if fallo.requierePro {
                                Button {
                                    modalActivo = .paywall
                                } label: {
                                    Label("Ver suscripción", systemImage: "crown")
                                        .font(.subheadline.weight(.semibold))
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(TemaSalud.primario)
                                .padding(.top, 2)
                            }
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
                                Button(falt.tituloAccionCorta) {
                                    dismiss()
                                    SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                        alCompletarPerfilSII()
                                    }
                                }
                            }
                            if falt.necesitaDatosEnPaciente {
                                if let pac = paciente {
                                    Button(falt.soloFaltaRutReceptor ? "Completar RUT" : "Completar datos del receptor") {
                                        dismiss()
                                        SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                            alEditarPaciente(pac)
                                        }
                                    }
                                } else {
                                    Text("La ficha de esta persona ya no existe en el directorio; completa o conserva el detalle disponible antes de emitir.")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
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

                Section("Montos y tratamiento tributario") {
                    LabeledContent("Fecha de atención", value: SincroniaFormato.fechaLarga(fechaServicio, capitalizarInicio: true))
                    LabeledContent("Total boleta (bruto)", value: SincroniaFormato.pesos(desglose.bruto))
                    if regimen == .eboletaAfecta {
                        LabeledContent("Monto neto", value: SincroniaFormato.pesos(desglose.neto))
                        LabeledContent("IVA (19 %)", value: SincroniaFormato.pesos(desglose.iva))
                    } else if regimen == .eboletaExenta {
                        LabeledContent("Tratamiento", value: "Exenta de IVA")
                    } else if desglose.retencion > 0 {
                        LabeledContent(etiquetaImpuestoRevision, value: SincroniaFormato.pesos(desglose.retencion))
                        LabeledContent("Líquido estimado", value: SincroniaFormato.pesos(desglose.liquido))
                    } else {
                        LabeledContent("Retención SII", value: "Sin retención")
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
                        emitirAhora(permitirReintentoSinJob: false)
                    } label: {
                        HStack {
                            Spacer()
                            if emitiendo {
                                ProgressView().padding(.trailing, 6)
                                Text(pendienteVerificacion != nil ? "Verificando estado..." : "Emitiendo ante SII...")
                            } else if pendienteVerificacion != nil {
                                Label("Verificar estado de la boleta", systemImage: "arrow.clockwise.circle.fill")
                            } else {
                                Label("Emitir boleta", systemImage: "checkmark.seal.fill")
                            }
                            Spacer()
                        }
                        .font(.headline)
                        .padding(.vertical, 4)
                    }
                    .disabled(emitiendo || faltantes != nil)

                    if pendienteVerificacion != nil {
                        Button("Confirmé en sii.cl que no se emitió · Reintentar") {
                            emitirAhora(permitirReintentoSinJob: true)
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(TemaSalud.advertencia)
                        .disabled(emitiendo || faltantes != nil)
                    }

                    Button("Emitir en modo asistido (sii.cl)") {
                        abrirModoAsistido()
                    }
                    .disabled(emitiendo || faltantes != nil)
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
                if let pendiente = SincroniaBHEService.shared.emisionPendienteVerificacion(para: pago.id) {
                    pendienteVerificacion = pendiente
                    if falloEmision == nil {
                        falloEmision = SincroniaBHEService.ClasificacionErrorEmision(
                            titulo: "Resultado por confirmar",
                            mensaje: "No pudimos confirmar la emisión. Revisa el estado de la boleta antes de volver a intentarlo.",
                            detalleTecnico: nil,
                            requierePro: false,
                            esPorVerificar: true
                        )
                    }
                }
            }
            .onChange(of: storeManager.esUsuarioPro) { _, esPro in
                if esPro, falloEmision?.requierePro == true {
                    falloEmision = nil
                }
            }
            .sheet(item: $modalActivo) { modal in
                switch modal {
                case .asistido(let datos):
                    EmisionBoletaSIILocalModal(datos: datos) { folioOficial, urlPDFOficial in
                        guard !pago.boletaEmitida else { return }
                        let d = desglose
                        pago.boletaEmitida = true
                        pago.folioBoleta = folioOficial
                        pago.urlPdfBoleta = urlPDFOficial.path
                        pago.montoBruto = d.bruto
                        pago.retencionSII = d.retencion
                        pago.tipoDocumento = regimen.tipoDocumentoAPI
                        pago.tipoRetencion = regimen.tipoRetencionAPI
                        pago.fechaEmisionBoleta = Date()
                        pago.tasaRetencionBasisPoints = tasaRetencionActualBps
                        SincroniaBHEService.shared.limpiarEmisionPendienteVerificacion(para: pago.id)
                        _ = GestorBoletas.registrarEmision()
                        do {
                            try context.save()
                        } catch {
                            try? context.save()
                        }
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
                case .paywall:
                    PantallaPaywallView()
                }
            }
        }
    }

    private func emitirAhora(permitirReintentoSinJob: Bool = false) {
        guard !emitiendo, !pago.boletaEmitida else { return }
        falloEmision = nil
        emitiendo = true

        Task { @MainActor in
            await storeManager.actualizarEntitlements()
            if !storeManager.esUsuarioPro && !GestorBoletas.puedeEmitirBoleta {
                emitiendo = false
                falloEmision = SincroniaBHEService.ClasificacionErrorEmision(
                    titulo: "Suscripción PRO requerida",
                    mensaje: "El pago quedó guardado. Para emitir la boleta necesitas una suscripción activa a Sincronía PRO.",
                    detalleTecnico: nil,
                    requierePro: true,
                    esPorVerificar: false
                )
                return
            }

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
                permitirReintentoSinJob: permitirReintentoSinJob,
                alCompletar: { correoExitoso, estadoCorreo in
                    emitiendo = false
                    pendienteVerificacion = nil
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
                    pendienteVerificacion = SincroniaBHEService.shared.emisionPendienteVerificacion(para: pago.id)
                    falloEmision = SincroniaBHEService.ClasificacionErrorEmision(
                        titulo: "No se pudo emitir la boleta",
                        mensaje: msg,
                        detalleTecnico: nil,
                        requierePro: false,
                        esPorVerificar: false
                    )
                },
                alRequerirPro: {
                    emitiendo = false
                    dismiss()
                    SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                        alRequerirPro()
                    }
                },
                alClasificarFallo: { clasificacion in
                    emitiendo = false
                    pendienteVerificacion = SincroniaBHEService.shared.emisionPendienteVerificacion(para: pago.id)
                    falloEmision = clasificacion
                }
            )
        }
    }

    private func abrirModoAsistido() {
        let glosaFinal = glosaEditada.trimmingCharacters(in: .whitespacesAndNewlines)
        modalActivo = .asistido(DatosEmisionSIILocal(
            rutEmisor: PerfilStorage.rutSII,
            claveTributaria: PerfilStorage.claveTributaria,
            rutReceptor: receptor.rut,
            nombreReceptor: receptor.nombre,
            direccionReceptor: receptor.direccion,
            correoReceptor: receptor.correo,
            glosaPrestacion: glosaFinal.isEmpty ? GlosasBoletaStorage.construirGlosa(modalidad: modalidadTexto, fecha: fechaServicio) : glosaFinal,
            monto: max(1, pago.monto),
            modalidad: modalidadTexto,
            nombrePaciente: paciente?.nombre ?? pago.nombrePaciente,
            tipoDocumentoAPI: regimen.tipoDocumentoAPI,
            tipoRetencionAPI: regimen.tipoRetencionAPI
        ))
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
                    if contexto.items.count > 1 {
                        ForEach(contexto.items.sorted { $0.cita.fecha < $1.cita.fecha }) { item in
                            HStack {
                                Text("\(SincroniaFormato.fechaCompacta(item.cita.fecha)) · \(SincroniaFormato.hora(item.cita.fecha))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text(SincroniaFormato.pesos(item.montoPendiente))
                                    .font(.caption.weight(.semibold).monospacedDigit())
                            }
                        }
                    }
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
            .navigationTitle("Solicitar pago")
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
        let valorUnico = contexto.items.first?.montoPendiente ?? contexto.totalPendiente
        if citasOrdenadas.count == 1, let unica = citasOrdenadas.first {
            mensajeEditable = canal == .whatsapp
                ? PlantillasMensajesStorage.generarCobroWhatsApp(cita: unica, paciente: pac, monto: valorUnico)
                : PlantillasMensajesStorage.generarCobroCorreo(cita: unica, paciente: pac, monto: valorUnico)
        } else {
            let sumaDirecta = contexto.items.reduce(0) { $0 + $1.montoPendiente }
            let detalleCustom = contexto.items.sorted { $0.cita.fecha < $1.cita.fecha }.map { item in
                "• \(SincroniaFormato.fechaCompacta(item.cita.fecha)) (\(SincroniaFormato.hora(item.cita.fecha))): \(SincroniaFormato.pesos(item.montoPendiente))"
            }.joined(separator: "\n")
            let tipo: TipoPlantillaMensaje = (canal == .whatsapp) ? .cobroWhatsApp : .cobroCorreo
            mensajeEditable = PlantillasMensajesStorage.aplicarVariables(
                plantilla: PlantillasMensajesStorage.obtenerTexto(para: tipo),
                paciente: pac.nombre,
                receptor: pac.receptorFiscal.nombre,
                fecha: SincroniaFormato.fechaLarga(citasOrdenadas.first?.fecha ?? Date()),
                monto: SincroniaFormato.pesos(sumaDirecta),
                detalleCobro: "\(SincroniaFormato.plural(contexto.items.count, "sesión pendiente", "sesiones pendientes")):\n\(detalleCustom)"
            )
        }
    }

    private func enviar() {
        if canal == .whatsapp {
            GestorWhatsApp.enviarMensaje(telefono: telefonoDisponible, mensaje: mensajeEditable)
        } else {
            let asunto = "Información de pago"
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
                Section("Boleta N° \(String(pago.folioBoleta ?? 1))") {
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
    var pagosFiltradosExternos: [Pago]? = nil
    var tituloPersonalizado: String? = nil
    let alSeleccionarPago: (Pago) -> Void
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Pago.fecha, order: .reverse) private var pagos: [Pago]
    @State private var busqueda = ""

    private var filtrados: [Pago] {
        let base = pagosFiltradosExternos ?? pagos
        let q = SincroniaFormato.normalizarParaBusqueda(busqueda)
        guard !q.isEmpty else { return base }
        return base.filter { p in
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
                                    Text(pago.boletaEmitida ? (pago.folioBoleta.map { "Boleta N° \(String($0))" } ?? "Emitida") : "Sin boleta")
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
            .navigationTitle(tituloPersonalizado ?? "Pagos recibidos")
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

private enum ModalFormularioPago: Identifiable {
    case nuevoPaciente
    case emitirBoleta(Pago)
    case visorBoleta(VisorBoletaModalItem)
    case completarPaciente(Paciente)
    case perfilSII
    case paywall

    var id: String {
        switch self {
        case .nuevoPaciente: return "nuevoPaciente"
        case .emitirBoleta(let p): return "emitirBoleta-\(p.id.uuidString)"
        case .visorBoleta(let v): return "visorBoleta-\(v.id.uuidString)"
        case .completarPaciente(let p): return "completarPaciente-\(p.id.uuidString)"
        case .perfilSII: return "perfilSII"
        case .paywall: return "paywall"
        }
    }
}

struct FormularioPagoView: View {
    var citaPreseleccionada: Cita? = nil
    var pacientePreseleccionadoID: UUID? = nil
    var alFinalizarConMensaje: ((String) -> Void)? = nil

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Paciente.nombre) private var pacientes: [Paciente]
    @Query(sort: \Cita.fecha, order: .reverse) private var citas: [Cita]
    @Query(sort: \Pago.fecha, order: .reverse) private var pagos: [Pago]

    @State private var pacienteID: UUID? = nil
    @State private var citaSeleccionadaID: UUID? = nil
    @State private var fechaPago: Date = Date()
    @State private var fechaReferencia: Date = Date()
    @State private var yaInicializoFormulario = false
    @State private var monto: Int = 0
    @State private var montoVacio: Bool = false
    @State private var medioPago: String = "Transferencia bancaria"
    @State private var observacion: String = ""
    @State private var cerrarSaldoSiEsMenor = false
    @State private var guardando = false
    @State private var yaFinalizoGuardado = false
    @State private var montoEditadoManualmente = false
    @State private var busquedaPaciente = ""
    @State private var focoPacienteCompletar: CampoFocoFormularioPaciente? = nil
    @State private var errorGuardado: String? = nil

    // Estado post-guardado, navegación interna a selector de sesión y hoja activa única (evita sheets anidados)
    @State private var pagoGuardado: Pago? = nil
    @State private var pagoPendienteReabrirBoleta: Pago? = nil
    @State private var mostrarSelectorSesion = false
    @State private var modalActivo: ModalFormularioPago? = nil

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

    private var deudaPorPacienteID: [UUID: Int] {
        let mapaPac = Dictionary(pacientes.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var res: [UUID: Int] = [:]
        for c in citas where c.habilitaCobroYBoleta {
            let pac = mapaPac[c.pacienteID]
            let s = SincroniaReglasSesion.saldoCita(c, pagosCita: pagosPorCita[c.id] ?? [], paciente: pac)
            if s.saldoPendiente > 0 {
                res[c.pacienteID, default: 0] += s.saldoPendiente
            }
        }
        return res
    }

    private var pacientesSelectorOrdenados: [Paciente] {
        let candidatas = pacientes.filter { pac in
            pac.esActivo || (deudaPorPacienteID[pac.id] ?? 0) > 0
        }
        let filtrados = SincroniaPacientesDominio.filtrarYOrdenar(
            candidatas,
            query: busquedaPaciente,
            filtro: .todos,
            orden: .alfabetico
        )
        return filtrados.sorted { a, b in
            let da = deudaPorPacienteID[a.id] ?? 0
            let db = deudaPorPacienteID[b.id] ?? 0
            if (da > 0) != (db > 0) { return da > 0 }
            if da != db { return da > db }
            return a.nombre.localizedCaseInsensitiveCompare(b.nombre) == .orderedAscending
        }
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
        return citas
            .filter {
                $0.pacienteID == pac.id
                    && SincroniaReglasSesion.esAgendadaVigente($0, ahora: fechaReferencia)
                    && (pagosPorCita[$0.id]?.isEmpty ?? true)
            }
            .sorted { $0.fecha < $1.fecha }
    }

    private var citaElegida: Cita? {
        guard let cid = citaSeleccionadaID else { return nil }
        return citas.first(where: { $0.id == cid })
    }

    private var saldoCalculadoCitaElegida: SaldoCitaCalculado? {
        guard let cita = citaElegida, cita.habilitaCobroYBoleta else { return nil }
        return SincroniaReglasSesion.saldoCita(cita, pagosCita: pagosPorCita[cita.id] ?? [], paciente: pacienteSeleccionado)
    }

    private var saldoEsperadoCitaElegida: Int? {
        saldoCalculadoCitaElegida?.saldoPendiente
    }

    private var debeElegirSesionPendiente: Bool {
        citaPreseleccionada == nil && citasPendientesDePago.count > 1 && citaSeleccionadaID == nil && !permitePagoSinSesion
    }

    private var debeElegirSesionFutura: Bool {
        citaPreseleccionada == nil && citasPendientesDePago.isEmpty && citasFuturasSinPago.count > 1 && citaSeleccionadaID == nil && !permitePagoSinSesion
    }

    private var debeElegirSesion: Bool {
        debeElegirSesionPendiente || debeElegirSesionFutura
    }

    @State private var permitePagoSinSesion = false

    private var seleccionCitaValida: Bool {
        guard let cid = citaSeleccionadaID else { return true }
        return citas.contains(where: { $0.id == cid && $0.pacienteID == pacienteID })
    }

    private var puedeGuardar: Bool {
        pacienteSeleccionado != nil && !montoVacio && monto > 0 && !guardando && !debeElegirSesion && seleccionCitaValida
    }

    var body: some View {
        NavigationStack {
            Group {
                if let pago = pagoGuardado {
                    vistaConfirmacionPostGuardado(pago)
                } else if pacienteSeleccionado == nil && citaPreseleccionada == nil && pacientePreseleccionadoID == nil {
                    selectorPacienteDirecto
                } else {
                    formularioRegistro
                }
            }
            .navigationTitle(pagoGuardado != nil ? "Pago registrado" : (pacienteSeleccionado == nil ? "Seleccionar paciente" : "Registrar pago"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if pagoGuardado == nil && pacienteSeleccionado != nil && citaPreseleccionada == nil && pacientePreseleccionadoID == nil {
                        Button("Pacientes") {
                            pacienteID = nil
                            citaSeleccionadaID = nil
                        }
                    } else {
                        Button(pagoGuardado == nil ? "Cancelar" : "Cerrar") {
                            dismiss()
                        }
                        .disabled(guardando)
                    }
                }
            }
            .onAppear {
                precargarEstadoInicial()
            }
            .navigationDestination(isPresented: $mostrarSelectorSesion) {
                if let pac = pacienteSeleccionado {
                    SelectorSesionPagoSheet(
                        paciente: pac,
                        pendientes: citasPendientesDePago,
                        futuras: citasFuturasSinPago,
                        permiteSinAsociar: permitePagoSinSesion,
                        fechaReferencia: fechaReferencia,
                        usarNavigationStackPropio: false,
                        seleccionID: $citaSeleccionadaID,
                        alElegirSinAsociar: {
                            permitePagoSinSesion = true
                        }
                    )
                }
            }
            .sheet(item: $modalActivo) { modal in
                switch modal {
                case .nuevoPaciente:
                    FormularioPacienteView(alGuardar: { nuevo in
                        pacienteID = nuevo.id
                    })
                case .emitirBoleta(let pago):
                    ModalRevisionEmisionBoletaView(
                        pago: pago,
                        paciente: pacientes.first(where: { $0.id == pago.pacienteID }),
                        cita: citas.first(where: { $0.id == pago.citaID }),
                        alEmitirConExito: { itemVisor in
                            SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                modalActivo = .visorBoleta(itemVisor)
                            }
                        },
                        alRequerirPro: {
                            SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                modalActivo = .paywall
                            }
                        },
                        alEditarPaciente: { pac in
                            pagoPendienteReabrirBoleta = pago
                            focoPacienteCompletar = (ConfiguracionSIIEvaluacion.actualDesdePerfil().validarParaPaciente(pac)?.soloFaltaRutReceptor == true) ? .rutReceptor : .nombreReceptor
                            SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                modalActivo = .completarPaciente(pac)
                            }
                        },
                        alCompletarPerfilSII: {
                            pagoPendienteReabrirBoleta = pago
                            SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                modalActivo = .perfilSII
                            }
                        }
                    )
                case .visorBoleta(let item):
                    VisorBoletaSIIView(
                        pagoID: item.pagoID,
                        urlPDF: item.urlPDF,
                        folio: item.folio,
                        estadoEnvioCorreo: item.estadoEnvioCorreo,
                        correoExitoso: item.correoExitoso,
                        datosCorreo: item.datosCorreo
                    )
                case .completarPaciente(let pac):
                    FormularioPacienteView(
                        pacienteAEditar: pac,
                        focoInicial: focoPacienteCompletar,
                        alGuardar: { _ in
                            focoPacienteCompletar = nil
                            if let pendiente = pagoPendienteReabrirBoleta {
                                pagoPendienteReabrirBoleta = nil
                                SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                    modalActivo = .emitirBoleta(pendiente)
                                }
                            }
                        }
                    )
                case .perfilSII:
                    NavigationStack {
                        MiPagosYBoletasSubvistaView()
                            .toolbar {
                                ToolbarItem(placement: .topBarTrailing) {
                                    Button("Listo") {
                                        modalActivo = nil
                                        if let pendiente = pagoPendienteReabrirBoleta {
                                            pagoPendienteReabrirBoleta = nil
                                            SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                                modalActivo = .emitirBoleta(pendiente)
                                            }
                                        }
                                    }
                                }
                            }
                    }
                case .paywall:
                    PantallaPaywallView()
                }
            }
        }
    }

    // Selector directo integrado (§5.1: elimina pantalla intermedia "Selecciona un paciente")
    private var selectorPacienteDirecto: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Buscar paciente o RUT", text: $busquedaPaciente)
                    .textFieldStyle(.plain)
                    .autocorrectionDisabled()
                if !busquedaPaciente.isEmpty {
                    Button {
                        busquedaPaciente = ""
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
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(TemaSalud.fondoSuave)

            List {
                if pacientesSelectorOrdenados.isEmpty {
                    Section {
                        VStack(spacing: 12) {
                            ContentUnavailableView(
                                pacientes.isEmpty ? "Aún no tienes pacientes" : "Sin coincidencias",
                                systemImage: "person.slash",
                                description: Text(
                                    pacientes.isEmpty
                                        ? "Agrega una persona para registrar un pago."
                                        : "No encontramos pacientes ni deudas con esa búsqueda."
                                )
                            )
                            Button {
                                modalActivo = .nuevoPaciente
                            } label: {
                                Label("Nuevo paciente", systemImage: "person.badge.plus")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(TemaSalud.primario)

                            Button("Cancelar", role: .cancel) {
                                dismiss()
                            }
                            .buttonStyle(.bordered)
                            .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .padding(.vertical, 8)
                    }
                } else {
                    ForEach(pacientesSelectorOrdenados) { pac in
                        let deuda = deudaPorPacienteID[pac.id] ?? 0
                        let desamb = SincroniaPacientesDominio.desambiguadorSiHomomino(pac, en: pacientes)
                        Button {
                            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                            pacienteID = pac.id
                        } label: {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(pac.nombre)
                                            .font(.body.weight(.semibold))
                                            .foregroundStyle(.primary)
                                        if !pac.esActivo {
                                            SincroniaPillBadge(texto: "Inactiva", color: .secondary)
                                        }
                                    }
                                    if let desamb {
                                        Text(desamb)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Text(deuda > 0 ? "Por cobrar \(SincroniaFormato.pesos(deuda))" : "Tarifa habitual \(SincroniaFormato.pesos(pac.valorSesion))")
                                        .font(.caption.weight(.medium).monospacedDigit())
                                        .foregroundStyle(deuda > 0 ? TemaSalud.advertencia : .secondary)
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
                    }

                    Section {
                        Button {
                            modalActivo = .nuevoPaciente
                        } label: {
                            Label("Nuevo paciente", systemImage: "person.badge.plus")
                        }
                    }
                }
            }
        }
    }

    private var formularioRegistro: some View {
        Form {
            if let err = errorGuardado {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(err, systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline)
                            .foregroundStyle(TemaSalud.alerta)
                        Button("Reintentar guardar") {
                            guardarPago()
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }

            if let pac = pacienteSeleccionado {
                Section("Paciente y sesión") {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                            Text(pac.nombre)
                                .font(.body.weight(.semibold))
                            if !pac.esActivo {
                                SincroniaPillBadge(texto: "Inactiva", color: .secondary)
                            }
                        }
                        if citaSeleccionadaID == nil {
                            Text("Tarifa habitual: \(SincroniaFormato.pesos(pac.valorSesion))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                        Spacer()
                        if citaPreseleccionada == nil && pacientePreseleccionadoID == nil {
                            Button("Cambiar") {
                                pacienteID = nil
                                citaSeleccionadaID = nil
                            }
                            .buttonStyle(SincroniaInlineChipButtonStyle())
                        }
                    }

                    if citaPreseleccionada != nil, let c = citaElegida {
                        LabeledContent("Sesión", value: "\(SincroniaFormato.fechaCompacta(c.fecha, incluirAnioSiDistintoDe: fechaReferencia)) · \(SincroniaFormato.hora(c.fecha))")
                    } else if citasPendientesDePago.isEmpty && citasFuturasSinPago.isEmpty {
                        Label("No hay sesiones por cobrar", systemImage: "checkmark.circle")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("Se registrará como pago sin sesión asociada.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Button {
                            mostrarSelectorSesion = true
                        } label: {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Sesión")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                    if let c = citaElegida {
                                        Text("\(SincroniaFormato.fechaCompacta(c.fecha, incluirAnioSiDistintoDe: fechaReferencia)) · \(SincroniaFormato.hora(c.fecha))")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.primary)
                                        if let match = citasPendientesDePago.first(where: { $0.cita.id == c.id }) {
                                            Text("Por cobrar \(SincroniaFormato.pesos(match.montoPendiente))")
                                                .font(.caption)
                                                .foregroundStyle(TemaSalud.advertencia)
                                        } else if SincroniaReglasSesion.esAgendadaVigente(c, ahora: fechaReferencia) {
                                            Text("Próxima sesión · \(SincroniaFormato.pesos(pac.valorSesion))")
                                                .font(.caption)
                                                .foregroundStyle(TemaSalud.primario)
                                        }
                                    } else {
                                        Text(debeElegirSesion ? "Seleccionar sesión" : "Pago sin sesión asociada")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(debeElegirSesionPendiente ? TemaSalud.advertencia : (debeElegirSesionFutura ? TemaSalud.primario : .primary))
                                        Text(
                                            debeElegirSesionPendiente
                                                ? "Tiene sesiones pendientes por elegir"
                                                : (debeElegirSesionFutura ? "Tiene \(citasFuturasSinPago.count) próximas sesiones disponibles" : "No quedará vinculado a una cita")
                                        )
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer(minLength: 8)
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if citasPendientesDePago.count == 1, let unica = citasPendientesDePago.first, citaSeleccionadaID != unica.cita.id {
                            HStack(spacing: 8) {
                                Text("1 sesión pendiente: \(SincroniaFormato.fechaCompacta(unica.cita.fecha, incluirAnioSiDistintoDe: fechaReferencia))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Button("Asociar a esta sesión") {
                                    citaSeleccionadaID = unica.cita.id
                                    permitePagoSinSesion = false
                                }
                                .buttonStyle(.borderless)
                                .font(.caption.weight(.semibold))
                            }
                        } else if citasPendientesDePago.isEmpty && citasFuturasSinPago.count == 1, let unicaFutura = citasFuturasSinPago.first, citaSeleccionadaID != unicaFutura.id {
                            HStack(spacing: 8) {
                                Text("Próxima sesión: \(SincroniaFormato.fechaCompacta(unicaFutura.fecha, incluirAnioSiDistintoDe: fechaReferencia)) · \(SincroniaFormato.hora(unicaFutura.fecha))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Button("Asociar a esta sesión") {
                                    citaSeleccionadaID = unicaFutura.id
                                    permitePagoSinSesion = false
                                }
                                .buttonStyle(.borderless)
                                .font(.caption.weight(.semibold))
                            }
                        }

                        if debeElegirSesion {
                            Button("Registrar sin asociar") {
                                permitePagoSinSesion = true
                                if !montoEditadoManualmente || monto <= 0 {
                                    monto = pac.valorSesion
                                    montoVacio = false
                                }
                            }
                            .buttonStyle(.borderless)
                            .font(.caption.weight(.semibold))
                        }
                    }

                    if let c = citaElegida, SincroniaReglasSesion.esAgendadaVigente(c, ahora: fechaReferencia) {
                        Text("Se registrará como anticipo.")
                            .font(.caption)
                            .foregroundStyle(TemaSalud.primario)
                    }
                }

                Section("Resumen de montos") {
                    if let calc = saldoCalculadoCitaElegida {
                        LabeledContent("Valor total", value: SincroniaFormato.pesos(calc.arancelReferencia))
                        if calc.tieneAbonoParcial {
                            LabeledContent("Abonado anteriormente", value: SincroniaFormato.pesos(calc.totalPagado))
                        }
                        if calc.tieneAbonoParcial || calc.saldoPendiente != calc.arancelReferencia || montoVacio || monto != calc.saldoPendiente {
                            LabeledContent("Saldo previo", value: SincroniaFormato.pesos(calc.saldoPendiente))
                        }
                    }

                    CampoPesosChileno(
                        titulo: "Monto recibido",
                        monto: $monto,
                        estaVacio: $montoVacio,
                        alEditarManualmente: { montoEditadoManualmente = true }
                    )

                    if let esperado = saldoEsperadoCitaElegida, !montoVacio && monto > 0 && monto < esperado {
                        VStack(alignment: .leading, spacing: 6) {
                            if !cerrarSaldoSiEsMenor {
                                LabeledContent("Saldo resultante", value: SincroniaFormato.pesos(esperado - monto))
                                    .font(.subheadline.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(TemaSalud.advertencia)
                            }

                            Toggle("Cerrar sesión con este monto (precio acordado)", isOn: $cerrarSaldoSiEsMenor)
                                .font(.subheadline)
                                .tint(TemaSalud.primario)

                            Text(
                                cerrarSaldoSiEsMenor
                                    ? "La sesión quedará pagada por completo y habilitada para boleta."
                                    : "Se registrará un abono parcial; el saldo pendiente seguirá disponible en Por cobrar."
                            )
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Fecha y forma de pago") {
                    DatePicker("Fecha", selection: $fechaPago, displayedComponents: [.date, .hourAndMinute])

                    Picker("Forma de pago", selection: $medioPago) {
                        ForEach(mediosDisponibles, id: \.self) { m in
                            Text(m).tag(m)
                        }
                    }

                    TextField("Nota opcional (ej. transferencia banco)", text: $observacion)
                }

                Section {
                    Button {
                        guardarPago()
                    } label: {
                        HStack(spacing: 8) {
                            if guardando {
                                ProgressView().tint(.white)
                                Text("Guardando…")
                            } else {
                                Text("Guardar pago")
                            }
                        }
                    }
                    .buttonStyle(SincroniaPrimaryButtonStyle())
                    .disabled(!puedeGuardar)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    .listRowBackground(Color.clear)
                }
            }
        }
        .onChange(of: pacienteID) { _, nuevoPID in
            // Invalida cualquier selección previa de otro paciente
            fechaReferencia = Date()
            cerrarSaldoSiEsMenor = false
            permitePagoSinSesion = false
            montoEditadoManualmente = false
            errorGuardado = nil
            guard let pid = nuevoPID, let pac = pacientes.first(where: { $0.id == pid }) else {
                citaSeleccionadaID = nil
                monto = 0
                montoVacio = true
                return
            }
            if let pre = citaPreseleccionada, pre.pacienteID == pid {
                citaSeleccionadaID = pre.id
                let saldo = SincroniaReglasSesion.saldoCita(pre, pagosCita: pagosPorCita[pre.id] ?? [], paciente: pac)
                monto = saldo.saldoPendiente > 0 ? saldo.saldoPendiente : pac.valorSesion
                montoVacio = false
            } else if let unicaPendiente = citasPendientesDePago.first, citasPendientesDePago.count == 1 {
                citaSeleccionadaID = unicaPendiente.cita.id
                monto = unicaPendiente.montoPendiente
                montoVacio = false
            } else if citasPendientesDePago.isEmpty && citasFuturasSinPago.count == 1, let unicaFutura = citasFuturasSinPago.first {
                citaSeleccionadaID = unicaFutura.id
                monto = pac.valorSesion
                montoVacio = false
            } else if citasPendientesDePago.count > 1 {
                citaSeleccionadaID = nil
                monto = 0
                montoVacio = true
            } else {
                citaSeleccionadaID = nil
                monto = pac.valorSesion
                montoVacio = false
            }
        }
        .onChange(of: citaSeleccionadaID) { _, nuevoID in
            guard let pac = pacienteSeleccionado else { return }
            cerrarSaldoSiEsMenor = false
            if let cid = nuevoID,
               let match = citasPendientesDePago.first(where: { $0.cita.id == cid }) {
                if !montoEditadoManualmente || monto <= 0 || montoVacio {
                    monto = match.montoPendiente
                    montoVacio = false
                }
                permitePagoSinSesion = false
            } else if nuevoID != nil {
                if !montoEditadoManualmente || monto <= 0 || montoVacio {
                    monto = pac.valorSesion
                    montoVacio = false
                }
                permitePagoSinSesion = false
            } else if !permitePagoSinSesion && citasPendientesDePago.count > 1 {
                if !montoEditadoManualmente {
                    monto = 0
                    montoVacio = true
                }
            } else {
                if !montoEditadoManualmente || monto <= 0 || montoVacio {
                    monto = pac.valorSesion
                    montoVacio = false
                }
            }
        }
    }

    @ViewBuilder
    private func vistaConfirmacionPostGuardado(_ pago: Pago) -> some View {
        let pac = pacientes.first(where: { $0.id == pago.pacienteID })
        let cita = citas.first(where: { $0.id == pago.citaID })
        let pagosReales = cita.map { pagosPorCita[$0.id] ?? [pago] } ?? [pago]
        let pagosIncluidos = pagosReales.contains(where: { $0.id == pago.id }) ? pagosReales : (pagosReales + [pago])
        let saldo = cita.map { SincroniaReglasSesion.saldoCita($0, pagosCita: pagosIncluidos, paciente: pac) }
        let habilitaBoletaDirecta: Bool = {
            guard !pago.boletaEmitida else { return false }
            if let c = cita, let saldo {
                return c.habilitaCobroYBoleta && saldo.saldoPendiente == 0
            }
            return cita == nil
        }()

        ScrollView {
            VStack(spacing: 18) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(TemaSalud.exito)
                    .padding(.top, 20)

                Text(pago.boletaEmitida ? "Boleta N.º \(pago.folioBoleta.map(String.init) ?? "") emitida" : "Pago guardado")
                    .font(.title2.bold())

                SincroniaSeccionCard {
                    LabeledContent("Paciente", value: pac?.nombre ?? pago.nombrePaciente)
                    LabeledContent("Monto", value: SincroniaFormato.pesos(pago.monto))
                    LabeledContent("Forma de pago", value: pago.medio)
                    if let c = cita {
                        LabeledContent("Sesión", value: "\(SincroniaFormato.fechaCompacta(c.fecha)) · \(SincroniaFormato.hora(c.fecha))")
                    } else {
                        LabeledContent("Sesión", value: "Sin sesión asociada")
                    }
                }

                if pago.boletaEmitida {
                    SincroniaSeccionCard {
                        Text("Este cobro ya tiene su boleta emitida en el SII.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Button("Listo") {
                            dismiss()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(TemaSalud.primario)
                        .frame(maxWidth: .infinity, minHeight: 44)
                    }
                } else if habilitaBoletaDirecta {
                    SincroniaSeccionCard {
                        Text(cita == nil ? "Disponible para emisión manual" : "¿Quieres revisar la boleta ahora?")
                            .font(.headline)
                        Text("Puedes verificar emisor, receptor, glosa y monto antes de emitir ante el SII.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Button {
                            modalActivo = .emitirBoleta(pago)
                        } label: {
                            Label("Revisar boleta", systemImage: "doc.text.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity, minHeight: 46)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(TemaSalud.primario)

                        Button("Más tarde") {
                            dismiss()
                        }
                        .buttonStyle(.bordered)
                        .frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
            }
            .padding(20)
        }
        .background(TemaSalud.fondoSuave)
    }

    private func precargarEstadoInicial() {
        guard !yaInicializoFormulario else { return }
        yaInicializoFormulario = true
        fechaReferencia = Date()
        guard pacienteID == nil else { return }
        if let pre = citaPreseleccionada {
            pacienteID = pre.pacienteID
            citaSeleccionadaID = pre.id
            let pac = pacientes.first(where: { $0.id == pre.pacienteID })
            let saldo = SincroniaReglasSesion.saldoCita(pre, pagosCita: pagosPorCita[pre.id] ?? [], paciente: pac)
            monto = saldo.saldoPendiente > 0 ? saldo.saldoPendiente : (pac?.valorSesion ?? 35000)
            montoVacio = false
        } else if let pid = pacientePreseleccionadoID {
            pacienteID = pid
        }
    }

    private func guardarPago() {
        guard puedeGuardar, !guardando, !yaFinalizoGuardado, let pac = pacienteSeleccionado else { return }
        errorGuardado = nil
        guardando = true

        var obsLimpia = observacion.trimmingCharacters(in: .whitespacesAndNewlines)
        let citaObj = citaElegida
        if let cita = citaObj, cerrarSaldoSiEsMenor {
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
        do {
            try context.save()
            yaFinalizoGuardado = true
            SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
            GestorNotificaciones.reprogramarRecordatorioInactividad(context: context)

            // Evaluar si requiere paso inmediato de boleta o cierra directamente manteniendo guardando activo hasta el dismiss (§10)
            let pagosActualizados = (citaObj.map { pagosPorCita[$0.id] ?? [] } ?? []) + [nuevoPago]
            let saldoPost = citaObj.map { SincroniaReglasSesion.saldoCita($0, pagosCita: pagosActualizados, paciente: pac) }
            let habilitaBoletaAhora = (citaObj?.habilitaCobroYBoleta == true && saldoPost?.saldoPendiente == 0) || citaObj == nil

            if habilitaBoletaAhora {
                guardando = false
                pagoGuardado = nuevoPago
            } else if let c = citaObj, c.estado == .agendada {
                alFinalizarConMensaje?("Anticipo registrado para \(pac.nombre)")
                dismiss()
            } else if let saldoPost, saldoPost.saldoPendiente > 0 {
                alFinalizarConMensaje?("Abono guardado · Quedan \(SincroniaFormato.pesos(saldoPost.saldoPendiente)) por cobrar")
                dismiss()
            } else {
                alFinalizarConMensaje?("Pago registrado · \(pac.nombre)")
                dismiss()
            }
        } catch {
            context.delete(nuevoPago)
            guardando = false
            yaFinalizoGuardado = false
            errorGuardado = "No pudimos guardar el pago. Revisa e inténtalo nuevamente."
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
    @State private var focoPacienteCompletar: CampoFocoFormularioPaciente? = nil
    @State private var pacienteParaVer: Paciente? = nil
    @State private var citaParaVer: Cita? = nil
    @State private var mostrarPerfilSIISheet = false
    @State private var visorBoletaItem: VisorBoletaModalItem? = nil
    @State private var shareFileItem: ShareFileItem? = nil
    @State private var datosCorreoBoleta: DatosCorreoBoleta? = nil
    @State private var mostrarAlerta = false
    @State private var mensajeAlerta = ""
    @State private var confirmacionEliminarPago = false
    @State private var mostrarAsociarSesion = false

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
                    if let pac = pacienteAsociado {
                        Button {
                            pacienteParaVer = pac
                        } label: {
                            HStack {
                                LabeledContent("Paciente") {
                                    HStack(spacing: 6) {
                                        Text(pac.nombre)
                                            .foregroundStyle(.primary)
                                        if !pac.esActivo {
                                            SincroniaPillBadge(texto: "Inactiva", color: .secondary)
                                        }
                                    }
                                }
                                Image(systemName: "chevron.right")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    } else {
                        LabeledContent("Paciente", value: pago.nombrePaciente)
                        Text("Esta ficha ya no está en tu directorio; se conserva el historial del pago.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    let det = pago.desgloseTributarioDetallado
                    LabeledContent("Monto total", value: SincroniaFormato.pesos(pago.monto))
                    if det.retencion > 0 {
                        LabeledContent(det.etiquetaImpuesto, value: SincroniaFormato.pesos(det.retencion))
                        LabeledContent(det.etiquetaLiquido, value: SincroniaFormato.pesos(det.liquido))
                    }
                    LabeledContent("Forma de pago", value: pago.medio)
                    LabeledContent("Pago recibido el", value: SincroniaFormato.fechaCompacta(pago.fecha))
                    if let c = citaAsociada {
                        let fechaTxt = "\(SincroniaFormato.fechaCompacta(c.fecha)) · \(SincroniaFormato.hora(c.fecha))"
                        LabeledContent(
                            c.estado == .agendada ? "Sesión del" : "Sesión asociada",
                            value: c.estado == .agendada ? fechaTxt : "\(fechaTxt) (\(c.estado.rawValue))"
                        )
                        Button {
                            citaParaVer = c
                        } label: {
                            HStack {
                                Label("Ver sesión", systemImage: "calendar")
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    } else {
                        LabeledContent("Sesión asociada", value: "Sin sesión asociada")
                        Button {
                            mostrarAsociarSesion = true
                        } label: {
                            Label("Asociar a sesión", systemImage: "link.badge.plus")
                        }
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
                            Label("Ver boleta", systemImage: "doc.richtext")
                        }

                        Button {
                            mostrarEnviarBoleta = true
                        } label: {
                            Label("Compartir boleta", systemImage: "square.and.arrow.up")
                        }
                    } else {
                        LabeledContent("Estado", value: "Pendiente de emisión")
                        Button {
                            mostrarRevisionEmision = true
                        } label: {
                            Label("Revisar boleta", systemImage: "doc.text.fill")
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
                    alEditarPaciente: { pac in
                        focoPacienteCompletar = (ConfiguracionSIIEvaluacion.actualDesdePerfil().validarParaPaciente(pac)?.soloFaltaRutReceptor == true) ? .rutReceptor : .nombreReceptor
                        pacienteParaCompletar = pac
                    },
                    alCompletarPerfilSII: {
                        mostrarPerfilSIISheet = true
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
                // Abrir compartir no acredita envío real al destinatario.
                ShareSheetModal(items: [item.url])
            }
            .sheet(item: $pacienteParaVer) { pac in
                DetallePacienteView(paciente: pac)
            }
            .sheet(item: $citaParaVer) { c in
                DetalleCitaView(cita: c)
            }
            .sheet(isPresented: $mostrarAsociarSesion) {
                AsociarPagoASesionSheet(pago: pago)
            }
            .sheet(item: $pacienteParaCompletar) { pac in
                FormularioPacienteView(
                    pacienteAEditar: pac,
                    focoInicial: focoPacienteCompletar,
                    alGuardar: { _ in
                    focoPacienteCompletar = nil
                    SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                        mostrarRevisionEmision = true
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
                                    SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                        mostrarRevisionEmision = true
                                    }
                                }
                            }
                        }
                }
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

private struct SelectorSesionPagoSheet: View {
    let paciente: Paciente
    let pendientes: [ItemPorCobrar]
    let futuras: [Cita]
    let permiteSinAsociar: Bool
    let fechaReferencia: Date
    var usarNavigationStackPropio: Bool = false
    @Binding var seleccionID: UUID?
    let alElegirSinAsociar: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        if usarNavigationStackPropio {
            NavigationStack {
                contenidoLista
            }
        } else {
            contenidoLista
        }
    }

    private var contenidoLista: some View {
        List {
                if !pendientes.isEmpty {
                    Section("Sesiones pendientes de pago") {
                        ForEach(pendientes) { item in
                            Button {
                                seleccionID = item.cita.id
                                dismiss()
                            } label: {
                                HStack(spacing: 10) {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("\(SincroniaFormato.fechaCompacta(item.cita.fecha, incluirAnioSiDistintoDe: fechaReferencia)) · \(SincroniaFormato.hora(item.cita.fecha))")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.primary)
                                        Text(
                                            item.esSaldoParcial
                                                ? "Saldo pendiente \(SincroniaFormato.pesos(item.montoPendiente))"
                                                : "Por cobrar \(SincroniaFormato.pesos(item.montoPendiente))"
                                        )
                                        .font(.caption)
                                        .foregroundStyle(TemaSalud.advertencia)
                                    }
                                    Spacer()
                                    if seleccionID == item.cita.id {
                                        Image(systemName: "checkmark")
                                            .font(.caption.bold())
                                            .foregroundStyle(TemaSalud.primario)
                                    }
                                }
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if !futuras.isEmpty {
                    Section {
                        ForEach(futuras) { c in
                            Button {
                                seleccionID = c.id
                                dismiss()
                            } label: {
                                HStack(spacing: 10) {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("\(SincroniaFormato.fechaCompacta(c.fecha, incluirAnioSiDistintoDe: fechaReferencia)) · \(SincroniaFormato.hora(c.fecha))")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.primary)
                                        Text(SincroniaFormato.pesos(paciente.valorSesion))
                                            .font(.caption.monospacedDigit())
                                            .foregroundStyle(TemaSalud.primario)
                                    }
                                    Spacer()
                                    if seleccionID == c.id {
                                        Image(systemName: "checkmark")
                                            .font(.caption.bold())
                                            .foregroundStyle(TemaSalud.primario)
                                    }
                                }
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    } header: {
                        Text("Próximas sesiones")
                    } footer: {
                        Text("El pago se registrará como anticipo.")
                    }
                }

                Section {
                    Button {
                        seleccionID = nil
                        alElegirSinAsociar()
                        dismiss()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Registrar sin asociar")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text("Pago libre sin vincular a una cita")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if seleccionID == nil && permiteSinAsociar {
                                Image(systemName: "checkmark")
                                    .font(.caption.bold())
                                    .foregroundStyle(TemaSalud.primario)
                            }
                        }
                        .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                }
            }
            .navigationTitle("Elegir sesión")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if usarNavigationStackPropio {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Cancelar") { dismiss() }
                    }
                } else {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Cancelar") { dismiss() }
                    }
                }
            }
    }
}

private struct AsociarPagoASesionSheet: View {
    let pago: Pago

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Cita.fecha, order: .reverse) private var citas: [Cita]

    private var sesionesCandidatas: [Cita] {
        citas
            .filter { $0.pacienteID == pago.pacienteID && $0.estado != .cancelada }
            .sorted { $0.fecha > $1.fecha }
    }

    var body: some View {
        NavigationStack {
            List {
                if sesionesCandidatas.isEmpty {
                    ContentUnavailableView(
                        "Sin sesiones disponibles",
                        systemImage: "calendar",
                        description: Text("No encontramos sesiones activas para asociar este pago.")
                    )
                } else {
                    Section("Elige la sesión correspondiente") {
                        ForEach(sesionesCandidatas) { cita in
                            Button {
                                pago.citaID = cita.id
                                try? context.save()
                                SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
                                dismiss()
                            } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("\(SincroniaFormato.fechaCompacta(cita.fecha)) · \(SincroniaFormato.hora(cita.fecha))")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text("\(cita.estado.rawValue) · \(cita.modalidad.rawValue)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(minHeight: 44)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .navigationTitle("Asociar a sesión")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") { dismiss() }
                }
            }
        }
    }
}

private struct DetalleAnticipoAgrupadoSheet: View {
    let grupo: PagosView.GrupoAnticipoCita
    let alVerSesion: (Cita) -> Void
    let alVerPago: (Pago) -> Void
    let alRevisarBoleta: (Pago) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Sesión reservada") {
                    LabeledContent("Paciente", value: grupo.nombrePaciente)
                    LabeledContent("Sesión del", value: "\(SincroniaFormato.fechaCompacta(grupo.fechaSesion)) · \(SincroniaFormato.hora(grupo.fechaSesion))")
                    LabeledContent("Total recibido", value: SincroniaFormato.pesos(grupo.totalMonto))
                    if let cita = grupo.cita {
                        Button {
                            alVerSesion(cita)
                        } label: {
                            Label("Ver sesión", systemImage: "calendar")
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                }

                Section("Anticipos recibidos (\(grupo.pagos.count))") {
                    ForEach(grupo.pagos) { pago in
                        VStack(alignment: .leading, spacing: 8) {
                            Button {
                                alVerPago(pago)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Pago recibido el \(SincroniaFormato.fechaCompacta(pago.fecha))")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.primary)
                                        Text(pago.medio)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text(SincroniaFormato.pesos(pago.monto))
                                        .font(.subheadline.bold().monospacedDigit())
                                        .foregroundStyle(.primary)
                                    Image(systemName: "chevron.right")
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                                .frame(minHeight: 40)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            if !pago.boletaEmitida {
                                Button {
                                    alRevisarBoleta(pago)
                                } label: {
                                    Label("Revisar boleta", systemImage: "doc.text.fill")
                                        .font(.subheadline.weight(.semibold))
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            .navigationTitle("Detalle de anticipo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }
}

// MARK: - 8.4 Estadísticas Financieras y Actividad Clínica (Reconstruida limpia)

struct VistaGraficosIngresos: View {
    var alAbrirPorCobrar: (() -> Void)? = nil
    var alRegularizarPasadas: (() -> Void)? = nil

    @ObservedObject private var router = SincroniaNavegacionRouter.shared
    @ObservedObject private var bookingCache = SincroniaBookingCache.shared
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @Query(sort: \Pago.fecha, order: .reverse) private var pagos: [Pago]
    @Query(sort: \Cita.fecha, order: .reverse) private var citas: [Cita]
    @Query private var pacientes: [Paciente]
    @Query private var bloqueos: [BloqueoAgenda]

    @AppStorage(AnaliticaConfigStorage.keyMetaHorasSemanales)
    private var metaHorasSemanales: Double = AnaliticaConfigStorage.defaultMetaHorasSemanales

    @State private var barraSeleccionada: PuntoSerieIngresos? = nil
    @State private var mostrarDetallePromedio = false
    @State private var mostrarCancelacionesDetalle = false
    @State private var reporteExportar: ContextoReporteAnalitica? = nil
    @State private var mostrarPagosPeriodo = false
    @State private var mostrarSesionesRealizadas = false
    @State private var pagoDetalleEstadisticas: Pago? = nil
    @State private var citaDetalleEstadisticas: Cita? = nil

    private var rangoActual: (inicio: Date, finExclusivo: Date, titulo: String) {
        SincroniaMetricasConsulta.rangoPeriodo(modo: router.estadisticasModoPeriodo, fechaAncla: router.estadisticasFechaAncla)
    }

    private var canceladasEInasistenciasPeriodo: [Cita] {
        citas
            .filter {
                $0.fecha >= rangoActual.inicio
                    && $0.fecha < rangoActual.finExclusivo
                    && ($0.estado == .cancelada || $0.estado == .inasistencia)
            }
            .sorted { $0.fecha > $1.fecha }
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
            modoDemo: false,
            ahora: Date()
        )
    }

    private var puntosSerie: [PuntoSerieIngresos] {
        SincroniaMetricasConsulta.serieIngresos(
            pagos: pagos,
            modo: router.estadisticasModoPeriodo,
            fechaAncla: router.estadisticasFechaAncla
        )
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

                // Secciones secundarias expandibles y acceso directo a exportar (§8.4)
                grupoMasEstadisticas
                grupoDetalleTributario
                botonExportarInforme
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
        .sheet(item: $reporteExportar) { contexto in
            ExportarReporteAnaliticasView(contexto: contexto)
        }
        .sheet(isPresented: $mostrarPagosPeriodo) {
            HistorialPagosRecibidosSheet(
                pagosFiltradosExternos: resumen.pagosPeriodo,
                tituloPersonalizado: "Ingresos · \(rangoActual.titulo)"
            ) { pago in
                pagoDetalleEstadisticas = pago
            }
        }
        .sheet(item: $pagoDetalleEstadisticas) { p in
            DetallePagoView(pago: p)
        }
        .sheet(isPresented: $mostrarSesionesRealizadas) {
            NavigationStack {
                List {
                    if resumen.realizadasPeriodo.isEmpty {
                        ContentUnavailableView(
                            "Sin sesiones realizadas",
                            systemImage: "calendar",
                            description: Text("No hay sesiones confirmadas como realizadas en \(rangoActual.titulo).")
                        )
                    } else {
                        ForEach(resumen.realizadasPeriodo) { cita in
                            Button {
                                mostrarSesionesRealizadas = false
                                SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                    citaDetalleEstadisticas = cita
                                }
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(pacientes.first(where: { $0.id == cita.pacienteID })?.nombre ?? cita.nombrePaciente)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.primary)
                                        Text("\(SincroniaFormato.fechaCompacta(cita.fecha)) · \(SincroniaFormato.hora(cita.fecha)) · \(cita.modalidad.rawValue)")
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
                    if !resumen.pasadasPorConfirmar.isEmpty {
                        Section {
                            Button {
                                mostrarSesionesRealizadas = false
                                SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                    alRegularizarPasadas?()
                                }
                            } label: {
                                Label(
                                    "Confirmar \(SincroniaFormato.plural(resumen.pasadasPorConfirmar.count, "sesión pendiente", "sesiones pendientes"))",
                                    systemImage: "clock.badge.questionmark"
                                )
                            }
                        }
                    }
                }
                .navigationTitle("Sesiones realizadas")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Cerrar") { mostrarSesionesRealizadas = false }
                    }
                }
            }
        }
        .sheet(item: $citaDetalleEstadisticas) { c in
            DetalleCitaView(cita: c)
        }
        .sheet(isPresented: $mostrarCancelacionesDetalle) {
            NavigationStack {
                List {
                    if canceladasEInasistenciasPeriodo.isEmpty {
                        ContentUnavailableView(
                            "Sin cancelaciones ni inasistencias",
                            systemImage: "checkmark.circle",
                            description: Text("No hubo cancelaciones ni inasistencias en \(rangoActual.titulo).")
                        )
                    } else {
                        ForEach(canceladasEInasistenciasPeriodo) { cita in
                            Button {
                                mostrarCancelacionesDetalle = false
                                SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
                                    citaDetalleEstadisticas = cita
                                }
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(pacientes.first(where: { $0.id == cita.pacienteID })?.nombre ?? cita.nombrePaciente)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.primary)
                                        Text("\(SincroniaFormato.fechaCompacta(cita.fecha)) · \(SincroniaFormato.hora(cita.fecha)) · \(cita.estado == .inasistencia ? "No asistió" : "Cancelada")")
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
                }
                .navigationTitle("Cancelaciones e inasistencias")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Cerrar") { mostrarCancelacionesDetalle = false }
                    }
                }
            }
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
                router.estadisticasFechaAncla = SincroniaMetricasConsulta.desplazarAncla(
                    modo: router.estadisticasModoPeriodo,
                    fechaAncla: router.estadisticasFechaAncla,
                    paso: -1
                )
            } label: {
                Image(systemName: "chevron.left")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .background(TemaSalud.tarjeta)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Período anterior")

            Menu {
                ForEach(PeriodoEstadisticasFinanzas.allCases) { modo in
                    Button {
                        router.estadisticasModoPeriodo = modo
                        barraSeleccionada = nil
                    } label: {
                        HStack {
                            Text("Ver por \(modo.rawValue.lowercased())")
                            if modo == router.estadisticasModoPeriodo {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
                Divider()
                Button("Ir al período actual") {
                    router.estadisticasFechaAncla = Date()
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
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(.horizontal, 12)
                .background(TemaSalud.tarjeta)
                .clipShape(Capsule())
            }

            Button {
                barraSeleccionada = nil
                router.estadisticasFechaAncla = SincroniaMetricasConsulta.desplazarAncla(
                    modo: router.estadisticasModoPeriodo,
                    fechaAncla: router.estadisticasFechaAncla,
                    paso: 1
                )
            } label: {
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .background(TemaSalud.tarjeta)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Período siguiente")
        }
    }

    // MARK: Grilla 2x2 de Indicadores Clave

    private var grillaResumen2x2: some View {
        let cols = dynamicTypeSize.isAccessibilitySize
            ? [GridItem(.flexible(), spacing: 10)]
            : [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

        return LazyVGrid(columns: cols, spacing: 10) {
            // 1. Ingresos recibidos (toca para ver pagos del período)
            Button {
                mostrarPagosPeriodo = true
            } label: {
                tarjetaIndicador(
                    titulo: "Ingresos recibidos",
                    valor: SincroniaFormato.pesos(resumen.ingresosRecibidosBruto),
                    subtitulo: nil,
                    colorValor: TemaSalud.exito,
                    icono: "banknote.fill"
                )
            }
            .buttonStyle(.plain)

            // 2. Total por cobrar a hoy (todas las fechas)
            Button {
                alAbrirPorCobrar?()
            } label: {
                tarjetaIndicador(
                    titulo: "Total por cobrar a hoy",
                    valor: SincroniaFormato.pesos(resumen.montoPorCobrarGlobal),
                    subtitulo: nil,
                    colorValor: resumen.montoPorCobrarGlobal > 0 ? TemaSalud.advertencia : .primary,
                    icono: "dollarsign.circle.fill"
                )
            }
            .buttonStyle(.plain)

            // 3. Sesiones realizadas (toca para ver lista o regularizar)
            Button {
                mostrarSesionesRealizadas = true
            } label: {
                tarjetaIndicador(
                    titulo: "Sesiones realizadas",
                    valor: "\(resumen.realizadasPeriodo.count)",
                    subtitulo: nil,
                    colorValor: .primary,
                    icono: "checkmark.circle.fill"
                )
            }
            .buttonStyle(.plain)

            // 4. Promedio por sesión
            Button {
                mostrarDetallePromedio = true
            } label: {
                let valorProm = resumen.promedioPorSesionRealizada.map { SincroniaFormato.pesos($0) } ?? "—"
                tarjetaIndicador(
                    titulo: "Promedio por sesión",
                    valor: valorProm,
                    subtitulo: nil,
                    colorValor: resumen.promedioPorSesionRealizada != nil ? TemaSalud.primario : .secondary,
                    icono: "divide.circle.fill"
                )
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(
                    resumen.promedioPorSesionRealizada != nil
                        ? "Promedio por sesión, \(valorProm)"
                        : "Promedio por sesión, Promedio no disponible"
                )
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func tarjetaIndicador(
        titulo: String,
        valor: String,
        subtitulo: String?,
        notaAdicional: String? = nil,
        colorValor: Color,
        icono: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: icono)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(colorValor)
                    .accessibilityHidden(true)
                Text(titulo)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(valor)
                .font(.title3.bold().monospacedDigit())
                .foregroundStyle(colorValor)
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            if let subtitulo, !subtitulo.isEmpty {
                Text(subtitulo)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }

            if let notaAdicional, !notaAdicional.isEmpty {
                Text(notaAdicional)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 74, maxHeight: .infinity, alignment: .topLeading)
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
                    Text("No recibiste pagos en este período")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 130)
            } else {
                let tituloEjeX: String = {
                    switch router.estadisticasModoPeriodo {
                    case .semana: return "Días de la semana"
                    case .mes: return "Rangos de días del mes"
                    case .anio: return "Meses del año"
                    }
                }()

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
                .chartXAxisLabel(position: .bottom, alignment: .center) {
                    Text(tituloEjeX)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)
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
                .frame(height: 215)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Gráfico de ingresos de \(rangoActual.titulo). Total \(SincroniaFormato.pesos(resumen.ingresosRecibidosBruto)).")

                // Selector táctil accesible por punto (solo tramos con ingresos para evitar recorte visual)
                let puntosActivos = puntosSerie.filter { $0.bruto > 0 }
                if !puntosActivos.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(puntosActivos) { punto in
                                let activo = barraSeleccionada?.id == punto.id
                                let etiquetaTramo = router.estadisticasModoPeriodo == .mes ? "Días \(punto.etiqueta)" : punto.etiqueta
                                Button {
                                    barraSeleccionada = activo ? nil : punto
                                } label: {
                                    Text("\(etiquetaTramo): \(SincroniaFormato.pesos(punto.bruto))")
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
                    Text("\(SincroniaFormato.pesos(resumen.montoIngresosPrevistosPeriodo)) estimados · \(SincroniaFormato.plural(resumen.futurasPendientesPagoPeriodoCount, "sesión sin pagar", "sesiones sin pagar"))")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                }
                Spacer()
            }
        }
    }

    // MARK: Secciones Desplegables Colapsadas (§8.4)

    private var grupoMasEstadisticas: some View {
        DisclosureGroup(
            isExpanded: $router.estadisticasExpandirMas,
            content: {
                VStack(alignment: .leading, spacing: 12) {
                    Divider()
                    let a = resumen.analiticaClinica
                    let cancelTotal = resumen.canceladasPeriodoCount + resumen.inasistenciasPeriodoCount
                    let denom = resumen.realizadasPeriodo.count + cancelTotal

                    Button {
                        if denom > 0 { mostrarCancelacionesDetalle = true }
                    } label: {
                        HStack {
                            Text("Cancelaciones e inasistencias")
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                            Spacer()
                            Text(
                                denom > 0
                                    ? "\(cancelTotal) de \(denom) (\(AnaliticaClinicaCalculator.formatearPorcentaje(a.tasaCancelacionPct)))"
                                    : "Sin datos"
                            )
                            .font(.subheadline.weight(.medium).monospacedDigit())
                            .foregroundStyle(.secondary)
                            if denom > 0 {
                                Image(systemName: "chevron.right")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if resumen.analiticaClinica.minutosRealizados > 0 {
                        LabeledContent(
                            "Tiempo en sesiones realizadas",
                            value: AnaliticaClinicaCalculator.formatearDuracionMinutos(resumen.analiticaClinica.minutosRealizados)
                        )
                        .font(.subheadline)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Modalidad de sesiones realizadas")
                            .font(.subheadline.weight(.medium))
                        if resumen.realizadasPeriodo.isEmpty {
                            Text("Aún no hay sesiones realizadas")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            HStack(spacing: 16) {
                                if resumen.realizadasPresencialesPeriodo > 0 {
                                    Label("Presencial: \(resumen.realizadasPresencialesPeriodo)", systemImage: "building.2.crop.circle")
                                }
                                if resumen.realizadasOnlinePeriodo > 0 {
                                    Label("Online: \(resumen.realizadasOnlinePeriodo)", systemImage: "video.circle")
                                }
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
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
        let pendientesPeriodo = resumen.boletasPendientesEnPagosPeriodoCount
        let periodoDesc = SincroniaMetricasConsulta.descripcionPeriodoEnlace(
            modo: router.estadisticasModoPeriodo,
            fechaAncla: router.estadisticasFechaAncla
        )

        return DisclosureGroup(
            isExpanded: $router.estadisticasExpandirDetalleTributario,
            content: {
                VStack(alignment: .leading, spacing: 8) {
                    Divider()
                    let tasaUnicaTxt: String? = resumen.tasasRetencionAplicadasBps.count == 1
                        ? CalculadoraHonorarios.formatearTasaPorcentajeNoBreak(basisPoints: resumen.tasasRetencionAplicadasBps[0])
                        : nil
                    let tituloEstimada: String = {
                        switch resumen.modoRetencionEstimadoDominante {
                        case "receptor": return "Retención estimada"
                        case "emisor": return "Pago provisional estimado"
                        default: return "Retención / PPM estimado"
                        }
                    }()
                    LabeledContent("Total bruto recibido", value: SincroniaFormato.pesos(resumen.ingresosRecibidosBruto))
                    if resumen.retencionSIIConfirmada > 0 && resumen.retencionSIIEstimada > 0 {
                        filaDetalleTributario(
                            titulo: "Retención SII confirmada",
                            tasaSecundaria: tasaUnicaTxt,
                            monto: resumen.retencionSIIConfirmada
                        )
                        filaDetalleTributario(
                            titulo: tituloEstimada,
                            tasaSecundaria: tasaUnicaTxt,
                            monto: resumen.retencionSIIEstimada
                        )
                        LabeledContent("Ingresos líquidos (confirmado + est.)", value: SincroniaFormato.pesos(resumen.ingresosRecibidosLiquido))
                    } else if resumen.retencionSIIConfirmada > 0 {
                        filaDetalleTributario(
                            titulo: "Retención SII confirmada",
                            tasaSecundaria: tasaUnicaTxt,
                            monto: resumen.retencionSIIConfirmada
                        )
                        LabeledContent("Ingresos líquidos", value: SincroniaFormato.pesos(resumen.ingresosRecibidosLiquido))
                    } else if resumen.retencionSIIEstimada > 0 {
                        filaDetalleTributario(
                            titulo: tituloEstimada,
                            tasaSecundaria: tasaUnicaTxt,
                            monto: resumen.retencionSIIEstimada
                        )
                        LabeledContent("Ingresos líquidos estimados", value: SincroniaFormato.pesos(resumen.ingresosRecibidosLiquido))
                    } else {
                        LabeledContent("Retención SII", value: SincroniaFormato.pesos(0))
                        LabeledContent("Ingresos líquidos", value: SincroniaFormato.pesos(resumen.ingresosRecibidosLiquido))
                    }
                    LabeledContent("Boletas emitidas (período)", value: "\(resumen.boletasEmitidasPeriodoCount)")
                    LabeledContent("Pagos del período sin boleta", value: "\(pendientesPeriodo)")
                    if pendientesPeriodo > 0 {
                        VStack(alignment: .leading, spacing: 4) {
                            if resumen.pagosPeriodoSinBoletaRealizadasCount > 0 {
                                LabeledContent("De sesiones realizadas", value: "\(resumen.pagosPeriodoSinBoletaRealizadasCount)")
                            }
                            if resumen.pagosPeriodoSinBoletaFuturasCount > 0 {
                                LabeledContent("De sesiones futuras", value: "\(resumen.pagosPeriodoSinBoletaFuturasCount)")
                            }
                            if resumen.pagosPeriodoSinBoletaPorConfirmarCount > 0 {
                                LabeledContent("De sesiones por confirmar", value: "\(resumen.pagosPeriodoSinBoletaPorConfirmarCount)")
                            }
                            if resumen.pagosPeriodoSinBoletaCanceladasCount > 0 {
                                LabeledContent("De sesiones canceladas", value: "\(resumen.pagosPeriodoSinBoletaCanceladasCount)")
                            }
                            if resumen.pagosPeriodoSinBoletaSinCitaCount > 0 {
                                LabeledContent("Sin sesión asociada", value: "\(resumen.pagosPeriodoSinBoletaSinCitaCount)")
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.leading, 8)
                    }
                    if pendientesPeriodo > 0 {
                        let tituloEnlace = pendientesPeriodo == 1
                            ? "Ver el 1 pago sin boleta de \(periodoDesc)"
                            : "Ver los \(pendientesPeriodo) pagos sin boleta de \(periodoDesc)"
                        Button(tituloEnlace) {
                            router.irABoletasSinBoletaEnPeriodo(
                                inicio: rangoActual.inicio,
                                finExclusivo: rangoActual.finExclusivo,
                                tituloPeriodo: rangoActual.titulo
                            )
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    } else if !resumen.pagosPeriodo.isEmpty {
                        Label("Todos los pagos del período tienen boleta", systemImage: "checkmark.circle.fill")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(TemaSalud.exito)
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

    @ViewBuilder
    private func filaDetalleTributario(titulo: String, tasaSecundaria: String?, monto: Int) -> some View {
        let montoText = Text(SincroniaFormato.pesos(monto))
            .monospacedDigit()
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)

        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 4) {
                Text(titulo)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                HStack(spacing: 8) {
                    if let tasaSecundaria, !tasaSecundaria.isEmpty {
                        Text(tasaSecundaria)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    Spacer(minLength: 8)
                    montoText
                }
            }
            .padding(.vertical, 2)
            .accessibilityElement(children: .combine)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(titulo)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                    if let tasaSecundaria, !tasaSecundaria.isEmpty {
                        Text(tasaSecundaria)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                montoText
            }
            .padding(.vertical, 2)
            .accessibilityElement(children: .combine)
        }
    }

    private var botonExportarInforme: some View {
        Button {
            reporteExportar = construirContextoExportacion()
        } label: {
            HStack(spacing: 10) {
                Label("Exportar informe del período", systemImage: "doc.badge.arrow.up")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(14)
            .background(TemaSalud.tarjeta)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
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
            granularidadTitulo: router.estadisticasModoPeriodo.rawValue,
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
            promedioBrutoPorSesion: resumen.promedioPorSesionRealizada ?? 0,
            retencionConfirmada: resumen.retencionSIIConfirmada,
            retencionEstimada: resumen.retencionSIIEstimada,
            liquidoConfirmado: resumen.liquidoConfirmado,
            liquidoEstimado: resumen.liquidoEstimado,
            tasasRetencionAplicadasBps: resumen.tasasRetencionAplicadasBps
        )
    }
}
