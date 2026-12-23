import Compression
import Foundation
import SwiftData
import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - Catálogo de Columnas y Plantilla para Importar Pacientes

struct ColumnaImportacionPacienteDoc: Identifiable {
    let id = UUID()
    let nombreColumna: String
    let obligatorio: Bool
    let ejemplo: String
    let descripcion: String
}

enum PlantillaImportacionPacientesCatalogo {
    static let columnas: [ColumnaImportacionPacienteDoc] = [
        .init(
            nombreColumna: "Nombre",
            obligatorio: true,
            ejemplo: "Camila Andrea Soto Muñoz",
            descripcion: "Nombre completo del paciente (obligatorio)."
        ),
        .init(
            nombreColumna: "RUT",
            obligatorio: false,
            ejemplo: "18.432.190-5",
            descripcion: "RUT del paciente con o sin puntos/guión."
        ),
        .init(
            nombreColumna: "Telefono",
            obligatorio: false,
            ejemplo: "+56 9 8765 4321",
            descripcion: "Teléfono de contacto para WhatsApp o llamadas."
        ),
        .init(
            nombreColumna: "Correo",
            obligatorio: false,
            ejemplo: "camila.soto@ejemplo.cl",
            descripcion: "Correo del paciente para avisos o comprobantes."
        ),
        .init(
            nombreColumna: "Valor Sesion",
            obligatorio: false,
            ejemplo: "38000",
            descripcion: "Valor por sesión en pesos chilenos (si se omite usa $35.000)."
        ),
        .init(
            nombreColumna: "Modalidad",
            obligatorio: false,
            ejemplo: "Presencial",
            descripcion: "Escribe Presencial u Online (por defecto Presencial)."
        ),
        .init(
            nombreColumna: "Direccion",
            obligatorio: false,
            ejemplo: "Providencia, Santiago",
            descripcion: "Comuna o dirección de domicilio del paciente."
        ),
        .init(
            nombreColumna: "Es Menor",
            obligatorio: false,
            ejemplo: "No",
            descripcion: "Escribe Si o No (si es menor, completa los datos del apoderado)."
        ),
        .init(
            nombreColumna: "Adulto Responsable / Apoderado",
            obligatorio: false,
            ejemplo: "Carolina Díaz Araya",
            descripcion: "Nombre del padre, madre o apoderado responsable."
        ),
        .init(
            nombreColumna: "Parentesco Apoderado",
            obligatorio: false,
            ejemplo: "Madre",
            descripcion: "Relación con el menor (ej. Madre, Padre, Tutor/a)."
        ),
        .init(
            nombreColumna: "Telefono Apoderado",
            obligatorio: false,
            ejemplo: "+56 9 8871 2045",
            descripcion: "Teléfono directo del apoderado o responsable."
        ),
        .init(
            nombreColumna: "RUT Receptor BHE",
            obligatorio: false,
            ejemplo: "14.908.112-7",
            descripcion: "RUT al que se emite la boleta si paga un apoderado o tercero."
        ),
        .init(
            nombreColumna: "Correo Receptor BHE",
            obligatorio: false,
            ejemplo: "carolina.diaz@ejemplo.cl",
            descripcion: "Correo donde se enviará la boleta del apoderado o tercero."
        ),
        .init(
            nombreColumna: "Fecha de primera sesión",
            obligatorio: false,
            ejemplo: "14/03/2024",
            descripcion: "Opcional. Formato DD/MM/AAAA (ej. 14/03/2024). Si queda vacía no inventa una fecha nueva."
        )
    ]
}

// MARK: - Modelos Codable para Respaldo y Portabilidad Portable (.json)

struct SincroniaBackupDocument: Codable {
    var schemaVersion: Int = 1
    var app: String = "Sincronía"
    var exportedAt: Date = Date()
    var notaSeguridad: String = "Este archivo no incluye la Clave Tributaria SII por seguridad."
    var profesional: PerfilProfesionalBackup
    var glosasBoleta: GlosasBoletaBackup
    var plantillasMensajes: [String: String]
    var pacientes: [PacienteBackup]
    var citas: [CitaBackup]
    var pagos: [PagoBackup]
}

struct PerfilProfesionalBackup: Codable {
    var nombre: String
    var profesion: String
    var correo: String
    var telefono: String
    var direccionConsulta: String
    var instagram: String
    var facebook: String
    var tiktok: String
    var redX: String
    var linkReunionVirtual: String
    var titularCuenta: String
    var rutBanco: String
    var nombreBanco: String
    var tipoCuenta: String
    var numeroCuenta: String
    var rutSII: String
    var tipoContribuyenteSII: String? = nil
    var razonSocialSII: String? = nil
    var rutRepresentanteSII: String? = nil
    var regimenBoletaSII: String? = nil
}

struct GlosasBoletaBackup: Codable {
    var prestacionPersonalizada: String
    var plantillaPresencial: String
    var plantillaOnline: String
    var incluirModalidadAutomatica: Bool
}

struct PacienteBackup: Codable {
    var id: UUID
    var nombre: String
    var rut: String
    var direccion: String
    var adultoResponsable: String
    var telefono: String
    var correo: String
    var valorSesion: Int
    var modalidad: String
    var fechaRegistro: Date
    var fechaPrimeraSesion: Date?
    var fechaPrimeraSesionSinAntecedente: Bool? = nil
    var esActivo: Bool
    var esMenorDeEdad: Bool
    var parentescoApoderado: String
    var telefonoApoderado: String
    var boletaAOtro: Bool
    var nombreBoleta: String
    var rutBoleta: String
    var correoBoleta: String
}

struct CitaBackup: Codable {
    var id: UUID
    var pacienteID: UUID
    var nombrePaciente: String
    var fecha: Date
    var duracion: Int
    var modalidad: String
    var estado: String
    var notas: String? = nil
    var linkReunion: String
    var cobrarInasistencia: Bool? = nil
}

struct PagoBackup: Codable {
    var id: UUID
    var pacienteID: UUID
    var nombrePaciente: String
    var citaID: UUID?
    var fecha: Date
    var monto: Int
    var medio: String
    var observacion: String
    var boletaEmitida: Bool
    var folioBoleta: Int?
    var urlPdfBoleta: String
    var retencionSII: Int
    var montoBruto: Int
    var tipoDocumento: String? = nil
    var tipoRetencion: String? = nil
    var documentoEnviado: Bool? = nil
    var documentoEnviadoCanal: String? = nil
    var documentoEnviadoFecha: Date? = nil
}

struct ResultadoRestauracionBackup {
    let pacientesNuevos: Int
    let citasNuevas: Int
    let pagosNuevos: Int
    let configuracionActualizada: Bool

    var mensajeResumen: String {
        "Importación completada sin duplicados: \(pacientesNuevos) paciente(s), \(citasNuevas) cita(s) y \(pagosNuevos) cobro(s) añadidos." +
        (configuracionActualizada ? " También se completaron datos vacíos de tu perfil profesional." : "")
    }
}

enum FormatoExportacionSincronia: String, CaseIterable, Identifiable {
    case paqueteCompleto = "Paquete Completo (JSON + 3 Excel/CSV)"
    case contactosYPagosCSV = "Contactos y Pagos (.csv)"
    case contactosYPagosExcel = "Contactos y Pagos (Excel .xlsx)"
    case contactosYPagosPDF = "Contactos y Pagos (.pdf)"
    case respaldoJSON = "Respaldo Técnico Portable (.json)"
    case pacientesCSV = "Listado de Pacientes (.csv / Excel)"
    case citasCSV = "Agenda y Citas (.csv / Excel)"
    case pagosCSV = "Cobros y Boletas SII (.csv / Excel)"

    var id: String { rawValue }
}

enum ModoReporteAnalitica: String, CaseIterable, Identifiable {
    case completo = "Informe completo"
    case ingresos = "Informe de ingresos"
    case personalizado = "Personalizar informe"

    var id: String { rawValue }

    var descripcion: String {
        switch self {
        case .completo:
            return "Incluye resumen, evolución, deudas, modalidades, nombres y detalle por paciente."
        case .ingresos:
            return "Resumen financiero e ingresos por fecha, sin datos personales."
        case .personalizado:
            return "Elige las secciones exactas que deseas incluir."
        }
    }

    var seccionesPorDefecto: Set<SeccionReporteAnalitica> {
        switch self {
        case .completo: return Set(SeccionReporteAnalitica.allCases)
        case .ingresos: return [.resumenKPIs, .evolucionIngresos]
        case .personalizado: return [.resumenKPIs, .evolucionIngresos]
        }
    }
}

enum SeccionReporteAnalitica: String, CaseIterable, Identifiable, Hashable {
    case resumenKPIs = "Resumen financiero"
    case evolucionIngresos = "Ingresos por fecha"
    case montosPendientes = "Deudas por paciente"
    case modalidades = "Sesiones presenciales y online"
    case detallePagos = "Pagos y boletas"

    var id: String { rawValue }
}

enum FormatoReporteAnalitica: String, CaseIterable, Identifiable {
    case excel = "Excel (.xlsx)"
    case pdf = "PDF (.pdf)"

    var id: String { rawValue }
}

struct EntradaEvolucionAnalitica {
    let etiqueta: String
    let montoLiquido: Int
    let cantidadPagos: Int
}

struct EntradaPendienteAnalitica {
    let nombrePaciente: String
    let sesionesRealizadas: Int
    let montoRealizadas: Int
    let sesionesAgendadas: Int
    let montoAgendadas: Int

    var total: Int { montoRealizadas + montoAgendadas }
}

struct ContextoReporteAnalitica: Identifiable {
    let id = UUID()
    let tituloPeriodo: String
    let granularidadTitulo: String
    let totalLiquido: Int
    let totalRetencion: Int
    let totalBruto: Int
    let boletasEmitidas: Int
    let totalPagosPeriodo: Int
    let tituloPromedio: String
    let valorPromedio: Int
    let evolucion: [EntradaEvolucionAnalitica]
    let pendientes: [EntradaPendienteAnalitica]
    let montoPendienteRealizadas: Int
    let montoPendienteAgendadas: Int
    let sesionesPresenciales: Int
    let sesionesOnline: Int
    let pagosPeriodo: [Pago]
    let pacientes: [Paciente]
    var sesionesRealizadas: Int = 0
    var horasRealizadas: Double = 0
    var horasDisponibles: Double = 0
    var ocupacionPct: Double = 0
    var sesionesCanceladas: Int = 0
    var tasaCancelacionPct: Double = 0
    var promedioBrutoPorSesion: Int = 0
    var retencionConfirmada: Int = 0
    var retencionEstimada: Int = 0
    var liquidoConfirmado: Int = 0
    var liquidoEstimado: Int = 0
    var tasasRetencionAplicadasBps: [Int] = []
}

// MARK: - Generador de Exportación y Restauración

