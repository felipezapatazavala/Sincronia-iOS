import SwiftUI
import SwiftData
import UIKit

@MainActor
enum SincroniaEstadoDatos {
    static var cloudKitConfiguradoEnProyecto = false
}

@main
struct SincroniaApp: App {
    @StateObject private var storeManager = SincroniaStoreManager.shared
    @StateObject private var cloudManager = SincroniaCloudManager.shared
    @StateObject private var calendarManager = SincroniaCalendarManager.shared
    @AppStorage(AparienciaApp.defaultsKey) private var aparienciaRaw = AparienciaApp.system.rawValue
    @Environment(\.scenePhase) private var scenePhase
    private let modelContainer: ModelContainer

    init() {
        let contenedor = Self.crearContenedorSwiftData()
        modelContainer = contenedor
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("--demo-photo") {
            SincroniaDemoSeeder.aplicarFotoDemoPerfil()
        }
        if args.contains("--demo-screenshots") {
            SincroniaDemoSeeder.aplicarDatosDemo(en: contenedor.mainContext)
        }
        if args.contains("--demo-empty") {
            PerfilStorage.nombre = "Dra. Camila Valenzuela"
            UserDefaults.standard.set(true, forKey: "ha_visto_onboarding_v1")
        }
        if ProcessInfo.processInfo.arguments.contains("--demo-v12-calendarios") {
            SincroniaCloudManager.shared.aplicarEstadoDemoAutenticadoV12()
            SincroniaCalendarManager.shared.aplicarEstadoDemoCalendariosV12()
        }
        if ProcessInfo.processInfo.arguments.contains("--demo-sii-empresa") {
            PerfilStorage.tipoContribuyenteSII = TipoContribuyenteSII.empresaPrimeraCat.rawValue
            PerfilStorage.regimenBoletaSII = RegimenBoletaSII.eboletaExenta.rawValue
            PerfilStorage.rutSII = "76.842.190-3"
            PerfilStorage.razonSocialSII = "Centro Clínico Sincronía SpA"
            PerfilStorage.rutRepresentanteSII = "16.890.421-5"
            PerfilStorage.claveTributaria = "SincroniaDemo2026"
        } else if ProcessInfo.processInfo.arguments.contains("--demo-sii-sociedad") {
            PerfilStorage.tipoContribuyenteSII = TipoContribuyenteSII.sociedadProfesionales.rawValue
            PerfilStorage.regimenBoletaSII = RegimenBoletaSII.sinRetencion.rawValue
            PerfilStorage.rutSII = "77.315.480-9"
            PerfilStorage.razonSocialSII = "Psicología Integral Valenzuela Ltda."
            PerfilStorage.rutRepresentanteSII = "16.890.421-5"
            PerfilStorage.claveTributaria = "SincroniaDemo2026"
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .tint(TemaSalud.primario)
                .preferredColorScheme((AparienciaApp(rawValue: aparienciaRaw) ?? .system).colorScheme)
                .environmentObject(storeManager)
                .environmentObject(cloudManager)
                .environmentObject(calendarManager)
                .modelContainer(modelContainer)
                .task {
                    await storeManager.prepararTienda()
                    cloudManager.actualizarEstadoProLocalInicialSiAplica()
                    GestorNotificaciones.reprogramarRecordatorioInactividad(context: modelContainer.mainContext)
                    if cloudManager.estaAutenticado {
                        try? await cloudManager.sincronizarAhora(context: modelContainer.mainContext, silencioso: true)
                    }
                    await calendarManager.reconciliarTodo(context: modelContainer.mainContext)
                }
                .onChange(of: scenePhase) { _, nuevaFase in
                    if nuevaFase == .active {
                        Task {
                            await storeManager.actualizarEntitlements()
                            GestorNotificaciones.reprogramarRecordatorioInactividad(context: modelContainer.mainContext)
                            if cloudManager.estaAutenticado {
                                try? await cloudManager.sincronizarAhora(context: modelContainer.mainContext, silencioso: true)
                            }
                            await calendarManager.reconciliarTodo(context: modelContainer.mainContext)
                        }
                    } else if nuevaFase == .background {
                        GestorNotificaciones.reprogramarRecordatorioInactividad(context: modelContainer.mainContext)
                    }
                }
        }
    }

