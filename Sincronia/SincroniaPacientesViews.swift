import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import UIKit

// MARK: - Vista Principal de Pacientes (§7)

struct PacientesView: View {
    @Environment(\.modelContext) private var context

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
                        Section {
                            VStack(spacing: 10) {
                                Image(systemName: "person.2")
                                    .font(.system(size: 36))
                                    .foregroundStyle(.secondary)
                                Text(pacientes.isEmpty ? "Sin pacientes todavía" : "Sin resultados")
                                    .font(.headline)
                                Text(
                                    pacientes.isEmpty
                                        ? "Agrega tu primer paciente o importa tu listado desde Excel/CSV."
                                        : "No hay pacientes que coincidan con tu búsqueda o filtro actual."
                                )
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)

                                if pacientes.isEmpty {
                                    Button("Nuevo paciente") {
                                        mostrarNuevoPaciente = true
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(TemaSalud.primario)
                                } else {
                                    Button("Ver todos") {
                                        busqueda = ""
                                        filtroEstado = .todos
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

                            if !gruposDuplicadosPorRUT.isEmpty {
                                Divider()
                                Button("Revisar RUT duplicados (\(gruposDuplicadosPorRUT.count))", systemImage: "person.2.badge.gearshape") {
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

    // MARK: Fila Limpia de Paciente (§7)

    @ViewBuilder
    private func filaPaciente(_ paciente: Paciente) -> some View {
        let deuda = deudaPorPacienteID[paciente.id] ?? 0

        Button {
            pacienteDetalle = paciente
        } label: {
            HStack(spacing: 12) {
                Circle()
                    .fill(TemaSalud.primario.opacity(0.14))
                    .frame(width: 40, height: 40)
                    .overlay {
                        Text(String(paciente.nombre.prefix(1)).uppercased())
                            .font(.subheadline.bold())
                            .foregroundStyle(TemaSalud.primario)
                    }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(paciente.nombre)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.88)

                        Spacer(minLength: 8)

                        Text(SincroniaFormato.pesos(paciente.valorSesion))
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(.primary)
                            .fixedSize()
                    }

                    HStack(spacing: 6) {
                        HStack(spacing: 4) {
                            Text(paciente.modalidad.rawValue)
                            if paciente.esMenorDeEdad {
                                Text("· Menor")
                            }
                            if !paciente.esActivo {
                                Text("· Inactivo")
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)

                        Spacer(minLength: 8)

                        if deuda > 0 {
                            Text("Por cobrar \(SincroniaFormato.pesos(deuda))")
                                .font(.caption2.weight(.semibold).monospacedDigit())
                                .foregroundStyle(TemaSalud.advertencia)
                                .fixedSize()
                        }
                    }
                }
            }
            .padding(.vertical, 3)
        }
        .buttonStyle(.plain)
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
    var alGuardar: ((Paciente) -> Void)? = nil

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var pacientesExistentes: [Paciente]

    @State private var nombre = ""
    @State private var rut = ""
    @State private var direccion = ""
    @State private var telefono = ""
    @State private var correo = ""
    @State private var modalidad: ModalidadAtencion = .presencial
    @State private var valorSesion: Int = 35000

    // Menor de edad (conserva valores al cambiar toggle §7)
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
    @State private var fechaPrimeraSesion: Date = Date()

    @State private var expandirMasDatos = false
    @State private var snapshotInicial = ""
    @State private var mostrarConfirmacionDescarte = false
    @State private var pacienteConflictoRUT: Paciente? = nil
    @State private var pacienteParaAbrirExistente: Paciente? = nil
    @State private var errorValidacion: String? = nil

    private let parentescos = ["Madre", "Padre", "Tutor legal", "Apoderado/a", "Familiar"]

    private var estadoActualFingerprint: String {
        [
            nombre, rut, direccion, telefono, correo, modalidad.rawValue,
            "\(valorSesion)", "\(esMenorDeEdad)", adultoResponsable, parentescoApoderado,
            telefonoApoderado, correoBoleta, rutBoleta, "\(boletaAOtro)", nombreBoleta, "\(esActivo)"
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
            Form {
                if let err = errorValidacion {
                    Section {
                        Text(err)
                            .font(.subheadline)
                            .foregroundStyle(TemaSalud.alerta)
                    }
                }

                Section("Datos del paciente") {
                    TextField("Nombre completo", text: $nombre)
                        .textContentType(.name)
                        .textInputAutocapitalization(.words)

                    VStack(alignment: .leading, spacing: 4) {
                        TextField("RUT (ej. 16.420.315-8)", text: $rut)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .onChange(of: rut) { _, nuevo in
                                let formateado = ValidadorRUT.formatear(nuevo)
                                if formateado != nuevo { rut = formateado }
                            }
                        if rutPacienteInvalido {
                            Text("Revisa el dígito verificador del RUT.")
                                .font(.caption)
                                .foregroundStyle(TemaSalud.advertencia)
                        }
                    }

                    Picker("Modalidad habitual", selection: $modalidad) {
                        ForEach(ModalidadAtencion.allCases) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)

                    TextField("Teléfono / WhatsApp", text: $telefono)
                        .keyboardType(.phonePad)
                        .textContentType(.telephoneNumber)

                    TextField("Correo electrónico", text: $correo)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Section {
                    Toggle("Es menor de edad", isOn: $esMenorDeEdad)
                        .tint(TemaSalud.primario)

                    if esMenorDeEdad {
                        TextField("Nombre del apoderado / adulto responsable", text: $adultoResponsable)
                            .textInputAutocapitalization(.words)

                        Picker("Vínculo", selection: $parentescoApoderado) {
                            ForEach(parentescos, id: \.self) { p in
                                Text(p).tag(p)
                            }
                        }

                        TextField("Teléfono del apoderado", text: $telefonoApoderado)
                            .keyboardType(.phonePad)

                        TextField("RUT del apoderado para boleta", text: $rutBoleta)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .onChange(of: rutBoleta) { _, nuevo in
                                let fmt = ValidadorRUT.formatear(nuevo)
                                if fmt != nuevo { rutBoleta = fmt }
                            }

                        TextField("Correo del apoderado para boleta", text: $correoBoleta)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                } header: {
                    Text("Apoderado y boleta")
                }

                Section("Sesión habitual") {
                    CampoPesosChileno(titulo: "Valor de sesión", monto: $valorSesion)
                }

                Section {
                    DisclosureGroup("Más datos", isExpanded: $expandirMasDatos) {
                        if !esMenorDeEdad {
                            Toggle("Emitir boleta a nombre de otra persona o empresa", isOn: $boletaAOtro)
                                .tint(TemaSalud.primario)

                            if boletaAOtro {
                                TextField("Nombre o razón social receptor", text: $nombreBoleta)
                                TextField("RUT receptor", text: $rutBoleta)
                                    .onChange(of: rutBoleta) { _, nuevo in
                                        let fmt = ValidadorRUT.formatear(nuevo)
                                        if fmt != nuevo { rutBoleta = fmt }
                                    }
                                TextField("Correo receptor", text: $correoBoleta)
                                    .keyboardType(.emailAddress)
                                    .textInputAutocapitalization(.never)
                            }
                        }

                        TextField("Dirección o comuna (opcional)", text: $direccion)

                        DatePicker("Primera sesión", selection: $fechaPrimeraSesion, displayedComponents: .date)

                        if pacienteAEditar != nil {
                            Toggle("Paciente activo", isOn: $esActivo)
                                .tint(TemaSalud.exito)
                        }
                    }
                }

                Section {
                    Button {
                        guardar()
                    } label: {
                        HStack {
                            Spacer()
                            Text(pacienteAEditar == nil ? "Guardar paciente" : "Guardar cambios")
                                .font(.headline)
                            Spacer()
                        }
                    }
                    .disabled(nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .navigationTitle(pacienteAEditar == nil ? "Nuevo paciente" : "Editar paciente")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") {
                        if hayCambiosSinGuardar {
                            mostrarConfirmacionDescarte = true
                        } else {
                            dismiss()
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
        }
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
            esMenorDeEdad = p.esMenorDeEdad
            adultoResponsable = p.adultoResponsable
            parentescoApoderado = p.parentescoApoderado.isEmpty ? "Madre" : p.parentescoApoderado
            telefonoApoderado = p.telefonoApoderado
            correoBoleta = p.correoBoleta
            rutBoleta = p.rutBoleta
            boletaAOtro = p.boletaAOtro
            nombreBoleta = p.nombreBoleta
            esActivo = p.esActivo
            fechaPrimeraSesion = p.fechaPrimeraSesion
            expandirMasDatos = boletaAOtro || !esActivo || !direccion.isEmpty
        }
        snapshotInicial = estadoActualFingerprint
    }

    private func guardar() {
        errorValidacion = nil
        let nombreLimpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !nombreLimpio.isEmpty else {
            errorValidacion = "Ingresa el nombre del paciente."
            return
        }
        let rutLimpio = ValidadorRUT.limpiar(rut)
        if !rutLimpio.isEmpty && !ValidadorRUT.esValido(rutLimpio) {
            errorValidacion = "El RUT del paciente no es válido."
            return
        }
        if !ValidadorRUT.limpiar(rutBoleta).isEmpty && !ValidadorRUT.esValido(rutBoleta) {
            errorValidacion = "El RUT del receptor de boleta no es válido."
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
            p.fechaPrimeraSesion = fechaPrimeraSesion

            try? context.save()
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
                fechaPrimeraSesion: fechaPrimeraSesion,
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
            try? context.save()
            SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
            GestorNotificaciones.reprogramarRecordatorioInactividad(context: context)
            alGuardar?(nuevo)
            dismiss()
        }
    }
}

// MARK: - Detalle de Paciente (Corrige Discrepancia #4 y Unifica Edición §7)

struct DetallePacienteView: View {
    let paciente: Paciente

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Cita.fecha, order: .reverse) private var todasLasCitas: [Cita]
    @Query(sort: \Pago.fecha, order: .reverse) private var todosLosPagos: [Pago]

    @State private var mostrarEditar = false
    @State private var mostrarNuevaCita = false
    @State private var mostrarNuevoPago = false
    @State private var citaParaPago: Cita? = nil
    @State private var citaDetalle: Cita? = nil
    @State private var pagoDetalle: Pago? = nil
    @State private var contextoCobroPreview: ContextoEnvioCobro? = nil
    @State private var confirmarEliminar = false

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
                                texto: paciente.esActivo ? "Activo" : "Inactivo",
                                color: paciente.esActivo ? TemaSalud.exito : .secondary
                            )
                        }
                        Text("\(paciente.modalidad.rawValue) · Valor habitual \(SincroniaFormato.pesos(paciente.valorSesion))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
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
                    }
                    .padding(.vertical, 4)

                    HStack(spacing: 10) {
                        Button {
                            mostrarNuevaCita = true
                        } label: {
                            Label("Agendar", systemImage: "calendar.badge.plus")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 38)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(TemaSalud.primario)

                        Button {
                            mostrarNuevoPago = true
                        } label: {
                            Label("Cobrar", systemImage: "dollarsign.circle.fill")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 38)
                        }
                        .buttonStyle(.bordered)
                        .tint(TemaSalud.exito)
                    }
                }

                // Contacto
                if !paciente.telefonoContacto.isEmpty || !paciente.correoContacto.isEmpty {
                    Section("Contacto") {
                        if !paciente.telefonoContacto.isEmpty {
                            Button {
                                GestorWhatsApp.enviarMensaje(telefono: paciente.telefonoContacto, mensaje: "Hola \(SincroniaFormato.primerNombre(paciente.receptorFiscal.nombre))")
                            } label: {
                                Label("WhatsApp · \(paciente.telefonoContacto)", systemImage: "message")
                            }
                        }
                        if !paciente.correoContacto.isEmpty {
                            LabeledContent("Correo", value: paciente.correoContacto)
                        }
                    }
                }

                // Por cobrar real
                if !itemsPorCobrar.isEmpty {
                    Section("Por cobrar (\(SincroniaFormato.pesos(totalPorCobrar)))") {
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
                                Button("Cobrar") {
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
                            Label("Enviar cobro", systemImage: "paperplane")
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

                // Historial de sesiones
                if !historialSesiones.isEmpty {
                    Section("Historial reciente") {
                        ForEach(historialSesiones.prefix(10)) { cita in
                            filaCitaPaciente(cita)
                        }
                    }
                }

                // Pagos y boletas
                if !pagosDelPaciente.isEmpty {
                    Section("Pagos y boletas (\(pagosDelPaciente.count))") {
                        ForEach(pagosDelPaciente.prefix(10)) { pago in
                            filaPagoPaciente(pago)
                        }
                    }
                }

                Section {
                    Button("Eliminar paciente", role: .destructive) {
                        confirmarEliminar = true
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
                FormularioPacienteView(pacienteAEditar: paciente)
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
                "¿Eliminar a \(paciente.nombre)?",
                isPresented: $confirmarEliminar,
                titleVisibility: .visible
            ) {
                Button("Eliminar paciente", role: .destructive) {
                    context.delete(paciente)
                    try? context.save()
                    SincroniaCloudManager.shared.programarSincronizacionPorCambios(context: context)
                    dismiss()
                }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text(
                    citasDelPaciente.isEmpty && pagosDelPaciente.isEmpty
                        ? "Se quitará de tu directorio."
                        : "Esta acción eliminará su ficha. Sus registros históricos de sesiones o pagos permanecerán desvinculados a menos que los borres manualmente."
                )
            }
        }
    }

    @ViewBuilder
    private func filaCitaPaciente(_ cita: Cita) -> some View {
        let estadoOp = SincroniaReglasSesion.resolverEstadoOperacion(
            cita: cita,
            pagosCita: pagosPorCita[cita.id] ?? [],
            paciente: paciente,
            configSII: ConfiguracionSIIEvaluacion.actualDesdePerfil(),
            modoDemo: false,
            ahora: Date()
        )
        Button {
            citaDetalle = cita
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(SincroniaFormato.fechaCompacta(cita.fecha)) · \(SincroniaFormato.hora(cita.fecha))")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                    Text(cita.modalidad.rawValue)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                SincroniaPillBadge(texto: estadoOp.tituloCortoBadge, color: estadoOp.color)
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func filaPagoPaciente(_ pago: Pago) -> some View {
        let estadoBoleta = pago.boletaEmitida
            ? (pago.folioBoleta.map { "Boleta N° \($0)" } ?? "Emitida")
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

// MARK: - Duplicados por RUT

struct DuplicatePatientsSheetView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Paciente.nombre) private var pacientes: [Paciente]
    @Query private var citas: [Cita]
    @Query private var pagos: [Pago]

    @State private var principalPorGrupo: [String: UUID] = [:]
    @State private var mensajeFusion: String? = nil

    private var gruposDuplicados: [(clave: String, pacientes: [Paciente])] {
        SincroniaPacientesDominio.gruposDuplicadosPorRUT(en: pacientes)
    }

    var body: some View {
        NavigationStack {
            List {
                if let msg = mensajeFusion {
                    Section {
                        Label(msg, systemImage: "checkmark.circle.fill")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(TemaSalud.exito)
                    }
                }

                if gruposDuplicados.isEmpty {
                    ContentUnavailableView(
                        "Sin duplicados por RUT",
                        systemImage: "checkmark.circle",
                        description: Text("Todos los RUT registrados en tu consulta son únicos.")
                    )
                } else {
                    ForEach(gruposDuplicados, id: \.clave) { grupo in
                        let principalElegido = principalSeleccionado(para: grupo)
                        Section {
                            ForEach(grupo.pacientes) { pac in
                                let esPrincipal = pac.id == principalElegido?.id
                                let nCitas = citas.filter { $0.pacienteID == pac.id }.count
                                let nPagos = pagos.filter { $0.pacienteID == pac.id }.count
                                Button {
                                    principalPorGrupo[grupo.clave] = pac.id
                                } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: esPrincipal ? "checkmark.circle.fill" : "circle")
                                            .font(.title3)
                                            .foregroundStyle(esPrincipal ? TemaSalud.primario : .secondary)
                                        VStack(alignment: .leading, spacing: 2) {
                                            HStack(spacing: 6) {
                                                Text(pac.nombre)
                                                    .font(.headline)
                                                    .foregroundStyle(.primary)
                                                if esPrincipal {
                                                    Text("Principal")
                                                        .font(.caption2.bold())
                                                        .padding(.horizontal, 6)
                                                        .padding(.vertical, 2)
                                                        .background(TemaSalud.primario.opacity(0.14))
                                                        .foregroundStyle(TemaSalud.primario)
                                                        .clipShape(Capsule())
                                                }
                                            }
                                            Text("\(pac.modalidad.rawValue) · \(SincroniaFormato.pesos(pac.valorSesion)) · \(nCitas) citas · \(nPagos) pagos")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                            if let principal = principalElegido, grupo.pacientes.count > 1 {
                                Button("Combinar fichas en \(principal.nombre)") {
                                    combinar(grupo: grupo.pacientes, principal: principal)
                                }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(TemaSalud.primario)
                            }
                        } header: {
                            Text("RUT \(ValidadorRUT.formatear(grupo.pacientes.first?.rut ?? grupo.clave))")
                        } footer: {
                            Text("Toca la ficha que deseas conservar como principal antes de combinar. Las citas, pagos y datos de contacto faltantes se reunirán en ella.")
                        }
                    }
                }
            }
            .navigationTitle("RUT duplicados")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }

    private func principalSeleccionado(para grupo: (clave: String, pacientes: [Paciente])) -> Paciente? {
        if let idGuardado = principalPorGrupo[grupo.clave],
           let encontrado = grupo.pacientes.first(where: { $0.id == idGuardado }) {
            return encontrado
        }
        return grupo.pacientes.max { a, b in
            let scoreA = citas.filter { $0.pacienteID == a.id }.count + pagos.filter { $0.pacienteID == a.id }.count
            let scoreB = citas.filter { $0.pacienteID == b.id }.count + pagos.filter { $0.pacienteID == b.id }.count
            if scoreA != scoreB { return scoreA < scoreB }
            return a.fechaRegistro > b.fechaRegistro
        } ?? grupo.pacientes.first
    }

    private func combinar(grupo: [Paciente], principal: Paciente) {
        let principalID = principal.id.uuidString
        let nombrePrincipal = principal.nombre
        SincroniaCloudManager.shared.iniciarFusionPacientesLocal()
        let idsEliminados = SincroniaPacientesDominio.fusionarPacientes(
            grupo: grupo,
            principal: principal,
            citas: citas,
            pagos: pagos,
            context: context
        )
        let secIDsList = idsEliminados.map(\.uuidString)
        guard !secIDsList.isEmpty else {
            SincroniaCloudManager.shared.finalizarSoloBanderaFusionSiVacio()
            return
        }
        mensajeFusion = "Fichas combinadas en \(nombrePrincipal)."
        Task {
            await SincroniaCloudManager.shared.finalizarFusionPacientesYSincronizar(
                primaryId: principalID,
                secondaryIds: secIDsList,
                context: context
            )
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
                    Text("Detecta columnas como Nombre, RUT, Teléfono, Correo y Valor sesión. Los RUT ya existentes se omitirán sin sobrescribir fichas.")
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

    static func previsualizar(texto: String, existentes: [Paciente]) -> PreviewImportacionPacientes {
        previsualizar(filas: parsearFilas(desde: texto), existentes: existentes)
    }

    static func previsualizar(filas: [[String]], existentes: [Paciente]) -> PreviewImportacionPacientes {
        guard !filas.isEmpty else {
            return PreviewImportacionPacientes(nuevos: [], omitidosPorRUT: [], filasConErrores: ["La planilla está vacía."])
        }

        let rutsExistentes = Set(existentes.map { ValidadorRUT.claveCanonica($0.rut) }.filter { !$0.isEmpty })
        var rutsVistosEnArchivo: Set<String> = []

        let header = filas[0].map { SincroniaFormato.normalizarParaBusqueda($0) }
        let tieneCabecera = header.contains { $0.contains("nombre") || $0.contains("paciente") || $0.contains("rut") }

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
                correoBoleta: correoBol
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
                fechaPrimeraSesion: Date(),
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