enum GestorExportacionSincronia {
    private static let fechaArchivoFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "yyyy-MM-dd"
        return df
    }()

    private static let fechaHoraLegibleFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "yyyy-MM-dd HH:mm"
        return df
    }()

    private static let fechaDiaFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "yyyy-MM-dd"
        return df
    }()

    private static let horaFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "HH:mm"
        return df
    }()

    @MainActor
    static func generarArchivos(
        formato: FormatoExportacionSincronia,
        pacientes: [Paciente],
        citas: [Cita],
        pagos: [Pago]
    ) throws -> [URL] {
        let stamp = fechaArchivoFormatter.string(from: Date())
        let carpeta = try crearCarpetaTemporal()
        var urls: [URL] = []

        if formato == .paqueteCompleto || formato == .respaldoJSON {
            let doc = construirDocumentoBackup(pacientes: pacientes, citas: citas, pagos: pagos)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let jsonData = try encoder.encode(doc)
            let url = carpeta.appendingPathComponent("Sincronia_Respaldo_\(stamp).json")
            try jsonData.write(to: url, options: .atomic)
            urls.append(url)
        }

        if formato == .paqueteCompleto || formato == .pacientesCSV || formato == .contactosYPagosCSV {
            let csv = generarCSVPacientes(pacientes)
            let nombre = formato == .contactosYPagosCSV ? "Sincronia_Contactos_\(stamp).csv" : "Sincronia_Pacientes_\(stamp).csv"
            let url = carpeta.appendingPathComponent(nombre)
            try escribirCSVUTF8BOM(csv, en: url)
            urls.append(url)
        }

        if formato == .paqueteCompleto || formato == .citasCSV {
            let csv = generarCSVCitas(citas: citas, pagos: pagos)
            let url = carpeta.appendingPathComponent("Sincronia_Citas_\(stamp).csv")
            try escribirCSVUTF8BOM(csv, en: url)
            urls.append(url)
        }

        if formato == .paqueteCompleto || formato == .pagosCSV || formato == .contactosYPagosCSV {
            let csv = generarCSVPagos(pagos: pagos, pacientes: pacientes)
            let nombre = formato == .contactosYPagosCSV ? "Sincronia_Pagos_\(stamp).csv" : "Sincronia_Cobros_Boletas_\(stamp).csv"
            let url = carpeta.appendingPathComponent(nombre)
            try escribirCSVUTF8BOM(csv, en: url)
            urls.append(url)
        }

        if formato == .contactosYPagosExcel {
            let hojas = construirHojasContactosYPagos(pacientes: pacientes, pagos: pagos)
            let xlsx = try SincroniaExcelBuilder.generarLibro(hojas: hojas)
            let url = carpeta.appendingPathComponent("Sincronia_Contactos_y_Pagos_\(stamp).xlsx")
            try xlsx.write(to: url, options: .atomic)
            urls.append(url)
        }

        if formato == .contactosYPagosPDF {
            let hojas = construirHojasPDFContactosYPagos(pacientes: pacientes, pagos: pagos)
            let totalBruto = pagos.reduce(0) { $0 + $1.desgloseTributario.bruto }
            let totalLiquido = pagos.reduce(0) { $0 + $1.desgloseTributario.liquido }
            let pdfData = SincroniaPDFReportBuilder.generarPDF(
                titulo: "Registro de Contactos y Pagos",
                subtitulo: "Generado el \(formatearFechaEspanol(Date())) • \(pacientes.count) contacto(s) y \(pagos.count) pago(s)",
                kpis: [
                    ("Contactos", "\(pacientes.count)"),
                    ("Pagos Registrados", "\(pagos.count)"),
                    ("Bruto Acumulado", formatearPesos(totalBruto)),
                    ("Líquido Acumulado", formatearPesos(totalLiquido))
                ],
                secciones: hojas
            )
            let url = carpeta.appendingPathComponent("Sincronia_Contactos_y_Pagos_\(stamp).pdf")
            try pdfData.write(to: url, options: .atomic)
            urls.append(url)
        }

        return urls
    }

    static func generarPlantillaImportacionPacientesCSV() throws -> [URL] {
        let carpeta = try crearCarpetaTemporal()
        let encabezados = PlantillaImportacionPacientesCatalogo.columnas.map(\.nombreColumna)
        let contenido = encabezados.map(escaparCSV).joined(separator: ",") + "\n"
        let url = carpeta.appendingPathComponent("Sincronia_Plantilla_Importacion_Pacientes.csv")
        try escribirCSVUTF8BOM(contenido, en: url)
        return [url]
    }

    static func generarPlantillaImportacionPacientesExcel() throws -> [URL] {
        let carpeta = try crearCarpetaTemporal()
        let columnasTabla = PlantillaImportacionPacientesCatalogo.columnas.map {
            ColumnaPDFSincronia($0.nombreColumna)
        }
        let hojaPacientes = HojaReporteSincronia(
            nombreHoja: "Pacientes",
            tituloSeccion: "Plantilla Pacientes",
            subtitulo: nil,
            columnas: columnasTabla,
            filas: [],
            resumen: [],
            soloTabla: true
        )

        let filasInstrucciones: [[CeldaReporteSincronia]] = PlantillaImportacionPacientesCatalogo.columnas.map { col in
            [
                .texto(col.nombreColumna),
                .texto(col.obligatorio ? "Obligatoria" : "Opcional"),
                .texto(col.ejemplo),
                .texto(col.descripcion)
            ]
        }
        let hojaInstrucciones = HojaReporteSincronia(
            nombreHoja: "Instrucciones",
            tituloSeccion: "Cómo completar e importar pacientes en Sincronía",
            subtitulo: "Completa tus pacientes desde la fila 2 en la hoja \"Pacientes\". Luego guarda el archivo .xlsx o .csv e impórtalo desde Pacientes > Importar / Exportar.",
            columnas: [
                .init("Columna", pesoPDF: 1.4),
                .init("Requisito", pesoPDF: 0.9),
                .init("Ejemplo", pesoPDF: 1.3),
                .init("Descripción", pesoPDF: 2.4)
            ],
            filas: filasInstrucciones,
            resumen: [
                ("Importación rápida", "También puedes copiar filas sin encabezados en orden: Nombre, RUT, Teléfono, Valor."),
                ("Pacientes duplicados", "Sincronía omite automáticamente nombres ya registrados.")
            ]
        )

        let xlsx = try SincroniaExcelBuilder.generarLibro(hojas: [hojaPacientes, hojaInstrucciones])
        let url = carpeta.appendingPathComponent("Sincronia_Plantilla_Importacion_Pacientes.xlsx")
        try xlsx.write(to: url, options: .atomic)
        return [url]
    }

    @MainActor
    static func generarReporteAnaliticas(
        contexto: ContextoReporteAnalitica,
        secciones: Set<SeccionReporteAnalitica>,
        formato: FormatoReporteAnalitica
    ) throws -> [URL] {
        let stamp = fechaArchivoFormatter.string(from: Date())
        let carpeta = try crearCarpetaTemporal()

        switch formato {
        case .excel:
            let hojas = construirHojasExcelAnaliticas(contexto: contexto, secciones: secciones)
            let data = try SincroniaExcelBuilder.generarLibro(hojas: hojas)
            let url = carpeta.appendingPathComponent("Sincronia_Reporte_Analitica_\(stamp).xlsx")
            try data.write(to: url, options: .atomic)
            return [url]

        case .pdf:
            let seccionesPDF = construirHojasPDFAnaliticas(contexto: contexto, secciones: secciones)
            let kpis: [(String, String)] = secciones.contains(.resumenKPIs) ? [
                ("Total ingresos (bruto)", formatearPesos(contexto.totalBruto)),
                ("Ingresos líquidos", formatearPesos(contexto.totalLiquido)),
                ("Ocupación horaria", AnaliticaClinicaCalculator.formatearPorcentaje(contexto.ocupacionPct)),
                ("Prom. por sesión", contexto.sesionesRealizadas == 0 ? "Sin datos" : formatearPesos(contexto.promedioBrutoPorSesion > 0 ? contexto.promedioBrutoPorSesion : contexto.valorPromedio)),
                ("Sesiones realizadas", "\(contexto.sesionesRealizadas)"),
                ("Cancelación / inasist.", AnaliticaClinicaCalculator.formatearPorcentaje(contexto.tasaCancelacionPct))
            ] : []
            let pdf = SincroniaPDFReportBuilder.generarPDF(
                titulo: "Informe de Consulta",
                subtitulo: "\(contexto.tituloPeriodo) • Exportado el \(formatearFechaEspanol(Date()))",
                kpis: kpis,
                secciones: seccionesPDF
            )
            let url = carpeta.appendingPathComponent("Sincronia_Reporte_Analitica_\(stamp).pdf")
            try pdf.write(to: url, options: .atomic)
            return [url]
        }
    }

    private static func crearCarpetaTemporal() throws -> URL {
        let carpeta = FileManager.default.temporaryDirectory
            .appendingPathComponent("SincroniaExport_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)
        return carpeta
    }

    @MainActor
    static func restaurarDesdeJSON(
        data: Data,
        en context: ModelContext,
        pacientesExistentes: [Paciente],
        citasExistentes: [Cita],
        pagosExistentes: [Pago]
    ) throws -> ResultadoRestauracionBackup {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let backup = try decoder.decode(SincroniaBackupDocument.self, from: data)

        var idsPacientes = Set(pacientesExistentes.map { $0.id })
        var mapaRutExistentes: [String: UUID] = [:]
        for pExistente in pacientesExistentes {
            let key = ValidadorRUT.claveCanonica(pExistente.rut)
            if !key.isEmpty && mapaRutExistentes[key] == nil {
                mapaRutExistentes[key] = pExistente.id
            }
        }
        var remapPacienteID: [UUID: UUID] = [:]
        var nuevosPacientes = 0
        for item in backup.pacientes where !idsPacientes.contains(item.id) {
            let rutKey = ValidadorRUT.claveCanonica(item.rut)
            if !rutKey.isEmpty, let idExistente = mapaRutExistentes[rutKey] {
                remapPacienteID[item.id] = idExistente
                continue
            }
            let modal = ModalidadAtencion(rawValue: item.modalidad) ?? .presencial
            let rutLimpio = ValidadorRUT.limpiar(item.rut).count >= 7 ? ValidadorRUT.formatear(item.rut) : item.rut
            let rutBoletaLimpio = ValidadorRUT.limpiar(item.rutBoleta).count >= 7 ? ValidadorRUT.formatear(item.rutBoleta) : item.rutBoleta
            let p = Paciente(
                id: item.id,
                nombre: item.nombre,
                rut: rutLimpio,
                direccion: item.direccion,
                adultoResponsable: item.adultoResponsable,
                telefono: item.telefono,
                correo: item.correo,
                valorSesion: item.valorSesion,
                modalidad: modal,
                fechaRegistro: item.fechaRegistro,
                fechaPrimeraSesion: item.fechaPrimeraSesion,
                fechaPrimeraSesionSinAntecedente: item.fechaPrimeraSesionSinAntecedente ?? (item.fechaPrimeraSesion == nil),
                esActivo: item.esActivo,
                esMenorDeEdad: item.esMenorDeEdad,
                parentescoApoderado: item.parentescoApoderado,
                telefonoApoderado: item.telefonoApoderado,
                boletaAOtro: item.boletaAOtro,
                nombreBoleta: item.nombreBoleta,
                rutBoleta: rutBoletaLimpio,
                correoBoleta: item.correoBoleta
            )
            context.insert(p)
            idsPacientes.insert(item.id)
            if !rutKey.isEmpty {
                mapaRutExistentes[rutKey] = item.id
            }
            nuevosPacientes += 1
        }

        var idsCitas = Set(citasExistentes.map { $0.id })
        var nuevasCitas = 0
        for item in backup.citas where !idsCitas.contains(item.id) {
            let modal = ModalidadAtencion(rawValue: item.modalidad) ?? .presencial
            let estado = EstadoCita(rawValue: item.estado) ?? .agendada
            let pacID = remapPacienteID[item.pacienteID] ?? item.pacienteID
            let c = Cita(
                id: item.id,
                pacienteID: pacID,
                nombrePaciente: item.nombrePaciente,
                fecha: item.fecha,
                duracion: item.duracion,
                modalidad: modal,
                estado: estado,
                notas: "",
                linkReunion: item.linkReunion,
                cobrarInasistencia: item.cobrarInasistencia ?? false
            )
            context.insert(c)
            idsCitas.insert(item.id)
            nuevasCitas += 1
        }

        var idsPagos = Set(pagosExistentes.map { $0.id })
        var nuevosPagos = 0
        for item in backup.pagos where !idsPagos.contains(item.id) {
            let pacID = remapPacienteID[item.pacienteID] ?? item.pacienteID
            let urlPdfSegura = item.urlPdfBoleta.localizedCaseInsensitiveContains("redcumbre") ? "" : item.urlPdfBoleta
            let p = Pago(
                id: item.id,
                pacienteID: pacID,
                nombrePaciente: item.nombrePaciente,
                citaID: item.citaID,
                fecha: item.fecha,
                monto: item.monto,
                medio: item.medio,
                observacion: item.observacion,
                boletaEmitida: item.boletaEmitida,
                folioBoleta: item.folioBoleta,
                urlPdfBoleta: urlPdfSegura,
                retencionSII: item.retencionSII,
                montoBruto: item.montoBruto,
                tipoDocumento: item.tipoDocumento ?? "bhe",
                tipoRetencion: item.tipoRetencion ?? "",
                documentoEnviado: item.documentoEnviado ?? false,
                documentoEnviadoCanal: item.documentoEnviadoCanal ?? "",
                documentoEnviadoFecha: item.documentoEnviadoFecha
            )
            context.insert(p)
            idsPagos.insert(item.id)
            nuevosPagos += 1
        }

        try context.save()

        var configActualizada = false
        let prof = backup.profesional
        if PerfilStorage.nombre.isEmpty && !prof.nombre.isEmpty { PerfilStorage.nombre = prof.nombre; configActualizada = true }
        if PerfilStorage.profesion.isEmpty && !prof.profesion.isEmpty { PerfilStorage.profesion = prof.profesion; configActualizada = true }
        if PerfilStorage.correo.isEmpty && !prof.correo.isEmpty { PerfilStorage.correo = prof.correo; configActualizada = true }
        if PerfilStorage.telefono.isEmpty && !prof.telefono.isEmpty { PerfilStorage.telefono = prof.telefono; configActualizada = true }
        if PerfilStorage.direccionConsulta.isEmpty && !prof.direccionConsulta.isEmpty { PerfilStorage.direccionConsulta = prof.direccionConsulta; configActualizada = true }
        if PerfilStorage.linkReunionVirtual.isEmpty && !prof.linkReunionVirtual.isEmpty { PerfilStorage.linkReunionVirtual = prof.linkReunionVirtual; configActualizada = true }
        if PerfilStorage.titularCuenta.isEmpty && !prof.titularCuenta.isEmpty { PerfilStorage.titularCuenta = prof.titularCuenta; configActualizada = true }
        if PerfilStorage.rutBanco.isEmpty && !prof.rutBanco.isEmpty { PerfilStorage.rutBanco = prof.rutBanco; configActualizada = true }
        if PerfilStorage.numeroCuenta.isEmpty && !prof.numeroCuenta.isEmpty {
            PerfilStorage.nombreBanco = prof.nombreBanco
            PerfilStorage.tipoCuenta = prof.tipoCuenta
            PerfilStorage.numeroCuenta = prof.numeroCuenta
            configActualizada = true
        }
        if PerfilStorage.rutSII.isEmpty && !prof.rutSII.isEmpty { PerfilStorage.rutSII = prof.rutSII; configActualizada = true }
        if PerfilStorage.razonSocialSII.isEmpty, let rs = prof.razonSocialSII, !rs.isEmpty { PerfilStorage.razonSocialSII = rs; configActualizada = true }
        if PerfilStorage.rutRepresentanteSII.isEmpty, let rr = prof.rutRepresentanteSII, !rr.isEmpty { PerfilStorage.rutRepresentanteSII = rr; configActualizada = true }
        if let tc = prof.tipoContribuyenteSII, !tc.isEmpty, PerfilStorage.tipoContribuyenteSII == "persona_natural" && tc != "persona_natural" {
            PerfilStorage.tipoContribuyenteSII = tc
            configActualizada = true
        }
        if let rb = prof.regimenBoletaSII, !rb.isEmpty, PerfilStorage.regimenBoletaSII == "emisor" && rb != "emisor" {
            PerfilStorage.regimenBoletaSII = rb
            configActualizada = true
        }

        return ResultadoRestauracionBackup(
            pacientesNuevos: nuevosPacientes,
            citasNuevas: nuevasCitas,
            pagosNuevos: nuevosPagos,
            configuracionActualizada: configActualizada
        )
    }

    // MARK: - Constructores Privados

    @MainActor
    private static func construirDocumentoBackup(
        pacientes: [Paciente],
        citas: [Cita],
        pagos: [Pago]
    ) -> SincroniaBackupDocument {
        let prof = PerfilProfesionalBackup(
            nombre: PerfilStorage.nombre,
            profesion: PerfilStorage.profesion,
            correo: PerfilStorage.correo,
            telefono: PerfilStorage.telefono,
            direccionConsulta: PerfilStorage.direccionConsulta,
            instagram: PerfilStorage.instagram,
            facebook: PerfilStorage.facebook,
            tiktok: PerfilStorage.tiktok,
            redX: PerfilStorage.redX,
            linkReunionVirtual: PerfilStorage.linkReunionVirtual,
            titularCuenta: PerfilStorage.titularCuenta,
            rutBanco: PerfilStorage.rutBanco,
            nombreBanco: PerfilStorage.nombreBanco,
            tipoCuenta: PerfilStorage.tipoCuenta,
            numeroCuenta: PerfilStorage.numeroCuenta,
            rutSII: PerfilStorage.rutSII,
            tipoContribuyenteSII: PerfilStorage.tipoContribuyenteSII,
            razonSocialSII: PerfilStorage.razonSocialSII,
            rutRepresentanteSII: PerfilStorage.rutRepresentanteSII,
            regimenBoletaSII: PerfilStorage.regimenBoletaSII
        )

        let glosas = GlosasBoletaBackup(
            prestacionPersonalizada: GlosasBoletaStorage.prestacionPersonalizada,
            plantillaPresencial: GlosasBoletaStorage.plantillaPresencial,
            plantillaOnline: GlosasBoletaStorage.plantillaOnline,
            incluirModalidadAutomatica: GlosasBoletaStorage.incluirModalidadAutomatica
        )

        var plantillas: [String: String] = [:]
        for tipo in TipoPlantillaMensaje.allCases {
            plantillas[tipo.rawValue] = PlantillasMensajesStorage.obtenerTexto(para: tipo)
        }

        let pacs = pacientes.sorted { $0.nombre.localizedCaseInsensitiveCompare($1.nombre) == .orderedAscending }.map {
            PacienteBackup(
                id: $0.id,
                nombre: $0.nombre,
                rut: $0.rut,
                direccion: $0.direccion,
                adultoResponsable: $0.adultoResponsable,
                telefono: $0.telefono,
                correo: $0.correo,
                valorSesion: $0.valorSesion,
                modalidad: $0.modalidad.rawValue,
                fechaRegistro: $0.fechaRegistro,
                fechaPrimeraSesion: $0.fechaPrimeraSesion,
                fechaPrimeraSesionSinAntecedente: $0.fechaPrimeraSesionSinAntecedente,
                esActivo: $0.esActivo,
                esMenorDeEdad: $0.esMenorDeEdad,
                parentescoApoderado: $0.parentescoApoderado,
                telefonoApoderado: $0.telefonoApoderado,
                boletaAOtro: $0.boletaAOtro,
                nombreBoleta: $0.nombreBoleta,
                rutBoleta: $0.rutBoleta,
                correoBoleta: $0.correoBoleta
            )
        }

        let citasList = citas.sorted { $0.fecha > $1.fecha }.map {
            CitaBackup(
                id: $0.id,
                pacienteID: $0.pacienteID,
                nombrePaciente: $0.nombrePaciente,
                fecha: $0.fecha,
                duracion: $0.duracion,
                modalidad: $0.modalidad.rawValue,
                estado: $0.estado.rawValue,
                notas: nil,
                linkReunion: $0.linkReunion,
                cobrarInasistencia: $0.cobrarInasistencia
            )
        }

        let pagosList = pagos.sorted { $0.fecha > $1.fecha }.map {
            PagoBackup(
                id: $0.id,
                pacienteID: $0.pacienteID,
                nombrePaciente: $0.nombrePaciente,
                citaID: $0.citaID,
                fecha: $0.fecha,
                monto: $0.monto,
                medio: $0.medio,
                observacion: $0.observacion,
                boletaEmitida: $0.boletaEmitida,
                folioBoleta: $0.folioBoleta,
                urlPdfBoleta: $0.urlPdfBoleta,
                retencionSII: $0.retencionSII,
                montoBruto: $0.montoBruto,
                tipoDocumento: $0.tipoDocumento,
                tipoRetencion: $0.tipoRetencion,
                documentoEnviado: $0.documentoEnviado,
                documentoEnviadoCanal: $0.documentoEnviadoCanal,
                documentoEnviadoFecha: $0.documentoEnviadoFecha
            )
        }

        return SincroniaBackupDocument(
            profesional: prof,
            glosasBoleta: glosas,
            plantillasMensajes: plantillas,
            pacientes: pacs,
            citas: citasList,
            pagos: pagosList
        )
    }

    private static func generarCSVPacientes(_ pacientes: [Paciente]) -> String {
        let encabezados = [
            "Nombre", "RUT", "Adulto Responsable / Apoderado", "Telefono", "Modalidad",
            "Correo", "Direccion", "Valor Sesion", "Es Menor", "Parentesco Apoderado",
            "Telefono Apoderado", "RUT Receptor BHE", "Correo Receptor BHE", "Estado",
            "Fecha Registro", "Fecha Primera Sesion", "ID"
        ]
        var filas: [String] = [encabezados.map(escaparCSV).joined(separator: ",")]

        let ordenados = pacientes.sorted { $0.nombre.localizedCaseInsensitiveCompare($1.nombre) == .orderedAscending }
        for p in ordenados {
            let receptor = p.receptorFiscal
            let cols: [String] = [
                p.nombre,
                p.rut,
                receptor.esApoderado ? receptor.nombre : p.adultoResponsable,
                p.telefono,
                p.modalidad.rawValue,
                p.correo,
                p.direccion,
                String(p.valorSesion),
                p.esMenorDeEdad ? "Si" : "No",
                p.esMenorDeEdad ? p.parentescoApoderado : "",
                p.telefonoApoderado,
                receptor.rut,
                receptor.correo,
                p.esActivo ? "Activo" : "En Pausa / Alta",
                fechaDiaFormatter.string(from: p.fechaRegistro),
                (p.fechaPrimeraSesionSinAntecedente ? nil : p.fechaPrimeraSesion).map { fechaDiaFormatter.string(from: $0) } ?? "",
                p.id.uuidString
            ]
            filas.append(cols.map(escaparCSV).joined(separator: ","))
        }
        return filas.joined(separator: "\n")
    }

    private static func generarCSVCitas(citas: [Cita], pagos: [Pago]) -> String {
        let pagosPorCita: [UUID: Pago] = Dictionary(
            pagos.compactMap { pago in
                guard let cid = pago.citaID else { return nil }
                return (cid, pago)
            },
            uniquingKeysWith: { primero, _ in primero }
        )

        let encabezados = [
            "Fecha", "Hora", "Paciente", "Duracion Min", "Modalidad",
            "Estado Cita", "Estado Financiero", "Folio SII",
            "Link Reunion", "ID Cita", "ID Paciente"
        ]
        var filas: [String] = [encabezados.map(escaparCSV).joined(separator: ",")]

        for c in citas.sorted(by: { $0.fecha > $1.fecha }) {
            let pago = pagosPorCita[c.id]
            let estadoFinanciero: String = {
                if let pago {
                    return pago.boletaEmitida ? "Boleta Emitida" : "Pagado (Boleta Pendiente)"
                }
                switch c.estado {
                case .cancelada:
                    return "Cancelada"
                case .inasistencia:
                    return c.cobrarInasistencia ? "Inasistencia (Cobro Acordado)" : "Inasistencia (Sin Cobro)"
                case .agendada, .realizada:
                    return "Pendiente de Pago"
                }
            }()

            let cols: [String] = [
                fechaDiaFormatter.string(from: c.fecha),
                horaFormatter.string(from: c.fecha),
                c.nombrePaciente,
                String(c.duracion),
                c.modalidad.rawValue,
                c.estado.rawValue,
                estadoFinanciero,
                pago?.folioBoleta.map { String($0) } ?? "",
                c.linkReunion,
                c.id.uuidString,
                c.pacienteID.uuidString
            ]
            filas.append(cols.map(escaparCSV).joined(separator: ","))
        }
        return filas.joined(separator: "\n")
    }

    private static func generarCSVPagos(pagos: [Pago], pacientes: [Paciente]) -> String {
        let mapaPacientes = Dictionary(pacientes.map { ($0.id, $0) }, uniquingKeysWith: { actual, _ in actual })

        let encabezados = [
            "Fecha y Hora", "Paciente", "Receptor BHE", "RUT Receptor BHE",
            "Monto Bruto CLP", "Retencion SII CLP", "Monto Liquido CLP",
            "Medio de Pago", "Estado Boleta", "Folio SII", "Observacion",
            "URL PDF Boleta", "ID Pago", "ID Cita"
        ]
        var filas: [String] = [encabezados.map(escaparCSV).joined(separator: ",")]

        for pago in pagos.sorted(by: { $0.fecha > $1.fecha }) {
            let pac = mapaPacientes[pago.pacienteID]
            let receptor = pac?.receptorFiscal
            let desglose = pago.desgloseTributario

            let cols: [String] = [
                fechaHoraLegibleFormatter.string(from: pago.fecha),
                pago.nombrePaciente,
                receptor?.nombre ?? pago.nombrePaciente,
                receptor?.rut ?? "",
                String(desglose.bruto),
                String(desglose.retencion),
                String(desglose.liquido),
                pago.medio,
                pago.boletaEmitida ? "Boleta Emitida" : "Pagado (Boleta Pendiente)",
                pago.folioBoleta.map { String($0) } ?? "",
                pago.observacion,
                pago.urlPdfBoleta,
                pago.id.uuidString,
                pago.citaID?.uuidString ?? ""
            ]
            filas.append(cols.map(escaparCSV).joined(separator: ","))
        }
        return filas.joined(separator: "\n")
    }

    private static func escaparCSV(_ valor: String) -> String {
        let limpio = valor.replacingOccurrences(of: "\r\n", with: " ")
            .replacingOccurrences(of: "\n", with: " ")
        if limpio.contains(",") || limpio.contains("\"") || limpio.contains(";") {
            return "\"" + limpio.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return limpio
    }

    private static func escribirCSVUTF8BOM(_ contenido: String, en url: URL) throws {
        var data = Data([0xEF, 0xBB, 0xBF])
        guard let body = contenido.data(using: .utf8) else {
            throw NSError(domain: "SincroniaExport", code: 1, userInfo: [NSLocalizedDescriptionKey: "No se pudo codificar CSV en UTF-8."])
        }
        data.append(body)
        try data.write(to: url, options: .atomic)
    }

    // MARK: - Constructores Tabulares Compartidos (Excel y PDF)

    private static func construirHojasContactosYPagos(
        pacientes: [Paciente],
        pagos: [Pago]
    ) -> [HojaReporteSincronia] {
        let ordenados = pacientes.sorted { $0.nombre.localizedCaseInsensitiveCompare($1.nombre) == .orderedAscending }
        let filasContactos: [[CeldaReporteSincronia]] = ordenados.map { p in
            let r = p.receptorFiscal
            return [
                .texto(p.nombre),
                .texto(p.rut),
                .texto(p.esMenorDeEdad ? "Menor" : "Adulto"),
                .texto(r.esApoderado ? r.nombre : p.nombre),
                .texto(r.rut),
                .texto(p.telefonoContacto),
                .texto(r.correo),
                .texto(p.modalidad.rawValue),
                .moneda(p.valorSesion),
                .texto(p.esActivo ? "Activo" : "En Pausa / Alta")
            ]
        }
        let hojaContactos = HojaReporteSincronia(
            nombreHoja: "Contactos",
            tituloSeccion: "Directorio de Contactos y Pacientes",
            subtitulo: "\(ordenados.count) contacto(s) registrados",
            columnas: [
                .init("Nombre", pesoPDF: 1.5),
                .init("RUT", pesoPDF: 1.0),
                .init("Tipo", pesoPDF: 0.7),
                .init("Receptor / Apoderado", pesoPDF: 1.4),
                .init("RUT Receptor", pesoPDF: 1.0),
                .init("Teléfono", pesoPDF: 1.0),
                .init("Correo", pesoPDF: 1.5),
                .init("Modalidad", pesoPDF: 0.9),
                .init("Valor Sesión", pesoPDF: 0.9),
                .init("Estado", pesoPDF: 0.8)
            ],
            filas: filasContactos,
            resumen: [("Total contactos", "\(ordenados.count)")]
        )

        let mapaPacientes = Dictionary(pacientes.map { ($0.id, $0) }, uniquingKeysWith: { actual, _ in actual })
        let pagosOrdenados = pagos.sorted { $0.fecha > $1.fecha }
        var totalBruto = 0
        var totalRetConfirmada = 0
        var totalRetEstimada = 0
        var totalLiq = 0
        var tasasSet: Set<Int> = []
        let filasPagos: [[CeldaReporteSincronia]] = pagosOrdenados.map { pago in
            let r = mapaPacientes[pago.pacienteID]?.receptorFiscal
            let det = pago.desgloseTributarioDetallado
            totalBruto += det.bruto
            if det.esConfirmado {
                totalRetConfirmada += det.retencion
            } else {
                totalRetEstimada += det.retencion
            }
            if det.retencion > 0, let bps = det.tasaBasisPoints, bps > 0 {
                tasasSet.insert(bps)
            }
            totalLiq += det.liquido
            let estadoStr: String = {
                if pago.boletaEmitida {
                    return "Boleta Emitida"
                }
                return det.retencion > 0 ? "Pagado (Sin boleta · est.)" : "Pagado (Sin boleta)"
            }()
            return [
                .texto(fechaHoraLegibleFormatter.string(from: pago.fecha)),
                .texto(pago.nombrePaciente),
                .texto(r?.nombre ?? pago.nombrePaciente),
                .texto(r?.rut ?? ""),
                .texto(pago.medio),
                .moneda(det.bruto),
                .moneda(det.retencion),
                .moneda(det.liquido),
                .texto(estadoStr),
                .texto(pago.folioBoleta.map { "N° \($0)" } ?? "-"),
                .texto(pago.observacion)
            ]
        }
        let tasaUnicaSufijo = tasasSet.count == 1 ? tasasSet.first.map { " (\(CalculadoraHonorarios.formatearTasaPorcentaje($0)))" } ?? "" : ""
        var resumenPagosBackup: [(String, String)] = [
            ("Total Bruto", formatearPesos(totalBruto))
        ]
        if totalRetConfirmada > 0 {
            resumenPagosBackup.append(("Retención SII confirmada\(tasaUnicaSufijo)", formatearPesos(totalRetConfirmada)))
        }
        if totalRetEstimada > 0 {
            resumenPagosBackup.append(("Retención / PPM estimado\(tasaUnicaSufijo)", formatearPesos(totalRetEstimada)))
        } else if totalRetConfirmada == 0 {
            resumenPagosBackup.append(("Retención SII", formatearPesos(0)))
        }
        resumenPagosBackup.append((totalRetEstimada > 0 && totalRetConfirmada == 0 ? "Total Líquido Estimado" : "Total Líquido", formatearPesos(totalLiq)))
        let hojaPagos = HojaReporteSincronia(
            nombreHoja: "Pagos y Boletas",
            tituloSeccion: "Registro de Pagos y Boletas SII",
            subtitulo: "\(pagosOrdenados.count) pago(s) registrados",
            columnas: [
                .init("Fecha", pesoPDF: 1.1),
                .init("Paciente", pesoPDF: 1.4),
                .init("Receptor BHE", pesoPDF: 1.3),
                .init("RUT Receptor", pesoPDF: 0.95),
                .init("Medio", pesoPDF: 1.0),
                .init("Bruto CLP", pesoPDF: 0.9),
                .init("Ret. / Est.", pesoPDF: 0.8),
                .init("Líquido CLP", pesoPDF: 0.95),
                .init("Estado SII", pesoPDF: 1.1),
                .init("Folio", pesoPDF: 0.65),
                .init("Observación", pesoPDF: 1.3)
            ],
            filas: filasPagos,
            resumen: resumenPagosBackup
        )

        return [hojaContactos, hojaPagos]
    }

    private static func construirHojasPDFContactosYPagos(
        pacientes: [Paciente],
        pagos: [Pago]
    ) -> [HojaReporteSincronia] {
        let ordenados = pacientes.sorted { $0.nombre.localizedCaseInsensitiveCompare($1.nombre) == .orderedAscending }
        let filasContactos: [[CeldaReporteSincronia]] = ordenados.map { p in
            let r = p.receptorFiscal
            return [
                .texto(p.nombre),
                .texto(p.rut.isEmpty ? "-" : p.rut),
                .texto(r.esApoderado ? "\(r.nombre) (\(p.parentescoApoderado))" : "Mismo paciente"),
                .texto(p.telefonoContacto.isEmpty ? "-" : p.telefonoContacto),
                .texto(r.correo.isEmpty ? "-" : r.correo),
                .moneda(p.valorSesion),
                .texto(p.esActivo ? "Activo" : "Pausa/Alta")
            ]
        }
        let pdfContactos = HojaReporteSincronia(
            nombreHoja: "Contactos",
            tituloSeccion: "1. Registro de Contactos / Pacientes",
            subtitulo: "\(ordenados.count) paciente(s) ordenados alfabéticamente",
            columnas: [
                .init("Nombre", pesoPDF: 1.55),
                .init("RUT", pesoPDF: 0.95),
                .init("Apoderado / Receptor", pesoPDF: 1.45),
                .init("Teléfono", pesoPDF: 0.95),
                .init("Correo", pesoPDF: 1.55),
                .init("Valor", pesoPDF: 0.75),
                .init("Estado", pesoPDF: 0.75)
            ],
            filas: filasContactos,
            resumen: [("Total contactos", "\(ordenados.count)")]
        )

        let pagosOrdenados = pagos.sorted { $0.fecha > $1.fecha }
        var totalBruto = 0
        var totalRetConfirmada = 0
        var totalRetEstimada = 0
        var totalLiq = 0
        var tasasPDFSet: Set<Int> = []
        let filasPagos: [[CeldaReporteSincronia]] = pagosOrdenados.map { pago in
            let det = pago.desgloseTributarioDetallado
            totalBruto += det.bruto
            if det.esConfirmado {
                totalRetConfirmada += det.retencion
            } else {
                totalRetEstimada += det.retencion
            }
            if det.retencion > 0, let bps = det.tasaBasisPoints, bps > 0 {
                tasasPDFSet.insert(bps)
            }
            totalLiq += det.liquido
            let estadoTexto: String = {
                if pago.boletaEmitida {
                    return pago.folioBoleta.map { "N° \($0)" } ?? "Emitida"
                }
                return det.retencion > 0 ? "Falta boleta (est.)" : "Falta boleta"
            }()
            return [
                .texto(fechaDiaFormatter.string(from: pago.fecha)),
                .texto(pago.nombrePaciente),
                .texto(pago.medio),
                .moneda(det.bruto),
                .moneda(det.retencion),
                .moneda(det.liquido),
                .texto(estadoTexto)
            ]
        }
        let tasaPDFSufijo = tasasPDFSet.count == 1 ? tasasPDFSet.first.map { " (\(CalculadoraHonorarios.formatearTasaPorcentaje($0)))" } ?? "" : ""
        var resumenPDFPagos: [(String, String)] = [
            ("Total Bruto", formatearPesos(totalBruto))
        ]
        if totalRetConfirmada > 0 {
            resumenPDFPagos.append(("Retención SII confirmada\(tasaPDFSufijo)", formatearPesos(totalRetConfirmada)))
        }
        if totalRetEstimada > 0 {
            resumenPDFPagos.append(("Retención / PPM estimado\(tasaPDFSufijo)", formatearPesos(totalRetEstimada)))
        } else if totalRetConfirmada == 0 {
            resumenPDFPagos.append(("Retención SII", formatearPesos(0)))
        }
        resumenPDFPagos.append((totalRetEstimada > 0 && totalRetConfirmada == 0 ? "Total Líquido Estimado" : "Total Líquido", formatearPesos(totalLiq)))
        let pdfPagos = HojaReporteSincronia(
            nombreHoja: "Pagos",
            tituloSeccion: "2. Registro de Pagos y Boletas SII",
            subtitulo: "\(pagosOrdenados.count) movimiento(s) registrados",
            columnas: [
                .init("Fecha", pesoPDF: 0.9),
                .init("Paciente", pesoPDF: 1.55),
                .init("Medio de Pago", pesoPDF: 1.15),
                .init("Bruto", pesoPDF: 0.85),
                .init("Ret. / Est.", pesoPDF: 0.8),
                .init("Líquido", pesoPDF: 0.9),
                .init("Estado / Folio", pesoPDF: 1.1)
            ],
            filas: filasPagos,
            resumen: resumenPDFPagos
        )
        return [pdfContactos, pdfPagos]
    }

    private static func construirHojasExcelAnaliticas(
        contexto: ContextoReporteAnalitica,
        secciones: Set<SeccionReporteAnalitica>
    ) -> [HojaReporteSincronia] {
        var hojas: [HojaReporteSincronia] = []

        if secciones.contains(.resumenKPIs) {
            let promedioCelda: CeldaReporteSincronia = contexto.sesionesRealizadas == 0
                ? .texto("Sin datos")
                : .moneda(contexto.promedioBrutoPorSesion > 0 ? contexto.promedioBrutoPorSesion : contexto.valorPromedio)
            let retConfVal: Int = {
                if contexto.retencionConfirmada > 0 || contexto.retencionEstimada > 0 {
                    return contexto.retencionConfirmada
                }
                return contexto.pagosPeriodo.filter { $0.boletaEmitida }.reduce(0) { $0 + $1.desgloseTributarioDetallado.retencion }
            }()
            let retEstVal: Int = {
                if contexto.retencionConfirmada > 0 || contexto.retencionEstimada > 0 {
                    return contexto.retencionEstimada
                }
                return contexto.pagosPeriodo.filter { !$0.boletaEmitida }.reduce(0) { $0 + $1.desgloseTributarioDetallado.retencion }
            }()
            let tasasAplicadas: [Int] = {
                if !contexto.tasasRetencionAplicadasBps.isEmpty {
                    return contexto.tasasRetencionAplicadasBps
                }
                return Array(Set(contexto.pagosPeriodo.compactMap {
                    let d = $0.desgloseTributarioDetallado
                    return d.retencion > 0 ? d.tasaBasisPoints : nil
                }.filter { $0 > 0 })).sorted()
            }()
            let tasaPeriodoSufijo = tasasAplicadas.count == 1
                ? " (\(CalculadoraHonorarios.formatearTasaPorcentaje(tasasAplicadas[0])))"
                : ""
            var filasResumenKPIs: [[CeldaReporteSincronia]] = [
                [.texto("Ingresos recibidos (Bruto)"), .moneda(contexto.totalBruto)],
                [.texto(retEstVal > 0 && retConfVal == 0 ? "Ingresos líquidos estimados" : "Ingresos líquidos"), .moneda(contexto.totalLiquido)]
            ]
            if retConfVal > 0 && retEstVal > 0 {
                filasResumenKPIs.append([.texto("Retención SII confirmada\(tasaPeriodoSufijo)"), .moneda(retConfVal)])
                filasResumenKPIs.append([.texto("Retención / PPM estimado\(tasaPeriodoSufijo)"), .moneda(retEstVal)])
            } else if retConfVal > 0 {
                filasResumenKPIs.append([.texto("Retención SII confirmada\(tasaPeriodoSufijo)"), .moneda(retConfVal)])
            } else if retEstVal > 0 {
                filasResumenKPIs.append([.texto("Retención / PPM estimado\(tasaPeriodoSufijo)"), .moneda(retEstVal)])
            } else {
                filasResumenKPIs.append([.texto("Retención SII"), .moneda(contexto.totalRetencion)])
            }
            filasResumenKPIs.append(contentsOf: [
                [.texto("Pagos registrados"), .entero(contexto.totalPagosPeriodo)],
                [.texto("Boletas emitidas"), .entero(contexto.boletasEmitidas)],
                [.texto("Pagos pendientes de boleta"), .entero(max(0, contexto.totalPagosPeriodo - contexto.boletasEmitidas))],
                [.texto("Promedio por sesión realizada"), promedioCelda],
                [.texto("Sesiones realizadas"), .entero(contexto.sesionesRealizadas)],
                [.texto("Horas atendidas"), .texto(AnaliticaClinicaCalculator.formatearDuracionMinutos(Int((contexto.horasRealizadas * 60.0).rounded())))],
                [.texto("Horas disponibles en el período"), .texto(AnaliticaClinicaCalculator.formatearDuracionMinutos(Int((contexto.horasDisponibles * 60.0).rounded())))],
                [.texto("Ocupación"), .texto(AnaliticaClinicaCalculator.formatearPorcentaje(contexto.ocupacionPct))],
                [.texto("Cancelaciones e inasistencias"), .entero(contexto.sesionesCanceladas)],
                [.texto("Tasa de cancelación e inasistencia"), .texto(AnaliticaClinicaCalculator.formatearPorcentaje(contexto.tasaCancelacionPct))]
            ])
            hojas.append(HojaReporteSincronia(
                nombreHoja: "Resumen financiero",
                tituloSeccion: "Resumen financiero — \(contexto.tituloPeriodo)",
                subtitulo: contexto.tituloPeriodo,
                columnas: [.init("Indicador", pesoPDF: 1.8), .init("Valor", pesoPDF: 1.2)],
                filas: filasResumenKPIs,
                resumen: []
            ))
        }

        if secciones.contains(.evolucionIngresos) {
            let filas = contexto.evolucion.map { item -> [CeldaReporteSincronia] in
                [.texto(item.etiqueta), .entero(item.cantidadPagos), .moneda(item.montoLiquido)]
            }
            hojas.append(HojaReporteSincronia(
                nombreHoja: "Ingresos por fecha",
                tituloSeccion: "Ingresos por fecha",
                subtitulo: contexto.tituloPeriodo,
                columnas: [
                    .init("Subperíodo", pesoPDF: 1.4),
                    .init("Pagos", pesoPDF: 0.7),
                    .init("Total ingresos (CLP)", pesoPDF: 1.1)
                ],
                filas: filas,
                resumen: [("Total del período", formatearPesos(contexto.evolucion.reduce(0) { $0 + $1.montoLiquido }))]
            ))
        }

        if secciones.contains(.montosPendientes) {
            let filas = contexto.pendientes.map { p -> [CeldaReporteSincronia] in
                [
                    .texto(p.nombrePaciente),
                    .entero(p.sesionesRealizadas),
                    .moneda(p.montoRealizadas)
                ]
            }
            hojas.append(HojaReporteSincronia(
                nombreHoja: "Deudas por paciente",
                tituloSeccion: "Deudas por paciente",
                subtitulo: "Alcance histórico (Todas las fechas) · Sesiones realizadas sin pago completo",
                columnas: [
                    .init("Paciente", pesoPDF: 1.8),
                    .init("Sesiones pendientes", pesoPDF: 0.9),
                    .init("Por cobrar (CLP)", pesoPDF: 1.1)
                ],
                filas: filas,
                resumen: [
                    ("Total por cobrar a hoy (Todas las fechas)", formatearPesos(contexto.montoPendienteRealizadas))
                ]
            ))
        }

        if secciones.contains(.modalidades) {
            let totalMod = contexto.sesionesPresenciales + contexto.sesionesOnline
            let pctPres = totalMod > 0 ? AnaliticaClinicaCalculator.formatearPorcentaje(Double(contexto.sesionesPresenciales) / Double(totalMod) * 100.0) : "0 %"
            let pctOnline = totalMod > 0 ? AnaliticaClinicaCalculator.formatearPorcentaje(Double(contexto.sesionesOnline) / Double(totalMod) * 100.0) : "0 %"
            hojas.append(HojaReporteSincronia(
                nombreHoja: "Sesiones y modalidad",
                tituloSeccion: "Sesiones presenciales y online",
                subtitulo: contexto.tituloPeriodo,
                columnas: [
                    .init("Modalidad", pesoPDF: 1.5),
                    .init("Sesiones realizadas", pesoPDF: 1.0),
                    .init("Participación", pesoPDF: 1.0)
                ],
                filas: [
                    [
                        .texto("Presencial"),
                        .entero(contexto.sesionesPresenciales),
                        .texto(pctPres)
                    ],
                    [
                        .texto("Online"),
                        .entero(contexto.sesionesOnline),
                        .texto(pctOnline)
                    ]
                ],
                resumen: [("Total realizadas", "\(totalMod)")]
            ))
        }

        if secciones.contains(.detallePagos) {
            let mapaPacientes = Dictionary(contexto.pacientes.map { ($0.id, $0) }, uniquingKeysWith: { actual, _ in actual })
            let pagosOrdenados = contexto.pagosPeriodo.sorted { $0.fecha > $1.fecha }
            var retConfDetalle = 0
            var retEstDetalle = 0
            var tasasDetSet: Set<Int> = []
            let filas: [[CeldaReporteSincronia]] = pagosOrdenados.map { pago in
                let det = pago.desgloseTributarioDetallado
                if det.esConfirmado {
                    retConfDetalle += det.retencion
                } else {
                    retEstDetalle += det.retencion
                }
                if det.retencion > 0, let bps = det.tasaBasisPoints, bps > 0 {
                    tasasDetSet.insert(bps)
                }
                let r = mapaPacientes[pago.pacienteID]?.receptorFiscal
                let estadoBoleta: String = {
                    if pago.boletaEmitida {
                        return pago.folioBoleta.map { "N° \(String($0))" } ?? "Emitida"
                    }
                    return det.retencion > 0 ? "Por emitir (est.)" : "Por emitir"
                }()
                return [
                    .texto(fechaDiaFormatter.string(from: pago.fecha)),
                    .texto(pago.nombrePaciente),
                    .texto(r?.rut ?? ""),
                    .texto(pago.medio),
                    .moneda(det.bruto),
                    .moneda(det.retencion),
                    .moneda(det.liquido),
                    .texto(estadoBoleta)
                ]
            }
            let retConfMostrada = contexto.retencionConfirmada > 0 || contexto.retencionEstimada > 0 ? contexto.retencionConfirmada : retConfDetalle
            let retEstMostrada = contexto.retencionConfirmada > 0 || contexto.retencionEstimada > 0 ? contexto.retencionEstimada : retEstDetalle
            let tasasDetList = !contexto.tasasRetencionAplicadasBps.isEmpty ? contexto.tasasRetencionAplicadasBps : tasasDetSet.sorted()
            let tasaDetSufijo = tasasDetList.count == 1 ? " (\(CalculadoraHonorarios.formatearTasaPorcentaje(tasasDetList[0])))" : ""
            var resumenDetalle: [(String, String)] = [
                ("Bruto del período", formatearPesos(contexto.totalBruto))
            ]
            if retConfMostrada > 0 {
                resumenDetalle.append(("Retención SII confirmada\(tasaDetSufijo)", formatearPesos(retConfMostrada)))
            }
            if retEstMostrada > 0 {
                resumenDetalle.append(("Retención / PPM estimado\(tasaDetSufijo)", formatearPesos(retEstMostrada)))
            } else if retConfMostrada == 0 {
                resumenDetalle.append(("Retención SII", formatearPesos(contexto.totalRetencion)))
            }
            resumenDetalle.append((retEstMostrada > 0 && retConfMostrada == 0 ? "Líquido estimado del período" : "Líquido del período", formatearPesos(contexto.totalLiquido)))
            hojas.append(HojaReporteSincronia(
                nombreHoja: "Pagos y boletas",
                tituloSeccion: "Pagos y boletas",
                subtitulo: "\(SincroniaFormato.plural(pagosOrdenados.count, "movimiento", "movimientos")) en \(contexto.tituloPeriodo)",
                columnas: [
                    .init("Fecha", pesoPDF: 0.9),
                    .init("Paciente", pesoPDF: 1.5),
                    .init("RUT receptor", pesoPDF: 0.95),
                    .init("Forma de pago", pesoPDF: 1.0),
                    .init("Bruto", pesoPDF: 0.85),
                    .init("Ret. / Est.", pesoPDF: 0.8),
                    .init("Líquido", pesoPDF: 0.9),
                    .init("Estado boleta", pesoPDF: 1.0)
                ],
                filas: filas,
                resumen: resumenDetalle
            ))
        }

        return hojas
    }

    private static func construirHojasPDFAnaliticas(
        contexto: ContextoReporteAnalitica,
        secciones: Set<SeccionReporteAnalitica>
    ) -> [HojaReporteSincronia] {
        // En PDF, si está marcada la tarjeta de KPIs arriba como tarjetas resumen, igual incluimos tabla de promedio + secciones seleccionadas.
        construirHojasExcelAnaliticas(contexto: contexto, secciones: secciones)
    }
}

// MARK: - Modelo Tabular Compartido + Generadores Nativos Excel (.xlsx) y PDF (.pdf)

enum CeldaReporteSincronia {
    case texto(String)
    case entero(Int)
    case moneda(Int)

    var textoPDF: String {
        switch self {
        case .texto(let s): return s
        case .entero(let n): return "\(n)"
        case .moneda(let m): return formatearPesos(m)
        }
    }

    var esNumerica: Bool {
        switch self {
        case .texto: return false
        case .entero, .moneda: return true
        }
    }
}

struct ColumnaPDFSincronia {
    let titulo: String
    let pesoPDF: CGFloat

    init(_ titulo: String, pesoPDF: CGFloat = 1.0) {
        self.titulo = titulo
        self.pesoPDF = pesoPDF
    }
}

struct HojaReporteSincronia {
    let nombreHoja: String
    let tituloSeccion: String
    let subtitulo: String?
    let columnas: [ColumnaPDFSincronia]
    let filas: [[CeldaReporteSincronia]]
    let resumen: [(String, String)]
    var soloTabla: Bool = false
}

enum SincroniaExcelBuilder {
    static func generarLibro(hojas: [HojaReporteSincronia]) throws -> Data {
        let hojasValidas = hojas.isEmpty
            ? [HojaReporteSincronia(nombreHoja: "Sincronia", tituloSeccion: "Sin datos", subtitulo: nil, columnas: [.init("Estado")], filas: [[.texto("Sin registros para exportar")]], resumen: [])]
            : hojas

        var nombresUnicos: [String] = []
        for (idx, h) in hojasValidas.enumerated() {
            let base = sanitizarNombreHoja(h.nombreHoja, fallback: "Hoja \(idx + 1)")
            var candidato = base
            var sufijo = 2
            while nombresUnicos.contains(candidato) {
                let extra = " \(sufijo)"
                candidato = String(base.prefix(max(1, 31 - extra.count))) + extra
                sufijo += 1
            }
            nombresUnicos.append(candidato)
        }

        var entradas: [SincroniaSimpleZipBuilder.Entrada] = []
        entradas.append(.init(path: "[Content_Types].xml", data: generarContentTypes(cantidadHojas: hojasValidas.count)))
        entradas.append(.init(path: "_rels/.rels", data: generarRootRels()))
        entradas.append(.init(path: "xl/workbook.xml", data: generarWorkbookXML(nombresHojas: nombresUnicos)))
        entradas.append(.init(path: "xl/_rels/workbook.xml.rels", data: generarWorkbookRels(cantidadHojas: hojasValidas.count)))
        entradas.append(.init(path: "xl/styles.xml", data: generarStylesXML()))

        for (idx, hoja) in hojasValidas.enumerated() {
            entradas.append(.init(
                path: "xl/worksheets/sheet\(idx + 1).xml",
                data: generarWorksheetXML(hoja)
            ))
        }

        return SincroniaSimpleZipBuilder.empaquetar(entradas: entradas)
    }

    private static func sanitizarNombreHoja(_ raw: String, fallback: String) -> String {
        let invalidos = CharacterSet(charactersIn: "\\/?*[]:")
        let limpio = raw.components(separatedBy: invalidos).joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if limpio.isEmpty { return fallback }
        return String(limpio.prefix(31))
    }

    private static func xmlData(_ xml: String) -> Data {
        Data(xml.utf8)
    }

    private static func escaparXML(_ s: String) -> String {
        var salida = ""
        salida.reserveCapacity(s.count + 8)
        for scalar in s.unicodeScalars {
            let v = scalar.value
            // Filtrar caracteres de control inválidos en XML 1.0
            if v < 0x20 && v != 0x09 && v != 0x0A && v != 0x0D {
                continue
            }
            switch scalar {
            case "&": salida.append("&amp;")
            case "<": salida.append("&lt;")
            case ">": salida.append("&gt;")
            case "\"": salida.append("&quot;")
            case "'": salida.append("&apos;")
            default: salida.unicodeScalars.append(scalar)
            }
        }
        return salida
    }

    private static func refColumna(_ index: Int) -> String {
        var n = index + 1
        var letras = ""
        while n > 0 {
            let rem = (n - 1) % 26
            if let scalar = UnicodeScalar(65 + rem) {
                letras = String(Character(scalar)) + letras
            }
            n = (n - 1) / 26
        }
        return letras
    }

    private static func generarContentTypes(cantidadHojas: Int) -> Data {
        var overrides = """
          <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
          <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
        """
        for idx in 1...cantidadHojas {
            overrides += "\n  <Override PartName=\"/xl/worksheets/sheet\(idx).xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml\"/>"
        }
        return xmlData("""
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
          <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
          <Default Extension="xml" ContentType="application/xml"/>
        \(overrides)
        </Types>
        """)
    }

    private static func generarRootRels() -> Data {
        xmlData("""
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
          <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
        </Relationships>
        """)
    }

    private static func generarWorkbookXML(nombresHojas: [String]) -> Data {
        let sheetsXML = nombresHojas.enumerated().map { idx, nombre in
            "    <sheet name=\"\(escaparXML(nombre))\" sheetId=\"\(idx + 1)\" r:id=\"rId\(idx + 1)\"/>"
        }.joined(separator: "\n")
        return xmlData("""
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
          <sheets>
        \(sheetsXML)
          </sheets>
        </workbook>
        """)
    }

    private static func generarWorkbookRels(cantidadHojas: Int) -> Data {
        var rels = (1...cantidadHojas).map { idx in
            "  <Relationship Id=\"rId\(idx)\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet\" Target=\"worksheets/sheet\(idx).xml\"/>"
        }
        rels.append("  <Relationship Id=\"rId\(cantidadHojas + 1)\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles\" Target=\"styles.xml\"/>")
        return xmlData("""
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
        \(rels.joined(separator: "\n"))
        </Relationships>
        """)
    }

    private static func generarStylesXML() -> Data {
        xmlData("""
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
          <fonts count="3">
            <font><sz val="11"/><name val="Calibri"/></font>
            <font><b/><sz val="11"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>
            <font><b/><sz val="13"/><color rgb="FF5B21B6"/><name val="Calibri"/></font>
          </fonts>
          <fills count="3">
            <fill><patternFill patternType="none"/></fill>
            <fill><patternFill patternType="gray125"/></fill>
            <fill><patternFill patternType="solid"><fgColor rgb="FF6D28D9"/></patternFill></fill>
          </fills>
          <borders count="1">
            <border><left/><right/><top/><bottom/><diagonal/></border>
          </borders>
          <cellStyleXfs count="1">
            <xf numFmtId="0" fontId="0" fillId="0" borderId="0"/>
          </cellStyleXfs>
          <cellXfs count="4">
            <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>
            <xf numFmtId="0" fontId="1" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1"/>
            <xf numFmtId="3" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>
            <xf numFmtId="0" fontId="2" fillId="0" borderId="0" xfId="0" applyFont="1"/>
          </cellXfs>
        </styleSheet>
        """)
    }

    private static func generarWorksheetXML(_ hoja: HojaReporteSincronia) -> Data {
        let numCols = max(1, hoja.columnas.count)
        var anchosMax = hoja.columnas.map { max(12, min(42, $0.titulo.count + 4)) }
        for fila in hoja.filas {
            for (cIdx, celda) in fila.enumerated() where cIdx < anchosMax.count {
                let len = celda.textoPDF.count + 3
                if len > anchosMax[cIdx] {
                    anchosMax[cIdx] = min(44, len)
                }
            }
        }
        let colsXML = anchosMax.enumerated().map { idx, w in
            "    <col min=\"\(idx + 1)\" max=\"\(idx + 1)\" width=\"\(w)\" customWidth=\"1\"/>"
        }.joined(separator: "\n")

        var rowsXML: [String] = []
        var rowNum = 1

        if !hoja.soloTabla {
            // Fila 1: Título sección
            rowsXML.append("    <row r=\"\(rowNum)\"><c r=\"A\(rowNum)\" s=\"3\" t=\"inlineStr\"><is><t>\(escaparXML(hoja.tituloSeccion))</t></is></c></row>")
            rowNum += 1

            if let sub = hoja.subtitulo, !sub.isEmpty {
                rowsXML.append("    <row r=\"\(rowNum)\"><c r=\"A\(rowNum)\" t=\"inlineStr\"><is><t>\(escaparXML(sub))</t></is></c></row>")
                rowNum += 1
            }
            rowNum += 1 // Fila en blanco
        }

        // Cabecera
        let headerCells = hoja.columnas.enumerated().map { idx, col in
            let ref = "\(refColumna(idx))\(rowNum)"
            return "<c r=\"\(ref)\" s=\"1\" t=\"inlineStr\"><is><t>\(escaparXML(col.titulo))</t></is></c>"
        }.joined()
        rowsXML.append("    <row r=\"\(rowNum)\">\(headerCells)</row>")
        rowNum += 1

        // Datos
        for fila in hoja.filas {
            var cels: [String] = []
            for idx in 0..<numCols {
                let ref = "\(refColumna(idx))\(rowNum)"
                let celda = idx < fila.count ? fila[idx] : .texto("")
                switch celda {
                case .texto(let s):
                    cels.append("<c r=\"\(ref)\" t=\"inlineStr\"><is><t xml:space=\"preserve\">\(escaparXML(s))</t></is></c>")
                case .entero(let n):
                    cels.append("<c r=\"\(ref)\"><v>\(n)</v></c>")
                case .moneda(let m):
                    cels.append("<c r=\"\(ref)\" s=\"2\"><v>\(m)</v></c>")
                }
            }
            rowsXML.append("    <row r=\"\(rowNum)\">\(cels.joined())</row>")
            rowNum += 1
        }

        if !hoja.resumen.isEmpty {
            rowNum += 1
            for (clave, valor) in hoja.resumen {
                rowsXML.append(
                    "    <row r=\"\(rowNum)\"><c r=\"A\(rowNum)\" s=\"3\" t=\"inlineStr\"><is><t>\(escaparXML(clave))</t></is></c><c r=\"B\(rowNum)\" t=\"inlineStr\"><is><t>\(escaparXML(valor))</t></is></c></row>"
                )
                rowNum += 1
            }
        }

        return xmlData("""
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
          <cols>
        \(colsXML)
          </cols>
          <sheetData>
        \(rowsXML.joined(separator: "\n"))
          </sheetData>
        </worksheet>
        """)
    }
}

private enum SincroniaSimpleZipBuilder {
    struct Entrada {
        let path: String
        let data: Data
    }

    private static let tablaCRC32: [UInt32] = {
        (0..<256).map { i -> UInt32 in
            var c = UInt32(i)
            for _ in 0..<8 {
                c = (c & 1) != 0 ? (0xEDB88320 ^ (c >> 1)) : (c >> 1)
            }
            return c
        }
    }()

    private static func crc32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFFFFFF
        for b in data {
            let idx = Int((crc ^ UInt32(b)) & 0xFF)
            crc = tablaCRC32[idx] ^ (crc >> 8)
        }
        return crc ^ 0xFFFFFFFF
    }

    static func empaquetar(entradas: [Entrada]) -> Data {
        var archive = Data()
        var centralDir = Data()
        var count: UInt16 = 0

        for entry in entradas {
            let nameData = Data(entry.path.utf8)
            let checksum = crc32(entry.data)
            let size = UInt32(entry.data.count)
            let localOffset = UInt32(archive.count)
            let nameLen = UInt16(nameData.count)

            // Local file header (30 bytes + name)
            appendUInt32(&archive, 0x04034B50)
            appendUInt16(&archive, 20)
            appendUInt16(&archive, 0x0800)
            appendUInt16(&archive, 0) // STORED
            appendUInt16(&archive, 0)
            appendUInt16(&archive, 0x5421)
            appendUInt32(&archive, checksum)
            appendUInt32(&archive, size)
            appendUInt32(&archive, size)
            appendUInt16(&archive, nameLen)
            appendUInt16(&archive, 0)
            archive.append(nameData)
            archive.append(entry.data)

            // Central directory header (46 bytes + name)
            appendUInt32(&centralDir, 0x02014B50)
            appendUInt16(&centralDir, 20)
            appendUInt16(&centralDir, 20)
            appendUInt16(&centralDir, 0x0800)
            appendUInt16(&centralDir, 0) // STORED
            appendUInt16(&centralDir, 0)
            appendUInt16(&centralDir, 0x5421)
            appendUInt32(&centralDir, checksum)
            appendUInt32(&centralDir, size)
            appendUInt32(&centralDir, size)
            appendUInt16(&centralDir, nameLen)
            appendUInt16(&centralDir, 0)
            appendUInt16(&centralDir, 0)
            appendUInt16(&centralDir, 0)
            appendUInt16(&centralDir, 0)
            appendUInt32(&centralDir, 0)
            appendUInt32(&centralDir, localOffset)
            centralDir.append(nameData)

            count &+= 1
        }

        let cdOffset = UInt32(archive.count)
        let cdSize = UInt32(centralDir.count)
        archive.append(centralDir)

        // End of central directory (22 bytes)
        appendUInt32(&archive, 0x06054B50)
        appendUInt16(&archive, 0)
        appendUInt16(&archive, 0)
        appendUInt16(&archive, count)
        appendUInt16(&archive, count)
        appendUInt32(&archive, cdSize)
        appendUInt32(&archive, cdOffset)
        appendUInt16(&archive, 0)

        return archive
    }

    private static func appendUInt16(_ data: inout Data, _ value: UInt16) {
        var le = value.littleEndian
        withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
    }

    private static func appendUInt32(_ data: inout Data, _ value: UInt32) {
        var le = value.littleEndian
        withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
    }
}