    private static func crearContenedorSwiftData() -> ModelContainer {
        let schema = Schema([Paciente.self, Cita.self, Pago.self, BloqueoAgenda.self])
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("--demo-screenshots") || args.contains("--demo-empty") || args.contains("--demo-onboarding") {
            let memConfig = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            if let memContainer = try? ModelContainer(for: schema, configurations: [memConfig]) {
                SincroniaEstadoDatos.cloudKitConfiguradoEnProyecto = false
                return memContainer
            }
        }
        #endif
        let cloudKitEnPlist = (Bundle.main.object(forInfoDictionaryKey: "SincroniaCloudKitHabilitado") as? Bool) == true

        if cloudKitEnPlist {
            let configCloud = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false,
                cloudKitDatabase: .automatic
            )
            if let cloudContainer = try? ModelContainer(for: schema, configurations: [configCloud]) {
                SincroniaEstadoDatos.cloudKitConfiguradoEnProyecto = true
                return cloudContainer
            }
        }

        let configLocal = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .none
        )
        if let localContainer = try? ModelContainer(for: schema, configurations: [configLocal]) {
            SincroniaEstadoDatos.cloudKitConfiguradoEnProyecto = false
            return localContainer
        }

        fatalError("No se pudo inicializar el almacenamiento SwiftData de Sincronía.")
    }
}

