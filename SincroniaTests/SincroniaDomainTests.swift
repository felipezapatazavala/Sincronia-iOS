import XCTest
import SwiftData
import PDFKit
import UIKit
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

    // MARK: - §11 Regresión UX 02 (Reloj 2026-12-18 13:54 America/Santiago + Fusión + Reglas Agenda + Plantillas)

    func testPrompt02Benchmark18Dic2026_1354_ConsistenciaTotalYDisponibilidadOnline() throws {
        let ahora = santiago(2026, 12, 18, 13, 54)

        let pac1 = Paciente(nombre: "Camila Herrera", rut: "16.420.315-8", valorSesion: 45000)
        let pac2 = Paciente(nombre: "Matías Soto", rut: "17.845.210-K", valorSesion: 40000)
        let pac3 = Paciente(nombre: "Valentina Rojas", rut: "18.345.619-9", valorSesion: 50000)
        [pac1, pac2, pac3].forEach { context.insert($0) }

        // Sesión 1: 18 dic 10:00 Realizada con abono parcial $15.000 de $45.000 -> Falta pagar $30.000
        let c1 = Cita(pacienteID: pac1.id, nombrePaciente: pac1.nombre, fecha: santiago(2026, 12, 18, 10, 0), duracion: 50, estado: .realizada)
        let pago1 = Pago(pacienteID: pac1.id, nombrePaciente: pac1.nombre, citaID: c1.id, fecha: santiago(2026, 12, 18, 11, 0), monto: 15000)

        // Sesión 2: 18 dic 13:30 (En curso a las 13:54) Agendada
        let c2 = Cita(pacienteID: pac2.id, nombrePaciente: pac2.nombre, fecha: santiago(2026, 12, 18, 13, 30), duracion: 50, estado: .agendada)

        // Sesión 3: 18 dic 12:00 Agendada (pasada sin confirmar)
        let c3 = Cita(pacienteID: pac3.id, nombrePaciente: pac3.nombre, fecha: santiago(2026, 12, 18, 12, 0), duracion: 50, estado: .agendada)

        // Sesión 4: 18 dic 17:00 Agendada futura, pagada completa $40.000 anticipada con folio SII > 1000
        let c4 = Cita(pacienteID: pac2.id, nombrePaciente: pac2.nombre, fecha: santiago(2026, 12, 18, 17, 0), duracion: 50, estado: .agendada)
        let pago4 = Pago(pacienteID: pac2.id, nombrePaciente: pac2.nombre, citaID: c4.id, fecha: santiago(2026, 12, 17, 15, 0), monto: 40000, boletaEmitida: true, folioBoleta: 2051)

        // Sesión 5: 19 dic 10:00 Agendada futura sin pago ($50.000 previstos)
        let c5 = Cita(pacienteID: pac3.id, nombrePaciente: pac3.nombre, fecha: santiago(2026, 12, 19, 10, 0), duracion: 50, estado: .agendada)

        let bloqueo = BloqueoAgenda(fechaInicio: santiago(2026, 12, 18, 15, 0), duracionMinutos: 60, motivo: "Horario bloqueado")
        [c1, c2, c3, c4, c5].forEach { context.insert($0) }
        [pago1, pago4].forEach { context.insert($0) }
        context.insert(bloqueo)
        try context.save()

        let rango = SincroniaMetricasConsulta.rangoPeriodo(modo: .mes, fechaAncla: ahora)
        let res = SincroniaMetricasConsulta.calcular(
            citas: [c1, c2, c3, c4, c5],
            pagos: [pago1, pago4],
            pacientes: [pac1, pac2, pac3],
            bloqueos: [bloqueo],
            inicioPeriodo: rango.inicio,
            finExclusivoPeriodo: rango.finExclusivo,
            configSII: .demoCompleta,
            modoDemo: true,
            ahora: ahora
        )

        XCTAssertEqual(res.ingresosRecibidosBruto, 55000, "$15.000 + $40.000 recibidos en dic 2026")
        XCTAssertEqual(res.montoPorCobrarGlobal, 30000, "Saldo parcial $30.000 de Camila")
        XCTAssertEqual(res.realizadasPeriodo.map(\.id), [c1.id])
        XCTAssertEqual(res.pasadasPorConfirmar.map(\.id), [c3.id], "12:00 sin confirmar ni en curso ni futura")
        XCTAssertEqual(Set(res.futurasPeriodo.map(\.cita.id)), Set([c2.id, c4.id, c5.id]), "En curso (13:30) y futuras (17:00, mañana 10:00)")
        XCTAssertEqual(res.montoIngresosPrevistosPeriodo, 90000, "c2 ($40.000) + c5 ($50.000) pendientes de pago")
        XCTAssertEqual(String(pago4.folioBoleta ?? 0), "2051")

        // Calculadora real de disponibilidad online respetando citas, bloqueos, pausa y minNoticeHours=2
        // 18 dic 2026 es viernes (clave "5"), 19 dic es sábado ("6")
        let sched: [String: [WebBookingTimeWindowDTO]] = [
            "5": [WebBookingTimeWindowDTO(start: "14:00", end: "18:00")],
            "6": [WebBookingTimeWindowDTO(start: "09:00", end: "12:00")]
        ]
        let diasDisp = SincroniaHorariosDisponiblesCalculator.proximosDias(
            schedule: sched,
            duracionServicioMin: 50,
            slotStepMin: 60,
            bufferMin: 10,
            minNoticeHours: 2, // Desde 15:54 del 18 dic
            maxAdvanceDays: 7,
            citas: [c1, c2, c3, c4, c5],
            bloqueos: [bloqueo],
            ahora: ahora,
            diasMostrar: 3
        )
        let horasViernes = (diasDisp.first(where: { cal.isDate($0.fecha, inSameDayAs: ahora) })?.slots ?? []).map { SincroniaFormato.hora($0) }
        XCTAssertEqual(horasViernes, ["16:00"], "14:00 y 15:00 bajo 2h aviso; 16:00+50m+10m termina justo a las 17:00 de c4; 17:00 ocupado")
        let horasSabado = (diasDisp.first(where: { cal.isDate($0.fecha, inSameDayAs: santiago(2026, 12, 19, 0, 0)) })?.slots ?? []).map { SincroniaFormato.hora($0) }
        XCTAssertFalse(horasSabado.contains("10:00"), "10:00 ocupado por c5")
        XCTAssertTrue(horasSabado.contains("09:00"), "09:00–09:50 + 10m pausa = 10:00, libre antes de c5")
        XCTAssertTrue(horasSabado.contains("11:00"), "11:00 libre tras pausa")
    }

    func testFusionPacientesEstricta_DuplicadosSinRUT_yHomonimosSeguros() throws {
        // Caso 1: Principal sin RUT + Secundario con RUT y citas/pagos -> fusionar hereda RUT y reasigna todo sin duplicados
        let pSinRut = Paciente(nombre: "Andrea López", rut: "", telefono: "", correo: "andrea@test.cl", valorSesion: 40000)
        let pConRut = Paciente(nombre: "Andrea López", rut: "16420315-8", telefono: "+56 9 9123 4567", correo: "", valorSesion: 45000)
        // Caso 2: Homónimos con RUT distinto NO se agrupan como duplicados (§6.3)
        let homo1 = Paciente(nombre: "Camila Rojas", rut: "17.845.210-K", correo: "camila1@test.cl")
        let homo2 = Paciente(nombre: "Camila Rojas", rut: "18.345.619-9", correo: "camila2@test.cl")

        [pSinRut, pConRut, homo1, homo2].forEach { context.insert($0) }
        let cSec = Cita(pacienteID: pConRut.id, nombrePaciente: pConRut.nombre, fecha: santiago(2026, 12, 18, 16, 0), estado: .realizada)
        let paySec = Pago(pacienteID: pConRut.id, nombrePaciente: pConRut.nombre, citaID: cSec.id, fecha: santiago(2026, 12, 18, 16, 50), monto: 45000)
        context.insert(cSec)
        context.insert(paySec)
        try context.save()

        let grupos = SincroniaPacientesDominio.gruposDuplicadosParaRevision(en: [pSinRut, pConRut, homo1, homo2])
        XCTAssertEqual(grupos.count, 1, "Debe detectar a Andrea López por correo/nombre sin confundir homónimos con distinto RUT")
        XCTAssertFalse(grupos.contains { grupo in grupo.pacientes.contains(where: { $0.id == homo1.id }) })

        let eliminados = try SincroniaPacientesDominio.fusionarPacientesEstricto(
            grupo: [pSinRut, pConRut],
            principal: pSinRut,
            citas: [], // Incluso con array vacío debe consultar SwiftData directo
            pagos: [],
            context: context
        )
        XCTAssertEqual(eliminados, [pConRut.id])
        XCTAssertEqual(pSinRut.rut, "16.420.315-8", "Debe heredar RUT del secundario si el principal no lo tenía")
        XCTAssertEqual(pSinRut.telefono, "+56 9 9123 4567")
        XCTAssertEqual(cSec.pacienteID, pSinRut.id)
        XCTAssertEqual(paySec.pacienteID, pSinRut.id)

        let restantes = try context.fetch(FetchDescriptor<Paciente>())
        XCTAssertEqual(restantes.count, 3)

        // Bloqueo persistente contra resurrección en sincronizaciones posteriores
        SincroniaCloudManager.shared.registrarPacientesEliminadosLocalmente(eliminados)
        let guardadosSuperseded = UserDefaults.standard.dictionary(forKey: "sincronia_web_superseded_patients_v1") as? [String: Double]
        XCTAssertNotNil(guardadosSuperseded?[pConRut.id.uuidString.uppercased()])
        UserDefaults.standard.removeObject(forKey: "sincronia_web_superseded_patients_v1")
    }

    func testPlantillaAvisoCancelacionDinamico_yPieOpcionalMensajes() {
        let prevCancel = UserDefaults.standard.object(forKey: "booking_cancel_notice_hours_cache")
        let prevPie = UserDefaults.standard.object(forKey: "incluir_pie_sincronia_mensajes")
        let prevNombre = PerfilStorage.nombre
        let prevSavedTemplates = TipoPlantillaMensaje.allCases.map { ($0, UserDefaults.standard.object(forKey: "plantilla_msg_\($0.rawValue)")) }
        defer {
            if let prevCancel { UserDefaults.standard.set(prevCancel, forKey: "booking_cancel_notice_hours_cache") }
            else { UserDefaults.standard.removeObject(forKey: "booking_cancel_notice_hours_cache") }
            if let prevPie { UserDefaults.standard.set(prevPie, forKey: "incluir_pie_sincronia_mensajes") }
            else { UserDefaults.standard.removeObject(forKey: "incluir_pie_sincronia_mensajes") }
            PerfilStorage.nombre = prevNombre
            for (tipo, oldVal) in prevSavedTemplates {
                if let oldVal {
                    UserDefaults.standard.set(oldVal, forKey: "plantilla_msg_\(tipo.rawValue)")
                } else {
                    PlantillasMensajesStorage.restablecer(tipo: tipo)
                }
            }
        }

        for tipo in TipoPlantillaMensaje.allCases {
            PlantillasMensajesStorage.restablecer(tipo: tipo)
        }

        UserDefaults.standard.set(12, forKey: "booking_cancel_notice_hours_cache")
        let msg12h = PlantillasMensajesStorage.aplicarVariables(
            plantilla: "Aviso mínimo: {aviso_cancelacion}."
        )
        XCTAssertTrue(msg12h.contains("12 horas"))
        XCTAssertFalse(msg12h.contains("24 horas"))

        // Plantillas §7.4 concisas y sin "Hola ," ni "reembolso"
        PerfilStorage.nombre = "Dra. Firma Sin Pie"
        let pacSinNombre = Paciente(nombre: "   ", rut: "", valorSesion: 35000)
        let msgVacio = PlantillasMensajesStorage.generarConfirmacionCita(
            paciente: pacSinNombre,
            fecha: Date(),
            modalidad: .online,
            linkVirtual: "https://meet.google.com/abc"
        )
        XCTAssertTrue(msgVacio.hasPrefix("Hola. "))
        XCTAssertFalse(msgVacio.contains("Hola ,"))
        XCTAssertFalse(msgVacio.contains("{"))

        let pac = Paciente(nombre: "Sofía Morales", rut: "16.420.315-8", valorSesion: 35000)
        let cita = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: Date(), modalidad: .online, linkReunion: "https://meet.google.com/xyz")
        let pago = Pago(pacienteID: pac.id, nombrePaciente: pac.nombre, citaID: cita.id, monto: 35000, boletaEmitida: true, folioBoleta: 321)
        let msgBoleta = PlantillasMensajesStorage.generarEnvioBoleta(
            pago: pago,
            paciente: pac,
            receptor: pac.receptorFiscal,
            folio: 321,
            urlBoleta: "https://appsincronia.cl/b/321",
            modalidad: "Online"
        )
        XCTAssertTrue(msgBoleta.contains("321"))
        XCTAssertTrue(msgBoleta.contains("https://appsincronia.cl/b/321"))
        XCTAssertFalse(msgBoleta.localizedCaseInsensitiveContains("reembolso"))
        XCTAssertFalse(msgBoleta.localizedCaseInsensitiveContains("isapre"))

        UserDefaults.standard.set(false, forKey: "incluir_pie_sincronia_mensajes")
        let firmaSinPie = PerfilStorage.generarFirma()
        XCTAssertTrue(firmaSinPie.contains("Dra. Firma Sin Pie"))
        XCTAssertFalse(firmaSinPie.contains("Enviado desde Sincronía"))
        XCTAssertFalse(PerfilStorage.generarFirmaBreve().contains("Enviado desde Sincronía"))
    }

    func testFusionPacientesConMismoUUID_UsaPersistentModelID_yNoEliminaPrincipalDeNube() throws {
        // 1) Mismo UUID (réplica CloudKit local), eligiendo el SEGUNDO registro como principal
        let p1 = Paciente(nombre: "Clon Uno", rut: "16420315-8", telefono: "+56 9 1111 1111", correo: "", valorSesion: 35000)
        let p2 = Paciente(nombre: "Clon Dos Elegido", rut: "", telefono: "", correo: "clon@test.cl", valorSesion: 0)
        p2.id = p1.id
        context.insert(p1)
        context.insert(p2)

        let cita1 = Cita(pacienteID: p1.id, nombrePaciente: p1.nombre, fecha: santiago(2026, 12, 18, 11, 0), estado: .realizada)
        let pago1 = Pago(pacienteID: p1.id, nombrePaciente: p1.nombre, citaID: cita1.id, fecha: santiago(2026, 12, 18, 11, 50), monto: 35000)
        context.insert(cita1)
        context.insert(pago1)
        try context.save()

        XCTAssertNotEqual(p1.persistentModelID, p2.persistentModelID)

        let resMismoUUID = try SincroniaPacientesDominio.fusionarPacientesDetalleEstricto(
            grupo: [p1, p2],
            principal: p2,
            citas: [cita1],
            pagos: [pago1],
            context: context
        )

        XCTAssertEqual(resMismoUUID.eliminadosLocales, 1)
        XCTAssertTrue(resMismoUUID.idsNubeEliminados.isEmpty, "Nunca debe marcar el UUID compartido para tombstone en nube")
        XCTAssertEqual(p2.rut, "16.420.315-8")
        XCTAssertEqual(p2.telefono, "+56 9 1111 1111")
        XCTAssertEqual(p2.correo, "clon@test.cl")
        XCTAssertEqual(p2.valorSesion, 35000)
        XCTAssertEqual(cita1.pacienteID, p2.id)
        XCTAssertEqual(cita1.nombrePaciente, "Clon Dos Elegido")
        XCTAssertEqual(pago1.pacienteID, p2.id)
        XCTAssertEqual(pago1.nombrePaciente, "Clon Dos Elegido")

        let trasPrimerMerge = try context.fetch(FetchDescriptor<Paciente>())
        XCTAssertEqual(trasPrimerMerge.count, 1)
        XCTAssertEqual(trasPrimerMerge.first?.persistentModelID, p2.persistentModelID)

        // 2) UUIDs distintos, eligiendo explícitamente el SEGUNDO registro (d2) como principal
        let d1 = Paciente(nombre: "Primero Descartado", rut: "17.845.210-K", telefono: "+56 9 2222 2222", correo: "", valorSesion: 42000)
        let d2 = Paciente(nombre: "Segundo Conservado", rut: "17845210-k", telefono: "", correo: "segundo@test.cl", valorSesion: 0)
        context.insert(d1)
        context.insert(d2)

        let cita2 = Cita(pacienteID: d1.id, nombrePaciente: d1.nombre, fecha: santiago(2026, 12, 18, 12, 0), estado: .realizada)
        let pago2 = Pago(pacienteID: d1.id, nombrePaciente: d1.nombre, citaID: cita2.id, fecha: santiago(2026, 12, 18, 12, 50), monto: 42000)
        context.insert(cita2)
        context.insert(pago2)
        try context.save()

        let resDistintoUUID = try SincroniaPacientesDominio.fusionarPacientesDetalleEstricto(
            grupo: [d1, d2],
            principal: d2,
            citas: [],
            pagos: [],
            context: context
        )

        XCTAssertEqual(resDistintoUUID.eliminadosLocales, 1)
        XCTAssertEqual(resDistintoUUID.idsNubeEliminados, [d1.id])
        XCTAssertEqual(d2.telefono, "+56 9 2222 2222")
        XCTAssertEqual(d2.correo, "segundo@test.cl")
        XCTAssertEqual(d2.valorSesion, 42000)
        XCTAssertEqual(cita2.pacienteID, d2.id)
        XCTAssertEqual(cita2.nombrePaciente, "Segundo Conservado")
        XCTAssertEqual(pago2.pacienteID, d2.id)
        XCTAssertEqual(pago2.nombrePaciente, "Segundo Conservado")

        let finales = try context.fetch(FetchDescriptor<Paciente>())
        XCTAssertEqual(Set(finales.map(\.persistentModelID)), Set([p2.persistentModelID, d2.persistentModelID]))
    }

    @MainActor
    func testInicioAvatarInicialesEstadoCuentaNuevaYSaltoCuenta() {
        let prevFoto = UserDefaults.standard.data(forKey: "prof_foto_data")
        let manager = SincroniaPerfilAvatarManager.shared
        defer {
            if let prevFoto {
                UserDefaults.standard.set(prevFoto, forKey: "prof_foto_data")
            } else {
                UserDefaults.standard.removeObject(forKey: "prof_foto_data")
            }
            manager.sincronizarDesdeAlmacenamiento()
        }

        // Iniciales sin títulos profesionales
        XCTAssertEqual(SincroniaFormato.inicialesPerfil("Dra. Camila Valenzuela"), "CV")
        XCTAssertEqual(SincroniaFormato.inicialesPerfil("Ps. Sofía Morales Castro"), "SM")
        XCTAssertEqual(SincroniaFormato.inicialesPerfil("Ignacio"), "I")
        XCTAssertEqual(SincroniaFormato.inicialesPerfil(""), "")

        // Imagen dañada no falla ni deja imagen corrupta
        let corrupta = Data([0xDE, 0xAD, 0xBE, 0xEF, 0x01, 0x02])
        XCTAssertNil(SincroniaPerfilAvatarManager.generarMiniatura(desde: corrupta))
        XCTAssertNil(SincroniaPerfilAvatarManager.comprimirParaPerfil(corrupta))
        UserDefaults.standard.set(corrupta, forKey: "prof_foto_data")
        manager.sincronizarDesdeAlmacenamiento(cuentaID: "cuenta_corrupta", datosExternos: corrupta, usarDatosExternos: true)
        // Miniatura válida desde PNG sintético 16x16
        UIGraphicsBeginImageContextWithOptions(CGSize(width: 16, height: 16), true, 1.0)
        UIColor.systemPurple.setFill()
        UIRectFill(CGRect(x: 0, y: 0, width: 16, height: 16))
        let img = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        let pngData = img?.pngData()
        XCTAssertNotNil(pngData)
        if let pngData {
            let comprimida = SincroniaPerfilAvatarManager.comprimirParaPerfil(pngData)
            XCTAssertNotNil(comprimida)
            if let comprimida {
                XCTAssertNotNil(SincroniaPerfilAvatarManager.generarMiniatura(desde: comprimida))
                UserDefaults.standard.set(comprimida, forKey: "prof_foto_data")
                manager.sincronizarDesdeAlmacenamiento(cuentaID: "u1", datosExternos: comprimida, usarDatosExternos: true)
            }
        }

        // Al cerrar sesión o cambiar de cuenta se descarta la foto local anterior
        manager.descartarImagenAlCerrarOCambiarCuenta(cuentaAnterior: "u1", nuevaCuenta: "")
        XCTAssertNil(UserDefaults.standard.data(forKey: "prof_foto_data"))
        XCTAssertNil(manager.miniaturaActual)

        UserDefaults.standard.set(pngData, forKey: "prof_foto_data")
        manager.descartarImagenAlCerrarOCambiarCuenta(cuentaAnterior: "u1", nuevaCuenta: "u2")
        XCTAssertNil(UserDefaults.standard.data(forKey: "prof_foto_data"))
        XCTAssertNil(manager.miniaturaActual)
    }

    func testPrompt03Aceptacion92_Viernes1704_ConfirmacionAbonosYBoleta() throws {
        var cal = SincroniaFormato.calendarioConsulta
        let comps = DateComponents(year: 2026, month: 12, day: 18, hour: 17, minute: 4)
        let ahora = try XCTUnwrap(cal.date(from: comps))

        func hoy(_ hora: Int, _ min: Int) throws -> Date {
            try XCTUnwrap(cal.date(bySettingHour: hora, minute: min, second: 0, of: ahora))
        }

        let pA = Paciente(nombre: "Camila Solapada", rut: "15.111.222-3", valorSesion: 35000)
        let pB = Paciente(nombre: "Martín Solapado", rut: "16.222.333-4", valorSesion: 35000)
        let pC = Paciente(nombre: "Valentina En Curso", rut: "17.333.444-5", valorSesion: 40000)
        let pD = Paciente(nombre: "Diego Futuro", rut: "18.444.555-6", valorSesion: 35000)
        let pNoAsistio = Paciente(nombre: "Lucía Inasistencia", rut: "19.555.666-7", valorSesion: 35000)
        [pA, pB, pC, pD, pNoAsistio].forEach { context.insert($0) }

        let c1545 = Cita(pacienteID: pA.id, nombrePaciente: pA.nombre, fecha: try hoy(15, 45), duracion: 50, estado: .agendada)
        let c1600 = Cita(pacienteID: pB.id, nombrePaciente: pB.nombre, fecha: try hoy(16, 0), duracion: 50, estado: .agendada)
        let c1700 = Cita(pacienteID: pC.id, nombrePaciente: pC.nombre, fecha: try hoy(17, 0), duracion: 50, estado: .agendada)
        let c1830 = Cita(pacienteID: pD.id, nombrePaciente: pD.nombre, fecha: try hoy(18, 30), duracion: 50, estado: .agendada)
        let c1400 = Cita(pacienteID: pNoAsistio.id, nombrePaciente: pNoAsistio.nombre, fecha: try hoy(14, 0), duracion: 50, estado: .inasistencia, cobrarInasistencia: false)
        [c1545, c1600, c1700, c1830, c1400].forEach { context.insert($0) }
        try context.save()

        let configSII = ConfiguracionSIIEvaluacion(
            regimen: .emisor,
            rutEmisor: "12.345.678-5",
            tieneClaveSII: true,
            requerirClaveEnApp: true
        )
        let rango = SincroniaMetricasConsulta.rangoPeriodo(modo: .mes, fechaAncla: ahora)

        // Solapamiento 15:45 + 16:00 agrupado en un mismo BloqueHorarioAgrupado
        let bloques = SincroniaAgendaDominio.agruparPorInicio([c1545, c1600, c1700, c1830])
        XCTAssertEqual(bloques.first?.citas.count, 2)
        XCTAssertEqual(bloques.first?.inicio, try hoy(15, 45))

        // Antes de confirmar: 15:45 y 16:00 están por confirmar, 17:00 "En horario de sesión", Inasistencia sin cobro
        let resInicial = SincroniaMetricasConsulta.calcular(
            citas: [c1545, c1600, c1700, c1830, c1400],
            pagos: [],
            pacientes: [pA, pB, pC, pD, pNoAsistio],
            bloqueos: [],
            inicioPeriodo: rango.inicio,
            finExclusivoPeriodo: rango.finExclusivo,
            configSII: configSII,
            ahora: ahora
        )
        XCTAssertEqual(Set(resInicial.pasadasPorConfirmar.map(\.id)), Set([c1545.id, c1600.id]))

        let est1700 = SincroniaReglasSesion.resolverEstadoOperacion(
            cita: c1700,
            pagosCita: [],
            paciente: pC,
            configSII: configSII,
            modoDemo: false,
            ahora: ahora
        )
        XCTAssertEqual(est1700, .enCurso(pagada: false))
        XCTAssertEqual(est1700.tituloBadge, "En horario de sesión")

        let estNoAsistio = SincroniaReglasSesion.resolverEstadoOperacion(
            cita: c1400,
            pagosCita: [],
            paciente: pNoAsistio,
            configSII: configSII,
            modoDemo: false,
            ahora: ahora
        )
        XCTAssertEqual(estNoAsistio, .inasistenciaSinCobro)

        // Confirmar 15:45 realizada + abono parcial $6.000
        c1545.estado = .realizada
        let abono6000 = Pago(pacienteID: pA.id, nombrePaciente: pA.nombre, citaID: c1545.id, fecha: ahora, monto: 6000)
        context.insert(abono6000)
        try context.save()

        let saldoParcial = SincroniaReglasSesion.saldoCita(c1545, pagosCita: [abono6000], paciente: pA)
        XCTAssertEqual(saldoParcial.totalPagado, 6000)
        XCTAssertEqual(saldoParcial.saldoPendiente, 29000)
        XCTAssertTrue(saldoParcial.tieneAbonoParcial)

        let estParcial = SincroniaReglasSesion.resolverEstadoOperacion(
            cita: c1545,
            pagosCita: [abono6000],
            paciente: pA,
            configSII: configSII,
            modoDemo: false,
            ahora: ahora
        )
        XCTAssertEqual(estParcial, .porCobrar(montoPendiente: 29000, esSaldoParcial: true))

        // Boletas listas NO deben incluir el abono con saldo pendiente (va a espera de pago completo)
        let resConAbono = SincroniaMetricasConsulta.calcular(
            citas: [c1545],
            pagos: [abono6000],
            pacientes: [pA],
            bloqueos: [],
            inicioPeriodo: rango.inicio,
            finExclusivoPeriodo: rango.finExclusivo,
            configSII: configSII,
            ahora: ahora
        )
        XCTAssertTrue(resConAbono.boletasListasParaEmitir.isEmpty)
        XCTAssertEqual(resConAbono.pagosAbonoParcialEnEsperaBoleta.map(\.pago.id), [abono6000.id])
        XCTAssertEqual(resConAbono.montoPorCobrarGlobal, 29000)

        // Saldar los $29.000 restantes habilita ambos pagos o la sesión saldada para boleta
        let saldo29000 = Pago(pacienteID: pA.id, nombrePaciente: pA.nombre, citaID: c1545.id, fecha: ahora, monto: 29000)
        context.insert(saldo29000)
        try context.save()

        let resSaldado = SincroniaMetricasConsulta.calcular(
            citas: [c1545],
            pagos: [abono6000, saldo29000],
            pacientes: [pA],
            bloqueos: [],
            inicioPeriodo: rango.inicio,
            finExclusivoPeriodo: rango.finExclusivo,
            configSII: configSII,
            ahora: ahora
        )
        XCTAssertTrue(resSaldado.pagosAbonoParcialEnEsperaBoleta.isEmpty)
        XCTAssertEqual(resSaldado.montoPorCobrarGlobal, 0)
        XCTAssertEqual(resSaldado.boletasListasParaEmitir.count, 2)
    }

    func testPrompt03ControlNumerico58000_InactivaConDeudaEIdempotencia() throws {
        let cal = SincroniaFormato.calendarioConsulta
        let ahora = try XCTUnwrap(cal.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 17, minute: 4)))
        let rango = SincroniaMetricasConsulta.rangoPeriodo(modo: .mes, fechaAncla: ahora)
        let configSII = ConfiguracionSIIEvaluacion(regimen: .emisor, rutEmisor: "12.345.678-5", tieneClaveSII: true, requerirClaveEnApp: true)

        let pActiva = Paciente(nombre: "Paciente Activa", rut: "16.420.315-8", valorSesion: 35000, esActivo: true)
        let pInactiva = Paciente(nombre: "Paciente Inactiva Con Deuda", rut: "17.531.246-7", valorSesion: 35000, esActivo: false)
        let pMenorSinTutorRUT = Paciente(
            nombre: "Tomás Menor",
            rut: "24.111.222-3",
            adultoResponsable: "Paula Tutora",
            valorSesion: 35000,
            esMenorDeEdad: true,
            boletaAOtro: false,
            nombreBoleta: "Paula Tutora",
            rutBoleta: ""
        )
        [pActiva, pInactiva, pMenorSinTutorRUT].forEach { context.insert($0) }

        // Receptor fiscal de menor jamás usa RUT del niño
        XCTAssertEqual(pMenorSinTutorRUT.receptorFiscal.rut, "")
        XCTAssertEqual(pMenorSinTutorRUT.receptorFiscal.nombre, "Paula Tutora")
        XCTAssertNotNil(configSII.validarParaPaciente(pMenorSinTutorRUT))

        // 2 sesiones realizadas ($70.000 pactados), 2 abonos de $6.000 ($12.000 cobrados) => $58.000 por cobrar
        let c1 = Cita(pacienteID: pActiva.id, nombrePaciente: pActiva.nombre, fecha: ahora.addingTimeInterval(-7200), duracion: 50, estado: .realizada)
        let c2 = Cita(pacienteID: pInactiva.id, nombrePaciente: pInactiva.nombre, fecha: ahora.addingTimeInterval(-10800), duracion: 50, estado: .realizada)
        let pag1 = Pago(pacienteID: pActiva.id, nombrePaciente: pActiva.nombre, citaID: c1.id, fecha: ahora, monto: 6000)
        let pag2 = Pago(pacienteID: pInactiva.id, nombrePaciente: pInactiva.nombre, citaID: c2.id, fecha: ahora, monto: 6000)
        [c1, c2].forEach { context.insert($0) }
        [pag1, pag2].forEach { context.insert($0) }
        try context.save()

        let resumen = SincroniaMetricasConsulta.calcular(
            citas: [c1, c2],
            pagos: [pag1, pag2],
            pacientes: [pActiva, pInactiva, pMenorSinTutorRUT],
            bloqueos: [],
            inicioPeriodo: rango.inicio,
            finExclusivoPeriodo: rango.finExclusivo,
            configSII: configSII,
            ahora: ahora
        )

        XCTAssertEqual(resumen.ingresosRecibidosBruto, 12000)
        XCTAssertEqual(resumen.montoPorCobrarGlobal, 58000)
        XCTAssertEqual(resumen.valorProducidoRealizadasPeriodo, 70000)
        XCTAssertEqual(Set(resumen.itemsPorCobrarGlobal.map { $0.paciente?.nombre ?? $0.cita.nombrePaciente }), Set(["Paciente Activa", "Paciente Inactiva Con Deuda"]))
    }

    @MainActor
    func testPrompt03ExportacionB04yPrivacidadB05B06_CamposPesos() throws {
        let pacSecreto = Paciente(nombre: "Sofía Secreta Álvarez", rut: "16.420.315-8", valorSesion: 40000)
        let pago = Pago(pacienteID: pacSecreto.id, nombrePaciente: pacSecreto.nombre, monto: 40000)

        let contexto = ContextoReporteAnalitica(
            tituloPeriodo: "Diciembre 2026",
            granularidadTitulo: "Día",
            totalLiquido: 33900,
            totalRetencion: 6100,
            totalBruto: 40000,
            boletasEmitidas: 0,
            totalPagosPeriodo: 1,
            tituloPromedio: "Prom. por sesión",
            valorPromedio: 40000,
            evolucion: [EntradaEvolucionAnalitica(etiqueta: "18 dic", montoLiquido: 33900, cantidadPagos: 1)],
            pendientes: [EntradaPendienteAnalitica(nombrePaciente: "Sofía Secreta Álvarez", sesionesRealizadas: 1, montoRealizadas: 35000, sesionesAgendadas: 0, montoAgendadas: 0)],
            montoPendienteRealizadas: 35000,
            montoPendienteAgendadas: 0,
            sesionesPresenciales: 1,
            sesionesOnline: 0,
            pagosPeriodo: [pago],
            pacientes: [pacSecreto],
            sesionesRealizadas: 1,
            horasRealizadas: 1.0,
            horasDisponibles: 10.0,
            ocupacionPct: 10.0,
            sesionesCanceladas: 0,
            tasaCancelacionPct: 0.0,
            promedioBrutoPorSesion: 40000
        )

        // Modo predefinido: Informe de ingresos sin nombres ni deudas de pacientes
        XCTAssertEqual(ModoReporteAnalitica.ingresos.seccionesPorDefecto, [.resumenKPIs, .evolucionIngresos])
        XCTAssertEqual(
            SeccionReporteAnalitica.allCases.map(\.rawValue),
            ["Resumen financiero", "Ingresos por fecha", "Deudas por paciente", "Sesiones presenciales y online", "Pagos y boletas"]
        )

        let pdfURL = try XCTUnwrap(
            GestorExportacionSincronia.generarReporteAnaliticas(
                contexto: contexto,
                secciones: ModoReporteAnalitica.ingresos.seccionesPorDefecto,
                formato: .pdf
            ).first
        )
        let pdfTexto = try XCTUnwrap(PDFDocument(url: pdfURL)?.string)
        XCTAssertTrue(pdfTexto.contains("Resumen financiero"))
        XCTAssertTrue(pdfTexto.contains("Ingresos por fecha"))
        XCTAssertFalse(pdfTexto.contains("Sofía Secreta Álvarez"))
        XCTAssertFalse(pdfTexto.contains("Deudas por paciente"))

        let xlsxURL = try XCTUnwrap(
            GestorExportacionSincronia.generarReporteAnaliticas(
                contexto: contexto,
                secciones: ModoReporteAnalitica.ingresos.seccionesPorDefecto,
                formato: .excel
            ).first
        )
        let xlsxTexto = String(decoding: try Data(contentsOf: xlsxURL), as: UTF8.self)
        XCTAssertTrue(xlsxTexto.contains("Resumen financiero"))
        XCTAssertTrue(xlsxTexto.contains("Ingresos por fecha"))
        XCTAssertFalse(xlsxTexto.contains("Sofía Secreta Álvarez"))
        XCTAssertFalse(xlsxTexto.contains("Deudas por paciente"))

        // Privacidad en calendarios (§7.3)
        let evSoloOcupado = SincroniaCalendarManager.formatearResumenEvento(
            nombrePaciente: "Sofía Secreta Álvarez",
            modalidad: .online,
            linkReunion: "https://meet.google.com/secret-room",
            direccionConsulta: "Providencia 1234",
            privacidad: .privateOnly
        )
        XCTAssertEqual(evSoloOcupado.title, "Ocupado")
        XCTAssertEqual(evSoloOcupado.notes, "")
        XCTAssertEqual(evSoloOcupado.location, "")

        let evSoloIniciales = SincroniaCalendarManager.formatearResumenEvento(
            nombrePaciente: "Martín Paredes",
            modalidad: .online,
            linkReunion: "https://meet.google.com/secret-room",
            direccionConsulta: "Providencia 1234",
            privacidad: .initials
        )
        XCTAssertFalse(evSoloIniciales.title.contains("Martín"))
        XCTAssertFalse(evSoloIniciales.title.contains("Paredes"))
        XCTAssertEqual(evSoloIniciales.location, "")
        XCTAssertFalse(evSoloIniciales.notes.contains("meet.google.com"))

        // Campos de dinero ($) + cursor/backspace/pegar + porcentaje natural
        let edit1 = SincroniaFormato.procesarEdicionPesos(textoActual: "", rango: NSRange(location: 0, length: 0), reemplazo: "35000")
        XCTAssertEqual(edit1.textoFormateado, "$35.000")
        XCTAssertEqual(edit1.valor, 35000)
        XCTAssertFalse(edit1.estaVacio)

        // Backspace sobre el separador "." en "$35.000" (posición 3, longitud 1) borra el dígito anterior -> "$3.000"
        let editBackspaceSep = SincroniaFormato.procesarEdicionPesos(textoActual: "$35.000", rango: NSRange(location: 3, length: 1), reemplazo: "")
        XCTAssertEqual(editBackspaceSep.textoFormateado, "$3.000")
        XCTAssertEqual(editBackspaceSep.valor, 3000)

        let editVacio = SincroniaFormato.procesarEdicionPesos(textoActual: "$0", rango: NSRange(location: 1, length: 1), reemplazo: "")
        XCTAssertTrue(editVacio.estaVacio)
        XCTAssertEqual(editVacio.valor, 0)
        XCTAssertEqual(editVacio.textoFormateado, "")

        let editPaste = SincroniaFormato.procesarEdicionPesos(textoActual: "", rango: NSRange(location: 0, length: 0), reemplazo: "$ 120.500 CLP")
        XCTAssertEqual(editPaste.textoFormateado, "$120.500")
        XCTAssertEqual(editPaste.valor, 120500)

        XCTAssertEqual(AnaliticaClinicaCalculator.formatearPorcentaje(100.0), "100 %")
        XCTAssertEqual(AnaliticaClinicaCalculator.formatearPorcentaje(12.5), "12,5 %")
        XCTAssertEqual(AnaliticaClinicaCalculator.formatearPorcentaje(0.0), "0 %")
    }

    func testPromptUX_Tributario1525HalfUpEscalaHistoricaYMixto() throws {
        // 1. Etiqueta 15,25 % (nunca 15,3 %)
        XCTAssertEqual(CalculadoraHonorarios.formatearTasaPorcentaje(basisPoints: 1525), "15,25 %")
        XCTAssertEqual(CalculadoraHonorarios.formatearTasaPorcentaje(1525), "15,25 %")
        XCTAssertTrue(RegimenBoletaSII.emisor.titulo.contains("15,25 %"))
        XCTAssertTrue(RegimenBoletaSII.receptor.titulo.contains("15,25 %"))
        XCTAssertFalse(RegimenBoletaSII.emisor.titulo.contains("15,3 %"))

        // 2. Casos numéricos exactos 2026 (half-up)
        let f2026 = santiago(2026, 12, 18, 12, 0)
        let d40 = CalculadoraHonorarios.calcularDesglose(desdeBruto: 40000, tipoDocumento: "bhe", tipoRetencion: "emisor", fecha: f2026)
        XCTAssertEqual(d40.retencion, 6100)
        XCTAssertEqual(d40.liquido, 33900)

        let d100 = CalculadoraHonorarios.calcularDesglose(desdeBruto: 100000, tipoDocumento: "bhe", tipoRetencion: "receptor", fecha: f2026)
        XCTAssertEqual(d100.retencion, 15250)
        XCTAssertEqual(d100.liquido, 84750)

        // 85.000 * 15,25% = 12.962,5 -> half-up = 12.963 -> líquido = 72.037
        let d85 = CalculadoraHonorarios.calcularDesglose(desdeBruto: 85000, tipoDocumento: "bhe", tipoRetencion: "receptor", fecha: f2026)
        XCTAssertEqual(d85.retencion, 12963)
        XCTAssertEqual(d85.liquido, 72037)

        // 3. Escala histórica Ley N° 21.133
        XCTAssertEqual(CalculadoraHonorarios.tasaRetencionBasisPoints(para: santiago(2019, 6, 1, 12, 0)), 1000)
        XCTAssertEqual(CalculadoraHonorarios.tasaRetencionBasisPoints(para: santiago(2020, 6, 1, 12, 0)), 1075)
        XCTAssertEqual(CalculadoraHonorarios.tasaRetencionBasisPoints(para: santiago(2021, 6, 1, 12, 0)), 1150)
        XCTAssertEqual(CalculadoraHonorarios.tasaRetencionBasisPoints(para: santiago(2022, 6, 1, 12, 0)), 1225)
        XCTAssertEqual(CalculadoraHonorarios.tasaRetencionBasisPoints(para: santiago(2023, 6, 1, 12, 0)), 1300)
        XCTAssertEqual(CalculadoraHonorarios.tasaRetencionBasisPoints(para: santiago(2024, 6, 1, 12, 0)), 1375)
        XCTAssertEqual(CalculadoraHonorarios.tasaRetencionBasisPoints(para: santiago(2025, 6, 1, 12, 0)), 1450)
        XCTAssertEqual(CalculadoraHonorarios.tasaRetencionBasisPoints(para: f2026), 1525)
        XCTAssertEqual(CalculadoraHonorarios.tasaRetencionBasisPoints(para: santiago(2027, 6, 1, 12, 0)), 1600)
        XCTAssertEqual(CalculadoraHonorarios.tasaRetencionBasisPoints(para: santiago(2028, 6, 1, 12, 0)), 1700)

        // 4. Pago confirmado vs estimado y multi-tasa sin asignar un único %
        let pac = Paciente(nombre: "Paciente Fiscal", valorSesion: 100000)
        let pagoEmitido2025 = Pago(
            pacienteID: pac.id,
            nombrePaciente: pac.nombre,
            fecha: santiago(2025, 8, 10, 10, 0),
            monto: 100000,
            boletaEmitida: true,
            folioBoleta: 42,
            retencionSII: 14500,
            montoBruto: 100000,
            tipoDocumento: "bhe",
            tipoRetencion: "emisor"
        )
        pagoEmitido2025.fechaEmisionBoleta = santiago(2025, 8, 10, 11, 0)
        pagoEmitido2025.tasaRetencionBasisPoints = 1450
        let detEmitido = pagoEmitido2025.desgloseTributarioDetallado
        XCTAssertTrue(detEmitido.esConfirmado)
        XCTAssertEqual(detEmitido.retencion, 14500)
        XCTAssertEqual(detEmitido.etiquetaImpuesto, "Retención SII (14,50 %)")
        XCTAssertEqual(detEmitido.etiquetaLiquido, "Líquido")

        let prevReg = UserDefaults.standard.string(forKey: "prof_sii_regimen")
        defer {
            if let prevReg { UserDefaults.standard.set(prevReg, forKey: "prof_sii_regimen") }
            else { UserDefaults.standard.removeObject(forKey: "prof_sii_regimen") }
        }
        UserDefaults.standard.set(RegimenBoletaSII.emisor.rawValue, forKey: "prof_sii_regimen")
        let pagoSinBoleta2026 = Pago(
            pacienteID: pac.id,
            nombrePaciente: pac.nombre,
            fecha: santiago(2026, 5, 10, 10, 0),
            monto: 100000,
            boletaEmitida: false
        )
        let detEstimado = pagoSinBoleta2026.desgloseTributarioDetallado
        XCTAssertFalse(detEstimado.esConfirmado)
        XCTAssertEqual(detEstimado.retencion, 15250)
        XCTAssertEqual(detEstimado.etiquetaImpuesto, "Pago provisional estimado (15,25 %)")
        XCTAssertEqual(detEstimado.etiquetaLiquido, "Líquido estimado")

        let resumenMixto = SincroniaMetricasConsulta.calcular(
            citas: [],
            pagos: [pagoEmitido2025, pagoSinBoleta2026],
            pacientes: [pac],
            bloqueos: [],
            inicioPeriodo: santiago(2025, 1, 1, 0, 0),
            finExclusivoPeriodo: santiago(2027, 1, 1, 0, 0),
            ahora: f2026
        )
        XCTAssertEqual(resumenMixto.retencionSIIConfirmada, 14500)
        XCTAssertEqual(resumenMixto.retencionSIIEstimada, 15250)
        XCTAssertEqual(resumenMixto.tasasRetencionAplicadasBps, [1450, 1525])
    }

    func testPromptUX_PrimeraSesionOpcionalImportacionYPreservacion() throws {
        let pacSinFecha = Paciente(nombre: "Nuevo Sin Antecedente")
        XCTAssertNil(pacSinFecha.fechaPrimeraSesion)
        XCTAssertTrue(pacSinFecha.fechaPrimeraSesionSinAntecedente)

        let sinCita = SincroniaPacientesDominio.primeraSesionEfectiva(para: pacSinFecha, citas: [])
        XCTAssertNil(sinCita.fecha)
        XCTAssertNil(sinCita.citaOrigen)

        let citaRealizada = Cita(pacienteID: pacSinFecha.id, nombrePaciente: pacSinFecha.nombre, fecha: santiago(2026, 3, 2, 10, 0), estado: .realizada)
        let conCita = SincroniaPacientesDominio.primeraSesionEfectiva(para: pacSinFecha, citas: [citaRealizada])
        XCTAssertEqual(conCita.fecha, citaRealizada.fecha)
        XCTAssertEqual(conCita.citaOrigen?.id, citaRealizada.id)

        let refHoy = santiago(2026, 12, 18, 12, 0)
        let planilla = """
        Nombre;RUT;Teléfono;Correo;Valor sesión;Modalidad;Fecha de primera sesión
        Ana Histórica;16.420.315-8;+56911112222;ana@test.cl;40000;Presencial;14/03/2024
        Beto Excel Serial;17.531.246-3;;;35000;Online;45365
        Carla Sin Fecha;18.642.135-3;;;35000;Presencial;
        Diego Fecha Mala;19.753.246-7;;;35000;Presencial;31/02/2024
        Elena Futura;15.111.222-6;;;35000;Presencial;01/01/2029
        """
        let filas = ProcesadorPacientes.parsearFilas(desde: planilla)
        let prev = ProcesadorPacientes.previsualizar(filas: filas, existentes: [], referenciaHoy: refHoy)
        XCTAssertEqual(prev.nuevos.count, 3)
        XCTAssertEqual(prev.filasConErrores.count, 2)
        if prev.filasConErrores.count >= 2 {
            XCTAssertTrue(prev.filasConErrores[0].contains("Fila 5") && prev.filasConErrores[0].contains("Diego"))
            XCTAssertTrue(prev.filasConErrores[1].contains("Fila 6") && prev.filasConErrores[1].contains("Elena"))
        }

        let fAna = try XCTUnwrap(prev.nuevos[0].fechaPrimeraSesion)
        XCTAssertEqual(cal.dateComponents([.year, .month, .day], from: fAna), DateComponents(year: 2024, month: 3, day: 14))
        let fBeto = try XCTUnwrap(prev.nuevos[1].fechaPrimeraSesion)
        XCTAssertEqual(cal.dateComponents([.year, .month, .day], from: fBeto), DateComponents(year: 2024, month: 3, day: 14))
        XCTAssertNil(prev.nuevos[2].fechaPrimeraSesion)

        // Al actualizar con celda vacía conserva fechaPrimeraSesion existente
        let existente = Paciente(
            nombre: "Ana Histórica",
            fechaPrimeraSesion: fAna,
            fechaPrimeraSesionSinAntecedente: false
        )
        ProcesadorPacientes.actualizarExistenteConservandoFechas(existente, con: prev.nuevos[2])
        XCTAssertEqual(existente.fechaPrimeraSesion, fAna)
        XCTAssertFalse(existente.fechaPrimeraSesionSinAntecedente)
    }

    func testPromptUX_ProximoHorarioDisponible2319YBloqueos() throws {
        // Viernes 18 dic 2026 a las 23:19 -> debe avanzar al próximo día hábil configurado (Lunes 21 dic 09:00)
        let viernes2319 = santiago(2026, 12, 18, 23, 19)
        let slotLunes = SincroniaAgendaDominio.proximoHorarioDisponible(
            schedule: [:],
            duracionMin: 50,
            citas: [],
            bloqueos: [],
            ahora: viernes2319
        )
        let lunesEsperado = santiago(2026, 12, 21, 9, 0)
        XCTAssertEqual(slotLunes, lunesEsperado)

        // Si Lunes 09:00 está ocupado por cita y 09:30 bloqueado, sugiere Lunes 10:30
        let pac = Paciente(nombre: "Slot Test")
        let c0900 = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: santiago(2026, 12, 21, 9, 0), duracion: 50)
        let b0930 = BloqueoAgenda(fechaInicio: santiago(2026, 12, 21, 9, 30), duracionMinutos: 60, motivo: "Reunión")
        let slotLibre = SincroniaAgendaDominio.proximoHorarioDisponible(
            schedule: [:],
            duracionMin: 50,
            citas: [c0900],
            bloqueos: [b0930],
            ahora: viernes2319
        )
        XCTAssertEqual(slotLibre, santiago(2026, 12, 21, 10, 30))

        // Si todos los días están bloqueados, retorna nil para fallback manual
        let bloqueoLargo = BloqueoAgenda(fechaInicio: santiago(2026, 12, 21, 0, 0), duracionMinutos: 60 * 24 * 30, motivo: "Vacaciones")
        let sinSlot = SincroniaAgendaDominio.proximoHorarioDisponible(
            schedule: [:],
            duracionMin: 50,
            citas: [],
            bloqueos: [bloqueoLargo],
            ahora: viernes2319,
            maxDiasBusqueda: 10
        )
        XCTAssertNil(sinSlot)
    }

    func testPromptUX_AnticiposDicEneForecastParcialCanceladasYMemsajesTokens() throws {
        let ahora = santiago(2026, 12, 18, 12, 0)
        let rangoDic = SincroniaMetricasConsulta.rangoPeriodo(modo: .mes, fechaAncla: ahora)
        let configSII = ConfiguracionSIIEvaluacion(regimen: .emisor, rutEmisor: "12.345.678-5", tieneClaveSII: true, requerirClaveEnApp: true)

        let p1 = Paciente(nombre: "Andrea Enero", rut: "16.420.315-8", valorSesion: 50000)
        let p2 = Paciente(nombre: "Bruno Parcial", rut: "17.531.246-3", valorSesion: 50000)
        let p3 = Paciente(nombre: "Carla Cancelada", rut: "18.642.135-3", valorSesion: 40000)

        // Dos sesiones agendadas en Dic (futura en dic) + Ene (para orden cronológico)
        let cEne = Cita(pacienteID: p1.id, nombrePaciente: p1.nombre, fecha: santiago(2027, 1, 5, 10, 0), duracion: 50, estado: .agendada)
        let cDic22 = Cita(pacienteID: p2.id, nombrePaciente: p2.nombre, fecha: santiago(2026, 12, 22, 15, 0), duracion: 50, estado: .agendada)
        let cDic28 = Cita(pacienteID: p3.id, nombrePaciente: p3.nombre, fecha: santiago(2026, 12, 28, 16, 0), duracion: 50, estado: .agendada)
        let cCancelada = Cita(pacienteID: p3.id, nombrePaciente: p3.nombre, fecha: santiago(2026, 12, 14, 10, 0), duracion: 50, estado: .cancelada)

        // Dos anticipos que suman $85.000 ($45.000 en cEne + $40.000 parcial en cDic22 -> queda $10.000 pendiente en cDic22 + $40.000 en cDic28 = $50.000 previstos en Dic; más si arancel cDic22 fuera $120.000 o similar)
        let pay1 = Pago(pacienteID: p1.id, nombrePaciente: p1.nombre, citaID: cEne.id, fecha: santiago(2026, 12, 18, 10, 0), monto: 45000)
        let pay2 = Pago(pacienteID: p2.id, nombrePaciente: p2.nombre, citaID: cDic22.id, fecha: santiago(2026, 12, 18, 11, 0), monto: 40000)
        let payCancelada = Pago(pacienteID: p3.id, nombrePaciente: p3.nombre, citaID: cCancelada.id, fecha: santiago(2026, 12, 14, 11, 0), monto: 40000)

        let res = SincroniaMetricasConsulta.calcular(
            citas: [cEne, cDic22, cDic28, cCancelada],
            pagos: [pay1, pay2, payCancelada],
            pacientes: [p1, p2, p3],
            bloqueos: [],
            inicioPeriodo: rangoDic.inicio,
            finExclusivoPeriodo: rangoDic.finExclusivo,
            configSII: configSII,
            ahora: ahora
        )

        XCTAssertEqual(res.pagosAnticipadosMonto, 85000)
        XCTAssertEqual(res.pagosAnticipadosCount, 2)
        // Anticipos ordenados ascendentemente por fecha de sesión (cDic22 antes de cEne)
        XCTAssertEqual(res.pagosAnticipadosEnEsperaBoleta.map(\.pago.id), [pay2.id, pay1.id])
        // Previstos en Dic incluye saldo faltante de cDic22 ($10.000 tras anticipo $40.000) + cDic28 ($40.000) = $50.000
        XCTAssertEqual(res.montoIngresosPrevistosPeriodo, 50000)
        // Pago en cita cancelada se separa de pagos sin sesión asociada
        XCTAssertTrue(res.pagosSinCitaSinBoleta.isEmpty)
        XCTAssertEqual(res.pagosCanceladasSinBoleta.map(\.pago.id), [payCancelada.id])

        // Round-trip lossless de tokens en plantillas de mensajes sin mostrar llaves ni romper saltos de línea
        for tipo in TipoPlantillaMensaje.allCases {
            let raw = tipo.textoPorDefecto
            let visual = TipoPlantillaMensaje.visualizarTokensParaEdicion(raw)
            XCTAssertFalse(visual.contains("{"))
            XCTAssertFalse(visual.contains("}"))
            let roundTrip = TipoPlantillaMensaje.serializarDesdeEdicion(visual)
            XCTAssertEqual(roundTrip, raw)
        }
    }

    func testUniformidad_CalendarioPuntosYAgendaVaciaSinDuplicados() throws {
        let diaVacio = santiago(2026, 12, 23, 10, 0)
        let diaConBloqueo = santiago(2026, 12, 24, 10, 0)
        let diaConCancelada = santiago(2026, 12, 25, 10, 0)
        let diaExterno = santiago(2026, 12, 26, 10, 0)

        let pac = Paciente(nombre: "Agenda Test")
        let citaCancelada = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: diaConCancelada, duracion: 50, estado: .cancelada)
        let citaMovida = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: diaVacio, duracion: 50, estado: .agendada)
        let bloqueo = BloqueoAgenda(fechaInicio: santiago(2026, 12, 24, 13, 0), duracionMinutos: 120, motivo: "Almuerzo")
        let externo = SincroniaExternalBusyEvent(
            id: "ext-1",
            source: "google",
            calendarName: "Personal",
            title: "Control médico",
            start: santiago(2026, 12, 26, 9, 0),
            end: santiago(2026, 12, 26, 10, 0),
            allDay: false
        )

        // Día sin actividades (ni siquiera al seleccionarlo debe generar indicador)
        let actVacio = SincroniaAgendaDominio.actividadesVisiblesEnDia(diaVacio, citas: [citaCancelada], bloqueos: [bloqueo], externos: [externo])
        XCTAssertFalse(actVacio.tieneActividadVisible)
        XCTAssertEqual(actVacio.resumenSubtitulo, "Sin actividades programadas")

        // Día solo con cita cancelada tampoco muestra punto
        let actCancelada = SincroniaAgendaDominio.actividadesVisiblesEnDia(diaConCancelada, citas: [citaCancelada], bloqueos: [bloqueo], externos: [externo])
        XCTAssertFalse(actCancelada.tieneActividadVisible)
        XCTAssertEqual(actCancelada.resumenSubtitulo, "Sin actividades programadas")

        // Día con bloqueo visible cuenta en calendario y conteo (C02 + C06)
        let actBloqueo = SincroniaAgendaDominio.actividadesVisiblesEnDia(diaConBloqueo, citas: [citaCancelada], bloqueos: [bloqueo], externos: [externo])
        XCTAssertTrue(actBloqueo.tieneActividadVisible)
        XCTAssertTrue(actBloqueo.tieneBloqueos)
        XCTAssertEqual(actBloqueo.bloqueosCount, 1)
        XCTAssertEqual(actBloqueo.resumenSubtitulo, "1 bloqueo")

        // Día con evento externo cuenta en calendario y resumen
        let actExterno = SincroniaAgendaDominio.actividadesVisiblesEnDia(diaExterno, citas: [], bloqueos: [], externos: [externo])
        XCTAssertTrue(actExterno.tieneActividadVisible)
        XCTAssertTrue(actExterno.tieneExternos)
        XCTAssertEqual(actExterno.resumenSubtitulo, "1 evento externo")

        // Mover la última cita de diaVacio a otro día actualiza ambos indicadores (D.2 / C06)
        let diaDestino = santiago(2026, 12, 29, 16, 0)
        let actAntesOrigen = SincroniaAgendaDominio.actividadesVisiblesEnDia(diaVacio, citas: [citaMovida], bloqueos: [])
        XCTAssertTrue(actAntesOrigen.tieneActividadVisible)
        XCTAssertEqual(actAntesOrigen.resumenSubtitulo, "1 sesión")

        citaMovida.fecha = diaDestino
        let actDespuesOrigen = SincroniaAgendaDominio.actividadesVisiblesEnDia(diaVacio, citas: [citaMovida], bloqueos: [])
        let actDespuesDestino = SincroniaAgendaDominio.actividadesVisiblesEnDia(diaDestino, citas: [citaMovida], bloqueos: [])
        XCTAssertFalse(actDespuesOrigen.tieneActividadVisible)
        XCTAssertEqual(actDespuesOrigen.resumenSubtitulo, "Sin actividades programadas")
        XCTAssertTrue(actDespuesDestino.tieneActividadVisible)
        XCTAssertEqual(actDespuesDestino.resumenSubtitulo, "1 sesión")
    }

    func testUniformidad_AnticiposSingularPluralMixtoDuracionBloqueoYPorcentajeNBSP() throws {
        // 1. Cero anticipos
        let cero = SincroniaMetricasConsulta.presentacionAnticipos(
            ingresosRecibidosBruto: 40000,
            pagosAnticipadosMonto: 0,
            pagosAnticipadosCount: 0,
            totalPagosPeriodo: 1
        )
        XCTAssertNil(cero.textoCorto)
        XCTAssertFalse(cero.todosSonAnticipos)

        // 2. Un único pago anticipado (singular sin repetir total)
        let uno = SincroniaMetricasConsulta.presentacionAnticipos(
            ingresosRecibidosBruto: 45000,
            pagosAnticipadosMonto: 45000,
            pagosAnticipadosCount: 1,
            totalPagosPeriodo: 1
        )
        XCTAssertTrue(uno.todosSonAnticipos)
        XCTAssertEqual(uno.textoCorto, "1 pago anticipado")

        // 3. Dos anticipos por $85.000 (plural sin repetir $85.000) + $110.000 previstos y 0 realizadas
        let ahora = santiago(2026, 12, 20, 11, 0)
        let rango = SincroniaMetricasConsulta.rangoPeriodo(modo: .mes, fechaAncla: ahora)
        let config = ConfiguracionSIIEvaluacion(regimen: .emisor, rutEmisor: "16.890.421-5", tieneClaveSII: true, requerirClaveEnApp: true)

        let pA = Paciente(nombre: "Pac A", valorSesion: 40000)
        let pB = Paciente(nombre: "Pac B", valorSesion: 45000)
        let pC = Paciente(nombre: "Pac C", valorSesion: 40000)
        let pD = Paciente(nombre: "Pac D", valorSesion: 35000)
        let pE = Paciente(nombre: "Pac E", valorSesion: 35000)

        let c1 = Cita(pacienteID: pA.id, nombrePaciente: pA.nombre, fecha: santiago(2026, 12, 22, 10, 0), estado: .agendada)
        let c2 = Cita(pacienteID: pB.id, nombrePaciente: pB.nombre, fecha: santiago(2026, 12, 23, 10, 0), estado: .agendada)
        let c3 = Cita(pacienteID: pC.id, nombrePaciente: pC.nombre, fecha: santiago(2026, 12, 24, 10, 0), estado: .agendada)
        let c4 = Cita(pacienteID: pD.id, nombrePaciente: pD.nombre, fecha: santiago(2026, 12, 28, 10, 0), estado: .agendada)
        let c5 = Cita(pacienteID: pE.id, nombrePaciente: pE.nombre, fecha: santiago(2026, 12, 29, 10, 0), estado: .agendada)

        let pag1 = Pago(pacienteID: pA.id, nombrePaciente: pA.nombre, citaID: c1.id, fecha: santiago(2026, 12, 18, 12, 0), monto: 40000)
        let pag2 = Pago(pacienteID: pB.id, nombrePaciente: pB.nombre, citaID: c2.id, fecha: santiago(2026, 12, 19, 12, 0), monto: 45000)

        let resPuro = SincroniaMetricasConsulta.calcular(
            citas: [c1, c2, c3, c4, c5],
            pagos: [pag1, pag2],
            pacientes: [pA, pB, pC, pD, pE],
            bloqueos: [],
            inicioPeriodo: rango.inicio,
            finExclusivoPeriodo: rango.finExclusivo,
            configSII: config,
            ahora: ahora
        )
        XCTAssertEqual(resPuro.ingresosRecibidosBruto, 85000)
        XCTAssertEqual(resPuro.pagosAnticipadosMonto, 85000)
        XCTAssertEqual(resPuro.pagosAnticipadosCount, 2)
        XCTAssertEqual(resPuro.realizadasPeriodo.count, 0)
        XCTAssertNil(resPuro.promedioPorSesionRealizada)
        XCTAssertEqual(resPuro.boletasEmitidas.count, 0)
        XCTAssertEqual(resPuro.montoPorCobrarGlobal, 0)
        XCTAssertEqual(resPuro.montoIngresosPrevistosPeriodo, 110000)
        XCTAssertEqual(resPuro.retencionSIIEstimada, 12963)
        XCTAssertEqual(resPuro.ingresosRecibidosLiquido, 72037)

        let presDos = SincroniaMetricasConsulta.presentacionAnticipos(
            ingresosRecibidosBruto: resPuro.ingresosRecibidosBruto,
            pagosAnticipadosMonto: resPuro.pagosAnticipadosMonto,
            pagosAnticipadosCount: resPuro.pagosAnticipadosCount,
            totalPagosPeriodo: resPuro.pagosPeriodo.count
        )
        XCTAssertTrue(presDos.todosSonAnticipos)
        XCTAssertEqual(presDos.textoCorto, "2 pagos anticipados")

        // 4. Ingresos mixtos
        let mixto = SincroniaMetricasConsulta.presentacionAnticipos(
            ingresosRecibidosBruto: 85000,
            pagosAnticipadosMonto: 45000,
            pagosAnticipadosCount: 1,
            totalPagosPeriodo: 2
        )
        XCTAssertFalse(mixto.todosSonAnticipos)
        XCTAssertEqual(mixto.textoCorto, "Incluye $45.000 en anticipos")

        // 5. NBSP en porcentaje (C10) y duración de bloqueo (C09)
        XCTAssertEqual(CalculadoraHonorarios.formatearTasaPorcentajeNoBreak(basisPoints: 1525), "15,25\u{00A0}%")
        XCTAssertEqual(CalculadoraHonorarios.formatearTasaPorcentajeNoBreak(basisPoints: 1450), "14,50\u{00A0}%")
        XCTAssertEqual(SincroniaFormato.duracionBloqueo(45), "Duración: 45 min")
        XCTAssertEqual(SincroniaFormato.duracionBloqueo(60), "Duración: 1 hora")
        XCTAssertEqual(SincroniaFormato.duracionBloqueo(90), "Duración: 1 h 30 min")
        XCTAssertEqual(SincroniaFormato.duracionBloqueo(120), "Duración: 2 horas")
    }

    func testP02BloqueoAsistenciaSesionesFuturas_TodosLosCasos() throws {
        let base = santiago(2026, 12, 20, 18, 0)
        let pac = Paciente(nombre: "Pac P02", rut: "16.420.315-8", valorSesion: 35000)
        context.insert(pac)

        func probarRechazo(_ cita: Cita, ahora: Date, file: StaticString = #filePath, line: UInt = #line) {
            XCTAssertTrue(SincroniaReglasSesion.esSesionFutura(cita, ahora: ahora), file: file, line: line)
            XCTAssertFalse(SincroniaReglasSesion.permiteRegistrarAsistencia(cita, ahora: ahora), file: file, line: line)
            XCTAssertThrowsError(
                try SincroniaReglasSesion.validarYAplicarEstado(cita, nuevoEstado: .realizada, cobrarInasistencia: false, ahora: ahora),
                file: file,
                line: line
            )
            XCTAssertEqual(cita.estado, .agendada, file: file, line: line)
            XCTAssertThrowsError(
                try SincroniaReglasSesion.validarYAplicarEstado(cita, nuevoEstado: .inasistencia, cobrarInasistencia: true, ahora: ahora),
                file: file,
                line: line
            )
            XCTAssertEqual(cita.estado, .agendada, file: file, line: line)
            XCTAssertFalse(cita.cobrarInasistencia, file: file, line: line)
        }

        // 1. Mañana y +10 min y -1 s
        let manana = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: santiago(2026, 12, 21, 10, 0), duracion: 45)
        let en10Min = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: base.addingTimeInterval(600), duracion: 45)
        let enMenos1Seg = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: base.addingTimeInterval(1), duracion: 45)
        probarRechazo(manana, ahora: base)
        probarRechazo(en10Min, ahora: base)
        probarRechazo(enMenos1Seg, ahora: base)

        // Cancelar sesión futura sí está permitido y preserva pagos anticipados
        let anticipo = Pago(pacienteID: pac.id, nombrePaciente: pac.nombre, citaID: manana.id, monto: 35000)
        context.insert(anticipo)
        XCTAssertNoThrow(try SincroniaReglasSesion.validarYAplicarEstado(manana, nuevoEstado: .cancelada, cobrarInasistencia: false, ahora: base))
        XCTAssertEqual(manana.estado, .cancelada)
        XCTAssertEqual(anticipo.monto, 35000)

        // 2. Exact start y pasada
        let exacta = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: base, duracion: 45)
        XCTAssertTrue(SincroniaReglasSesion.permiteRegistrarAsistencia(exacta, ahora: base))
        XCTAssertNoThrow(try SincroniaReglasSesion.validarYAplicarEstado(exacta, nuevoEstado: .realizada, cobrarInasistencia: false, ahora: base))
        XCTAssertEqual(exacta.estado, .realizada)

        let pasada = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: base.addingTimeInterval(-3600), duracion: 45)
        XCTAssertTrue(SincroniaReglasSesion.permiteRegistrarAsistencia(pasada, ahora: base))

        // 3. Reagendada al futuro bloquea asistencia
        pasada.fecha = santiago(2026, 12, 22, 11, 0)
        probarRechazo(pasada, ahora: base)

        // 4. Cruce de medianoche en America/Santiago
        let antesMedianoche = santiago(2026, 12, 20, 23, 55)
        let sesionMadrugada = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: santiago(2026, 12, 21, 0, 5), duracion: 45)
        probarRechazo(sesionMadrugada, ahora: antesMedianoche)
        XCTAssertTrue(SincroniaReglasSesion.permiteRegistrarAsistencia(sesionMadrugada, ahora: santiago(2026, 12, 21, 0, 5)))

        // 5. Cambio de hora DST Chile (septiembre 2026)
        let preDST = santiago(2026, 9, 5, 23, 30)
        let postDST = cal.date(byAdding: .hour, value: 2, to: preDST)!
        let citaDST = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: postDST, duracion: 45)
        probarRechazo(citaDST, ahora: preDST)
        XCTAssertTrue(SincroniaReglasSesion.permiteRegistrarAsistencia(citaDST, ahora: postDST))
    }

    func testP03ClasificacionErroresYRetencion2026() throws {
        // Retención legal exacta
        XCTAssertEqual(CalculadoraHonorarios.tasaRetencionBasisPoints(para: santiago(2025, 6, 1)), 1450)
        XCTAssertEqual(CalculadoraHonorarios.tasaRetencionBasisPoints(para: santiago(2026, 12, 20)), 1525)
        XCTAssertEqual(CalculadoraHonorarios.tasaRetencionBasisPoints(para: santiago(2027, 1, 1)), 1600)
        XCTAssertEqual(CalculadoraHonorarios.tasaRetencionBasisPoints(para: santiago(2028, 1, 1)), 1700)
        XCTAssertEqual(CalculadoraHonorarios.calcularRetencion(desdeBruto: 35000, fecha: santiago(2026, 12, 20)), 5338)

        // Clasificación de errores PRO, fallo claro e incierto
        let errPro = SincroniaBHEService.clasificarErrorEmision(
            SincroniaBHEService.BHEClientError.requierePro("Requiere PRO"),
            simuloProDebug: false,
            tieneSuscripcionAppStoreActiva: false
        )
        XCTAssertTrue(errPro.requierePro)
        XCTAssertEqual(errPro.mensaje, "El pago quedó guardado. Para emitir la boleta necesitas una suscripción activa a Sincronía PRO.")

        let errIncierto = SincroniaBHEService.clasificarErrorEmision(
            SincroniaBHEService.BHEClientError.emisionPorVerificar("Timeout"),
            simuloProDebug: false,
            tieneSuscripcionAppStoreActiva: true
        )
        XCTAssertTrue(errIncierto.esPorVerificar)
        XCTAssertFalse(errIncierto.requierePro)
        XCTAssertEqual(errIncierto.mensaje, "No pudimos confirmar la emisión. Revisa el estado de la boleta antes de volver a intentarlo.")

        let errClaro = SincroniaBHEService.clasificarErrorEmision(
            SincroniaBHEService.BHEClientError.rechazoSII("Clave SII inválida"),
            simuloProDebug: false,
            tieneSuscripcionAppStoreActiva: true
        )
        XCTAssertFalse(errClaro.esPorVerificar)
        XCTAssertFalse(errClaro.requierePro)
        XCTAssertEqual(errClaro.mensaje, "El pago quedó guardado. No pudimos emitir la boleta. Puedes volver a intentarlo desde Boletas.")
        XCTAssertEqual(errClaro.detalleTecnico, "Clave SII inválida")

        // Persistencia de emisión pendiente de verificación (anti-duplicación)
        let pid = UUID()
        SincroniaBHEService.shared.limpiarEmisionPendienteVerificacion(para: pid)
        XCTAssertNil(SincroniaBHEService.shared.emisionPendienteVerificacion(para: pid))
        SincroniaBHEService.shared.marcarEmisionPendienteVerificacion(pagoID: pid, jobID: "job-123", idempotencyKey: "pago-\(pid.uuidString)")
        let rec = SincroniaBHEService.shared.emisionPendienteVerificacion(para: pid)
        XCTAssertEqual(rec?.jobID, "job-123")
        SincroniaBHEService.shared.limpiarEmisionPendienteVerificacion(para: pid)
        XCTAssertNil(SincroniaBHEService.shared.emisionPendienteVerificacion(para: pid))
    }

    func testP14HoraFocoInicialDia_YP23DuracionMinutos() throws {
        let hoy = santiago(2026, 12, 20, 18, 0)
        let manana = santiago(2026, 12, 21, 9, 0)
        let rango = 8...21

        XCTAssertEqual(
            SincroniaAgendaDominio.horaFocoInicialDia(fechaDia: hoy, citasDelDia: [], bloqueosDelDia: [], externosTimedDelDia: [], rangoHoras: rango, ahora: hoy),
            16
        )
        XCTAssertEqual(
            SincroniaAgendaDominio.horaFocoInicialDia(fechaDia: manana, citasDelDia: [], bloqueosDelDia: [], externosTimedDelDia: [], rangoHoras: rango, ahora: hoy),
            8
        )
        let pac = Paciente(nombre: "Pac Agenda", valorSesion: 35000)
        let cita16 = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: santiago(2026, 12, 21, 16, 0), duracion: 45)
        XCTAssertEqual(
            SincroniaAgendaDominio.horaFocoInicialDia(fechaDia: manana, citasDelDia: [cita16], bloqueosDelDia: [], externosTimedDelDia: [], rangoHoras: rango, ahora: hoy),
            15
        )
        let bloqueo10 = BloqueoAgenda(fechaInicio: santiago(2026, 12, 21, 10, 0), duracionMinutos: 60, motivo: "Reunión")
        XCTAssertEqual(
            SincroniaAgendaDominio.horaFocoInicialDia(fechaDia: manana, citasDelDia: [cita16], bloqueosDelDia: [bloqueo10], externosTimedDelDia: [], rangoHoras: rango, ahora: hoy),
            9
        )

        XCTAssertEqual(AnaliticaClinicaCalculator.formatearDuracionMinutos(0), "0 min")
        XCTAssertEqual(AnaliticaClinicaCalculator.formatearDuracionMinutos(45), "45 min")
        XCTAssertEqual(AnaliticaClinicaCalculator.formatearDuracionMinutos(60), "1 h")
        XCTAssertEqual(AnaliticaClinicaCalculator.formatearDuracionMinutos(90), "1 h 30 min")
        XCTAssertEqual(AnaliticaClinicaCalculator.formatearDuracionMinutos(765), "12 h 45 min")

        let cRealizada45 = Cita(pacienteID: pac.id, nombrePaciente: pac.nombre, fecha: santiago(2026, 12, 10, 10, 0), duracion: 45, estado: .realizada)
        let rMes = SincroniaMetricasConsulta.rangoPeriodo(modo: .mes, fechaAncla: hoy)
        let calc45 = AnaliticaClinicaCalculator.calcular(
            citas: [cRealizada45],
            pagos: [],
            pacientes: [pac],
            bloqueos: [],
            inicioPeriodo: rMes.inicio,
            finExclusivoPeriodo: rMes.finExclusivo,
            horarioSemanalAgendaPublica: nil,
            metaSemanalManual: 24,
            ahora: hoy
        )
        XCTAssertEqual(calc45.minutosRealizados, 45)
        XCTAssertEqual(AnaliticaClinicaCalculator.formatearDuracionMinutos(calc45.minutosRealizados), "45 min")
    }

    func testFlujoIntegralCierre_85k_a_120k_a_155k_YReconciliacionTributaria() throws {
        let ahora = santiago(2026, 12, 20, 11, 0)
        let rango = SincroniaMetricasConsulta.rangoPeriodo(modo: .mes, fechaAncla: ahora)
        let config = ConfiguracionSIIEvaluacion(regimen: .emisor, rutEmisor: "16.890.421-5", tieneClaveSII: true, requerirClaveEnApp: true)

        let pA = Paciente(nombre: "Pac A", rut: "16.420.315-8", valorSesion: 40000)
        let pB = Paciente(nombre: "Pac B", rut: "17.845.210-K", valorSesion: 45000)
        let pNew = Paciente(nombre: "Pac Cierre", rut: "19.204.518-5", valorSesion: 35000)
        [pA, pB, pNew].forEach { context.insert($0) }

        let cF1 = Cita(pacienteID: pA.id, nombrePaciente: pA.nombre, fecha: santiago(2026, 12, 22, 10, 0), duracion: 45, estado: .agendada)
        let cF2 = Cita(pacienteID: pB.id, nombrePaciente: pB.nombre, fecha: santiago(2026, 12, 23, 10, 0), duracion: 45, estado: .agendada)
        var nuevasSemanales: [Cita] = []
        for s in 0..<4 {
            let fecha = cal.date(byAdding: .day, value: (s * 7) + 1, to: ahora)!
            nuevasSemanales.append(Cita(pacienteID: pNew.id, nombrePaciente: pNew.nombre, fecha: fecha, duracion: 45, estado: .agendada))
        }
        let todasCitas = [cF1, cF2] + nuevasSemanales
        todasCitas.forEach { context.insert($0) }

        let pag1 = Pago(pacienteID: pA.id, nombrePaciente: pA.nombre, citaID: cF1.id, fecha: santiago(2026, 12, 18, 12, 0), monto: 40000)
        let pag2 = Pago(pacienteID: pB.id, nombrePaciente: pB.nombre, citaID: cF2.id, fecha: santiago(2026, 12, 19, 12, 0), monto: 45000)
        [pag1, pag2].forEach { context.insert($0) }

        // Paso 1: Base $85.000
        let res85 = SincroniaMetricasConsulta.calcular(citas: todasCitas, pagos: [pag1, pag2], pacientes: [pA, pB, pNew], bloqueos: [], inicioPeriodo: rango.inicio, finExclusivoPeriodo: rango.finExclusivo, configSII: config, ahora: ahora)
        XCTAssertEqual(res85.ingresosRecibidosBruto, 85000)
        XCTAssertEqual(res85.pagosPeriodoSinBoletaFuturasCount, 2)
        XCTAssertEqual(res85.pagosPeriodoSinBoletaRealizadasCount, 0)

        // Paso 2: Anticipo sobre sesión futura de $35.000 -> $120.000
        let cNew0 = nuevasSemanales[0]
        let pag3 = Pago(pacienteID: pNew.id, nombrePaciente: pNew.nombre, citaID: cNew0.id, fecha: santiago(2026, 12, 20, 11, 5), monto: 35000)
        context.insert(pag3)
        let res120 = SincroniaMetricasConsulta.calcular(citas: todasCitas, pagos: [pag1, pag2, pag3], pacientes: [pA, pB, pNew], bloqueos: [], inicioPeriodo: rango.inicio, finExclusivoPeriodo: rango.finExclusivo, configSII: config, ahora: ahora)
        XCTAssertEqual(res120.ingresosRecibidosBruto, 120000)
        XCTAssertEqual(res120.montoPorCobrarGlobal, 0)
        XCTAssertEqual(res120.boletasListasParaEmitir.count, 0)
        XCTAssertEqual(res120.pagosPeriodoSinBoletaFuturasCount, 3)

        // Paso 3: Sesión realizada + cobro $35.000 -> $155.000, promedio $35.000, saldo $0
        let cPasada = Cita(pacienteID: pNew.id, nombrePaciente: pNew.nombre, fecha: santiago(2026, 12, 15, 16, 0), duracion: 45, estado: .realizada)
        let pag4 = Pago(pacienteID: pNew.id, nombrePaciente: pNew.nombre, citaID: cPasada.id, fecha: santiago(2026, 12, 20, 11, 10), monto: 35000)
        context.insert(cPasada)
        context.insert(pag4)
        let citasFinal = todasCitas + [cPasada]
        let pagosFinal = [pag1, pag2, pag3, pag4]

        let res155 = SincroniaMetricasConsulta.calcular(citas: citasFinal, pagos: pagosFinal, pacientes: [pA, pB, pNew], bloqueos: [], inicioPeriodo: rango.inicio, finExclusivoPeriodo: rango.finExclusivo, configSII: config, ahora: ahora)
        XCTAssertEqual(res155.ingresosRecibidosBruto, 155000)
        XCTAssertEqual(res155.realizadasPeriodo.count, 1)
        XCTAssertEqual(res155.promedioPorSesionRealizada, 35000)
        XCTAssertEqual(res155.montoPorCobrarGlobal, 0)
        XCTAssertEqual(res155.analiticaClinica.minutosRealizados, 45)
        XCTAssertEqual(res155.pagosPeriodoSinBoletaRealizadasCount, 1)
        XCTAssertEqual(res155.pagosPeriodoSinBoletaFuturasCount, 3)
        XCTAssertEqual(res155.pagosPeriodoSinBoletaRealizadasCount + res155.pagosPeriodoSinBoletaFuturasCount, res155.boletasPendientesEnPagosPeriodoCount)

        // Paso 4: Emisión de boleta exitosa (simulada en modelo) -> 1 emitida y 3 pendientes en espera
        pag4.boletaEmitida = true
        pag4.folioBoleta = 404
        let resPostBoleta = SincroniaMetricasConsulta.calcular(citas: citasFinal, pagos: pagosFinal, pacientes: [pA, pB, pNew], bloqueos: [], inicioPeriodo: rango.inicio, finExclusivoPeriodo: rango.finExclusivo, configSII: config, ahora: ahora)
        XCTAssertEqual(resPostBoleta.boletasEmitidas.count, 1)
        XCTAssertEqual(resPostBoleta.boletasListasParaEmitir.count, 0)
        XCTAssertEqual(resPostBoleta.boletasEmitidasPeriodoCount, 1)
        XCTAssertEqual(resPostBoleta.boletasPendientesEnPagosPeriodoCount, 3)

        // Paso 5: Avanzar reloj después de cNew0, confirmar asistencia -> sin doble cobro ni deuda
        let ahoraDespues = santiago(2026, 12, 21, 15, 0)
        XCTAssertNoThrow(try SincroniaReglasSesion.validarYAplicarEstado(cNew0, nuevoEstado: .realizada, cobrarInasistencia: false, ahora: ahoraDespues))
        let resPostAvance = SincroniaMetricasConsulta.calcular(citas: citasFinal, pagos: pagosFinal, pacientes: [pA, pB, pNew], bloqueos: [], inicioPeriodo: rango.inicio, finExclusivoPeriodo: rango.finExclusivo, configSII: config, ahora: ahoraDespues)
        XCTAssertEqual(resPostAvance.ingresosRecibidosBruto, 155000, "No debe duplicar ingresos al confirmar sesión previamente pagada")
        XCTAssertEqual(resPostAvance.montoPorCobrarGlobal, 0, "No debe generar deuda en sesión pagada por anticipado")
        XCTAssertEqual(resPostAvance.boletasListasParaEmitir.map(\.pago.id), [pag3.id], "Habilita boleta del anticipo al realizarse la sesión")
    }

    func testSIIPortalAsistidoURLsYRegimen() {
        XCTAssertEqual(
            SIIAutomatorController.urlPortalHonorariosSII,
            "https://www.sii.cl/servicios_online/1040-1287.html",
            "Honorarios asistido debe usar la URL vigente 1040-1287.html y no 1039-1180.html (404)"
        )
        XCTAssertFalse(SIIAutomatorController.urlPortalHonorariosSII.contains("1039-1180.html"))
        XCTAssertEqual(
            SIIAutomatorController.urlPortalEBoletaSII,
            "https://eboleta.sii.cl/"
        )

        let datosBHE = DatosEmisionSIILocal(
            rutEmisor: "12.345.678-5",
            claveTributaria: "clave",
            rutReceptor: "18.765.432-1",
            nombreReceptor: "Paciente Prueba",
            direccionReceptor: "Santiago",
            correoReceptor: "paciente@ejemplo.cl",
            glosaPrestacion: "Sesión psicológica",
            monto: 40000,
            modalidad: "Online",
            nombrePaciente: "Paciente Prueba",
            tipoDocumentoAPI: "bhe",
            tipoRetencionAPI: "emisor"
        )
        XCTAssertFalse(datosBHE.esEBoleta)

        let datosEBoletaExenta = DatosEmisionSIILocal(
            rutEmisor: "76.123.456-7",
            claveTributaria: "clave",
            rutReceptor: "18.765.432-1",
            nombreReceptor: "Paciente Empresa",
            direccionReceptor: "Santiago",
            correoReceptor: "paciente@ejemplo.cl",
            glosaPrestacion: "Sesión psicológica",
            monto: 40000,
            modalidad: "Presencial",
            nombrePaciente: "Paciente Empresa",
            tipoDocumentoAPI: "eboleta_exenta",
            tipoRetencionAPI: "sin_retencion"
        )
        XCTAssertTrue(datosEBoletaExenta.esEBoleta)

        let datosEBoletaAfecta = DatosEmisionSIILocal(
            rutEmisor: "76.123.456-7",
            claveTributaria: "clave",
            rutReceptor: "18.765.432-1",
            nombreReceptor: "Paciente Empresa",
            direccionReceptor: "Santiago",
            correoReceptor: "paciente@ejemplo.cl",
            glosaPrestacion: "Sesión psicológica",
            monto: 40000,
            modalidad: "Presencial",
            nombrePaciente: "Paciente Empresa",
            tipoDocumentoAPI: "eboleta_afecta",
            tipoRetencionAPI: "sin_retencion"
        )
        XCTAssertTrue(datosEBoletaAfecta.esEBoleta)
    }
}