enum SincroniaExcelReader {
    enum ReaderError: LocalizedError {
        case archivoInvalido
        case hojaNoEncontrada
        case descompresionFallida

        var errorDescription: String? {
            switch self {
            case .archivoInvalido:
                return "El archivo no corresponde a un libro Excel (.xlsx) válido."
            case .hojaNoEncontrada:
                return "No se encontró ninguna hoja de cálculo dentro del archivo .xlsx."
            case .descompresionFallida:
                return "No se pudo descomprimir el contenido del archivo .xlsx."
            }
        }
    }

    static func extraerFilasPrimeraHoja(desde data: Data) throws -> [[String]] {
        let archivos = try leerEntradasZIP(data)

        let sharedStrings: [String]
        if let ssData = archivos["xl/sharedstrings.xml"] {
            sharedStrings = SharedStringsParser.parse(data: ssData)
        } else {
            sharedStrings = []
        }

        let targetSheetKey = resolverPrimeraHojaPath(archivos: archivos)
        guard let sheetKey = targetSheetKey, let sheetData = archivos[sheetKey] else {
            throw ReaderError.hojaNoEncontrada
        }

        return WorksheetParser.parse(data: sheetData, sharedStrings: sharedStrings)
    }

    private static func resolverPrimeraHojaPath(archivos: [String: Data]) -> String? {
        if archivos["xl/worksheets/sheet1.xml"] != nil {
            return "xl/worksheets/sheet1.xml"
        }
        return archivos.keys
            .filter { $0.hasPrefix("xl/worksheets/sheet") && $0.hasSuffix(".xml") }
            .sorted()
            .first
    }

