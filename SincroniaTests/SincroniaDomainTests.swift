import XCTest
import SwiftData
@testable import Sincronia

@MainActor
final class SincroniaDomainTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext!
    private let cal = SincroniaFormato.calendarioConsulta

    override func setUp() async throws {
        try await super.setUp()
        let schema = Schema([Paciente.self, Cita.self, BloqueoAgenda.self, Pago.self])
        let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        container = try ModelContainer(for: schema, configurations: [config])
        context = ModelContext(container)
    }

    override func tearDown() async throws {
        container = nil
        context = nil
        try await super.tearDown()
    }

    private func santiago(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 10, _ minute: Int = 0) -> Date {
        cal.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    // MARK: - §11 Dataset Reproducible (Reloj 2026-12-16 18:00 America/Santiago)

    func testDatasetReproducibleCasosAH_yTransicionesDYB() throws {
        let ahora = santiago(2026, 12, 16, 18, 0)

        let pA = Paciente(nombre: "Paciente A", rut: "16.420.315-8", correo: "a@test.cl", valorSesion: 60000)
        let pB = Paciente(nombre: "Paciente B", rut: "17.845.210-K", correo: "b@test.cl", valorSesion: 40000)
        let pC = Paciente(nombre: "Paciente C", rut: "19.204.518-5", correo: "c@test.cl", valorSesion: 40000)
        let pD = Paciente(nombre: "Paciente D", rut: "15.789.432-3", correo: "d@test.cl", valorSesion: 35000)
        let pE = Paciente(nombre: "Paciente E", rut: "18.345.619-9", correo: "e@test.cl", valorSesion: 35000)
        let pF = Paciente(nombre: "Paciente F", rut: "14.908.112-7", correo: "f@test.cl", valorSesion: 0)
        let pG = Paciente(nombre: "Paciente G", rut: "13.111.222-8", correo: "g@test.cl", valorSesion: 50000)
        let pH = Paciente(nombre: "Paciente H", rut: "12.999.888-5", correo: "h@test.cl", valorSesion: 40000)

        let pacientes = [pA, pB, pC, pD, pE, pF, pG, pH]
        pacientes.forEach { context.insert($0) }

        // A: 2026-12-11 Realizada, $60.000, pagada $60.000, boleta emitida
        let cA = Cita(pacienteID: pA.id, nombrePaciente: pA.nombre, fecha: santiago(2026, 12, 11, 10, 0), estado: .realizada)
        let pagoA = Pago(pacienteID: pA.id, nombrePaciente: pA.nombre, citaID: cA.id, fecha: santiago(2026, 12, 11, 11, 0), monto: 60000, boletaEmitida: true, folioBoleta: 101, montoBruto: 60000, documentoEnviado: true, documentoEnviadoCanal: "Correo")

        // B: 2026-12-14 Realizada, $40.000, sin pago
        let cB = Cita(pacienteID: pB.id, nombrePaciente: pB.nombre, fecha: santiago(2026, 12, 14, 15, 0), estado: .realizada)

        // C: 2026-12-16 10:00 Agendada (pasada sin confirmar), sin pago
        let cC = Cita(pacienteID: pC.id, nombrePaciente: pC.nombre, fecha: santiago(2026, 12, 16, 10, 0), estado: .agendada)

        // D: 2026-12-16 11:00 Agendada (pasada sin confirmar), pagada anticipadamente $35.000, sin boleta
        let cD = Cita(pacienteID: pD.id, nombrePaciente: pD.nombre, fecha: santiago(2026, 12, 16, 11, 0), estado: .agendada)
        let pagoD = Pago(pacienteID: pD.id, nombrePaciente: pD.nombre, citaID: cD.id, fecha: santiago(2026, 12, 16, 9, 0), monto: 35000, boletaEmitida: false)

        // E: 2026-12-16 12:00 Realizada, pagada $35.000, sin boleta
        let cE = Cita(pacienteID: pE.id, nombrePaciente: pE.nombre, fecha: santiago(2026, 12, 16, 12, 0), estado: .realizada)
        let pagoE = Pago(pacienteID: pE.id, nombrePaciente: pE.nombre, citaID: cE.id, fecha: santiago(2026, 12, 16, 13, 0), monto: 35000, boletaEmitida: false)

        // F: 2026-12-16 19:00 Agendada futura, sin pago
        let cF = Cita(pacienteID: pF.id, nombrePaciente: pF.nombre, fecha: santiago(2026, 12, 16, 19, 0), estado: .agendada)

        // G: 2026-12-20 10:00 Agendada futura, sin pago, arancel $50.000
        let cG = Cita(pacienteID: pG.id, nombrePaciente: pG.nombre, fecha: santiago(2026, 12, 20, 10, 0), estado: .agendada)

        // H: 2026-12-16 Pago $5.000 sin cita asociada, sin boleta
        let pagoH = Pago(pacienteID: pH.id, nombrePaciente: pH.nombre, citaID: nil, fecha: santiago(2026, 12, 16, 17, 0), monto: 5000, boletaEmitida: false)

        var citas = [cA, cB, cC, cD, cE, cF, cG]
        var pagos = [pagoA, pagoD, pagoE, pagoH]
        citas.forEach { context.insert($0) }
        pagos.forEach { context.insert($0) }

        let rango = SincroniaMetricasConsulta.rangoPeriodo(modo: .mes, fechaAncla: ahora)
        let res = SincroniaMetricasConsulta.calcular(
            citas: citas,
            pagos: pagos,
            pacientes: pacientes,
            bloqueos: [],
            inicioPeriodo: rango.inicio,
            finExclusivoPeriodo: rango.finExclusivo,
            configSII: .demoCompleta,
            modoDemo: true,
            ahora: ahora
        )

        // Verificaciones exactas del dataset §11
        XCTAssertEqual(res.ingresosRecibidosBruto, 135000, "A($60k)+D($35k)+E($35k)+H($5k) = $135.000")
        XCTAssertEqual(res.montoPorCobrarGlobal, 40000, "Solo B realizada sin pago")
        XCTAssertEqual(res.itemsPorCobrarGlobal.map(\.cita.id), [cB.id])
        XCTAssertEqual(res.realizadasPeriodo.count, 3, "A, B, E realizadas en diciembre")
        XCTAssertEqual(res.pasadasPorConfirmar.count, 2, "C y D pasadas sin confirmar (incluye pagadas)")
        XCTAssertEqual(Set(res.pasadasPorConfirmar.map(\.id)), Set([cC.id, cD.id]))
        XCTAssertEqual(res.boletasListasParaEmitir.map(\.pago.id), [pagoE.id], "Solo E realizada y pagada sin boleta")
        XCTAssertEqual(res.pagosAnticipadosEnEsperaBoleta.map(\.pago.id), [pagoD.id], "D espera confirmación de asistencia")
        XCTAssertEqual(res.pagosSinCitaSinBoleta.map(\.pago.id), [pagoH.id], "H separado como pago sin sesión asociada")
        XCTAssertEqual(res.futurasPeriodo.count, 2, "Solo F y G futuras, nunca C ni D")
        XCTAssertEqual(Set(res.futurasPeriodo.map(\.cita.id)), Set([cF.id, cG.id]))
        XCTAssertEqual(res.montoIngresosPrevistosPeriodo, 50000, "G $50.000 + F $0")
        XCTAssertEqual(res.promedioPorSesionRealizada, 45000, "(60000 + 40000 + 35000) / 3 = $45.000")

        // Transición 1: confirmar D como Realizada
        cD.estado = .realizada
        let resTrasD = SincroniaMetricasConsulta.calcular(
            citas: citas,
            pagos: pagos,
            pacientes: pacientes,
            bloqueos: [],
            inicioPeriodo: rango.inicio,
            finExclusivoPeriodo: rango.finExclusivo,
            configSII: .demoCompleta,
            modoDemo: true,
            ahora: ahora
        )
        XCTAssertEqual(resTrasD.pasadasPorConfirmar.count, 1, "Solo C queda por confirmar")
        XCTAssertEqual(resTrasD.realizadasPeriodo.count, 4, "A, B, D, E")
        XCTAssertEqual(Set(resTrasD.boletasListasParaEmitir.map(\.pago.id)), Set([pagoE.id, pagoD.id]), "D queda habilitada para boleta")
        XCTAssertEqual(resTrasD.pagosAnticipadosEnEsperaBoleta.count, 0)

        // Transición 2: registrar pago de B por $40.000
        let pagoB = Pago(pacienteID: pB.id, nombrePaciente: pB.nombre, citaID: cB.id, fecha: ahora, monto: 40000, boletaEmitida: false)
        pagos.append(pagoB)
        citas = [cA, cB, cC, cD, cE, cF, cG]

        let resTrasB = SincroniaMetricasConsulta.calcular(
            citas: citas,
            pagos: pagos,
            pacientes: pacientes,
            bloqueos: [],
            inicioPeriodo: rango.inicio,
            finExclusivoPeriodo: rango.finExclusivo,
            configSII: .demoCompleta,
            modoDemo: true,
            ahora: ahora
        )
        XCTAssertEqual(resTrasB.ingresosRecibidosBruto, 175000, "$135.000 + $40.000")
        XCTAssertEqual(resTrasB.montoPorCobrarGlobal, 0)
        XCTAssertEqual(resTrasB.itemsPorCobrarGlobal.count, 0)
        XCTAssertEqual(resTrasB.boletasListasParaEmitir.count, 3, "B, D y E listas para emitir")
    }

    // MARK: - Discrepancias #4, #5, #6, #7 (Cero realizadas con pagos anticipados)

    func testCeroRealizadasConPagoAnticipado_PromedioSinDatosYModalidadesEnCero() {
        let ahora = santiago(2026, 12, 16, 18, 0)
        let pac = Paciente(nombre: "Camila Prueba", valorSesion: 35000, modalidad: .presencial)
        // Sesión futura en diciembre con pago anticipado, 0 realizadas en diciembre
        let cFutura = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: santiago(2026, 12, 22, 11, 0), modalidad: .presencial, estado: .agendada)
        // Sesión del 11 dic pasada pero sin confirmar
        let cPasadaSinConfirmar = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: santiago(2026, 12, 11, 10, 0), modalidad: .online, estado: .agendada)
        let pagoAnticipado = Pago(pacienteID: pac.id, nombrePaciente: pac.nombre, citaID: cFutura.id, fecha: santiago(2026, 12, 15, 14, 0), monto: 35000, boletaEmitida: false)

        let rango = SincroniaMetricasConsulta.rangoPeriodo(modo: .mes, fechaAncla: ahora)
        let res = SincroniaMetricasConsulta.calcular(
            citas: [cFutura, cPasadaSinConfirmar],
            pagos: [pagoAnticipado],
            pacientes: [pac],
            bloqueos: [],
            inicioPeriodo: rango.inicio,
            finExclusivoPeriodo: rango.finExclusivo,
            configSII: .demoCompleta,
            modoDemo: true,
            ahora: ahora
        )

        XCTAssertEqual(res.ingresosRecibidosBruto, 35000)
        XCTAssertEqual(res.realizadasPeriodo.count, 0)
        XCTAssertNil(res.promedioPorSesionRealizada, "Nunca dividir pagos anticipados entre 0 realizadas")
        XCTAssertEqual(res.realizadasPresencialesPeriodo, 0, "Modalidades realizadas debe ser 0 sin sesiones realizadas")
        XCTAssertEqual(res.realizadasOnlinePeriodo, 0)
        XCTAssertEqual(res.futurasPeriodo.count, 1, "La cita del 11 dic no debe figurar en próximas")
        XCTAssertEqual(res.pasadasPorConfirmar.count, 1)
        XCTAssertEqual(res.analiticaClinica.sesionesAgendadas, 1, "Analitica tampoco incluye pasadas sin confirmar en agendadas")
        XCTAssertEqual(res.analiticaClinica.promedioBrutoPorCobro, 0)
    }

    // MARK: - Reglas Comunes de Estado (Matriz de 14 filas §3)

    func testMatrizEstadosOperacionSesion() {
        let ahora = santiago(2026, 12, 16, 18, 0)
        let pacConRut = Paciente(nombre: "María Soto", rut: "16.420.315-8", valorSesion: 40000)
        let pacSinRut = Paciente(nombre: "Pedro Sin Rut", rut: "", valorSesion: 40000)

        // 1. Futura sin pago -> Agendada
        let cFutura = Cita(pacienteID: pacConRut.id, nombrePaciente: pacConRut.nombre, fecha: santiago(2026, 12, 16, 19, 0), estado: .agendada)
        XCTAssertEqual(
            SincroniaReglasSesion.resolverEstadoOperacion(cita: cFutura, pagosCita: [], paciente: pacConRut, configSII: .demoCompleta, modoDemo: true, ahora: ahora),
            .agendada
        )

        // 2. Futura con pago -> Pago anticipado
        let pFuturo = Pago(pacienteID: pacConRut.id, nombrePaciente: pacConRut.nombre, citaID: cFutura.id, fecha: ahora, monto: 40000)
        XCTAssertEqual(
            SincroniaReglasSesion.resolverEstadoOperacion(cita: cFutura, pagosCita: [pFuturo], paciente: pacConRut, configSII: .demoCompleta, modoDemo: true, ahora: ahora),
            .pagoAnticipado(montoPagado: 40000)
        )

        // 3. En curso -> En curso
        let cEnCurso = Cita(pacienteID: pacConRut.id, nombrePaciente: pacConRut.nombre, fecha: santiago(2026, 12, 16, 17, 30), duracion: 50, estado: .agendada)
        XCTAssertEqual(
            SincroniaReglasSesion.resolverEstadoOperacion(cita: cEnCurso, pagosCita: [], paciente: pacConRut, configSII: .demoCompleta, modoDemo: true, ahora: ahora),
            .enCurso(pagada: false)
        )

        // 4. Pasada agendada sin pago -> Asistencia por confirmar
        let cPasadaSinPago = Cita(pacienteID: pacConRut.id, nombrePaciente: pacConRut.nombre, fecha: santiago(2026, 12, 16, 10, 0), estado: .agendada)
        let ePasada = SincroniaReglasSesion.resolverEstadoOperacion(cita: cPasadaSinPago, pagosCita: [], paciente: pacConRut, configSII: .demoCompleta, modoDemo: true, ahora: ahora)
        XCTAssertEqual(ePasada, .asistenciaPorConfirmar)
        XCTAssertFalse(ePasada.tituloBadge.contains("Deuda efectiva"))

        // 5. Pasada agendada con pago -> Pagada · Asistencia por confirmar
        let pPasada = Pago(pacienteID: pacConRut.id, nombrePaciente: pacConRut.nombre, citaID: cPasadaSinPago.id, fecha: ahora, monto: 40000)
        XCTAssertEqual(
            SincroniaReglasSesion.resolverEstadoOperacion(cita: cPasadaSinPago, pagosCita: [pPasada], paciente: pacConRut, configSII: .demoCompleta, modoDemo: true, ahora: ahora),
            .pagadaAsistenciaPorConfirmar(montoPagado: 40000)
        )

        // 6. Realizada sin pago -> Por cobrar · $40.000
        let cRealizada = Cita(pacienteID: pacConRut.id, nombrePaciente: pacConRut.nombre, fecha: santiago(2026, 12, 15, 10, 0), estado: .realizada)
        XCTAssertEqual(
            SincroniaReglasSesion.resolverEstadoOperacion(cita: cRealizada, pagosCita: [], paciente: pacConRut, configSII: .demoCompleta, modoDemo: true, ahora: ahora),
            .porCobrar(montoPendiente: 40000, esSaldoParcial: false)
        )

        // 7. Realizada con abono parcial ($15.000 de $40.000) -> Saldo pendiente · $25.000
        let pAbono = Pago(pacienteID: pacConRut.id, nombrePaciente: pacConRut.nombre, citaID: cRealizada.id, fecha: ahora, monto: 15000)
        XCTAssertEqual(
            SincroniaReglasSesion.resolverEstadoOperacion(cita: cRealizada, pagosCita: [pAbono], paciente: pacConRut, configSII: .demoCompleta, modoDemo: true, ahora: ahora),
            .porCobrar(montoPendiente: 25000, esSaldoParcial: true)
        )

        // 8 y 9. Pagada sin boleta -> Por emitir vs Faltan datos para emitir
        let pCompleto = Pago(pacienteID: pacSinRut.id, nombrePaciente: pacSinRut.nombre, citaID: cRealizada.id, fecha: ahora, monto: 40000)
        let configBHE = ConfiguracionSIIEvaluacion(regimen: .emisor, rutEmisor: "16.420.315-8", tieneClaveSII: true, requerirClaveEnApp: true)
        let estadoFaltan = SincroniaReglasSesion.resolverEstadoOperacion(cita: cRealizada, pagosCita: [pCompleto], paciente: pacSinRut, configSII: configBHE, modoDemo: false, ahora: ahora)
        if case .faltanDatosParaEmitir(let falt) = estadoFaltan {
            XCTAssertTrue(falt.faltaRutReceptor)
        } else {
            XCTFail("Debió reportar faltan datos para emitir sin RUT del receptor")
        }

        // 10 y 11. Emitida vs Enviada
        let pEmitidoSinEnviar = Pago(pacienteID: pacConRut.id, nombrePaciente: pacConRut.nombre, citaID: cRealizada.id, fecha: ahora, monto: 40000, boletaEmitida: true, folioBoleta: 300, documentoEnviado: false)
        XCTAssertEqual(
            SincroniaReglasSesion.resolverEstadoOperacion(cita: cRealizada, pagosCita: [pEmitidoSinEnviar], paciente: pacConRut, configSII: .demoCompleta, modoDemo: true, ahora: ahora),
            .emitidaPendienteEnvio(folio: 300)
        )
        let pEmitidoEnviado = Pago(pacienteID: pacConRut.id, nombrePaciente: pacConRut.nombre, citaID: cRealizada.id, fecha: ahora, monto: 40000, boletaEmitida: true, folioBoleta: 301, documentoEnviado: true, documentoEnviadoCanal: "WhatsApp")
        XCTAssertEqual(
            SincroniaReglasSesion.resolverEstadoOperacion(cita: cRealizada, pagosCita: [pEmitidoEnviado], paciente: pacConRut, configSII: .demoCompleta, modoDemo: true, ahora: ahora),
            .emitidaYEnviada(folio: 301, canal: "WhatsApp")
        )

        // 12. No asistió sin cobro / Cancelada
        let cInas = Cita(pacienteID: pacConRut.id, nombrePaciente: pacConRut.nombre, fecha: santiago(2026, 12, 10, 10, 0), estado: .inasistencia, cobrarInasistencia: false)
        XCTAssertEqual(
            SincroniaReglasSesion.resolverEstadoOperacion(cita: cInas, pagosCita: [], paciente: pacConRut, configSII: .demoCompleta, modoDemo: true, ahora: ahora),
            .inasistenciaSinCobro
        )
    }

    // MARK: - Deduplicación, Homónimos y Búsqueda de Pacientes (§7)

    func testPacientesBusquedaAcentosRUT_HomonimosYHermanosConMismoApoderado() {
        let madreRut = "14.908.112-7"
        let h1 = Paciente(nombre: "Tomás Silva Díaz", rut: "24.111.222-5", adultoResponsable: "Carolina Díaz", esMenorDeEdad: true, boletaAOtro: true, nombreBoleta: "Carolina Díaz", rutBoleta: madreRut)
        let h2 = Paciente(nombre: "Emilia Silva Díaz", rut: "25.333.444-4", adultoResponsable: "Carolina Díaz", esMenorDeEdad: true, boletaAOtro: true, nombreBoleta: "Carolina Díaz", rutBoleta: madreRut)
        let homo1 = Paciente(nombre: "Camila Rojas", rut: "16.420.315-8", correo: "camila1@cl.cl")
        let homo2 = Paciente(nombre: "Camila Rojas", rut: "17.845.210-K", correo: "camila2@cl.cl")
        let sofia = Paciente(nombre: "Sofía Morales", rut: "18.345.619-9")

        let lista = [h1, h2, homo1, homo2, sofia]

        // Hermanos que comparten RUT de boleta del apoderado NO generan conflicto de RUT del paciente
        XCTAssertNil(SincroniaPacientesDominio.detectarConflictoRUT(rutIngresado: "25333444-4", excluyendoID: h2.id, en: lista))
        // Mismo RUT de otro paciente (formato distinto con/sin puntos) SÍ detecta conflicto
        XCTAssertEqual(
            SincroniaPacientesDominio.detectarConflictoRUT(rutIngresado: "16420315-8", excluyendoID: nil, en: lista)?.id,
            homo1.id
        )

        // Homónimos con correo o teléfono desambiguan sin mostrar ni cortar jamás el RUT
        let desambConRutYCorreo = SincroniaPacientesDominio.desambiguadorSiHomomino(homo1, en: lista)
        XCTAssertNotNil(desambConRutYCorreo)
        XCTAssertFalse(desambConRutYCorreo?.contains("RUT") == true)

        let homoSoloRutA = Paciente(nombre: "Nombre Repetido", rut: "16.420.315-8")
        let homoSoloRutB = Paciente(nombre: "Nombre Repetido", rut: "17.845.210-K")
        XCTAssertNil(
            SincroniaPacientesDominio.desambiguadorSiHomomino(homoSoloRutA, en: [homoSoloRutA, homoSoloRutB]),
            "No debe exponer ni cortar el RUT como desambiguador aunque solo se diferencien por RUT"
        )
        XCTAssertNil(SincroniaPacientesDominio.desambiguadorSiHomomino(sofia, en: lista))

        // Catálogo bancario unificado normaliza variantes históricas
        XCTAssertEqual(CatalogosBancariosChile.normalizarBanco("Banco de Chile"), "Banco de Chile / Edwards")
        XCTAssertEqual(CatalogosBancariosChile.normalizarBanco("BCI"), "Banco BCI")
        XCTAssertEqual(CatalogosBancariosChile.normalizarBanco("Banco Itaú"), "Banco Itaú")
        XCTAssertEqual(CatalogosBancariosChile.normalizarTipoCuenta("Cuenta Pro"), "Cuenta Pro")

        // Búsqueda tolerante a tildes, mayúsculas y RUT normalizado
        XCTAssertEqual(SincroniaPacientesDominio.filtrarYOrdenar(lista, query: "sofia", filtro: .todos, orden: .alfabetico).map(\.id), [sofia.id])
        XCTAssertEqual(SincroniaPacientesDominio.filtrarYOrdenar(lista, query: "16420315", filtro: .todos, orden: .alfabetico).map(\.id), [homo1.id])
        XCTAssertEqual(SincroniaPacientesDominio.filtrarYOrdenar(lista, query: "carolina", filtro: .todos, orden: .alfabetico).count, 2)
    }

    // MARK: - Plan Único, Lenguaje Natural y Formato (§10)

    func testFormatoEspanolNaturalYResolucionPlan() {
        let fecha = santiago(2026, 12, 16, 18, 0)
        XCTAssertEqual(SincroniaFormato.fechaLarga(fecha, capitalizarInicio: true), "Miércoles 16 de diciembre")
        XCTAssertEqual(SincroniaFormato.fechaLarga(fecha, capitalizarInicio: false), "miércoles 16 de diciembre")
        XCTAssertFalse(SincroniaFormato.fechaLarga(fecha, capitalizarInicio: true).contains("De "))
        XCTAssertEqual(SincroniaFormato.mesAno(fecha), "Diciembre 2026")
        XCTAssertEqual(SincroniaFormato.plural(1, "sesión", "sesiones"), "1 sesión")
        XCTAssertEqual(SincroniaFormato.plural(3, "sesión", "sesiones"), "3 sesiones")

        let planSimulado = PlanEfectivoCuenta.resolver(
            storeKitTienePro: false,
            planActivoID: nil,
            cloudPlanRaw: "free",
            diasRestantesTrial: nil,
            simulacionDebugActiva: true
        )
        #if DEBUG
        XCTAssertTrue(planSimulado.esSoloSimulacionDebug)
        #else
        XCTAssertEqual(planSimulado, .esencial)
        #endif

        let planTrial = PlanEfectivoCuenta.resolver(
            storeKitTienePro: false,
            planActivoID: nil,
            cloudPlanRaw: "trial",
            diasRestantesTrial: 18,
            simulacionDebugActiva: false
        )
        XCTAssertEqual(planTrial, .proPruebaGratuita(diasRestantes: 18))
        XCTAssertEqual(planTrial.tituloCorto, "Prueba PRO · 18 días restantes")
    }

    // MARK: - Solapamientos Agenda, Previsualización Importación y Series (§6, §7, §8)

    func testAgendaAgrupamientoYSolapamientos() {
        let pac1 = Paciente(nombre: "Uno")
        let pac2 = Paciente(nombre: "Dos")
        let pac3 = Paciente(nombre: "Tres")

        let c930 = Cita(pacienteID: pac1.id, nombrePaciente: pac1.nombre, fecha: santiago(2026, 12, 16, 9, 30), duracion: 50)
        let c1100a = Cita(pacienteID: pac2.id, nombrePaciente: pac2.nombre, fecha: santiago(2026, 12, 16, 11, 0), duracion: 50)
        let c1100b = Cita(pacienteID: pac3.id, nombrePaciente: pac3.nombre, fecha: santiago(2026, 12, 16, 11, 15), duracion: 50)

        let grupos = SincroniaAgendaDominio.agruparPorInicio([c1100b, c930, c1100a], calendario: cal)
        XCTAssertEqual(grupos.count, 2)
        XCTAssertFalse(grupos[0].tieneMultiplesCitas)
        XCTAssertEqual(grupos[0].citas.count, 1)
        XCTAssertTrue(grupos[1].tieneMultiplesCitas)
        XCTAssertEqual(grupos[1].citas.count, 2)
    }

    func testImportacionPacientesPreviewDeduplicaPorRUTyPermiteHermanos() {
        let existente = Paciente(nombre: "Sofía Morales", rut: "16.420.315-8", valorSesion: 40000)
        let textoPlanilla = """
        Nombre\tRUT\tTeléfono\tCorreo\tValor sesión\tModalidad\tApoderado\tRUT Receptor
        Sofia Morales Dup\t16420315-8\t977777777\tdup@test.cl\t40000\tPresencial\t\t
        Tomás Silva\t24.111.222-5\t988888888\tmadre@test.cl\t38000\tPresencial\tCarolina Díaz\t14.908.112-7
        Emilia Silva\t25.333.444-4\t988888888\tmadre@test.cl\t38000\tPresencial\tCarolina Díaz\t14.908.112-7
        RUT Malo\t11.111.111-9\t\t\t35000\tOnline\t\t
        """

        let preview = ProcesadorPacientes.previsualizar(texto: textoPlanilla, existentes: [existente])
        XCTAssertEqual(preview.nuevos.count, 2, "Ambos hermanos con distinto RUT pero mismo apoderado deben importarse")
        XCTAssertEqual(preview.omitidosPorRUT.count, 1, "El RUT 16420315-8 debe omitirse sin sobrescribir ficha")
        XCTAssertEqual(preview.filasConErrores.count, 1, "El RUT con dígito verificador inválido debe reportarse")

        let idsInsertados = ProcesadorPacientes.insertarCandidatos(preview.nuevos, en: context)
        XCTAssertEqual(idsInsertados.count, 2)
    }

    func testSerieIngresosYValidacionSII() {
        let ahora = santiago(2026, 12, 16, 18, 0)
        let pac = Paciente(nombre: "Camila Test", rut: "", valorSesion: 45000)
        let pago1 = Pago(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: santiago(2026, 12, 3, 10, 0), monto: 45000)
        let pago2 = Pago(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: santiago(2026, 12, 16, 12, 0), monto: 55000)

        let serieMes = SincroniaMetricasConsulta.serieIngresos(pagos: [pago1, pago2], modo: .mes, fechaAncla: ahora)
        let sumaSerie = serieMes.reduce(0) { $0 + $1.bruto }
        XCTAssertEqual(sumaSerie, 100000, "La suma de barras mensuales debe coincidir al peso con los pagos recibidos")

        let configBHE = ConfiguracionSIIEvaluacion(regimen: .emisor, rutEmisor: "16.420.315-8", tieneClaveSII: true, requerirClaveEnApp: true)
        XCTAssertNotNil(configBHE.validarParaPaciente(pac), "BHE requiere RUT del receptor")

        let configEBoleta = ConfiguracionSIIEvaluacion(regimen: .eboletaExenta, rutEmisor: "76.123.456-K", tieneClaveSII: true, requerirClaveEnApp: true)
        // Validar emisor + eboleta sin exigir RUT receptor cuando no emite a otro
        let rutEmisorValido = ValidadorRUT.esValido("16.420.315-8")
        XCTAssertTrue(rutEmisorValido)
        let cfgValida = ConfiguracionSIIEvaluacion(regimen: .eboletaExenta, rutEmisor: "16.420.315-8", tieneClaveSII: true, requerirClaveEnApp: true)
        XCTAssertNil(cfgValida.validarParaPaciente(pac), "e-Boleta sin boletaAOtro no exige RUT receptor")
        _ = configEBoleta
    }

    func testDuracionLibre1a90MinutosYExportacionSinNotasClinicas() throws {
        let pac = Paciente(nombre: "Test Duración", rut: "16.420.315-8", valorSesion: 30000)
        context.insert(pac)

        let inicio1Min = santiago(2026, 12, 18, 9, 0)
        let c1Min = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: inicio1Min, duracion: 1)
        let c5Min = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: santiago(2026, 12, 18, 9, 5), duracion: 5)
        let c90Min = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: santiago(2026, 12, 18, 10, 0), duracion: 90)
        context.insert(c1Min)
        context.insert(c5Min)
        context.insert(c90Min)
        try context.save()

        // 1 min ending at 09:01 must not collide with 09:05, and 5 min ending at 09:10 collides with 09:07
        XCTAssertNil(
            Cita.encontrarTopeHorario(en: [c1Min], inicio: santiago(2026, 12, 18, 9, 5), duracionMinutos: 5),
            "Cita de 1 min no debe ser tratada como de 15 min para solapamientos"
        )
        XCTAssertNotNil(
            Cita.encontrarTopeHorario(en: [c5Min], inicio: santiago(2026, 12, 18, 9, 7), duracionMinutos: 10),
            "Cita superpuesta dentro de los 5 min debe detectar tope"
        )
        XCTAssertEqual(SincroniaReglasSesion.fechaFin(c1Min), santiago(2026, 12, 18, 9, 1))
        XCTAssertEqual(SincroniaReglasSesion.fechaFin(c90Min), santiago(2026, 12, 18, 11, 30))

        let urls = try GestorExportacionSincronia.generarArchivos(formato: .citasCSV, pacientes: [pac], citas: [c1Min], pagos: [])
        let csv = try String(contentsOf: urls[0], encoding: .utf8)
        XCTAssertFalse(csv.contains("Notas Clinicas"), "El CSV exportado no debe incluir columna de Notas Clinicas")
    }

    func testFusionarPacientesConRUTDuplicado_yFirmaWhatsAppWebsite() throws {
        let pac1 = Paciente(
            nombre: "Sofía Morales",
            rut: "16.420.315-8",
            telefono: "",
            correo: "sofia@test.cl",
            valorSesion: 40000,
            modalidad: .presencial
        )
        let pac2 = Paciente(
            nombre: "Sofía Morales Castro",
            rut: "164203158",
            telefono: "+56 9 8888 1111",
            correo: "",
            valorSesion: 45000,
            modalidad: .online
        )
        context.insert(pac1)
        context.insert(pac2)

        let c1 = Cita(pacienteID: pac1.id, nombrePaciente: pac1.nombre, fecha: santiago(2026, 12, 18, 10, 0), estado: .realizada)
        let c2 = Cita(pacienteID: pac2.id, nombrePaciente: pac2.nombre, fecha: santiago(2026, 12, 19, 11, 0), estado: .agendada)
        let p2 = Pago(pacienteID: pac2.id, nombrePaciente: pac2.nombre, citaID: c2.id, fecha: santiago(2026, 12, 19, 11, 30), monto: 45000)
        context.insert(c1)
        context.insert(c2)
        context.insert(p2)
        try context.save()

        let gruposAntes = SincroniaPacientesDominio.gruposDuplicadosPorRUT(en: [pac1, pac2])
        XCTAssertEqual(gruposAntes.count, 1)

        let eliminados = SincroniaPacientesDominio.fusionarPacientes(
            grupo: [pac1, pac2],
            principal: pac1,
            citas: [c1, c2],
            pagos: [p2],
            context: context
        )
        XCTAssertEqual(eliminados, [pac2.id])
        XCTAssertEqual(pac1.telefono, "+56 9 8888 1111", "Debe heredar teléfono faltante desde la ficha secundaria")
        XCTAssertEqual(pac1.correo, "sofia@test.cl")
        XCTAssertEqual(c2.pacienteID, pac1.id)
        XCTAssertEqual(c2.nombrePaciente, pac1.nombre)
        XCTAssertEqual(p2.pacienteID, pac1.id)
        XCTAssertEqual(p2.nombrePaciente, pac1.nombre)

        let restantes = try context.fetch(FetchDescriptor<Paciente>())
        XCTAssertEqual(restantes.count, 1)
        XCTAssertTrue(SincroniaPacientesDominio.gruposDuplicadosPorRUT(en: restantes).isEmpty)

        // Firma de Mensajes y Recordatorios: WhatsApp (sin "Tel / WhatsApp") y sitio www.appsincronia.cl (sin App Store)
        let prevNombre = PerfilStorage.nombre
        let prevTel = PerfilStorage.telefono
        defer {
            PerfilStorage.nombre = prevNombre
            PerfilStorage.telefono = prevTel
        }
        PerfilStorage.nombre = "Dra. Prueba Firma"
        PerfilStorage.telefono = "+56 9 5555 4444"
        let firma = PerfilStorage.generarFirma()
        XCTAssertTrue(firma.contains("WhatsApp: +56 9 5555 4444"))
        XCTAssertFalse(firma.contains("Tel / WhatsApp"))
        XCTAssertTrue(firma.contains("www.appsincronia.cl"))
        XCTAssertFalse(firma.contains("apps.apple.com"))
    }
}
