import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import UIKit

// MARK: - Vista Principal de Pacientes (§7)

struct PacientesView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @Query(sort: \Paciente.nombre) private var pacientes: [Paciente]
    @Query(sort: \Cita.fecha, order: .reverse) private var citas: [Cita]
    @Query(sort: \Pago.fecha, order: .reverse) private var pagos: [Pago]

    // Estado persistente entre idas/vueltas al detalle (§7)
    @State private var busqueda = ""
    @State private var filtroEstado: FiltroEstadoPaciente = .activos
    @State private var orden: CriterioOrdenPaciente = .alfabetico

    // Hojas y flujos
    @State private var mostrarNuevoPaciente = false
    @State private var pacienteDetalle: Paciente? = nil
    @State private var mostrarPegarPlanilla = false
    @State private var mostrarInstrucciones = false
    @State private var mostrarSelectorArchivo = false
    @State private var previewImportacion: PreviewImportacionPacientes? = nil
    @State private var idsUltimaCarga: [UUID] = []
    @State private var mostrarDuplicados = false
    @State private var archivoCompartir: ArchivoCompartirSincronia? = nil
    @State private var mensajeAlerta = ""
    @State private var mostrarAlerta = false
    @State private var pacienteAEliminarPorDeslizar: Paciente? = nil

    private var pacientesFiltrados: [Paciente] {
        SincroniaPacientesDominio.filtrarYOrdenar(
            pacientes,
            query: busqueda,
            filtro: filtroEstado,
            orden: orden
        )
    }

    private var conteoHeader: String {
        let total = pacientes.count
        let activos = pacientes.filter(\.esActivo).count
        let visibles = pacientesFiltrados.count
        if !busqueda.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "\(visibles) de \(SincroniaFormato.plural(total, "paciente", "pacientes"))"
        }
        switch filtroEstado {
        case .activos:
            return SincroniaFormato.plural(activos, "paciente", "pacientes")
        case .deAlta:
            return "\(SincroniaFormato.plural(visibles, "paciente inactivo", "pacientes inactivos"))"
        case .todos:
            return SincroniaFormato.plural(total, "paciente", "pacientes")
        }
    }

    private var gruposDuplicadosPorRUT: [(clave: String, pacientes: [Paciente])] {
        SincroniaPacientesDominio.gruposDuplicadosPorRUT(en: pacientes)
    }

    private var gruposDuplicadosParaRevision: [SincroniaPacientesDominio.GrupoDuplicadoPaciente] {
        SincroniaPacientesDominio.gruposDuplicadosParaRevision(en: pacientes)
    }

    private var resumenSesionesPorPaciente: [UUID: (proxima: Date?, porConfirmar: Date?, ultimaRealizada: Date?)] {
        let now = Date()
        var acc: [UUID: (proxima: Date?, porConfirmar: Date?, ultimaRealizada: Date?)] = [:]
        for c in citas where c.estado != .cancelada {
            var cur = acc[c.pacienteID] ?? (nil, nil, nil)
            if SincroniaReglasSesion.esAgendadaVigente(c, ahora: now) {
                if let p = cur.proxima {
                    if c.fecha < p { cur.proxima = c.fecha }
                } else {
                    cur.proxima = c.fecha
                }
            } else if SincroniaReglasSesion.esPasadaSinConfirmar(c, ahora: now) {
                if let pc = cur.porConfirmar {
                    if c.fecha < pc { cur.porConfirmar = c.fecha }
                } else {
                    cur.porConfirmar = c.fecha
                }
            } else if c.estado == .realizada {
                if let u = cur.ultimaRealizada {
                    if c.fecha > u { cur.ultimaRealizada = c.fecha }
                } else {
                    cur.ultimaRealizada = c.fecha
                }
            }
            acc[c.pacienteID] = cur
        }
        return acc
    }

    private var deudaPorPacienteID: [UUID: Int] {
        var pagosPorCita: [UUID: [Pago]] = [:]
        for p in pagos {
            if let cid = p.citaID { pagosPorCita[cid, default: []].append(p) }
        }
        let mapaPac = Dictionary(pacientes.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var totales: [UUID: Int] = [:]
        for cita in citas where cita.habilitaCobroYBoleta {
            let pac = mapaPac[cita.pacienteID]
            let s = SincroniaReglasSesion.saldoCita(cita, pagosCita: pagosPorCita[cita.id] ?? [], paciente: pac)
            if s.saldoPendiente > 0 {
                totales[cita.pacienteID, default: 0] += s.saldoPendiente
            }
        }
        return totales
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                barraSuperiorPacientes
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    .padding(.bottom, 10)

                List {
                    if !gruposDuplicadosPorRUT.isEmpty {
                        Section {
                            Button {
                                mostrarDuplicados = true
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundStyle(TemaSalud.advertencia)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(SincroniaFormato.plural(gruposDuplicadosPorRUT.count, "RUT duplicado detectado", "RUT duplicados detectados"))")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.primary)
                                        Text("Revísalos para combinar fichas o corregir el RUT.")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text("Revisar")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(TemaSalud.advertencia)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if pacientesFiltrados.isEmpty {
                        let hayTextoBusqueda = !busqueda.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        Section {
                            VStack(spacing: 10) {
                                Image(systemName: "person.2")
                                    .font(.system(size: 36))
                                    .foregroundStyle(.secondary)
                                if pacientes.isEmpty {
                                    Text("Sin pacientes todavía")
                                        .font(.headline)
                                    Text("Agrega tu primer paciente o importa tu listado desde Excel/CSV.")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                        .multilineTextAlignment(.center)
                                    Button("Nuevo paciente") {
                                        mostrarNuevoPaciente = true
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(TemaSalud.primario)
                                } else if !hayTextoBusqueda && filtroEstado == .deAlta {
                                    Text("No tienes pacientes inactivos")
                                        .font(.headline)
                                    Text("Los pacientes que marques como inactivos aparecerán aquí.")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                        .multilineTextAlignment(.center)
                                    Button("Ver activos") {
                                        filtroEstado = .activos
                                    }
                                    .buttonStyle(.bordered)
                                } else {
                                    Text("Sin resultados")
                                        .font(.headline)
                                    Text("No hay pacientes que coincidan con tu búsqueda o filtro actual.")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                        .multilineTextAlignment(.center)
                                    Button(hayTextoBusqueda ? "Limpiar búsqueda" : "Ver todos") {
                                        busqueda = ""
                                        if !hayTextoBusqueda { filtroEstado = .todos }
                                    }
                                    .buttonStyle(.bordered)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                        }
                    } else {
                        Section {
                            ForEach(pacientesFiltrados) { paciente in
                                filaPaciente(paciente)
                            }
                        } header: {
                            Text(conteoHeader)
                                .textCase(nil)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
            .background(TemaSalud.fondoSuave)
            .navigationTitle("Pacientes")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        Menu {
                            Menu("Importar pacientes", systemImage: "square.and.arrow.down") {
                                Button("Desde archivo Excel (.xlsx) o CSV") {
                                    mostrarSelectorArchivo = true
                                }
                                Button("Pegar desde planilla o tabla") {
                                    mostrarPegarPlanilla = true
                                }
                                Button("Ver instrucciones y columnas") {
                                    mostrarInstrucciones = true
                                }
                                Button("Descargar plantilla Excel") {
                                    descargarPlantilla(excel: true)
                                }
                                Button("Descargar plantilla CSV") {
                                    descargarPlantilla(excel: false)
                                }
                            }

                            Menu("Exportar", systemImage: "square.and.arrow.up") {
                                Button("Listado de pacientes (Excel / CSV)") {
                                    exportarDatos(.pacientesCSV)
                                }
                                Button("Pacientes y pagos (Excel)") {
                                    exportarDatos(.contactosYPagosExcel)
                                }
                                Button("Pacientes y pagos (PDF)") {
                                    exportarDatos(.contactosYPagosPDF)
                                }
                            }

                            if !gruposDuplicadosParaRevision.isEmpty {
                                Divider()
                                Button(
                                    !gruposDuplicadosPorRUT.isEmpty
                                        ? "Revisar RUT duplicados (\(gruposDuplicadosPorRUT.count))"
                                        : "Revisar posibles duplicados (\(gruposDuplicadosParaRevision.count))",
                                    systemImage: "person.2.badge.gearshape"
                                ) {
                                    mostrarDuplicados = true
                                }
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                        .accessibilityLabel("Importar, exportar y opciones")

                        Button {
                            mostrarNuevoPaciente = true
                        } label: {
                            Label("Nuevo paciente", systemImage: "plus.circle.fill")
                        }
                        .accessibilityLabel("Nuevo paciente")
                    }
                }
            }
            .sheet(isPresented: $mostrarNuevoPaciente) {
                FormularioPacienteView()
            }
            .sheet(item: $pacienteDetalle) { pac in
                DetallePacienteView(paciente: pac)
            }
            .sheet(isPresented: $mostrarPegarPlanilla) {
                PegarExcelView(idsGenerados: $idsUltimaCarga)
            }
            .sheet(isPresented: $mostrarInstrucciones) {
                InstruccionesImportacionPacientesView()
            }
            .sheet(item: $previewImportacion) { preview in
                ModalPreviewImportacionPacientesView(preview: preview) { importadosCount, ids in
                    idsUltimaCarga = ids
                    mensajeAlerta = "Se importaron \(SincroniaFormato.plural(importadosCount, "paciente nuevo", "pacientes nuevos"))."
                    mostrarAlerta = true
                }
            }
            .sheet(isPresented: $mostrarDuplicados) {
                DuplicatePatientsSheetView()
            }
            .sheet(item: $archivoCompartir) { paquete in
                ActivityShareSheet(items: paquete.urls)
            }
            .fileImporter(
                isPresented: $mostrarSelectorArchivo,
                allowedContentTypes: [
                    UTType.commaSeparatedText,
                    UTType.tabSeparatedText,
                    UTType.plainText,
                    UTType(filenameExtension: "xlsx") ?? .data
                ],
                allowsMultipleSelection: false
            ) { resultado in
                manejarArchivoImportado(resultado)
            }
            .alert("Pacientes", isPresented: $mostrarAlerta) {
                Button("Entendido", role: .cancel) {}
            } message: {
                Text(mensajeAlerta)
            }
            .confirmationDialog(
                "¿Eliminar a \(pacienteAEliminarPorDeslizar?.nombre ?? "este paciente")?",
                isPresented: Binding(
                    get: { pacienteAEliminarPorDeslizar != nil },
                    set: { if !$0 { pacienteAEliminarPorDeslizar = nil } }
                ),
                titleVisibility: .visible
            ) {
                if let p = pacienteAEliminarPorDeslizar {
                    Button("Eliminar paciente", role: .destructive) {
                        eliminarPacienteDesdeLista(p)
                    }
                }
                Button("Cancelar", role: .cancel) {
                    pacienteAEliminarPorDeslizar = nil
                }
            } message: {
                if let p = pacienteAEliminarPorDeslizar {
                    let nCitas = citas.filter { $0.pacienteID == p.id }.count
                    let nPagos = pagos.filter { $0.pacienteID == p.id }.count
                    if nCitas == 0 && nPagos == 0 {
                        Text("Se eliminará de tu directorio de pacientes. Esta acción no se puede deshacer.")
                    } else {
                        Text("Tiene \(SincroniaFormato.plural(nCitas, "sesión", "sesiones")) y \(SincroniaFormato.plural(nPagos, "pago", "pagos")) asociados. Al eliminar su ficha quedarán desvinculados en tus registros.")
                    }
                }
            }
            .onAppear {
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("--demo-modal=instrucciones") {
                    mostrarInstrucciones = true
                }
                #endif
            }
        }
    }

    // MARK: Barra de Búsqueda Siempre Visible (Sin Autofoco) y Filtros (§7)

    private var barraSuperiorPacientes: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Nombre, RUT o apoderado", text: $busqueda)
                    .textFieldStyle(.plain)
                    .autocorrectionDisabled()
                if !busqueda.isEmpty {
                    Button {
                        busqueda = ""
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

            HStack(spacing: 8) {
                Picker("Estado", selection: $filtroEstado) {
                    Text("Activos").tag(FiltroEstadoPaciente.activos)
                    Text("Inactivos").tag(FiltroEstadoPaciente.deAlta)
                    Text("Todos").tag(FiltroEstadoPaciente.todos)
                }
                .pickerStyle(.segmented)

                Menu {
                    ForEach(CriterioOrdenPaciente.allCases) { item in
                        Button {
                            orden = item
                        } label: {
                            HStack {
                                Text(item.rawValue)
                                if orden == item { Image(systemName: "checkmark") }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.up.arrow.down")
                        Text(orden.rawValue)
                    }
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(TemaSalud.tarjeta)
                    .clipShape(Capsule())
                }
                .accessibilityLabel("Ordenar pacientes: \(orden.rawValue)")
            }
        }
    }

    // MARK: Fila Limpia de Paciente (§4.1 y §4.4)

    private func filaPaciente(_ paciente: Paciente) -> some View {
        let deuda = deudaPorPacienteID[paciente.id] ?? 0
        let resumenSesion = resumenSesionesPorPaciente[paciente.id]
        let desamb = SincroniaPacientesDominio.desambiguadorSiHomomino(paciente, en: pacientes)
        let subtituloSesion: String = {
            if let prox = resumenSesion?.proxima {
                return "Próxima sesión · \(SincroniaFormato.fechaCompacta(prox)) \(SincroniaFormato.hora(prox))"
            }
            if let porConf = resumenSesion?.porConfirmar {
                return "Por confirmar · \(SincroniaFormato.fechaCompacta(porConf)) \(SincroniaFormato.hora(porConf))"
            }
            if let ult = resumenSesion?.ultimaRealizada {
                return "Última sesión realizada · \(SincroniaFormato.fechaCompacta(ult))"
            }
            return "Sin sesiones"
        }()

        let importeTexto: String? = deuda > 0
            ? "Por cobrar \(SincroniaFormato.pesos(deuda))"
            : nil
        let importeColor: Color = TemaSalud.advertencia

        return Button {
            pacienteDetalle = paciente
        } label: {
            HStack(spacing: 12) {
                Circle()
                    .fill(TemaSalud.primario.opacity(0.14))
                    .frame(width: 40, height: 40)
                    .overlay {
                        Text(SincroniaFormato.inicialesPerfil(paciente.nombre).isEmpty ? String(paciente.nombre.prefix(1)).uppercased() : SincroniaFormato.inicialesPerfil(paciente.nombre))
                            .font(.subheadline.bold())
                            .foregroundStyle(TemaSalud.primario)
                    }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(paciente.nombre)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(dynamicTypeSize.isAccessibilitySize ? 2 : 1)
                            .minimumScaleFactor(0.88)

                        if !paciente.esActivo {
                            SincroniaPillBadge(texto: "Inactiva", color: .secondary)
                        }

                        if !dynamicTypeSize.isAccessibilitySize, let importeTexto {
                            Spacer(minLength: 8)
                            Text(importeTexto)
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(importeColor)
                                .fixedSize()
                        }
                    }

                    Text(desamb.map { "\(subtituloSesion) · \($0)" } ?? subtituloSesion)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? 2 : 1)
                        .truncationMode(.tail)

                    if dynamicTypeSize.isAccessibilitySize, let importeTexto {
                        Text(importeTexto)
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(importeColor)
                    }
                }
            }
            .padding(.vertical, 4)
            .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                pacienteAEliminarPorDeslizar = paciente
            } label: {
                Label("Eliminar", systemImage: "trash")
            }
            .accessibilityLabel("Eliminar a \(paciente.nombre)")
        }
    }

    private func eliminarPacienteDesdeLista(_ paciente: Paciente) {
        let idEliminado = paciente.id
        let nombreEliminado = paciente.nombre
        pacienteAEliminarPorDeslizar = nil
        context.delete(paciente)
        do {
            try context.save()
            SincroniaCloudManager.shared.registrarPacientesEliminadosLocalmente([idEliminado])
            SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
        } catch {
            mensajeAlerta = "No se pudo eliminar a \(nombreEliminado): \(error.localizedDescription)"
            mostrarAlerta = true
        }
    }

    // MARK: Importar / Exportar Archivos

    private func manejarArchivoImportado(_ resultado: Result<[URL], Error>) {
        switch resultado {
        case .failure(let error):
            mensajeAlerta = "No se pudo abrir el archivo: \(error.localizedDescription)"
            mostrarAlerta = true
        case .success(let urls):
            guard let url = urls.first else { return }
            let tieneAcceso = url.startAccessingSecurityScopedResource()
            defer { if tieneAcceso { url.stopAccessingSecurityScopedResource() } }
            do {
                let datos = try Data(contentsOf: url)
                if url.pathExtension.lowercased() == "xlsx" {
                    let filas = try SincroniaExcelReader.extraerFilasPrimeraHoja(desde: datos)
                    previewImportacion = ProcesadorPacientes.previsualizar(filas: filas, existentes: pacientes)
                } else {
                    guard let texto = String(data: datos, encoding: .utf8)
                            ?? String(data: datos, encoding: .isoLatin1)
                            ?? String(data: datos, encoding: .windowsCP1252) else {
                        mensajeAlerta = "No se pudo leer la codificación del archivo."
                        mostrarAlerta = true
                        return
                    }
                    previewImportacion = ProcesadorPacientes.previsualizar(texto: texto, existentes: pacientes)
                }
            } catch {
                mensajeAlerta = "Error al leer el archivo: \(error.localizedDescription)"
                mostrarAlerta = true
            }
        }
    }

    private func descargarPlantilla(excel: Bool) {
        do {
            let urls = excel
                ? try GestorExportacionSincronia.generarPlantillaImportacionPacientesExcel()
                : try GestorExportacionSincronia.generarPlantillaImportacionPacientesCSV()
            archivoCompartir = ArchivoCompartirSincronia(urls: urls)
        } catch {
            mensajeAlerta = "No se pudo generar la plantilla: \(error.localizedDescription)"
            mostrarAlerta = true
        }
    }

    private func exportarDatos(_ formato: FormatoExportacionSincronia) {
        do {
            let urls = try GestorExportacionSincronia.generarArchivos(
                formato: formato,
                pacientes: pacientes,
                citas: citas,
                pagos: pagos
            )
            archivoCompartir = ArchivoCompartirSincronia(urls: urls)
        } catch {
            mensajeAlerta = "No se pudo exportar: \(error.localizedDescription)"
            mostrarAlerta = true
        }
    }
}

// MARK: - Formulario Unificado de Creación / Edición de Paciente (§7)

struct FormularioPacienteView: View {
    var pacienteAEditar: Paciente? = nil
    var focoInicial: CampoFocoFormularioPaciente? = nil
    var alEliminar: (() -> Void)? = nil
    var alGuardar: ((Paciente) -> Void)? = nil

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Query private var pacientesExistentes: [Paciente]
    @Query private var todasLasCitas: [Cita]
    @Query private var todosLosPagos: [Pago]

    @State private var nombre = ""
    @State private var rut = ""
    @State private var direccion = ""
    @State private var telefono = ""
    @State private var correo = ""
    @State private var modalidad: ModalidadAtencion = .presencial
    @State private var valorSesion: Int = 35000
    @State private var valorSesionVacio = false

    // Menor de edad (conserva valores al cambiar toggle §4.2)
    @State private var esMenorDeEdad = false
    @State private var adultoResponsable = ""
    @State private var parentescoApoderado = "Madre"
    @State private var telefonoApoderado = ""
    @State private var correoBoleta = ""
    @State private var rutBoleta = ""

    // Boleta a tercero / empresa y otros datos
    @State private var boletaAOtro = false
    @State private var nombreBoleta = ""
    @State private var esActivo = true
    @State private var registrarFechaPrimeraSesion = false
    @State private var fechaPrimeraSesion: Date = Date()

    @State private var expandirMasDatos = false
    @State private var snapshotInicial = ""
    @State private var mostrarConfirmacionDescarte = false
    @State private var confirmarEliminar = false
    @State private var pacienteConflictoRUT: Paciente? = nil
    @State private var pacienteParaAbrirExistente: Paciente? = nil
    @State private var pacienteRecienGuardado: Paciente? = nil
    @State private var mostrarAgendarParaPacienteGuardado = false
    @State private var errorValidacion: String? = nil
    @FocusState private var campoEnfocado: CampoFocoFormularioPaciente?

    private let parentescos = ["Madre", "Padre", "Tutor legal", "Apoderado/a", "Familiar"]

    private var estadoActualFingerprint: String {
        [
            nombre, rut, direccion, telefono, correo, modalidad.rawValue,
            "\(valorSesion)", "\(valorSesionVacio)", "\(esMenorDeEdad)", adultoResponsable, parentescoApoderado,
            telefonoApoderado, correoBoleta, rutBoleta, "\(boletaAOtro)", nombreBoleta, "\(esActivo)",
            "\(registrarFechaPrimeraSesion)", registrarFechaPrimeraSesion ? SincroniaFormato.fechaCompacta(fechaPrimeraSesion) : ""
        ].joined(separator: "|")
    }

    private var hayCambiosSinGuardar: Bool {
        !snapshotInicial.isEmpty && estadoActualFingerprint != snapshotInicial
    }

    private var rutPacienteInvalido: Bool {
        let limpio = ValidadorRUT.limpiar(rut)
        return !limpio.isEmpty && !ValidadorRUT.esValido(limpio)
    }

    private var rutBoletaInvalido: Bool {
        let limpio = ValidadorRUT.limpiar(rutBoleta)
        return !limpio.isEmpty && !ValidadorRUT.esValido(limpio)
    }

    var body: some View {
        NavigationStack {
            Group {
                if let guardado = pacienteRecienGuardado {
                    vistaContinuacionPacienteGuardado(guardado)
                } else {
                    Form {
                if let err = errorValidacion {
                    Section {
                        Text(err)
                            .font(.subheadline)
                            .foregroundStyle(TemaSalud.alerta)
                    }
                }

                // 1. Datos personales (§4.2)
                Section("Datos personales") {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Nombre completo")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        TextField("Ej. Sofía Morales Castro", text: $nombre)
                            .textContentType(.name)
                            .textInputAutocapitalization(.words)
                            .focused($campoEnfocado, equals: .nombre)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("RUT (opcional para agendar)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        TextField("Ej. 16.420.315-8", text: $rut)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .focused($campoEnfocado, equals: .rut)
                            .onChange(of: rut) { _, nuevo in
                                let formateado = ValidadorRUT.formatear(nuevo)
                                if formateado != nuevo { rut = formateado }
                            }
                        if rutPacienteInvalido {
                            Text("Revisa el dígito verificador del RUT.")
                                .font(.caption)
                                .foregroundStyle(TemaSalud.alerta)
                        }
                    }
                }

                // 2. Contacto + Apoderado (§4.2)
                Section("Contacto") {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Teléfono / WhatsApp")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        TextField("+56 9 ...", text: $telefono)
                            .keyboardType(.phonePad)
                            .textContentType(.telephoneNumber)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Correo electrónico")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        TextField("nombre@correo.cl", text: $correo)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }

                    Toggle("Es menor de edad", isOn: $esMenorDeEdad)
                        .tint(TemaSalud.primario)

                    if esMenorDeEdad {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Nombre del apoderado")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            TextField("Nombre completo del adulto responsable", text: $adultoResponsable)
                                .textInputAutocapitalization(.words)
                                .focused($campoEnfocado, equals: .nombreReceptor)
                        }

                        Picker("Vínculo", selection: $parentescoApoderado) {
                            ForEach(parentescos, id: \.self) { p in
                                Text(p).tag(p)
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Teléfono del apoderado")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            TextField("+56 9 ...", text: $telefonoApoderado)
                                .keyboardType(.phonePad)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("RUT del apoderado (para boleta)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            TextField("Ej. 14.908.112-7", text: $rutBoleta)
                                .textInputAutocapitalization(.characters)
                                .autocorrectionDisabled()
                                .focused($campoEnfocado, equals: .rutReceptor)
                                .onChange(of: rutBoleta) { _, nuevo in
                                    let fmt = ValidadorRUT.formatear(nuevo)
                                    if fmt != nuevo { rutBoleta = fmt }
                                }
                            if rutBoletaInvalido {
                                Text("Revisa el dígito verificador del RUT del apoderado.")
                                    .font(.caption)
                                    .foregroundStyle(TemaSalud.alerta)
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Correo del apoderado (para boleta)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            TextField("apoderado@correo.cl", text: $correoBoleta)
                                .keyboardType(.emailAddress)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        }
                    }
                }

                // 3. Sesión habitual (§4.2)
                Section("Sesión habitual") {
                    Picker("Modalidad habitual", selection: $modalidad) {
                        ForEach(ModalidadAtencion.allCases) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)

                    VStack(alignment: .leading, spacing: 4) {
                        CampoPesosChileno(
                            titulo: "Valor de la sesión",
                            monto: $valorSesion,
                            estaVacio: $valorSesionVacio
                        )
                        if valorSesionVacio {
                            Text("Ingresa un valor para la sesión (puede ser $0).")
                                .font(.caption)
                                .foregroundStyle(TemaSalud.alerta)
                        }
                    }
                }

                // Más datos opcionales / menos frecuentes
                Section {
                    DisclosureGroup("Más datos", isExpanded: $expandirMasDatos) {
                        if !esMenorDeEdad {
                            Toggle("Emitir boleta a nombre de otra persona o empresa", isOn: $boletaAOtro)
                                .tint(TemaSalud.primario)

                            if boletaAOtro {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Nombre o razón social del receptor")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                    TextField("Nombre o empresa", text: $nombreBoleta)
                                        .focused($campoEnfocado, equals: .nombreReceptor)
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    Text("RUT del receptor")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                    TextField("Ej. 76.842.190-3", text: $rutBoleta)
                                        .textInputAutocapitalization(.characters)
                                        .autocorrectionDisabled()
                                        .focused($campoEnfocado, equals: .rutReceptor)
                                        .onChange(of: rutBoleta) { _, nuevo in
                                            let fmt = ValidadorRUT.formatear(nuevo)
                                            if fmt != nuevo { rutBoleta = fmt }
                                        }
                                    if rutBoletaInvalido {
                                        Text("Revisa el dígito verificador del RUT del receptor.")
                                            .font(.caption)
                                            .foregroundStyle(TemaSalud.alerta)
                                    }
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Correo del receptor")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                    TextField("receptor@correo.cl", text: $correoBoleta)
                                        .keyboardType(.emailAddress)
                                        .textInputAutocapitalization(.never)
                                        .autocorrectionDisabled()
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Dirección o comuna (opcional)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            TextField("Ej. Providencia, Santiago", text: $direccion)
                        }

                        if pacienteAEditar != nil {
                            Toggle("Paciente activo", isOn: $esActivo)
                                .tint(TemaSalud.exito)
                        }

                        // Atenciones anteriores reubicado al final de Más datos (C11)
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Atenciones anteriores")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .padding(.top, 4)

                            if let pac = pacienteAEditar {
                                let primeraInfo = SincroniaPacientesDominio.primeraSesionEfectiva(para: pac, citas: todasLasCitas)
                                if let fechaAuto = primeraInfo.fecha, primeraInfo.esAutomaticaDesdeCita {
                                    LabeledContent("Primera sesión en agenda", value: SincroniaFormato.fechaCompacta(fechaAuto))
                                }
                            }

                            Toggle("Registrar fecha anterior al uso de Sincronía", isOn: $registrarFechaPrimeraSesion)
                                .tint(TemaSalud.primario)

                            if registrarFechaPrimeraSesion {
                                DatePicker(
                                    "Primera sesión",
                                    selection: $fechaPrimeraSesion,
                                    in: ...Date(),
                                    displayedComponents: .date
                                )
                            } else {
                                Text("Si aún no tiene sesiones anteriores, déjalo desactivado para no asignar la fecha de hoy.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                Section {
                    Button {
                        guardar()
                    } label: {
                        Text(pacienteAEditar == nil ? "Guardar paciente" : "Guardar cambios")
                    }
                    .buttonStyle(SincroniaPrimaryButtonStyle())
                    .disabled(nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    .listRowBackground(Color.clear)
                }

                if pacienteAEditar != nil {
                    Section {
                        Button("Eliminar paciente", role: .destructive) {
                            confirmarEliminar = true
                        }
                        .buttonStyle(SincroniaDestructiveButtonStyle())
                        .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                        .listRowBackground(Color.clear)
                    } footer: {
                        Text("Si solo dejará de atender temporalmente, puedes desactivar «Paciente activo» en Más datos sin eliminar su historial.")
                    }
                }
            }
                }
            }
            .navigationTitle(pacienteRecienGuardado != nil ? "Listo" : (pacienteAEditar == nil ? "Nuevo paciente" : "Editar paciente"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if pacienteRecienGuardado == nil {
                        Button("Cancelar") {
                            if hayCambiosSinGuardar {
                                mostrarConfirmacionDescarte = true
                            } else {
                                dismiss()
                            }
                        }
                    }
                }
            }
            .onAppear { cargarEstadoInicial() }
            .interactiveDismissDisabled(hayCambiosSinGuardar)
            .confirmationDialog("¿Descartar los cambios sin guardar?", isPresented: $mostrarConfirmacionDescarte, titleVisibility: .visible) {
                Button("Descartar cambios", role: .destructive) { dismiss() }
                Button("Seguir editando", role: .cancel) {}
            }
            .confirmationDialog(
                "¿Eliminar a \(pacienteAEditar?.nombre ?? "este paciente")?",
                isPresented: $confirmarEliminar,
                titleVisibility: .visible
            ) {
                Button("Eliminar paciente", role: .destructive) {
                    eliminarPacienteEditado()
                }
                Button("Cancelar", role: .cancel) {}
            } message: {
                let tieneHistorial = pacienteAEditar.map { pac in
                    todasLasCitas.contains { $0.pacienteID == pac.id } || todosLosPagos.contains { $0.pacienteID == pac.id }
                } ?? false
                Text(tieneHistorial
                     ? "Esta acción eliminará su ficha. Los registros históricos de sesiones y pagos permanecerán en el sistema."
                     : "Se quitará permanentemente de tu directorio.")
            }
            .alert(
                "Ya existe un paciente con este RUT",
                isPresented: Binding(get: { pacienteConflictoRUT != nil }, set: { if !$0 { pacienteConflictoRUT = nil } })
            ) {
                if let existente = pacienteConflictoRUT {
                    Button("Ver ficha existente") {
                        pacienteParaAbrirExistente = existente
                        pacienteConflictoRUT = nil
                    }
                }
                Button("Revisar datos", role: .cancel) {
                    pacienteConflictoRUT = nil
                }
            } message: {
                if let existente = pacienteConflictoRUT {
                    Text("El RUT \(ValidadorRUT.formatear(rut)) ya pertenece a \(existente.nombre). Revisa los datos antes de continuar.")
                }
            }
            .sheet(item: $pacienteParaAbrirExistente) { existente in
                DetallePacienteView(paciente: existente)
            }
            .sheet(isPresented: $mostrarAgendarParaPacienteGuardado) {
                if let pac = pacienteRecienGuardado {
                    FormularioCitaView(
                        pacientePreseleccionadoID: pac.id,
                        sugerirProximoDisponible: true,
                        alFinalizarGuardado: {
                            mostrarAgendarParaPacienteGuardado = false
                            dismiss()
                        }
                    )
                }
            }
        }
    }

    @ViewBuilder
    private func vistaContinuacionPacienteGuardado(_ pac: Paciente) -> some View {
        let sinPrimeraSesion = pac.fechaPrimeraSesionSinAntecedente || pac.fechaPrimeraSesion == nil
        ScrollView {
            VStack(spacing: 20) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(TemaSalud.exito)
                    .padding(.top, 28)

                VStack(spacing: 6) {
                    Text("Paciente guardado")
                        .font(.title2.bold())
                    Text(pac.nombre)
                        .font(.headline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                VStack(spacing: 12) {
                    Button {
                        mostrarAgendarParaPacienteGuardado = true
                    } label: {
                        Label(sinPrimeraSesion ? "Agendar primera sesión" : "Agendar sesión", systemImage: "calendar.badge.plus")
                    }
                    .buttonStyle(SincroniaPrimaryButtonStyle())

                    Button("Finalizar") {
                        dismiss()
                    }
                    .buttonStyle(SincroniaSecondaryButtonStyle())
                }
                .padding(.top, 6)
            }
            .padding(20)
        }
        .background(TemaSalud.fondoSuave)
    }

    private func cargarEstadoInicial() {
        if let p = pacienteAEditar {
            nombre = p.nombre
            rut = p.rut
            direccion = p.direccion
            telefono = p.telefono
            correo = p.correo
            modalidad = p.modalidad
            valorSesion = p.valorSesion
            valorSesionVacio = false
            esMenorDeEdad = p.esMenorDeEdad
            adultoResponsable = p.adultoResponsable
            parentescoApoderado = p.parentescoApoderado.isEmpty ? "Madre" : p.parentescoApoderado
            telefonoApoderado = p.telefonoApoderado
            correoBoleta = p.correoBoleta
            rutBoleta = p.rutBoleta
            boletaAOtro = p.boletaAOtro
            nombreBoleta = p.nombreBoleta
            esActivo = p.esActivo
            if let fPrim = p.fechaPrimeraSesion, !p.fechaPrimeraSesionSinAntecedente {
                registrarFechaPrimeraSesion = true
                fechaPrimeraSesion = fPrim
            } else {
                registrarFechaPrimeraSesion = false
                fechaPrimeraSesion = Date()
            }
            expandirMasDatos = boletaAOtro || !esActivo || !direccion.isEmpty || ((focoInicial == .rutReceptor || focoInicial == .nombreReceptor) && !esMenorDeEdad)
        }
        snapshotInicial = estadoActualFingerprint
        if let foco = focoInicial {
            let focoResuelto: CampoFocoFormularioPaciente
            if foco == .rutReceptor, let p = pacienteAEditar, !p.esMenorDeEdad && !p.boletaAOtro {
                focoResuelto = .rut
            } else {
                focoResuelto = foco
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                campoEnfocado = focoResuelto
            }
        }
    }

    private func eliminarPacienteEditado() {
        guard let p = pacienteAEditar else { return }
        let idEliminado = p.id
        context.delete(p)
        do {
            try context.save()
            SincroniaCloudManager.shared.registrarPacientesEliminadosLocalmente([idEliminado])
            SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
            dismiss()
            alEliminar?()
        } catch {
            errorValidacion = "No pudimos eliminar la ficha: \(error.localizedDescription)"
        }
    }

    private func guardar() {
        errorValidacion = nil
        let nombreLimpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !nombreLimpio.isEmpty else {
            errorValidacion = "Ingresa el nombre del paciente."
            campoEnfocado = .nombre
            return
        }
        if valorSesionVacio {
            errorValidacion = "Ingresa el valor de la sesión (puede ser $0)."
            return
        }
        let rutLimpio = ValidadorRUT.limpiar(rut)
        if !rutLimpio.isEmpty && !ValidadorRUT.esValido(rutLimpio) {
            errorValidacion = "El RUT del paciente no es válido."
            campoEnfocado = .rut
            return
        }
        if !ValidadorRUT.limpiar(rutBoleta).isEmpty && !ValidadorRUT.esValido(rutBoleta) {
            errorValidacion = "El RUT del receptor de boleta no es válido."
            if !esMenorDeEdad && boletaAOtro { expandirMasDatos = true }
            campoEnfocado = .rutReceptor
            return
        }

        // Bloqueo limpio ante duplicado por RUT del mismo paciente (hermanos con igual apoderado permitidos)
        if let conflicto = SincroniaPacientesDominio.detectarConflictoRUT(
            rutIngresado: rut,
            excluyendoID: pacienteAEditar?.id,
            en: pacientesExistentes
        ) {
            pacienteConflictoRUT = conflicto
            return
        }

        let rutFormateado = rutLimpio.isEmpty ? "" : ValidadorRUT.formatear(rut)
        let rutBoletaFormateado = ValidadorRUT.limpiar(rutBoleta).isEmpty ? "" : ValidadorRUT.formatear(rutBoleta)

        do {
            if let p = pacienteAEditar {
                p.nombre = nombreLimpio
                p.rut = rutFormateado
                p.direccion = direccion.trimmingCharacters(in: .whitespacesAndNewlines)
                p.telefono = telefono.trimmingCharacters(in: .whitespacesAndNewlines)
                p.correo = correo.trimmingCharacters(in: .whitespacesAndNewlines)
                p.modalidad = modalidad
                p.valorSesion = max(0, valorSesion)
                p.esMenorDeEdad = esMenorDeEdad
                p.adultoResponsable = adultoResponsable.trimmingCharacters(in: .whitespacesAndNewlines)
                p.parentescoApoderado = parentescoApoderado
                p.telefonoApoderado = telefonoApoderado.trimmingCharacters(in: .whitespacesAndNewlines)
                p.correoBoleta = correoBoleta.trimmingCharacters(in: .whitespacesAndNewlines)
                p.rutBoleta = rutBoletaFormateado
                p.boletaAOtro = esMenorDeEdad ? false : boletaAOtro
                p.nombreBoleta = esMenorDeEdad ? adultoResponsable.trimmingCharacters(in: .whitespacesAndNewlines) : nombreBoleta.trimmingCharacters(in: .whitespacesAndNewlines)
                p.esActivo = esActivo
                p.fechaPrimeraSesion = registrarFechaPrimeraSesion ? fechaPrimeraSesion : nil
                p.fechaPrimeraSesionSinAntecedente = !registrarFechaPrimeraSesion

                try context.save()
                SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
                alGuardar?(p)
                dismiss()
            } else {
                let nuevo = Paciente(
                    nombre: nombreLimpio,
                    rut: rutFormateado,
                    direccion: direccion.trimmingCharacters(in: .whitespacesAndNewlines),
                    adultoResponsable: adultoResponsable.trimmingCharacters(in: .whitespacesAndNewlines),
                    telefono: telefono.trimmingCharacters(in: .whitespacesAndNewlines),
                    correo: correo.trimmingCharacters(in: .whitespacesAndNewlines),
                    valorSesion: max(0, valorSesion),
                    modalidad: modalidad,
                    fechaRegistro: Date(),
                    fechaPrimeraSesion: registrarFechaPrimeraSesion ? fechaPrimeraSesion : nil,
                    fechaPrimeraSesionSinAntecedente: !registrarFechaPrimeraSesion,
                    esActivo: true,
                    esMenorDeEdad: esMenorDeEdad,
                    parentescoApoderado: parentescoApoderado,
                    telefonoApoderado: telefonoApoderado.trimmingCharacters(in: .whitespacesAndNewlines),
                    boletaAOtro: esMenorDeEdad ? false : boletaAOtro,
                    nombreBoleta: esMenorDeEdad ? adultoResponsable.trimmingCharacters(in: .whitespacesAndNewlines) : nombreBoleta.trimmingCharacters(in: .whitespacesAndNewlines),
                    rutBoleta: rutBoletaFormateado,
                    correoBoleta: correoBoleta.trimmingCharacters(in: .whitespacesAndNewlines)
                )
                context.insert(nuevo)
                try context.save()
                SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
                GestorNotificaciones.reprogramarRecordatorioInactividad(context: context)
                if let alGuardar {
                    alGuardar(nuevo)
                    dismiss()
                } else {
                    snapshotInicial = estadoActualFingerprint
                    pacienteRecienGuardado = nuevo
                }
            }
        } catch {
            errorValidacion = "No pudimos guardar los datos en este dispositivo: \(error.localizedDescription)"
        }
    }
}

// MARK: - Detalle de Paciente (Corrige Discrepancia #4 y Unifica Edición §7)

struct DetallePacienteView: View {
    let paciente: Paciente

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @Query(sort: \Cita.fecha, order: .reverse) private var todasLasCitas: [Cita]
    @Query(sort: \Pago.fecha, order: .reverse) private var todosLosPagos: [Pago]

    @State private var mostrarEditar = false
    @State private var mostrarNuevaCita = false
    @State private var mostrarNuevoPago = false
    @State private var citaParaPago: Cita? = nil
    @State private var citaDetalle: Cita? = nil
    @State private var pagoDetalle: Pago? = nil
    @State private var contextoCobroPreview: ContextoEnvioCobro? = nil
    @State private var expandirPorCobrar = false
    @State private var expandirHistorial = false
    @State private var expandirPagos = false
    @State private var verTodoHistorial = false
    @State private var verTodosPagos = false
    @State private var errorContactoMensaje: String? = nil
    @State private var canalContactoDialogo: CanalContactoPaciente? = nil
    @State private var canalPlantillaSheet: CanalContactoPaciente? = nil

    private enum CanalContactoPaciente: String, Identifiable {
        case whatsapp
        case correo
        var id: String { rawValue }
        var titulo: String { self == .whatsapp ? "WhatsApp" : "Correo electrónico" }
    }

    private var citasDelPaciente: [Cita] {
        todasLasCitas.filter { $0.pacienteID == paciente.id }
    }

    private var pagosDelPaciente: [Pago] {
        todosLosPagos.filter { $0.pacienteID == paciente.id }
    }

    private var pagosPorCita: [UUID: [Pago]] {
        var dict: [UUID: [Pago]] = [:]
        for p in pagosDelPaciente {
            if let cid = p.citaID { dict[cid, default: []].append(p) }
        }
        return dict
    }

    /// Sesiones pasadas aún marcadas como Agendada (NUNCA se muestran bajo Próximas).
    private var citasPorConfirmar: [Cita] {
        let now = Date()
        return citasDelPaciente
            .filter { SincroniaReglasSesion.esPasadaSinConfirmar($0, ahora: now) }
            .sorted { $0.fecha < $1.fecha }
    }

    /// Únicamente sesiones futuras o en curso.
    private var proximasSesiones: [Cita] {
        let now = Date()
        return citasDelPaciente
            .filter { SincroniaReglasSesion.esAgendadaVigente($0, ahora: now) }
            .sorted { $0.fecha < $1.fecha }
    }

    private var historialSesiones: [Cita] {
        citasDelPaciente
            .filter { $0.estado != .agendada }
            .sorted { $0.fecha > $1.fecha }
    }

    private var itemsPorCobrar: [ItemPorCobrar] {
        citasDelPaciente
            .filter { $0.habilitaCobroYBoleta }
            .compactMap { cita -> ItemPorCobrar? in
                let s = SincroniaReglasSesion.saldoCita(cita, pagosCita: pagosPorCita[cita.id] ?? [], paciente: paciente)
                guard s.saldoPendiente > 0 else { return nil }
                return ItemPorCobrar(
                    cita: cita,
                    paciente: paciente,
                    totalPagado: s.totalPagado,
                    montoPendiente: s.saldoPendiente,
                    esSaldoParcial: s.tieneAbonoParcial
                )
            }
            .sorted { $0.cita.fecha > $1.cita.fecha }
    }

    private var totalPorCobrar: Int {
        itemsPorCobrar.reduce(0) { $0 + $1.montoPendiente }
    }

    var body: some View {
        NavigationStack {
            List {
                // Ficha resumida
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(paciente.nombre)
                                .font(.title3.bold())
                            Spacer()
                            SincroniaPillBadge(
                                texto: paciente.esActivo ? "Activo" : "Inactiva",
                                color: paciente.esActivo ? TemaSalud.exito : .secondary
                            )
                        }
                        Text("\(paciente.modalidad.rawValue) · Valor de sesión \(SincroniaFormato.pesos(paciente.valorSesion))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if !paciente.esActivo {
                            Text("Persona inactiva · Puedes consultar su historial y resolver operaciones pendientes o reactivarla desde Editar.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if !paciente.rut.isEmpty {
                            Text("RUT \(paciente.rut)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if paciente.esMenorDeEdad {
                            Text("Apoderado (\(paciente.parentescoApoderado)): \(paciente.adultoResponsable)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else if paciente.boletaAOtro, !paciente.nombreBoleta.isEmpty {
                            Text("Boleta a nombre de: \(paciente.nombreBoleta)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        let infoPrimera = SincroniaPacientesDominio.primeraSesionEfectiva(para: paciente, citas: citasDelPaciente)
                        if let fechaPrim = infoPrimera.fecha {
                            if let citaOrigen = infoPrimera.citaOrigen {
                                Button {
                                    citaDetalle = citaOrigen
                                } label: {
                                    HStack(spacing: 6) {
                                        Text("Primera sesión · \(SincroniaFormato.fechaCompacta(fechaPrim))")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(TemaSalud.primario)
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(.secondary)
                                    }
                                    .frame(minHeight: 32)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            } else {
                                Text("Primera sesión registrada · \(SincroniaFormato.fechaCompacta(fechaPrim))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } else {
                            Text("Sin sesiones registradas aún")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)

                    let tieneDeudaOPendiente = !itemsPorCobrar.isEmpty || !proximasSesiones.isEmpty
                    let tituloPago = !itemsPorCobrar.isEmpty ? "Registrar pago" : "Registrar anticipo"
                    let botonesFichaHorizontal: some View = HStack(spacing: 12) {
                        if paciente.esActivo {
                            Button {
                                mostrarNuevaCita = true
                            } label: {
                                Text("Agendar")
                                    .lineLimit(1)
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                            .buttonStyle(SincroniaPrimaryButtonStyle(minHeight: 48, cornerRadius: 14, compacto: true))
                        }

                        if tieneDeudaOPendiente {
                            Button {
                                mostrarNuevoPago = true
                            } label: {
                                Text(tituloPago)
                                    .lineLimit(1)
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                            .buttonStyle(SincroniaSecondaryButtonStyle(color: TemaSalud.exito, minHeight: 48, cornerRadius: 14, compacto: true))
                        }
                    }

                    let botonesFichaApilados: some View = VStack(spacing: 12) {
                        if paciente.esActivo {
                            Button {
                                mostrarNuevaCita = true
                            } label: {
                                Text("Agendar")
                            }
                            .buttonStyle(SincroniaPrimaryButtonStyle(minHeight: 48, cornerRadius: 14, compacto: true))
                        }

                        if tieneDeudaOPendiente {
                            Button {
                                mostrarNuevoPago = true
                            } label: {
                                Text(tituloPago)
                            }
                            .buttonStyle(SincroniaSecondaryButtonStyle(color: TemaSalud.exito, minHeight: 48, cornerRadius: 14, compacto: true))
                        }
                    }

                    if dynamicTypeSize.isAccessibilitySize {
                        botonesFichaApilados
                    } else {
                        ViewThatFits(in: .horizontal) {
                            botonesFichaHorizontal
                            botonesFichaApilados
                        }
                    }
                }

                // Contacto (C03: componente único alineado con WhatsApp y Correo electrónico)
                let telContacto = paciente.telefonoContacto.trimmingCharacters(in: .whitespacesAndNewlines)
                let mailContacto = paciente.correoContacto.trimmingCharacters(in: .whitespacesAndNewlines)
                if !telContacto.isEmpty || !mailContacto.isEmpty {
                    Section("Contacto") {
                        if !telContacto.isEmpty {
                            SincroniaFilaContactoAccion(
                                titulo: "WhatsApp",
                                valor: telContacto,
                                icono: "message"
                            ) {
                                let limpio = normalizarTelefonoWhatsApp(telContacto)
                                guard !limpio.isEmpty else {
                                    errorContactoMensaje = "El número de teléfono de este paciente no tiene un formato válido para WhatsApp."
                                    return
                                }
                                canalContactoDialogo = .whatsapp
                            }
                        }
                        if !mailContacto.isEmpty {
                            SincroniaFilaContactoAccion(
                                titulo: "Correo electrónico",
                                valor: mailContacto,
                                icono: "envelope"
                            ) {
                                let partes = mailContacto.split(separator: "@")
                                guard partes.count == 2,
                                      !partes[0].isEmpty,
                                      partes[1].contains(".") else {
                                    errorContactoMensaje = "La dirección de correo electrónico no tiene un formato válido."
                                    return
                                }
                                canalContactoDialogo = .correo
                            }
                        }
                    }
                }

                // Por cobrar real (minimizado por defecto, desplegable con un toque)
                if !itemsPorCobrar.isEmpty {
                    Section {
                        DisclosureGroup(isExpanded: $expandirPorCobrar) {
                            ForEach(itemsPorCobrar) { item in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(SincroniaFormato.fechaCompacta(item.cita.fecha)) · \(SincroniaFormato.hora(item.cita.fecha))")
                                            .font(.subheadline.weight(.medium))
                                        Text(item.esSaldoParcial ? "Saldo pendiente" : "Sesión realizada")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text(SincroniaFormato.pesos(item.montoPendiente))
                                        .font(.subheadline.bold().monospacedDigit())
                                    Button("Registrar pago") {
                                        citaParaPago = item.cita
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                }
                            }
                            Button {
                                contextoCobroPreview = ContextoEnvioCobro(
                                    paciente: paciente,
                                    nombreFallback: paciente.nombre,
                                    items: itemsPorCobrar,
                                    totalPendiente: totalPorCobrar
                                )
                            } label: {
                                Label("Solicitar pago", systemImage: "paperplane")
                            }
                        } label: {
                            HStack {
                                Text("Por cobrar")
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Text("\(SincroniaFormato.pesos(totalPorCobrar)) · \(itemsPorCobrar.count)")
                                    .font(.subheadline.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(TemaSalud.advertencia)
                            }
                        }
                    }
                }

                // Pasadas por confirmar (estrictamente separadas de Próximas)
                if !citasPorConfirmar.isEmpty {
                    Section("Asistencia por confirmar (\(citasPorConfirmar.count))") {
                        ForEach(citasPorConfirmar) { cita in
                            filaCitaPaciente(cita)
                        }
                    }
                }

                // Próximas sesiones reales
                Section("Próximas sesiones") {
                    if proximasSesiones.isEmpty {
                        Text("No tiene sesiones futuras agendadas.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(proximasSesiones) { cita in
                            filaCitaPaciente(cita)
                        }
                    }
                }

                // Historial reciente (minimizado por defecto, desplegable con un toque)
                if !historialSesiones.isEmpty {
                    let visiblesHist = verTodoHistorial ? historialSesiones : Array(historialSesiones.prefix(10))
                    Section {
                        DisclosureGroup(isExpanded: $expandirHistorial) {
                            ForEach(visiblesHist) { cita in
                                filaCitaPaciente(cita)
                            }
                            if historialSesiones.count > 10 && !verTodoHistorial {
                                Button("Ver las \(historialSesiones.count) sesiones") {
                                    verTodoHistorial = true
                                }
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(TemaSalud.primario)
                            }
                        } label: {
                            HStack {
                                Text("Historial reciente")
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Text("\(historialSesiones.count)")
                                    .font(.subheadline.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                // Pagos y boletas (minimizado por defecto, desplegable con un toque)
                if !pagosDelPaciente.isEmpty {
                    let visiblesPagos = verTodosPagos ? pagosDelPaciente : Array(pagosDelPaciente.prefix(10))
                    Section {
                        DisclosureGroup(isExpanded: $expandirPagos) {
                            ForEach(visiblesPagos) { pago in
                                filaPagoPaciente(pago)
                            }
                            if pagosDelPaciente.count > 10 && !verTodosPagos {
                                Button("Ver los \(pagosDelPaciente.count) movimientos") {
                                    verTodosPagos = true
                                }
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(TemaSalud.primario)
                            }
                        } label: {
                            HStack {
                                Text("Pagos y boletas")
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Text("\(pagosDelPaciente.count)")
                                    .font(.subheadline.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Ficha de paciente")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cerrar") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Editar") {
                        mostrarEditar = true
                    }
                    .fontWeight(.semibold)
                }
            }
            .sheet(isPresented: $mostrarEditar) {
                FormularioPacienteView(pacienteAEditar: paciente, alEliminar: {
                    dismiss()
                })
            }
            .sheet(isPresented: $mostrarNuevaCita) {
                FormularioCitaView(pacientePreseleccionadoID: paciente.id)
            }
            .sheet(isPresented: $mostrarNuevoPago) {
                FormularioPagoView(pacientePreseleccionadoID: paciente.id)
            }
            .sheet(item: $citaParaPago) { c in
                FormularioPagoView(citaPreseleccionada: c)
            }
            .sheet(item: $citaDetalle) { c in
                DetalleCitaView(cita: c)
            }
            .sheet(item: $pagoDetalle) { p in
                DetallePagoView(pago: p)
            }
            .sheet(item: $contextoCobroPreview) { ctx in
                ModalEnviarCobroPreviewView(contexto: ctx) { _ in
                    mostrarEditar = true
                }
            }
            .confirmationDialog(
                canalContactoDialogo?.titulo ?? "Contactar paciente",
                isPresented: Binding(
                    get: { canalContactoDialogo != nil },
                    set: { if !$0 { canalContactoDialogo = nil } }
                ),
                titleVisibility: .visible
            ) {
                if let canal = canalContactoDialogo {
                    Button("Enviar mensaje") {
                        canalContactoDialogo = nil
                        abrirContactoDirecto(canal: canal, asunto: "", mensaje: "")
                    }
                    Button("Enviar mensaje predeterminado") {
                        canalContactoDialogo = nil
                        canalPlantillaSheet = canal
                    }
                }
                Button("Cancelar", role: .cancel) {
                    canalContactoDialogo = nil
                }
            }
            .sheet(item: $canalPlantillaSheet) { canal in
                SelectorPlantillaContactoPacienteSheet(
                    paciente: paciente,
                    esWhatsApp: canal == .whatsapp,
                    citaReferencia: proximasSesiones.first ?? citasDelPaciente.first,
                    ultimoPago: pagosDelPaciente.first,
                    montoPendiente: itemsPorCobrar.reduce(0) { $0 + $1.montoPendiente },
                    citasPendientes: itemsPorCobrar.map(\.cita)
                ) { asunto, mensaje in
                    abrirContactoDirecto(canal: canal, asunto: asunto, mensaje: mensaje)
                }
            }
            .alert(
                "No pudimos abrir el contacto",
                isPresented: Binding(
                    get: { errorContactoMensaje != nil },
                    set: { if !$0 { errorContactoMensaje = nil } }
                )
            ) {
                Button("Entendido", role: .cancel) { errorContactoMensaje = nil }
            } message: {
                Text(errorContactoMensaje ?? "")
            }
        }
    }

    private func abrirContactoDirecto(canal: CanalContactoPaciente, asunto: String, mensaje: String) {
        switch canal {
        case .whatsapp:
            let telContacto = paciente.telefonoContacto.trimmingCharacters(in: .whitespacesAndNewlines)
            GestorWhatsApp.enviarMensaje(telefono: telContacto, mensaje: mensaje) { ok in
                if !ok {
                    errorContactoMensaje = "No pudimos abrir WhatsApp en este dispositivo."
                }
            }
        case .correo:
            let mailContacto = paciente.correoContacto.trimmingCharacters(in: .whitespacesAndNewlines)
            let preferirGmail = UserDefaults.standard.bool(forKey: "preferir_gmail_envio")
            GestorCorreo.enviar(
                a: mailContacto,
                asunto: asunto,
                cuerpo: mensaje,
                preferirGmail: preferirGmail
            ) { ok in
                if !ok {
                    errorContactoMensaje = "No pudimos abrir una aplicación de correo configurada en este dispositivo."
                }
            }
        }
    }

    @ViewBuilder
    private func filaCitaPaciente(_ cita: Cita) -> some View {
        let pagosDeCita = pagosPorCita[cita.id] ?? []
        let saldo = SincroniaReglasSesion.saldoCita(cita, pagosCita: pagosDeCita, paciente: paciente)
        let ahora = Date()

        let estadoAsistenciaTexto: String = {
            if SincroniaReglasSesion.esPasadaSinConfirmar(cita, ahora: ahora) {
                return "Por confirmar"
            }
            if SincroniaReglasSesion.estaEnCurso(cita, ahora: ahora) {
                return "En horario de sesión"
            }
            switch cita.estado {
            case .agendada: return "Agendada"
            case .realizada: return "Realizada"
            case .inasistencia: return "No asistió"
            case .cancelada: return "Cancelada"
            }
        }()

        let estadoAsistenciaColor: Color = {
            if SincroniaReglasSesion.esPasadaSinConfirmar(cita, ahora: ahora) {
                return TemaSalud.advertencia
            }
            switch cita.estado {
            case .agendada: return TemaSalud.primario
            case .realizada: return TemaSalud.exito
            case .inasistencia: return TemaSalud.advertencia
            case .cancelada: return .secondary
            }
        }()

        let estadoFinancieroSecundario: String? = {
            if cita.estado == .cancelada {
                return pagosDeCita.isEmpty ? nil : "Abono registrado"
            }
            if cita.estado == .inasistencia && !cita.cobrarInasistencia {
                return pagosDeCita.isEmpty ? nil : "Pago registrado"
            }
            if saldo.saldoPendiente > 0 && cita.habilitaCobroYBoleta {
                if saldo.tieneAbonoParcial {
                    return "Abono registrado · Por cobrar \(SincroniaFormato.pesos(saldo.saldoPendiente))"
                }
                return "Por cobrar \(SincroniaFormato.pesos(saldo.saldoPendiente))"
            }
            if !pagosDeCita.isEmpty {
                return saldo.tieneAbonoParcial ? "Abono registrado" : "Pagada"
            }
            return nil
        }()

        Button {
            citaDetalle = cita
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(SincroniaFormato.fechaCompacta(cita.fecha)) · \(SincroniaFormato.hora(cita.fecha))")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                    if let sec = estadoFinancieroSecundario {
                        Text("\(cita.modalidad.rawValue) · \(sec)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Text(cita.modalidad.rawValue)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                SincroniaPillBadge(texto: estadoAsistenciaTexto, color: estadoAsistenciaColor)
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func filaPagoPaciente(_ pago: Pago) -> some View {
        let estadoBoleta = pago.boletaEmitida
            ? (pago.folioBoleta.map { "Boleta N° \(String($0))" } ?? "Emitida")
            : "Por emitir"
        Button {
            pagoDetalle = pago
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(SincroniaFormato.fechaCompacta(pago.fecha)) · \(pago.medio)")
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                    Text(estadoBoleta)
                        .font(.caption)
                        .foregroundStyle(pago.boletaEmitida ? TemaSalud.exito : .secondary)
                }
                Spacer()
                Text(SincroniaFormato.pesos(pago.monto))
                    .font(.subheadline.bold().monospacedDigit())
                    .foregroundStyle(.primary)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Duplicados y Fusión Segura

struct DuplicatePatientsSheetView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Query(sort: \Paciente.nombre) private var pacientes: [Paciente]
    @Query private var citas: [Cita]
    @Query private var pagos: [Pago]

    @State private var principalPorGrupo: [String: PersistentIdentifier] = [:]
    @State private var gruposOmitidosEnSesion: Set<String> = []
    @State private var mensajeFusion: String? = nil
    @State private var errorFusion: String? = nil

    private var gruposDuplicados: [SincroniaPacientesDominio.GrupoDuplicadoPaciente] {
        SincroniaPacientesDominio.gruposDuplicadosParaRevision(en: pacientes)
            .filter { $0.motivo == .mismoRUT || !gruposOmitidosEnSesion.contains($0.clave) }
    }

    var body: some View {
        NavigationStack {
            List {
                if let err = errorFusion {
                    Section {
                        Label(err, systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(TemaSalud.alerta)
                    }
                }

                if let msg = mensajeFusion {
                    Section {
                        Label(msg, systemImage: "checkmark.circle.fill")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(TemaSalud.exito)
                    }
                }

                if gruposDuplicados.isEmpty {
                    ContentUnavailableView(
                        "Sin duplicados por revisar",
                        systemImage: "checkmark.circle",
                        description: Text("No se detectaron fichas duplicadas pendientes de fusionar.")
                    )
                } else {
                    ForEach(gruposDuplicados) { grupo in
                        let principalElegido = principalSeleccionado(para: grupo)
                        Section {
                            ForEach(grupo.pacientes, id: \.persistentModelID) { pac in
                                let esPrincipal = pac.persistentModelID == principalElegido?.persistentModelID
                                let nCitas = citas.filter { $0.pacienteID == pac.id }.count
                                let nPagos = pagos.filter { $0.pacienteID == pac.id }.count
                                let resumenRut = pac.rut.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                    ? "Sin RUT"
                                    : ValidadorRUT.formatear(pac.rut)
                                Button {
                                    principalPorGrupo[grupo.clave] = pac.persistentModelID
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: esPrincipal ? "checkmark.circle.fill" : "circle")
                                            .font(.title3)
                                            .foregroundStyle(esPrincipal ? TemaSalud.primario : .secondary)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(pac.nombre)
                                                .font(.headline)
                                                .foregroundStyle(.primary)
                                            Text("\(resumenRut) · \(SincroniaFormato.pesos(pac.valorSesion)) · \(nCitas) citas · \(nPagos) pagos")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer(minLength: 8)
                                        Text(esPrincipal ? "Conservar" : "Elegir")
                                            .font(.caption.weight(.semibold))
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .background(esPrincipal ? TemaSalud.primario.opacity(0.16) : Color.secondary.opacity(0.12))
                                            .foregroundStyle(esPrincipal ? TemaSalud.primario : .secondary)
                                            .clipShape(Capsule())
                                    }
                                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.borderless)
                                .listRowBackground(esPrincipal ? TemaSalud.primario.opacity(0.06) : nil)
                                .accessibilityAddTraits(esPrincipal ? .isSelected : [])
                            }
                            if let principal = principalElegido, grupo.pacientes.count > 1 {
                                Button {
                                    combinar(grupo: grupo.pacientes, principal: principal)
                                } label: {
                                    Text("Combinar conservando a \(principal.nombre)")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity, minHeight: 38)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(TemaSalud.primario)
                                .padding(.vertical, 4)
                            }
                            if grupo.motivo != .mismoRUT {
                                Button(role: .cancel) {
                                    gruposOmitidosEnSesion.insert(grupo.clave)
                                } label: {
                                    Text("No son duplicados")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.borderless)
                            }
                        } header: {
                            Text(grupo.tituloSeccion)
                        } footer: {
                            Text("Toca la ficha que deseas conservar antes de combinar. Las citas, pagos, RUT y datos de contacto faltantes se reunirán en ella.")
                        }
                    }
                }
            }
            .navigationTitle("Pacientes duplicados")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }

    private func principalSeleccionado(para grupo: SincroniaPacientesDominio.GrupoDuplicadoPaciente) -> Paciente? {
        if let pidGuardado = principalPorGrupo[grupo.clave],
           let encontrado = grupo.pacientes.first(where: { $0.persistentModelID == pidGuardado }) {
            return encontrado
        }
        return grupo.pacientes.max { a, b in
            let scoreA = citas.filter { $0.pacienteID == a.id }.count + pagos.filter { $0.pacienteID == a.id }.count + (ValidadorRUT.esValido(a.rut) ? 1 : 0)
            let scoreB = citas.filter { $0.pacienteID == b.id }.count + pagos.filter { $0.pacienteID == b.id }.count + (ValidadorRUT.esValido(b.rut) ? 1 : 0)
            if scoreA != scoreB { return scoreA < scoreB }
            return a.fechaRegistro > b.fechaRegistro
        } ?? grupo.pacientes.first
    }

    private func combinar(grupo: [Paciente], principal: Paciente) {
        errorFusion = nil
        let principalID = principal.id.uuidString
        let nombrePrincipal = principal.nombre
        SincroniaCloudManager.shared.iniciarFusionPacientesLocal()
        do {
            let resultado = try SincroniaPacientesDominio.fusionarPacientesDetalleEstricto(
                grupo: grupo,
                principal: principal,
                citas: citas,
                pagos: pagos,
                context: context
            )
            guard resultado.eliminadosLocales > 0 else {
                SincroniaCloudManager.shared.finalizarSoloBanderaFusionSiVacio()
                return
            }
            let secIDsList = resultado.idsNubeEliminados.map(\.uuidString)
            if !resultado.idsNubeEliminados.isEmpty {
                SincroniaCloudManager.shared.registrarPacientesEliminadosLocalmente(resultado.idsNubeEliminados)
            }
            mensajeFusion = "Fichas combinadas en \(nombrePrincipal)."
            if secIDsList.isEmpty {
                SincroniaCloudManager.shared.finalizarSoloBanderaFusionSiVacio()
                SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
            } else {
                Task {
                    await SincroniaCloudManager.shared.finalizarFusionPacientesYSincronizar(
                        primaryId: principalID,
                        secondaryIds: secIDsList,
                        context: context
                    )
                }
            }
        } catch {
            SincroniaCloudManager.shared.finalizarSoloBanderaFusionSiVacio()
            errorFusion = "No pudimos completar la fusión en este dispositivo: \(error.localizedDescription)"
        }
    }
}

// MARK: - Importación Segura con Previsualización y Resumen (§7)

struct CandidatoImportacionPaciente: Identifiable {
    let id = UUID()
    let nombre: String
    let rut: String
    let modalidad: ModalidadAtencion
    let valorSesion: Int
    let telefono: String
    let correo: String
    let direccion: String
    let esMenor: Bool
    let apoderado: String
    let rutBoleta: String
    let correoBoleta: String
    var fechaPrimeraSesion: Date? = nil
}

struct PreviewImportacionPacientes: Identifiable {
    let id = UUID()
    let nuevos: [CandidatoImportacionPaciente]
    let omitidosPorRUT: [CandidatoImportacionPaciente]
    let filasConErrores: [String]
}

struct ModalPreviewImportacionPacientesView: View {
    let preview: PreviewImportacionPacientes
    let alConfirmar: (Int, [UUID]) -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        NavigationStack {
            List {
                Section("Resumen previo a importar") {
                    LabeledContent("Pacientes nuevos por crear", value: "\(preview.nuevos.count)")
                    LabeledContent("Ya existen por RUT (se omitirán)", value: "\(preview.omitidosPorRUT.count)")
                    LabeledContent("Filas con datos incompletos", value: "\(preview.filasConErrores.count)")
                }

                if !preview.nuevos.isEmpty {
                    Section("Nuevos pacientes (\(preview.nuevos.count))") {
                        ForEach(preview.nuevos.prefix(15)) { item in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.nombre)
                                    .font(.subheadline.weight(.medium))
                                Text("\(item.rut.isEmpty ? "Sin RUT" : item.rut) · \(SincroniaFormato.pesos(item.valorSesion))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                if let fPrim = item.fechaPrimeraSesion {
                                    Text("Primera sesión: \(SincroniaFormato.fechaCompacta(fPrim))")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        if preview.nuevos.count > 15 {
                            Text("y \(preview.nuevos.count - 15) más...")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if !preview.omitidosPorRUT.isEmpty {
                    Section("Coincidencias por RUT omitidas") {
                        ForEach(preview.omitidosPorRUT.prefix(10)) { dup in
                            Text("\(dup.nombre) (\(dup.rut))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if !preview.filasConErrores.isEmpty {
                    Section("Observaciones") {
                        ForEach(preview.filasConErrores.prefix(10), id: \.self) { err in
                            Text(err)
                                .font(.caption)
                                .foregroundStyle(TemaSalud.advertencia)
                        }
                    }
                }

                if !preview.nuevos.isEmpty {
                    Section {
                        Button {
                            confirmar()
                        } label: {
                            HStack {
                                Spacer()
                                Text("Importar \(SincroniaFormato.plural(preview.nuevos.count, "paciente", "pacientes"))")
                                    .font(.headline)
                                Spacer()
                            }
                        }
                    }
                }
            }
            .navigationTitle("Confirmar importación")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") { dismiss() }
                }
            }
        }
    }

    private func confirmar() {
        let ids = ProcesadorPacientes.insertarCandidatos(preview.nuevos, en: context)
        dismiss()
        SincroniaNavegacionRouter.ejecutarTrasCerrarModal {
            alConfirmar(ids.count, ids)
        }
    }
}

struct PegarExcelView: View {
    @Binding var idsGenerados: [UUID]
    @Environment(\.dismiss) private var dismiss
    @Query private var pacientesExistentes: [Paciente]

    @State private var textoPegado = ""
    @State private var previewActual: PreviewImportacionPacientes? = nil

    var body: some View {
        NavigationStack {
            Form {
                Section("Pega tu listado desde Excel, Numbers o Google Sheets") {
                    TextEditor(text: $textoPegado)
                        .frame(minHeight: 160)
                        .font(.caption.monospaced())
                }
                Section {
                    Button("Revisar antes de importar") {
                        previewActual = ProcesadorPacientes.previsualizar(texto: textoPegado, existentes: pacientesExistentes)
                    }
                    .disabled(textoPegado.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                } footer: {
                    Text("Detecta columnas como Nombre, RUT, Teléfono, Correo, Valor sesión y Fecha de primera sesión. Los RUT ya existentes se omitirán sin sobrescribir fichas.")
                }
            }
            .navigationTitle("Pegar planilla")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") { dismiss() }
                }
            }
            .sheet(item: $previewActual) { preview in
                ModalPreviewImportacionPacientesView(preview: preview) { _, ids in
                    idsGenerados = ids
                    dismiss()
                }
            }
        }
    }
}

struct InstruccionesImportacionPacientesView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Columnas recomendadas") {
                    LabeledContent("Nombre", value: "Obligatoria")
                    LabeledContent("RUT", value: "Para evitar duplicados y emitir boletas")
                    LabeledContent("Teléfono", value: "Formato +56 9 ...")
                    LabeledContent("Correo", value: "Para envío de boletas y cobros")
                    LabeledContent("Valor sesión", value: "En pesos (ej. 40000)")
                    LabeledContent("Modalidad", value: "Presencial u Online")
                    LabeledContent("Fecha de primera sesión", value: "Opcional · DD/MM/AAAA (ej. 14/03/2024)")
                }
                Section("Reglas de seguridad") {
                    Text("Antes de guardar verás cuántos pacientes nuevos se crearán y cuántos se omitirán por tener el mismo RUT que una ficha existente. Tus pacientes actuales nunca se sobrescriben ni pierden historial.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Cómo importar pacientes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }
}

struct ProcesadorPacientes {
    static func parsearFilas(desde texto: String) -> [[String]] {
        let lineas = texto
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .components(separatedBy: "\n")
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

        return lineas.map { linea in
            if linea.contains("\t") {
                return linea.components(separatedBy: "\t").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            }
            let sep: Character = linea.filter({ $0 == ";" }).count >= linea.filter({ $0 == "," }).count ? ";" : ","
            return parsearLineaCSV(linea, separador: sep)
        }
    }

    private static func parsearLineaCSV(_ linea: String, separador: Character) -> [String] {
        var cols: [String] = []
        var actual = ""
        var enComillas = false
        for ch in linea {
            if ch == "\"" {
                enComillas.toggle()
            } else if ch == separador && !enComillas {
                cols.append(actual.trimmingCharacters(in: .whitespacesAndNewlines))
                actual = ""
            } else {
                actual.append(ch)
            }
        }
        cols.append(actual.trimmingCharacters(in: .whitespacesAndNewlines))
        return cols
    }

    enum ResultadoParseoFechaImportacion: Equatable {
        case vacia
        case valida(Date)
        case invalida
        case futura
    }

    static func parsearFechaPrimeraSesion(_ raw: String, referenciaHoy: Date = Date()) -> ResultadoParseoFechaImportacion {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return .vacia }

        let cal = SincroniaFormato.calendarioConsulta
        let inicioHoy = cal.startOfDay(for: referenciaHoy)

        // Soporta serial numérico de Excel (ej. 45365 para 14/03/2024)
        let numericCandidate = trimmed.replacingOccurrences(of: ",", with: ".")
        if let serial = Double(numericCandidate), serial.isFinite {
            let days = Int(floor(serial))
            // Fecha razonable entre 1950 (~18264) y ~2075 (64000), además rechaza 1..100 para no confundir números sueltos con fechas
            if days >= 18264, days <= 65000,
               let epoch = cal.date(from: DateComponents(year: 1899, month: 12, day: 30, hour: 12)),
               let fechaSerial = cal.date(byAdding: .day, value: days, to: epoch) {
                return cal.startOfDay(for: fechaSerial) > inicioHoy ? .futura : .valida(fechaSerial)
            }
            return .invalida
        }

        // Si viene con hora ISO o espacio ("2024-03-14 00:00:00" / "2024-03-14T...") nos quedamos con la parte de fecha
        let fechaParte: String = {
            if let tRange = trimmed.range(of: "T") {
                return String(trimmed[..<tRange.lowerBound])
            }
            if let spRange = trimmed.range(of: " ") {
                return String(trimmed[..<spRange.lowerBound])
            }
            return trimmed
        }()

        let formatos = ["dd/MM/yyyy", "d/M/yyyy", "dd-MM-yyyy", "d-M-yyyy", "yyyy-MM-dd", "yyyy/MM/dd", "dd/MM/yy", "d/M/yy"]
        for fmt in formatos {
            let df = DateFormatter()
            df.calendar = Calendar(identifier: .gregorian)
            df.locale = Locale(identifier: "en_US_POSIX")
            df.timeZone = cal.timeZone
            df.isLenient = false
            df.dateFormat = fmt
            if let d = df.date(from: fechaParte) {
                let norm = cal.date(bySettingHour: 12, minute: 0, second: 0, of: d) ?? d
                return cal.startOfDay(for: norm) > inicioHoy ? .futura : .valida(norm)
            }
        }
        return .invalida
    }

    static func previsualizar(texto: String, existentes: [Paciente]) -> PreviewImportacionPacientes {
        previsualizar(filas: parsearFilas(desde: texto), existentes: existentes)
    }

    static func previsualizar(filas: [[String]], existentes: [Paciente], referenciaHoy: Date = Date()) -> PreviewImportacionPacientes {
        guard !filas.isEmpty else {
            return PreviewImportacionPacientes(nuevos: [], omitidosPorRUT: [], filasConErrores: ["La planilla está vacía."])
        }

        let rutsExistentes = Set(existentes.map { ValidadorRUT.claveCanonica($0.rut) }.filter { !$0.isEmpty })
        var rutsVistosEnArchivo: Set<String> = []

        let header = filas[0].map { SincroniaFormato.normalizarParaBusqueda($0) }
        let tieneCabecera = header.contains { $0.contains("nombre") || $0.contains("paciente") || $0.contains("rut") || $0.contains("primera sesion") }

        let idxNombre = header.firstIndex { $0.contains("nombre") || $0 == "paciente" } ?? 0
        let idxRut = header.firstIndex { $0 == "rut" || $0.contains("rut paciente") } ?? 1
        let idxTel = header.firstIndex { $0.contains("telefono") || $0.contains("celular") } ?? 2
        let idxCorreo = header.firstIndex { $0.contains("correo") || $0.contains("email") } ?? 3
        let idxValor = header.firstIndex { $0.contains("valor") || $0.contains("arancel") || $0.contains("precio") } ?? 4
        let idxMod = header.firstIndex { $0.contains("modalidad") } ?? 5
        let idxDir = header.firstIndex { $0.contains("direccion") || $0.contains("comuna") }
        let idxApoderado = header.firstIndex { $0.contains("apoderado") || $0.contains("responsable") }
        let idxRutBoleta = header.firstIndex { $0.contains("rut receptor") || $0.contains("rut boleta") }
        let idxCorreoBoleta = header.firstIndex { $0.contains("correo receptor") || $0.contains("correo boleta") }
        let idxPrimeraSesion = header.firstIndex {
            $0.contains("primera sesion") || $0.contains("fecha primera") || $0.contains("fecha inicio") || $0.contains("antiguedad")
        }

        var nuevos: [CandidatoImportacionPaciente] = []
        var omitidos: [CandidatoImportacionPaciente] = []
        var errores: [String] = []

        let inicio = tieneCabecera ? 1 : 0
        for rowIndex in inicio..<filas.count {
            let fila = filas[rowIndex]
            let nombre = idxNombre < fila.count ? fila[idxNombre].trimmingCharacters(in: .whitespacesAndNewlines) : ""
            guard !nombre.isEmpty else {
                errores.append("Fila \(rowIndex + 1): sin nombre de paciente.")
                continue
            }

            let rutRaw = idxRut < fila.count ? fila[idxRut] : ""
            let rutLimpio = ValidadorRUT.limpiar(rutRaw)
            if !rutLimpio.isEmpty && !ValidadorRUT.esValido(rutLimpio) {
                errores.append("Fila \(rowIndex + 1) (\(nombre)): RUT inválido (\(rutRaw)).")
                continue
            }

            var fechaPrimeraImportada: Date? = nil
            if let colPrim = idxPrimeraSesion, colPrim < fila.count {
                let rawPrim = fila[colPrim]
                switch parsearFechaPrimeraSesion(rawPrim, referenciaHoy: referenciaHoy) {
                case .vacia:
                    fechaPrimeraImportada = nil
                case .valida(let f):
                    fechaPrimeraImportada = f
                case .invalida:
                    errores.append("Fila \(rowIndex + 1) (\(nombre)): fecha de primera sesión inválida (\(rawPrim)). Usa DD/MM/AAAA, ej. 14/03/2024.")
                    continue
                case .futura:
                    errores.append("Fila \(rowIndex + 1) (\(nombre)): la fecha de primera sesión (\(rawPrim)) no puede ser futura.")
                    continue
                }
            }

            let rutFmt = rutLimpio.isEmpty ? "" : ValidadorRUT.formatear(rutRaw)
            let rutClave = ValidadorRUT.claveCanonica(rutRaw)
            let tel = idxTel < fila.count ? fila[idxTel] : ""
            let correo = idxCorreo < fila.count ? fila[idxCorreo] : ""
            let valorTexto = idxValor < fila.count ? fila[idxValor] : ""
            let valorNum = extraerMontoPesos(valorTexto) ?? 35000
            let modRaw = idxMod < fila.count ? SincroniaFormato.normalizarParaBusqueda(fila[idxMod]) : ""
            let mod: ModalidadAtencion = modRaw.contains("online") ? .online : .presencial
            let dir = idxDir.flatMap { $0 < fila.count ? fila[$0] : nil } ?? ""
            let apod = idxApoderado.flatMap { $0 < fila.count ? fila[$0] : nil } ?? ""
            let rutBolRaw = idxRutBoleta.flatMap { $0 < fila.count ? fila[$0] : nil } ?? ""
            let rutBolFmt = ValidadorRUT.esValido(rutBolRaw) ? ValidadorRUT.formatear(rutBolRaw) : ""
            let correoBol = idxCorreoBoleta.flatMap { $0 < fila.count ? fila[$0] : nil } ?? ""

            let candidato = CandidatoImportacionPaciente(
                nombre: nombre,
                rut: rutFmt,
                modalidad: mod,
                valorSesion: valorNum,
                telefono: tel,
                correo: correo,
                direccion: dir,
                esMenor: !apod.isEmpty,
                apoderado: apod,
                rutBoleta: rutBolFmt,
                correoBoleta: correoBol,
                fechaPrimeraSesion: fechaPrimeraImportada
            )

            if !rutClave.isEmpty && (rutsExistentes.contains(rutClave) || rutsVistosEnArchivo.contains(rutClave)) {
                omitidos.append(candidato)
            } else {
                if !rutClave.isEmpty { rutsVistosEnArchivo.insert(rutClave) }
                nuevos.append(candidato)
            }
        }

        return PreviewImportacionPacientes(nuevos: nuevos, omitidosPorRUT: omitidos, filasConErrores: errores)
    }

    /// Actualiza campos no vacíos de una ficha existente sin inventar ni sobreescribir `fechaPrimeraSesion` cuando viene vacía.
    static func actualizarExistenteConservandoFechas(_ paciente: Paciente, con candidato: CandidatoImportacionPaciente) {
        if !candidato.telefono.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            paciente.telefono = candidato.telefono.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if !candidato.correo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            paciente.correo = candidato.correo.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if !candidato.direccion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            paciente.direccion = candidato.direccion.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if candidato.valorSesion > 0 {
            paciente.valorSesion = candidato.valorSesion
        }
        if let nuevaPrimera = candidato.fechaPrimeraSesion {
            paciente.fechaPrimeraSesion = nuevaPrimera
            paciente.fechaPrimeraSesionSinAntecedente = false
        }
    }

    @MainActor
    static func insertarCandidatos(_ candidatos: [CandidatoImportacionPaciente], en context: ModelContext) -> [UUID] {
        var ids: [UUID] = []
        for item in candidatos {
            let pac = Paciente(
                nombre: item.nombre,
                rut: item.rut,
                direccion: item.direccion,
                adultoResponsable: item.apoderado,
                telefono: item.telefono,
                correo: item.correo,
                valorSesion: item.valorSesion,
                modalidad: item.modalidad,
                fechaRegistro: Date(),
                fechaPrimeraSesion: item.fechaPrimeraSesion,
                fechaPrimeraSesionSinAntecedente: item.fechaPrimeraSesion == nil,
                esActivo: true,
                esMenorDeEdad: item.esMenor,
                nombreBoleta: item.apoderado,
                rutBoleta: item.rutBoleta,
                correoBoleta: item.correoBoleta
            )
            context.insert(pac)
            ids.append(pac.id)
        }
        try? context.save()
        SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
        GestorNotificaciones.reprogramarRecordatorioInactividad(context: context)
        return ids
    }

    // Mantiene firma directa compatible
    @MainActor
    static func procesar(texto: String, en context: ModelContext, existentes: [Paciente]) -> (Int, [UUID]) {
        let prev = previsualizar(texto: texto, existentes: existentes)
        let ids = insertarCandidatos(prev.nuevos, en: context)
        return (ids.count, ids)
    }

    @MainActor
    static func procesarFilas(_ filas: [[String]], en context: ModelContext, existentes: [Paciente]) -> (Int, [UUID]) {
        let prev = previsualizar(filas: filas, existentes: existentes)
        let ids = insertarCandidatos(prev.nuevos, en: context)
        return (ids.count, ids)
    }
}

// MARK: - Selector de Mensaje Predeterminado desde Ficha de Paciente

private struct SelectorPlantillaContactoPacienteSheet: View {
    let paciente: Paciente
    let esWhatsApp: Bool
    let citaReferencia: Cita?
    let ultimoPago: Pago?
    let montoPendiente: Int
    let citasPendientes: [Cita]
    let alEnviar: (String, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var plantillaSeleccionada: TipoPlantillaMensaje = .recordatorioSesion
    @State private var mensajeEditable: String = ""

    private var opcionesDisponibles: [TipoPlantillaMensaje] {
        [
            .confirmacionCita,
            .recordatorioSesion,
            esWhatsApp ? .cobroWhatsApp : .cobroCorreo,
            .comprobantePago
        ]
    }

    private func asuntoPara(_ tipo: TipoPlantillaMensaje) -> String {
        switch tipo {
        case .confirmacionCita: return "Confirmación de sesión"
        case .recordatorioSesion: return "Recordatorio de sesión"
        case .cobroWhatsApp, .cobroCorreo: return "Recordatorio de pago"
        case .comprobantePago: return "Comprobante de pago"
        case .envioBoleta: return "Boleta de atención"
        }
    }

    private func generarMensaje(para tipo: TipoPlantillaMensaje) -> String {
        let citaUso = citaReferencia ?? Cita(
            pacienteID: paciente.id,
            nombrePaciente: paciente.nombre,
            fecha: Date(),
            duracion: 50,
            modalidad: paciente.modalidad,
            estado: .agendada
        )
        switch tipo {
        case .confirmacionCita:
            return PlantillasMensajesStorage.generarConfirmacionCita(
                paciente: paciente,
                fecha: citaUso.fecha,
                modalidad: citaUso.modalidad,
                linkVirtual: citaUso.linkReunion
            )
        case .recordatorioSesion:
            return PlantillasMensajesStorage.generarRecordatorioSesion(
                cita: citaUso,
                paciente: paciente
            )
        case .cobroWhatsApp:
            if !citasPendientes.isEmpty {
                return PlantillasMensajesStorage.generarCobroMultipleWhatsApp(
                    citas: citasPendientes,
                    paciente: paciente,
                    valorSesion: max(0, paciente.valorSesion)
                )
            }
            return PlantillasMensajesStorage.generarCobroWhatsApp(
                cita: citaUso,
                paciente: paciente,
                monto: montoPendiente > 0 ? montoPendiente : max(0, paciente.valorSesion)
            )
        case .cobroCorreo:
            if !citasPendientes.isEmpty {
                return PlantillasMensajesStorage.generarCobroMultipleCorreo(
                    citas: citasPendientes,
                    paciente: paciente,
                    valorSesion: max(0, paciente.valorSesion)
                )
            }
            return PlantillasMensajesStorage.generarCobroCorreo(
                cita: citaUso,
                paciente: paciente,
                monto: montoPendiente > 0 ? montoPendiente : max(0, paciente.valorSesion)
            )
        case .comprobantePago:
            let pagoUso = ultimoPago ?? Pago(
                pacienteID: paciente.id,
                nombrePaciente: paciente.nombre,
                fecha: Date(),
                monto: max(0, paciente.valorSesion),
                medio: "Transferencia"
            )
            return PlantillasMensajesStorage.generarComprobantePago(
                pago: pagoUso,
                paciente: paciente,
                cita: citaReferencia
            )
        case .envioBoleta:
            let pagoUso = ultimoPago ?? Pago(
                pacienteID: paciente.id,
                nombrePaciente: paciente.nombre,
                fecha: Date(),
                monto: max(0, paciente.valorSesion),
                medio: "Transferencia"
            )
            return PlantillasMensajesStorage.generarEnvioBoleta(
                pago: pagoUso,
                paciente: paciente,
                receptor: paciente.receptorFiscal,
                folio: pagoUso.folioBoleta ?? 0,
                urlBoleta: "",
                modalidad: citaUso.modalidad.rawValue
            )
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Elige una plantilla") {
                    ForEach(opcionesDisponibles) { opcion in
                        Button {
                            plantillaSeleccionada = opcion
                            mensajeEditable = generarMensaje(para: opcion)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: opcion.icono)
                                    .foregroundStyle(TemaSalud.primario)
                                    .frame(width: 24)
                                Text(opcion.titulo)
                                    .foregroundStyle(.primary)
                                Spacer()
                                if plantillaSeleccionada == opcion {
                                    Image(systemName: "checkmark")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(TemaSalud.primario)
                                }
                            }
                        }
                    }
                }

                Section("Vista previa editable") {
                    TextEditor(text: $mensajeEditable)
                        .frame(minHeight: 150)
                        .font(.subheadline)
                }

                Section {
                    Button {
                        let asunto = asuntoPara(plantillaSeleccionada)
                        let textoFinal = mensajeEditable.trimmingCharacters(in: .whitespacesAndNewlines)
                        dismiss()
                        alEnviar(asunto, textoFinal)
                    } label: {
                        HStack {
                            Spacer()
                            Label(
                                esWhatsApp ? "Enviar por WhatsApp" : "Enviar por correo",
                                systemImage: esWhatsApp ? "message.fill" : "envelope.fill"
                            )
                            .font(.body.weight(.semibold))
                            Spacer()
                        }
                    }
                    .buttonStyle(SincroniaPrimaryButtonStyle(minHeight: 46, cornerRadius: 12))
                    .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("Mensaje predeterminado")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") { dismiss() }
                }
            }
            .onAppear {
                mensajeEditable = generarMensaje(para: plantillaSeleccionada)
            }
        }
    }
}