    private static func leerEntradasZIP(_ data: Data) throws -> [String: Data] {
        let bytes = [UInt8](data)
        guard bytes.count >= 22 else { throw ReaderError.archivoInvalido }

        let minOffset = max(0, bytes.count - 65_557)
        var eocdOffset: Int?
        var i = bytes.count - 22
        while i >= minOffset {
            if bytes[i] == 0x50 && bytes[i + 1] == 0x4B && bytes[i + 2] == 0x05 && bytes[i + 3] == 0x06 {
                eocdOffset = i
                break
            }
            i -= 1
        }
        guard let eocd = eocdOffset else { throw ReaderError.archivoInvalido }

        let totalEntries = Int(readUInt16(bytes, at: eocd + 10))
        let cdOffset = Int(readUInt32(bytes, at: eocd + 16))
        guard cdOffset >= 0, cdOffset < bytes.count else { throw ReaderError.archivoInvalido }

        var result: [String: Data] = [:]
        var cursor = cdOffset
        for _ in 0..<totalEntries {
            guard cursor + 46 <= bytes.count else { break }
            guard readUInt32(bytes, at: cursor) == 0x02014B50 else { break }

            let method = readUInt16(bytes, at: cursor + 10)
            let compSize = Int(readUInt32(bytes, at: cursor + 20))
            let uncompSize = Int(readUInt32(bytes, at: cursor + 24))
            let nameLen = Int(readUInt16(bytes, at: cursor + 28))
            let extraLen = Int(readUInt16(bytes, at: cursor + 30))
            let commentLen = Int(readUInt16(bytes, at: cursor + 32))
            let localOffset = Int(readUInt32(bytes, at: cursor + 42))

            guard cursor + 46 + nameLen <= bytes.count else { break }
            let nameData = Data(bytes[(cursor + 46)..<(cursor + 46 + nameLen)])
            let fileName = (String(data: nameData, encoding: .utf8) ?? "").lowercased()

            cursor += 46 + nameLen + extraLen + commentLen

            if fileName.hasPrefix("xl/") && fileName.hasSuffix(".xml") {
                guard localOffset + 30 <= bytes.count else { continue }
                guard readUInt32(bytes, at: localOffset) == 0x04034B50 else { continue }
                let localNameLen = Int(readUInt16(bytes, at: localOffset + 26))
                let localExtraLen = Int(readUInt16(bytes, at: localOffset + 28))
                let dataStart = localOffset + 30 + localNameLen + localExtraLen
                guard dataStart + compSize <= bytes.count else { continue }

                let payloadSlice = bytes[dataStart..<(dataStart + compSize)]
                if method == 0 {
                    result[fileName] = Data(payloadSlice)
                } else if method == 8 {
                    let capacity = max(uncompSize + 64, 4096)
                    var outBuffer = [UInt8](repeating: 0, count: capacity)
                    let decodedCount = payloadSlice.withUnsafeBytes { srcRaw -> Int in
                        guard let srcPtr = srcRaw.bindMemory(to: UInt8.self).baseAddress else { return 0 }
                        return outBuffer.withUnsafeMutableBufferPointer { dstPtr -> Int in
                            guard let base = dstPtr.baseAddress else { return 0 }
                            return compression_decode_buffer(
                                base,
                                capacity,
                                srcPtr,
                                compSize,
                                nil,
                                COMPRESSION_ZLIB
                            )
                        }
                    }
                    guard decodedCount > 0 else { throw ReaderError.descompresionFallida }
                    result[fileName] = Data(outBuffer.prefix(decodedCount))
                }
            }
        }
        return result
    }