#if DEBUG
@MainActor
enum SincroniaDemoSeeder {
    static func aplicarFotoDemoPerfil() {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 192, height: 192))
        let img = renderer.image { ctx in
            let colors = [
                UIColor(red: 0.16, green: 0.56, blue: 0.55, alpha: 1.0).cgColor,
                UIColor(red: 0.36, green: 0.24, blue: 0.72, alpha: 1.0).cgColor
            ] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
                ctx.cgContext.drawLinearGradient(
                    gradient,
                    start: CGPoint(x: 0, y: 0),
                    end: CGPoint(x: 192, y: 192),
                    options: []
                )
            }
            UIColor(red: 0.99, green: 0.87, blue: 0.78, alpha: 1.0).setFill()
            ctx.cgContext.fillEllipse(in: CGRect(x: 68, y: 40, width: 56, height: 56))
            UIColor(red: 0.95, green: 0.93, blue: 1.0, alpha: 0.92).setFill()
            ctx.cgContext.fillEllipse(in: CGRect(x: 34, y: 108, width: 124, height: 96))
        }
        if let data = img.jpegData(compressionQuality: 0.92) {
            UserDefaults.standard.set(data, forKey: "prof_foto_data")
            SincroniaPerfilAvatarManager.shared.sincronizarDesdeAlmacenamiento()
        }
    }

    static func aplicarDatosDemo(en context: ModelContext, esModoDemoAislado: Bool = false) {
        if !esModoDemoAislado {
            UserDefaults.standard.set(true, forKey: "ha_visto_onboarding_v1")
            GestorBoletas.boletasEmitidasMes = 2
            PerfilStorage.rutSII = "16.890.421-5"
            PerfilStorage.rutBanco = "16.890.421-5"
            PerfilStorage.nombreBanco = "Banco de Chile / Edwards"
            PerfilStorage.tipoCuenta = "Cuenta Corriente"
            PerfilStorage.numeroCuenta = "00-458-19283-01"
        }

        PerfilStorage.nombre = "Dra. Camila Valenzuela (Demo)"
        PerfilStorage.profesion = "Psicología Clínica Adultos"
        PerfilStorage.correo = "camila.demo@sincronia.cl"
        PerfilStorage.telefono = "+56 9 8421 3500"
        PerfilStorage.direccionConsulta = "Av. Providencia 1650, Of. 408"
        PerfilStorage.linkReunionVirtual = "https://meet.google.com/sin-cro-nia"
        if !esModoDemoAislado {
            PerfilStorage.nombre = "Dra. Camila Valenzuela"
            PerfilStorage.titularCuenta = "Camila Valenzuela Muñoz"
        }

        if let existentesPagos = try? context.fetch(FetchDescriptor<Pago>()) {
            for p in existentesPagos { context.delete(p) }
        }
        if let existentesCitas = try? context.fetch(FetchDescriptor<Cita>()) {
            for c in existentesCitas { context.delete(c) }
        }
        if let existentesPacientes = try? context.fetch(FetchDescriptor<Paciente>()) {
            for pac in existentesPacientes { context.delete(pac) }
        }
        if let existentesBloqueos = try? context.fetch(FetchDescriptor<BloqueoAgenda>()) {
            for b in existentesBloqueos { context.delete(b) }
        }

        let cal = Calendar.current
        let ahora = Date()
        let inicioHoy = cal.startOfDay(for: ahora)

        let pSofia = Paciente(
            nombre: "Sofía Morales Castro",
            rut: "16.420.315-8",
            direccion: "Providencia, Santiago",
            telefono: "+56 9 7234 5109",
            correo: "sofia.morales@ejemplo.cl",
            valorSesion: 40000,
            modalidad: .presencial,
            fechaRegistro: cal.date(byAdding: .month, value: -4, to: inicioHoy) ?? inicioHoy
        )
        let pMatias = Paciente(
            nombre: "Matías Contreras Rojas",
            rut: "17.845.210-K",
            direccion: "Ñuñoa, Santiago",
            telefono: "+56 9 6512 8934",
            correo: "matias.contreras@ejemplo.cl",
            valorSesion: 38000,
            modalidad: .online,
            fechaRegistro: cal.date(byAdding: .month, value: -3, to: inicioHoy) ?? inicioHoy
        )
        let pValentina = Paciente(
            nombre: "Valentina Fuentes Soto",
            rut: "19.204.518-5",
            direccion: "Las Condes, Santiago",
            telefono: "+56 9 9102 4418",
            correo: "valentina.fuentes@ejemplo.cl",
            valorSesion: 42000,
            modalidad: .presencial,
            fechaRegistro: cal.date(byAdding: .month, value: -3, to: inicioHoy) ?? inicioHoy
        )
        let pLucas = Paciente(
            nombre: "Lucas Herrera Díaz",
            rut: "21.654.320-3",
            direccion: "Vitacura, Santiago",
            adultoResponsable: "Carolina Díaz Araya",
            telefono: "+56 9 8871 2045",
            correo: "carolina.diaz@ejemplo.cl",
            valorSesion: 38000,
            modalidad: .presencial,
            fechaRegistro: cal.date(byAdding: .month, value: -2, to: inicioHoy) ?? inicioHoy,
            esMenorDeEdad: true,
            parentescoApoderado: "Madre",
            telefonoApoderado: "+56 9 8871 2045",
            nombreBoleta: "Carolina Díaz Araya",
            rutBoleta: "14.908.112-7",
            correoBoleta: "carolina.diaz@ejemplo.cl"
        )
        let pAntonia = Paciente(
            nombre: "Antonia Rojas Paredes",
            rut: "15.789.432-3",
            direccion: "Viña del Mar",
            telefono: "+56 9 5490 1123",
            correo: "antonia.rojas@ejemplo.cl",
            valorSesion: 40000,
            modalidad: .online,
            fechaRegistro: cal.date(byAdding: .month, value: -2, to: inicioHoy) ?? inicioHoy
        )
        let pSebastian = Paciente(
            nombre: "Sebastián Muñoz Vera",
            rut: "18.345.619-9",
            direccion: "Concepción",
            telefono: "+56 9 6188 7302",
            correo: "sebastian.munoz@ejemplo.cl",
            valorSesion: 45000,
            modalidad: .online,
            fechaRegistro: cal.date(byAdding: .month, value: -1, to: inicioHoy) ?? inicioHoy
        )

        let listaPacientes = [pSofia, pMatias, pValentina, pLucas, pAntonia, pSebastian]
        for pac in listaPacientes { context.insert(pac) }

        func hora(_ baseDia: Date, _ h: Int, _ m: Int) -> Date {
            cal.date(bySettingHour: h, minute: m, second: 0, of: baseDia) ?? baseDia
        }

        func crearPago(
            paciente: Paciente,
            cita: Cita,
            fecha: Date,
            folio: Int?,
            enviadoCanal: String = ""
        ) {
            let bruto = paciente.valorSesion
            let ret = CalculadoraHonorarios.calcularRetencion(desdeBruto: bruto)
            let tieneBoleta = folio != nil
            let enviado = tieneBoleta && !enviadoCanal.isEmpty
            let pago = Pago(
                pacienteID: paciente.id,
                nombrePaciente: paciente.nombre,
                citaID: cita.id,
                fecha: fecha,
                monto: bruto,
                medio: "Transferencia bancaria",
                observacion: tieneBoleta ? "BHE emitida en SII" : "Transferencia confirmada",
                boletaEmitida: tieneBoleta,
                folioBoleta: folio,
                retencionSII: tieneBoleta ? ret : 0,
                montoBruto: tieneBoleta ? bruto : 0,
                documentoEnviado: enviado,
                documentoEnviadoCanal: enviadoCanal,
                documentoEnviadoFecha: enviado ? fecha.addingTimeInterval(300) : nil
            )
            context.insert(pago)
        }

        // Citas de Hoy
        let cHoy1 = Cita(pacienteID: pSofia.id, nombrePaciente: pSofia.nombre, fecha: hora(inicioHoy, 9, 30), duracion: 50, modalidad: .presencial, estado: .realizada)
        let cHoy2 = Cita(pacienteID: pMatias.id, nombrePaciente: pMatias.nombre, fecha: hora(inicioHoy, 11, 0), duracion: 50, modalidad: .online, estado: .realizada, linkReunion: "https://meet.google.com/sin-cro-nia")
        let cHoy3 = Cita(pacienteID: pValentina.id, nombrePaciente: pValentina.nombre, fecha: hora(inicioHoy, 15, 0), duracion: 50, modalidad: .presencial, estado: .realizada)
        let manana = cal.date(byAdding: .day, value: 1, to: inicioHoy) ?? inicioHoy
        let pasadoManana = cal.date(byAdding: .day, value: 2, to: inicioHoy) ?? inicioHoy
        let cHoy4 = Cita(pacienteID: pLucas.id, nombrePaciente: pLucas.nombre, fecha: hora(manana, 17, 30), duracion: 50, modalidad: .presencial, estado: .agendada)
        let cFut2 = Cita(pacienteID: pSofia.id, nombrePaciente: pSofia.nombre, fecha: hora(pasadoManana, 10, 0), duracion: 50, modalidad: .presencial, estado: .agendada)

        for c in [cHoy1, cHoy2, cHoy3, cHoy4, cFut2] { context.insert(c) }
        crearPago(paciente: pSofia, cita: cHoy1, fecha: hora(inicioHoy, 10, 35), folio: 148, enviadoCanal: "Correo electrónico")
        crearPago(paciente: pMatias, cita: cHoy2, fecha: hora(inicioHoy, 12, 10), folio: nil)

        // Anticipos sintéticos de próximas sesiones ($45.000 + $40.000 = $85.000) para verificación visual §06/§08/§10
        let anticipoLucas = Pago(
            pacienteID: pLucas.id,
            nombrePaciente: pLucas.nombre,
            citaID: cHoy4.id,
            fecha: inicioHoy.addingTimeInterval(-3600),
            monto: 45000,
            medio: "Transferencia bancaria",
            observacion: "Anticipo próxima sesión",
            boletaEmitida: false
        )
        let anticipoSofia = Pago(
            pacienteID: pSofia.id,
            nombrePaciente: pSofia.nombre,
            citaID: cFut2.id,
            fecha: inicioHoy.addingTimeInterval(-1800),
            monto: 40000,
            medio: "Transferencia bancaria",
            observacion: "Anticipo próxima sesión",
            boletaEmitida: false
        )
        context.insert(anticipoLucas)
        context.insert(anticipoSofia)

        let bloqueoAlmuerzoHoy = BloqueoAgenda(
            fechaInicio: hora(inicioHoy, 13, 0),
            duracionMinutos: 60,
            motivo: "Horario de almuerzo",
            nota: "Espacio reservado"
        )
        context.insert(bloqueoAlmuerzoHoy)

        // Sesiones realizadas pendientes de cobro (agrupación en "Por Cobrar") + Pasadas sin confirmar + Cancelada
        let ayer = cal.date(byAdding: .day, value: -1, to: inicioHoy) ?? inicioHoy
        let hace2Dias = cal.date(byAdding: .day, value: -2, to: inicioHoy) ?? inicioHoy
        let hace3Dias = cal.date(byAdding: .day, value: -3, to: inicioHoy) ?? inicioHoy
        let hace7Dias = cal.date(byAdding: .day, value: -7, to: inicioHoy) ?? inicioHoy

        let cPend1 = Cita(pacienteID: pAntonia.id, nombrePaciente: pAntonia.nombre, fecha: hora(hace3Dias, 16, 0), modalidad: .online, estado: .realizada, linkReunion: "https://meet.google.com/sin-cro-nia")
        let cPend2 = Cita(pacienteID: pAntonia.id, nombrePaciente: pAntonia.nombre, fecha: hora(hace7Dias, 16, 0), modalidad: .online, estado: .realizada, linkReunion: "https://meet.google.com/sin-cro-nia")
        let cPend3 = Cita(pacienteID: pSebastian.id, nombrePaciente: pSebastian.nombre, fecha: hora(ayer, 18, 0), modalidad: .online, estado: .realizada, linkReunion: "https://meet.google.com/sin-cro-nia")
        let cPasadaSinConfirmar1 = Cita(pacienteID: pLucas.id, nombrePaciente: pLucas.nombre, fecha: hora(ayer, 10, 0), duracion: 50, modalidad: .presencial, estado: .agendada)
        let cPasadaSinConfirmar2 = Cita(pacienteID: pValentina.id, nombrePaciente: pValentina.nombre, fecha: hora(hace2Dias, 17, 0), duracion: 50, modalidad: .presencial, estado: .agendada)
        let cCancelada = Cita(pacienteID: pMatias.id, nombrePaciente: pMatias.nombre, fecha: hora(hace3Dias, 11, 0), duracion: 50, modalidad: .online, estado: .cancelada)
        for c in [cPend1, cPend2, cPend3, cPasadaSinConfirmar1, cPasadaSinConfirmar2, cCancelada] { context.insert(c) }

        // Pagos y boletas adicionales dentro del mes actual
        var folioActual = 147
        let fechasMesActual: [(Int, Paciente, String)] = [
            (-2, pSebastian, "WhatsApp"),
            (-4, pValentina, ""), // Boleta emitida aún sin enviar
            (-6, pSofia, "Correo electrónico · WhatsApp"),
            (-9, pLucas, "Correo electrónico")
        ]
        for (offsetDias, pac, canal) in fechasMesActual {
            let fBase = cal.date(byAdding: .day, value: offsetDias, to: inicioHoy) ?? inicioHoy
            if cal.isDate(fBase, equalTo: inicioHoy, toGranularity: .month) {
                let fCita = hora(fBase, 12, 0)
                let c = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: fCita, modalidad: pac.modalidad, estado: .realizada)
                context.insert(c)
                crearPago(paciente: pac, cita: c, fecha: fCita, folio: folioActual, enviadoCanal: canal)
                folioActual -= 1
            }
        }

        // Historial mensual del año actual para Analítica (hasta 4 meses previos dentro del año)
        let anioActual = cal.component(.year, from: inicioHoy)
        let mesActual = cal.component(.month, from: inicioHoy)
        let conteosPorMesOffset = [1: 8, 2: 7, 3: 6, 4: 5]
        for mesOffset in 1...4 {
            let mesObjetivo = mesActual - mesOffset
            guard mesObjetivo >= 1,
                  let inicioMes = cal.date(from: DateComponents(year: anioActual, month: mesObjetivo, day: 1)) else {
                continue
            }
            let totalEnMes = conteosPorMesOffset[mesOffset] ?? 5
            for idx in 0..<totalEnMes {
                let pac = listaPacientes[(idx + mesOffset) % listaPacientes.count]
                let dia = min(26, 3 + idx * 3)
                let fechaSes = cal.date(from: DateComponents(year: anioActual, month: mesObjetivo, day: dia, hour: 10 + (idx % 6), minute: 0)) ?? inicioMes
                let c = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: fechaSes, modalidad: pac.modalidad, estado: .realizada)
                context.insert(c)
                crearPago(paciente: pac, cita: c, fecha: fechaSes, folio: folioActual, enviadoCanal: "Correo electrónico")
                folioActual -= 1
            }
        }

        try? context.save()
    }
}
#endif