    private static func readUInt16(_ bytes: [UInt8], at offset: Int) -> UInt16 {
        UInt16(bytes[offset]) | (UInt16(bytes[offset + 1]) << 8)
    }

    private static func readUInt32(_ bytes: [UInt8], at offset: Int) -> UInt32 {
        UInt32(bytes[offset])
            | (UInt32(bytes[offset + 1]) << 8)
            | (UInt32(bytes[offset + 2]) << 16)
            | (UInt32(bytes[offset + 3]) << 24)
    }

    private final class SharedStringsParser: NSObject, XMLParserDelegate {
        private var strings: [String] = []
        private var currentSI = ""
        private var insideSI = false
        private var insideT = false

        static func parse(data: Data) -> [String] {
            let parser = SharedStringsParser()
            let xml = XMLParser(data: data)
            xml.delegate = parser
            xml.parse()
            return parser.strings
        }

        func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
            let tag = localTag(elementName)
            if tag == "si" {
                insideSI = true
                currentSI = ""
            } else if tag == "t" && insideSI {
                insideT = true
            }
        }

        func parser(_ parser: XMLParser, foundCharacters string: String) {
            if insideT {
                currentSI += string
            }
        }

        func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
            let tag = localTag(elementName)
            if tag == "t" {
                insideT = false
            } else if tag == "si" {
                strings.append(currentSI)
                insideSI = false
            }
        }
    }

    private final class WorksheetParser: NSObject, XMLParserDelegate {
        private let sharedStrings: [String]
        private var rows: [[String]] = []
        private var currentRow: [Int: String] = [:]
        private var maxColInRow = -1

        private var insideRow = false
        private var currentCellCol: Int?
        private var currentCellType = ""
        private var capturingValue = false
        private var valueBuffer = ""

        init(sharedStrings: [String]) {
            self.sharedStrings = sharedStrings
        }

        static func parse(data: Data, sharedStrings: [String]) -> [[String]] {
            let parser = WorksheetParser(sharedStrings: sharedStrings)
            let xml = XMLParser(data: data)
            xml.delegate = parser
            xml.parse()
            return parser.rows
        }

        func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
            let tag = localTag(elementName)
            if tag == "row" {
                insideRow = true
                currentRow = [:]
                maxColInRow = -1
            } else if tag == "c" && insideRow {
                let ref = attributeDict["r"] ?? ""
                let colIdx = columnIndex(fromCellRef: ref) ?? (maxColInRow + 1)
                currentCellCol = colIdx
                maxColInRow = max(maxColInRow, colIdx)
                currentCellType = attributeDict["t"] ?? ""
                valueBuffer = ""
            } else if (tag == "v" || tag == "t") && currentCellCol != nil {
                capturingValue = true
                valueBuffer = ""
            }
        }

        func parser(_ parser: XMLParser, foundCharacters string: String) {
            if capturingValue {
                valueBuffer += string
            }
        }

        func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
            let tag = localTag(elementName)
            if tag == "v" || tag == "t" {
                capturingValue = false
            } else if tag == "c", let col = currentCellCol {
                let trimmed = valueBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
                let resolved: String
                if currentCellType == "s", let idx = Int(trimmed), idx >= 0, idx < sharedStrings.count {
                    resolved = sharedStrings[idx]
                } else {
                    resolved = trimmed
                }
                if !resolved.isEmpty {
                    currentRow[col] = resolved
                }
                currentCellCol = nil
            } else if tag == "row" {
                if !currentRow.isEmpty {
                    let count = (currentRow.keys.max() ?? 0) + 1
                    var array = [String](repeating: "", count: count)
                    for (col, val) in currentRow {
                        array[col] = val
                    }
                    rows.append(array)
                }
                insideRow = false
            }
        }

        private func columnIndex(fromCellRef ref: String) -> Int? {
            var idx = 0
            var foundLetter = false
            for scalar in ref.uppercased().unicodeScalars {
                if scalar.value >= 65 && scalar.value <= 90 {
                    foundLetter = true
                    idx = idx * 26 + Int(scalar.value - 64)
                } else {
                    break
                }
            }
            return foundLetter ? (idx - 1) : nil
        }
    }

    private static func localTag(_ name: String) -> String {
        if let idx = name.lastIndex(of: ":") {
            return String(name[name.index(after: idx)...]).lowercased()
        }
        return name.lowercased()
    }
}

enum SincroniaPDFReportBuilder {
    static func generarPDF(
        titulo: String,
        subtitulo: String,
        kpis: [(String, String)],
        secciones: [HojaReporteSincronia]
    ) -> Data {
        let pageBounds = CGRect(x: 0, y: 0, width: 612, height: 792)
        let marginX: CGFloat = 34
        let usableWidth = pageBounds.width - (marginX * 2)
        let bottomLimit = pageBounds.height - 46

        let renderer = UIGraphicsPDFRenderer(bounds: pageBounds)
        return renderer.pdfData { ctx in
            var pageNum = 0
            var y: CGFloat = 34

            let colorPrimario = UIColor(red: 0.42, green: 0.16, blue: 0.85, alpha: 1.0)
            let colorClaro = UIColor(red: 0.96, green: 0.95, blue: 0.99, alpha: 1.0)
            let colorBorde = UIColor(white: 0.86, alpha: 1.0)
            let colorTextoSec = UIColor(white: 0.38, alpha: 1.0)

            func iniciarNuevaPagina(encabezadoCompacto: Bool) {
                if pageNum > 0 {
                    dibujarPiePagina(pagina: pageNum)
                }
                ctx.beginPage()
                pageNum += 1
                // Barra superior de marca
                colorPrimario.setFill()
                UIRectFill(CGRect(x: 0, y: 0, width: pageBounds.width, height: 5))
                y = 24
                if encabezadoCompacto {
                    let miniAttrs: [NSAttributedString.Key: Any] = [
                        .font: UIFont.systemFont(ofSize: 9, weight: .semibold),
                        .foregroundColor: colorTextoSec
                    ]
                    NSString(string: "Sincronía • \(titulo)").draw(at: CGPoint(x: marginX, y: y), withAttributes: miniAttrs)
                    y += 18
                }
            }

            func dibujarPiePagina(pagina: Int) {
                let footAttrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 8.5, weight: .regular),
                    .foregroundColor: colorTextoSec
                ]
                NSString(string: "Sincronía • Documento exportado desde tu dispositivo (no incluye Clave SII)").draw(
                    at: CGPoint(x: marginX, y: pageBounds.height - 28),
                    withAttributes: footAttrs
                )
                let numStr = NSString(string: "Página \(pagina)")
                let sz = numStr.size(withAttributes: footAttrs)
                numStr.draw(at: CGPoint(x: pageBounds.width - marginX - sz.width, y: pageBounds.height - 28), withAttributes: footAttrs)
            }

            func asegurarEspacio(_ alturaNecesaria: CGFloat) -> Bool {
                if y + alturaNecesaria > bottomLimit {
                    iniciarNuevaPagina(encabezadoCompacto: true)
                    return true
                }
                return false
            }

            // Página 1
            iniciarNuevaPagina(encabezadoCompacto: false)

            // Cabecera principal
            let badgeRect = CGRect(x: marginX, y: y, width: 78, height: 20)
            colorPrimario.setFill()
            UIBezierPath(roundedRect: badgeRect, cornerRadius: 5).fill()
            NSString(string: "SINCRONÍA").draw(
                at: CGPoint(x: marginX + 10, y: y + 4),
                withAttributes: [.font: UIFont.systemFont(ofSize: 9.5, weight: .bold), .foregroundColor: UIColor.white]
            )

            let profNombre = PerfilStorage.nombre.isEmpty ? "Profesional de la Salud" : PerfilStorage.nombre
            let profDetalle = [
                PerfilStorage.profesion,
                PerfilStorage.rutSII.isEmpty ? nil : "RUT \(PerfilStorage.rutSII)"
            ].compactMap { $0.flatMap { $0.isEmpty ? nil : $0 } }.joined(separator: " • ")

            let profStr = NSString(string: profNombre)
            let profAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 10, weight: .semibold),
                .foregroundColor: UIColor.label
            ]
            let profSize = profStr.size(withAttributes: profAttrs)
            profStr.draw(at: CGPoint(x: pageBounds.width - marginX - profSize.width, y: y), withAttributes: profAttrs)
            if !profDetalle.isEmpty {
                let detStr = NSString(string: profDetalle)
                let detAttrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 8.5, weight: .regular),
                    .foregroundColor: colorTextoSec
                ]
                let detSize = detStr.size(withAttributes: detAttrs)
                detStr.draw(at: CGPoint(x: pageBounds.width - marginX - detSize.width, y: y + 13), withAttributes: detAttrs)
            }

            y += 28
            NSString(string: titulo).draw(
                at: CGPoint(x: marginX, y: y),
                withAttributes: [.font: UIFont.systemFont(ofSize: 18, weight: .bold), .foregroundColor: UIColor.label]
            )
            y += 23
            NSString(string: subtitulo).draw(
                at: CGPoint(x: marginX, y: y),
                withAttributes: [.font: UIFont.systemFont(ofSize: 10, weight: .regular), .foregroundColor: colorTextoSec]
            )
            y += 20

            // Tarjetas KPI
            if !kpis.isEmpty {
                let gap: CGFloat = 8
                let cardW = (usableWidth - gap * CGFloat(max(0, kpis.count - 1))) / CGFloat(kpis.count)
                let cardH: CGFloat = 44
                for (idx, item) in kpis.enumerated() {
                    let rect = CGRect(x: marginX + CGFloat(idx) * (cardW + gap), y: y, width: cardW, height: cardH)
                    colorClaro.setFill()
                    UIBezierPath(roundedRect: rect, cornerRadius: 7).fill()
                    colorBorde.setStroke()
                    let borderPath = UIBezierPath(roundedRect: rect, cornerRadius: 7)
                    borderPath.lineWidth = 0.8
                    borderPath.stroke()

                    NSString(string: item.0).draw(
                        in: CGRect(x: rect.minX + 8, y: rect.minY + 7, width: rect.width - 16, height: 12),
                        withAttributes: [.font: UIFont.systemFont(ofSize: 8, weight: .semibold), .foregroundColor: colorTextoSec]
                    )
                    NSString(string: item.1).draw(
                        in: CGRect(x: rect.minX + 8, y: rect.minY + 20, width: rect.width - 16, height: 18),
                        withAttributes: [.font: UIFont.systemFont(ofSize: 11.5, weight: .bold), .foregroundColor: colorPrimario]
                    )
                }
                y += cardH + 16
            }

            // Secciones tabulares
            for seccion in secciones {
                _ = asegurarEspacio(56)

                NSString(string: seccion.tituloSeccion).draw(
                    at: CGPoint(x: marginX, y: y),
                    withAttributes: [.font: UIFont.systemFont(ofSize: 12.5, weight: .bold), .foregroundColor: colorPrimario]
                )
                y += 17
                if let sub = seccion.subtitulo, !sub.isEmpty {
                    NSString(string: sub).draw(
                        at: CGPoint(x: marginX, y: y),
                        withAttributes: [.font: UIFont.systemFont(ofSize: 9, weight: .regular), .foregroundColor: colorTextoSec]
                    )
                    y += 14
                }

                let totalPeso = max(1, seccion.columnas.reduce(0) { $0 + $1.pesoPDF })
                let colWidths = seccion.columnas.map { ($0.pesoPDF / totalPeso) * usableWidth }

                func dibujarCabeceraTabla() {
                    let hHeight: CGFloat = 21
                    colorPrimario.setFill()
                    UIBezierPath(roundedRect: CGRect(x: marginX, y: y, width: usableWidth, height: hHeight), cornerRadius: 4).fill()
                    var cx = marginX
                    let hAttrs: [NSAttributedString.Key: Any] = [
                        .font: UIFont.systemFont(ofSize: 8.2, weight: .bold),
                        .foregroundColor: UIColor.white
                    ]
                    for (idx, col) in seccion.columnas.enumerated() {
                        let w = colWidths[idx]
                        NSString(string: col.titulo).draw(
                            in: CGRect(x: cx + 4, y: y + 5, width: max(10, w - 8), height: 13),
                            withAttributes: hAttrs
                        )
                        cx += w
                    }
                    y += hHeight
                }

                dibujarCabeceraTabla()

                if seccion.filas.isEmpty {
                    let emptyRect = CGRect(x: marginX, y: y, width: usableWidth, height: 22)
                    colorClaro.setFill()
                    UIRectFill(emptyRect)
                    NSString(string: "Sin registros en esta sección.").draw(
                        at: CGPoint(x: marginX + 6, y: y + 5),
                        withAttributes: [.font: UIFont.systemFont(ofSize: 8.5, weight: .regular), .foregroundColor: colorTextoSec]
                    )
                    y += 24
                } else {
                    let cellAttrs: [NSAttributedString.Key: Any] = [
                        .font: UIFont.systemFont(ofSize: 8.0, weight: .regular),
                        .foregroundColor: UIColor.label
                    ]
                    let cellBoldAttrs: [NSAttributedString.Key: Any] = [
                        .font: UIFont.systemFont(ofSize: 8.0, weight: .semibold),
                        .foregroundColor: UIColor.label
                    ]

                    for (rowIdx, fila) in seccion.filas.enumerated() {
                        var maxCellHeight: CGFloat = 14
                        for (cIdx, celda) in fila.enumerated() where cIdx < colWidths.count {
                            let w = max(12, colWidths[cIdx] - 8)
                            let text = celda.textoPDF
                            let rect = NSString(string: text).boundingRect(
                                with: CGSize(width: w, height: 120),
                                options: [.usesLineFragmentOrigin, .usesFontLeading],
                                attributes: celda.esNumerica ? cellBoldAttrs : cellAttrs,
                                context: nil
                            )
                            maxCellHeight = max(maxCellHeight, ceil(rect.height))
                        }
                        let rowHeight = maxCellHeight + 8

                        if asegurarEspacio(rowHeight + 4) {
                            dibujarCabeceraTabla()
                        }

                        let rowRect = CGRect(x: marginX, y: y, width: usableWidth, height: rowHeight)
                        if rowIdx % 2 == 1 {
                            UIColor(white: 0.97, alpha: 1.0).setFill()
                            UIRectFill(rowRect)
                        }
                        colorBorde.setStroke()
                        let bottomLine = UIBezierPath()
                        bottomLine.move(to: CGPoint(x: marginX, y: y + rowHeight))
                        bottomLine.addLine(to: CGPoint(x: marginX + usableWidth, y: y + rowHeight))
                        bottomLine.lineWidth = 0.4
                        bottomLine.stroke()

                        var cx = marginX
                        for (cIdx, colW) in colWidths.enumerated() {
                            let celda = cIdx < fila.count ? fila[cIdx] : .texto("")
                            let textRect = CGRect(x: cx + 4, y: y + 4, width: max(10, colW - 8), height: rowHeight - 6)
                            NSString(string: celda.textoPDF).draw(
                                with: textRect,
                                options: [.usesLineFragmentOrigin, .usesFontLeading],
                                attributes: celda.esNumerica ? cellBoldAttrs : cellAttrs,
                                context: nil
                            )
                            cx += colW
                        }
                        y += rowHeight
                    }
                }

                if !seccion.resumen.isEmpty {
                    _ = asegurarEspacio(22)
                    y += 4
                    let resStr = seccion.resumen.map { "\($0.0): \($0.1)" }.joined(separator: "   •   ")
                    NSString(string: resStr).draw(
                        at: CGPoint(x: marginX + 4, y: y),
                        withAttributes: [.font: UIFont.systemFont(ofSize: 8.8, weight: .bold), .foregroundColor: colorPrimario]
                    )
                    y += 16
                }

                y += 12
            }

            dibujarPiePagina(pagina: pageNum)
        }
    }
}

// MARK: - Hoja Nativa de Compartir iOS (AirDrop, Archivos, Drive, Correo)

struct ArchivoCompartirSincronia: Identifiable {
    let id = UUID()
    let urls: [URL]
}

struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Pantalla de Exportación, Portabilidad y Respaldo

struct ExportarRespaldoView: View {
    @Query private var pacientes: [Paciente]
    @Query private var citas: [Cita]
    @Query private var pagos: [Pago]
    @Environment(\.modelContext) private var context

    @State private var archivoCompartir: ArchivoCompartirSincronia?
    @State private var mostrarImportadorJSON = false
    @State private var mensajeEstado = ""
    @State private var mostrarAlerta = false

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 10) {
                        iconoFilaAjuste("externaldrive.badge.checkmark", color: TemaSalud.exito)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Tus Datos son Tuyos")
                                .font(.headline)
                            Text("Portabilidad abierta sin bloqueos")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Text("Exporta en cualquier momento tu directorio de contactos, historial de agenda, pagos y boletas SII en formatos estándar CSV, Excel (.xlsx), PDF o JSON para respaldar o migrar a otra plataforma.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 8) {
                        etiquetaConteo("\(pacientes.count) pacientes", color: TemaSalud.primario)
                        etiquetaConteo("\(citas.count) citas", color: TemaSalud.indigo)
                        etiquetaConteo("\(pagos.count) cobros", color: TemaSalud.exito)
                    }
                    .padding(.top, 2)
                }
                .padding(.vertical, 4)
            }

            Section("Registro de Contactos y Pagos") {
                botonExportarFila(
                    titulo: "Contactos y Pagos en CSV (.csv)",
                    subtitulo: "Dos planillas CSV UTF-8 compatibles con cualquier sistema",
                    icono: "tablecells",
                    color: TemaSalud.primario,
                    formato: .contactosYPagosCSV
                )
                botonExportarFila(
                    titulo: "Contactos y Pagos en Excel (.xlsx)",
                    subtitulo: "Libro Excel con hojas separadas de Contactos y Pagos",
                    icono: "doc.richtext",
                    color: TemaSalud.exito,
                    formato: .contactosYPagosExcel
                )
                botonExportarFila(
                    titulo: "Contactos y Pagos en PDF (.pdf)",
                    subtitulo: "Documento consolidado con tablas, RUT y totales SII",
                    icono: "doc.text.image.fill",
                    color: TemaSalud.alerta,
                    formato: .contactosYPagosPDF
                )
            }

            Section("Respaldo Completo") {
                Button {
                    exportar(.paqueteCompleto)
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "square.and.arrow.up.fill")
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Exportar Todo (JSON + 3 Excel/CSV)")
                                .font(.subheadline.bold())
                                .multilineTextAlignment(.leading)
                            Text("Guarda en Archivos, iCloud Drive, Drive o AirDrop")
                                .font(.caption2)
                                .multilineTextAlignment(.leading)
                                .opacity(0.95)
                        }
                        Spacer()
                    }
                    .foregroundStyle(.white)
                    .padding(12)
                    .background(TemaSalud.primarioFondo)
                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                }
                .buttonStyle(.borderless)
            }

            Section("Exportar Formatos Individuales") {
                botonExportarFila(
                    titulo: "Pacientes (.csv / Excel)",
                    subtitulo: "Fichas, RUT, apoderados, tarifas y modalidad",
                    icono: "person.2.fill",
                    color: TemaSalud.primario,
                    formato: .pacientesCSV
                )
                botonExportarFila(
                    titulo: "Agenda y Citas (.csv / Excel)",
                    subtitulo: "Sesiones y estado de cobro/boleta",
                    icono: "calendar.badge.clock",
                    color: TemaSalud.indigo,
                    formato: .citasCSV
                )
                botonExportarFila(
                    titulo: "Cobros y Boletas SII (.csv / Excel)",
                    subtitulo: "Montos brutos, retención SII aplicable, folios y PDFs",
                    icono: "doc.text.fill",
                    color: TemaSalud.exito,
                    formato: .pagosCSV
                )
                botonExportarFila(
                    titulo: "Respaldo Técnico Portable (.json)",
                    subtitulo: "Archivo estructurado reimportable en Sincronía",
                    icono: "curlybraces",
                    color: TemaSalud.advertencia,
                    formato: .respaldoJSON
                )
            }

            Section("Restaurar o Migrar Respaldo") {
                Button {
                    mostrarImportadorJSON = true
                } label: {
                    HStack(spacing: 12) {
                        iconoFilaAjuste("square.and.arrow.down.fill", color: TemaSalud.primario)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Importar Respaldo (.json)")
                                .font(.subheadline.bold())
                                .foregroundStyle(.primary)
                            Text("Combina registros desde otro dispositivo sin duplicar datos existentes")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 2)
                }
                .buttonStyle(.plain)

                Label("Por tu seguridad tributaria, la Clave Tributaria SII nunca se exporta en los archivos de respaldo.", systemImage: "lock.shield.fill")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Exportar y Respaldar")
        .sheet(item: $archivoCompartir) { paquete in
            ActivityShareSheet(items: paquete.urls)
        }
        .fileImporter(
            isPresented: $mostrarImportadorJSON,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false,
            onCompletion: manejarImportacionJSON
        )
        .alert("Portabilidad de Datos", isPresented: $mostrarAlerta) {
            Button("Entendido", role: .cancel) {}
        } message: {
            Text(mensajeEstado)
        }
    }

    private func etiquetaConteo(_ texto: String, color: Color) -> some View {
        Text(texto)
            .font(.caption2.bold())
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.12))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }

    private func botonExportarFila(
        titulo: String,
        subtitulo: String,
        icono: String,
        color: Color,
        formato: FormatoExportacionSincronia
    ) -> some View {
        Button {
            exportar(formato)
        } label: {
            HStack(spacing: 12) {
                iconoFilaAjuste(icono, color: color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(titulo)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(subtitulo)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "square.and.arrow.up")
                    .font(.subheadline)
                    .foregroundStyle(color)
            }
            .padding(.vertical, 2)
        }
        .buttonStyle(.plain)
    }

    private func exportar(_ formato: FormatoExportacionSincronia) {
        do {
            let urls = try GestorExportacionSincronia.generarArchivos(
                formato: formato,
                pacientes: pacientes,
                citas: citas,
                pagos: pagos
            )
            guard !urls.isEmpty else {
                mensajeEstado = "No se pudo generar ningún archivo para exportar."
                mostrarAlerta = true
                return
            }
            archivoCompartir = ArchivoCompartirSincronia(urls: urls)
        } catch {
            mensajeEstado = "No se pudo generar el archivo de exportación: \(error.localizedDescription)"
            mostrarAlerta = true
        }
    }

    private func manejarImportacionJSON(_ resultado: Result<[URL], Error>) {
        do {
            guard let url = try resultado.get().first else { return }
            let accedio = url.startAccessingSecurityScopedResource()
            defer { if accedio { url.stopAccessingSecurityScopedResource() } }
            let data = try Data(contentsOf: url)
            let res = try GestorExportacionSincronia.restaurarDesdeJSON(
                data: data,
                en: context,
                pacientesExistentes: pacientes,
                citasExistentes: citas,
                pagosExistentes: pagos
            )
            mensajeEstado = res.mensajeResumen
            mostrarAlerta = true
        } catch {
            mensajeEstado = "No se pudo importar el archivo JSON: \(error.localizedDescription)"
            mostrarAlerta = true
        }
    }
}

// MARK: - Modal de Exportación Personalizable de Analíticas (Excel / PDF)

struct ExportarReporteAnaliticasView: View {
    let contexto: ContextoReporteAnalitica
    @Environment(\.dismiss) private var dismiss

    private static let keyModoGuardado = "reporte_analitica_modo_v1"
    private static let keyCustomSecciones = "reporte_analitica_secciones_custom_v1"
    private static let keyFormatoGuardado = "reporte_analitica_formato_v1"

    @State private var modoInforme: ModoReporteAnalitica = .ingresos
    @State private var seccionesSeleccionadas: Set<SeccionReporteAnalitica> = ModoReporteAnalitica.ingresos.seccionesPorDefecto
    @State private var formato: FormatoReporteAnalitica = .pdf
    @State private var archivoCompartir: ArchivoCompartirSincronia?
    @State private var mensajeError = ""
    @State private var mostrarError = false

    private var todasMarcadas: Bool {
        seccionesSeleccionadas.count == SeccionReporteAnalitica.allCases.count
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Período del informe") {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(contexto.tituloPeriodo)
                            .font(.subheadline.bold())
                        Text("\(SincroniaFormato.plural(contexto.totalPagosPeriodo, "pago", "pagos")) · \(SincroniaFormato.pesos(contexto.totalBruto)) (\(SincroniaFormato.pesos(contexto.totalLiquido)) líquido)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }

                Section {
                    ForEach(ModoReporteAnalitica.allCases) { modo in
                        let activo = modoInforme == modo
                        Button {
                            seleccionarModo(modo)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: activo ? "largecircle.fill.circle" : "circle")
                                    .font(.title3)
                                    .foregroundStyle(activo ? TemaSalud.primario : .secondary)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(modo.rawValue)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text(modo.descripcion)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(activo ? .isSelected : [])
                    }
                } header: {
                    Text("Contenido")
                }

                if modoInforme == .personalizado {
                    Section {
                        ForEach(SeccionReporteAnalitica.allCases) { seccion in
                            let activa = seccionesSeleccionadas.contains(seccion)
                            Button {
                                if activa {
                                    seccionesSeleccionadas.remove(seccion)
                                } else {
                                    seccionesSeleccionadas.insert(seccion)
                                }
                                persistirPreferencia()
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: activa ? "checkmark.circle.fill" : "circle")
                                        .font(.title3)
                                        .foregroundStyle(activa ? TemaSalud.primario : .secondary)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(seccion.rawValue)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.primary)
                                        Text(descripcionSeccion(seccion))
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer(minLength: 4)
                                }
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(activa ? .isSelected : [])
                        }
                    } header: {
                        HStack {
                            Text("Secciones del archivo")
                            Spacer()
                            Button(todasMarcadas ? "Desmarcar todo" : "Marcar todo") {
                                if todasMarcadas {
                                    seccionesSeleccionadas.removeAll()
                                } else {
                                    seccionesSeleccionadas = Set(SeccionReporteAnalitica.allCases)
                                }
                                persistirPreferencia()
                            }
                            .font(.caption.bold())
                            .textCase(nil)
                        }
                    } footer: {
                        if seccionesSeleccionadas.contains(.montosPendientes) {
                            Text("Nota: «Deudas por paciente» incluye el saldo histórico de todas las fechas, no solo el del período seleccionado.")
                                .font(.caption2)
                        }
                    }
                }

                Section("Formato del archivo") {
                    Picker("Formato del archivo", selection: $formato) {
                        ForEach(FormatoReporteAnalitica.allCases) { opcion in
                            Text(opcion.rawValue).tag(opcion)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: formato) { _, _ in
                        persistirPreferencia()
                    }
                }

                Section {
                    if seccionesSeleccionadas.isEmpty {
                        Label("Elige al menos una sección", systemImage: "exclamationmark.circle")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(TemaSalud.advertencia)
                    }

                    Button {
                        generarYCompartir()
                    } label: {
                        Label(
                            formato == .excel ? "Exportar Excel" : "Exportar PDF",
                            systemImage: formato == .excel ? "tablecells.badge.ellipsis" : "doc.richtext"
                        )
                    }
                    .buttonStyle(SincroniaPrimaryButtonStyle())
                    .disabled(seccionesSeleccionadas.isEmpty)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("Exportar informe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .onAppear { cargarPreferenciaGuardada() }
            .sheet(item: $archivoCompartir) { paquete in
                ActivityShareSheet(items: paquete.urls)
            }
            .alert("Error al Exportar", isPresented: $mostrarError) {
                Button("Entendido", role: .cancel) {}
            } message: {
                Text(mensajeError)
            }
        }
    }

    private func seleccionarModo(_ nuevoModo: ModoReporteAnalitica) {
        modoInforme = nuevoModo
        switch nuevoModo {
        case .completo:
            seccionesSeleccionadas = Set(SeccionReporteAnalitica.allCases)
        case .ingresos:
            seccionesSeleccionadas = [.resumenKPIs, .evolucionIngresos]
        case .personalizado:
            if let guardadas = UserDefaults.standard.stringArray(forKey: Self.keyCustomSecciones) {
                let restauradas = Set(guardadas.compactMap(SeccionReporteAnalitica.init(rawValue:)))
                seccionesSeleccionadas = restauradas.isEmpty ? ModoReporteAnalitica.ingresos.seccionesPorDefecto : restauradas
            }
        }
        persistirPreferencia()
    }

    private func cargarPreferenciaGuardada() {
        if let fRaw = UserDefaults.standard.string(forKey: Self.keyFormatoGuardado),
           let f = FormatoReporteAnalitica(rawValue: fRaw) {
            formato = f
        }
        if let rawModo = UserDefaults.standard.string(forKey: Self.keyModoGuardado),
           let m = ModoReporteAnalitica(rawValue: rawModo) {
            seleccionarModo(m)
        } else {
            modoInforme = .ingresos
            seccionesSeleccionadas = ModoReporteAnalitica.ingresos.seccionesPorDefecto
        }
    }

    private func persistirPreferencia() {
        UserDefaults.standard.set(modoInforme.rawValue, forKey: Self.keyModoGuardado)
        UserDefaults.standard.set(formato.rawValue, forKey: Self.keyFormatoGuardado)
        if modoInforme == .personalizado {
            UserDefaults.standard.set(seccionesSeleccionadas.map(\.rawValue), forKey: Self.keyCustomSecciones)
        }
    }

    private func descripcionSeccion(_ seccion: SeccionReporteAnalitica) -> String {
        switch seccion {
        case .resumenKPIs:
            return "Ingresos recibidos, líquidos, retención SII y actividad clínica."
        case .evolucionIngresos:
            return "Ingresos recibidos por fecha dentro del período elegido."
        case .montosPendientes:
            return "Deudas históricas de todas las fechas (\(SincroniaFormato.plural(contexto.pendientes.count, "paciente", "pacientes")))."
        case .modalidades:
            return "Sesiones realizadas presenciales y online en el período."
        case .detallePagos:
            return "Detalle nominal de pagos, paciente, folio y estado (\(SincroniaFormato.plural(contexto.totalPagosPeriodo, "pago", "pagos")))."
        }
    }

    private func generarYCompartir() {
        guard SincroniaStoreManager.shared.esUsuarioPro else {
            mensajeError = "La exportación de reportes en PDF y Excel requiere Sincronía PRO (disponible 30 días sin costo en cuentas nuevas)."
            mostrarError = true
            return
        }
        guard !seccionesSeleccionadas.isEmpty else {
            mensajeError = "Elige al menos una sección"
            mostrarError = true
            return
        }
        persistirPreferencia()
        do {
            let urls = try GestorExportacionSincronia.generarReporteAnaliticas(
                contexto: contexto,
                secciones: seccionesSeleccionadas,
                formato: formato
            )
            guard !urls.isEmpty else {
                mensajeError = "No se generó ningún archivo para exportar."
                mostrarError = true
                return
            }
            archivoCompartir = ArchivoCompartirSincronia(urls: urls)
        } catch {
            mensajeError = "No se pudo generar el reporte: \(error.localizedDescription)"
            mostrarError = true
        }
    }
}
