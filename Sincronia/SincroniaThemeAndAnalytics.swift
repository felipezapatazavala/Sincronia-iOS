import SwiftUI

// MARK: - Preferencia de Apariencia (Modo Claro / Oscuro / Automático)

enum AparienciaApp: String, CaseIterable, Identifiable {
    case system = "system"
    case light = "light"
    case dark = "dark"

    static let defaultsKey = "apariencia_app"

    var id: String { rawValue }

    var titulo: String {
        switch self {
        case .system: return "Automático"
        case .light: return "Claro"
        case .dark: return "Oscuro"
        }
    }

    var descripcion: String {
        switch self {
        case .system: return "Sigue el ajuste de tu iPhone"
        case .light: return "Siempre claro"
        case .dark: return "Siempre oscuro"
        }
    }

    var icono: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.stars.fill"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

// MARK: - Configuración y Caché Local de Capacidad Clínica & Analítica

enum AnaliticaConfigStorage {
    static let keyMetaHorasSemanales = "analitica_meta_horas_semanales"
    static let defaultMetaHorasSemanales: Double = 30.0

    static var metaHorasSemanales: Double {
        get {
            let val = UserDefaults.standard.double(forKey: keyMetaHorasSemanales)
            return val > 0 ? val : defaultMetaHorasSemanales
        }
        set {
            let clamped = min(max(newValue, 1.0), 120.0)
            UserDefaults.standard.set(clamped, forKey: keyMetaHorasSemanales)
        }
    }
}

// MARK: - Motor de Cálculo para Analítica Clínica y Toma de Decisiones

enum FuenteHorasDisponibles: Equatable {
    case agendaPublica(horasSemanalesReferencia: Double)
    case metaManual(horasSemanales: Double)

    var descripcionCorta: String {
        switch self {
        case .agendaPublica(let h):
            return "Base: Agenda Pública (\(AnaliticaClinicaCalculator.formatearHoras(h)) h/sem)"
        case .metaManual(let h):
            return "Base: Meta manual (\(AnaliticaClinicaCalculator.formatearHoras(h)) h/sem)"
        }
    }
}

enum AnaliticaInsightAccion: Equatable {
    case regularizarCitasPasadas
    case verPorCobrar
    case configurarAgenda
    case compartirBooking
}

struct AnaliticaInsight: Identifiable {
    let id = UUID()
    let titulo: String
    let detalle: String
    let icono: String
    let color: Color
    var accion: AnaliticaInsightAccion? = nil
    var etiquetaAccion: String? = nil
}

struct ResumenAnaliticaClinica {
    let sesionesRealizadas: Int
    let sesionesAgendadas: Int
    let sesionesInasistencia: Int
    let sesionesCanceladas: Int
    let citasPasadasSinCerrar: Int
    let minutosRealizados: Int
    let minutosAgendados: Int
    let horasRealizadas: Double
    let horasAgendadas: Double
    let horasDisponiblesHastaHoy: Double
    let horasDisponiblesPeriodoTotal: Double
    let ocupacionEfectivaPct: Double
    let ocupacionComprometidaPct: Double
    let esPeriodoFuturoSinRealizadas: Bool
    let tasaCancelacionPct: Double
    let fuenteHoras: FuenteHorasDisponibles
    let promedioBrutoPorCobro: Int
    let promedioLiquidoPorCobro: Int
    let cobrosCount: Int
    let montoDeudaEfectiva: Int
    let sesionesDeudaEfectiva: Int
    let montoProyectadoAgendadas: Int
    let sesionesProyectadasAgendadas: Int
    let montoPasadasSinConfirmarGlobal: Int
    let sesionesPasadasSinConfirmarGlobal: Int
    let insights: [AnaliticaInsight]
}

enum AnaliticaClinicaCalculator {
    private static let calendarioChile: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "America/Santiago") ?? .current
        cal.firstWeekday = 2
        return cal
    }()

    static func formatearHoras(_ horas: Double) -> String {
        let redondeado = (horas * 10.0).rounded() / 10.0
        if abs(redondeado - redondeado.rounded()) < 0.05 {
            return String(Int(redondeado.rounded()))
        }
        return String(format: "%.1f", redondeado).replacingOccurrences(of: ".", with: ",")
    }

    static func formatearDuracionMinutos(_ minutos: Int) -> String {
        let limpio = max(0, minutos)
        if limpio < 60 {
            return "\(limpio) min"
        }
        let horas = limpio / 60
        let resto = limpio % 60
        if resto == 0 {
            return "\(horas) h"
        }
        return "\(horas) h \(resto) min"
    }

    static func formatearPorcentaje(_ pct: Double) -> String {
        let clamped = max(0.0, pct)
        let redondeado1 = (clamped * 10.0).rounded() / 10.0
        let entero = redondeado1.rounded()
        if abs(redondeado1 - entero) < 0.05 {
            return "\(Int(entero)) %"
        }
        return String(format: "%.1f", redondeado1).replacingOccurrences(of: ".", with: ",") + " %"
    }

    static func parsearHoraAMinutos(_ hhmm: String) -> Int? {
        let partes = hhmm.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: ":")
        guard partes.count == 2,
              let h = Int(partes[0]),
              let m = Int(partes[1]),
              (0...24).contains(h),
              (0...59).contains(m) else {
            return nil
        }
        if h == 24 && m > 0 { return nil }
        let total = h * 60 + m
        // En Agenda Pública 23:59 representa todo el día (1440 min).
        return (h == 23 && m == 59) ? 1440 : total
    }

    static func minutosSemanales(de schedule: [String: [WebBookingTimeWindowDTO]]) -> Int {
        var total = 0
        for (_, ventanas) in schedule {
            let intervalos = ventanas.compactMap { v -> (Int, Int)? in
                guard let ini = parsearHoraAMinutos(v.start),
                      let fin = parsearHoraAMinutos(v.end),
                      fin > ini else { return nil }
                return (ini, fin)
            }.sorted { $0.0 < $1.0 }
            var previoFin = -1
            for (ini, fin) in intervalos {
                let s = max(ini, previoFin)
                if fin > s {
                    total += (fin - s)
                    previoFin = fin
                }
            }
        }
        return total
    }

    private struct IntervaloDia {
        let start: Date
        let end: Date
    }

    static func calcular(
        citas: [Cita],
        pagos: [Pago],
        pacientes: [Paciente],
        bloqueos: [BloqueoAgenda],
        inicioPeriodo: Date,
        finExclusivoPeriodo: Date,
        horarioSemanalAgendaPublica: [String: [WebBookingTimeWindowDTO]]?,
        metaSemanalManual: Double,
        ahora: Date = Date()
    ) -> ResumenAnaliticaClinica {
        let cal = calendarioChile

        let citasPeriodo = citas.filter { $0.fecha >= inicioPeriodo && $0.fecha < finExclusivoPeriodo }
        let realizadas = citasPeriodo.filter { $0.estado == .realizada }
        let agendadas = citasPeriodo.filter { SincroniaReglasSesion.esAgendadaVigente($0, ahora: ahora) }
        let inasistencias = citasPeriodo.filter { $0.estado == .inasistencia }
        let canceladas = citasPeriodo.filter { $0.estado == .cancelada }
        let pasadasSinCerrar = citasPeriodo.filter { SincroniaReglasSesion.esPasadaSinConfirmar($0, ahora: ahora) }.count

        let minutosRealizados = realizadas.reduce(0) { $0 + max(0, $1.duracion) }
        let minutosAgendados = agendadas.reduce(0) { $0 + max(0, $1.duracion) }
        let horasRealizadas = Double(minutosRealizados) / 60.0
        let horasAgendadas = Double(minutosAgendados) / 60.0

        let cerradasCount = realizadas.count + inasistencias.count + canceladas.count
        let tasaCancelacionPct = cerradasCount > 0
            ? (Double(canceladas.count + inasistencias.count) / Double(cerradasCount)) * 100.0
            : 0.0

        // Determinar fuente híbrida de capacidad semanal
        let minutosAgenda = horarioSemanalAgendaPublica.map { minutosSemanales(de: $0) } ?? 0
        let usaAgendaPublica = minutosAgenda > 0
        let metaSegura = min(max(metaSemanalManual, 1.0), 120.0)
        let fuenteHoras: FuenteHorasDisponibles = usaAgendaPublica
            ? .agendaPublica(horasSemanalesReferencia: Double(minutosAgenda) / 60.0)
            : .metaManual(horasSemanales: metaSegura)

        let finDeHoy = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: ahora)) ?? ahora
        let corteHastaHoy: Date
        if finExclusivoPeriodo <= inicioPeriodo {
            corteHastaHoy = inicioPeriodo
        } else if finExclusivoPeriodo <= finDeHoy {
            corteHastaHoy = finExclusivoPeriodo
        } else if inicioPeriodo >= finDeHoy {
            corteHastaHoy = inicioPeriodo
        } else {
            corteHastaHoy = min(finExclusivoPeriodo, finDeHoy)
        }

        // Construir intervalos de bloqueos fusionados para evitar restar solapes duplicados
        let bloquesEnRango: [IntervaloDia] = bloqueos.compactMap { b in
            let bIni = max(b.fechaInicio, inicioPeriodo)
            let bFin = min(b.fechaInicio.addingTimeInterval(TimeInterval(max(0, b.duracionMinutos) * 60)), finExclusivoPeriodo)
            guard bFin > bIni else { return nil }
            return IntervaloDia(start: bIni, end: bFin)
        }.sorted { $0.start < $1.start }

        var bloquesFusionados: [IntervaloDia] = []
        for item in bloquesEnRango {
            if let last = bloquesFusionados.last, item.start <= last.end {
                bloquesFusionados[bloquesFusionados.count - 1] = IntervaloDia(
                    start: last.start,
                    end: max(last.end, item.end)
                )
            } else {
                bloquesFusionados.append(item)
            }
        }

        // Iterar día a día para sumar minutos disponibles (hasta hoy y total período) descontando bloqueos
        let minutosDiariosManual = Int(((metaSegura / 5.0) * 60.0).rounded())
        var minDispHastaHoy = 0.0
        var minDispTotal = 0.0

        var cursorDia = cal.startOfDay(for: inicioPeriodo)
        while cursorDia < finExclusivoPeriodo {
            let siguienteDia = cal.date(byAdding: .day, value: 1, to: cursorDia) ?? cursorDia.addingTimeInterval(86400)
            let weekdayISO = ((cal.component(.weekday, from: cursorDia) - 2 + 7) % 7) + 1 // 1=Lun..7=Dom
            let key = String(weekdayISO)

            let ventanasDia: [(Int, Int)]
            if usaAgendaPublica, let schedule = horarioSemanalAgendaPublica {
                ventanasDia = (schedule[key] ?? []).compactMap { v in
                    guard let s = parsearHoraAMinutos(v.start),
                          let e = parsearHoraAMinutos(v.end),
                          e > s else { return nil }
                    return (s, e)
                }
            } else {
                // Distribución estándar Lun-Vie para la meta manual semanal
                if (1...5).contains(weekdayISO) && minutosDiariosManual > 0 {
                    let inicioMin = 9 * 60
                    let finMin = min(1440, inicioMin + minutosDiariosManual)
                    ventanasDia = [(inicioMin, finMin)]
                } else {
                    ventanasDia = []
                }
            }

            // Fusionar ventanas del mismo día antes de cruzar con el rango y bloqueos
            var ventanasLimpias: [(Int, Int)] = []
            for (s, e) in ventanasDia.sorted(by: { $0.0 < $1.0 }) {
                if let last = ventanasLimpias.last, s <= last.1 {
                    ventanasLimpias[ventanasLimpias.count - 1] = (last.0, max(last.1, e))
                } else {
                    ventanasLimpias.append((s, e))
                }
            }

            for (mIni, mFin) in ventanasLimpias {
                let winIni = cursorDia.addingTimeInterval(TimeInterval(mIni * 60))
                let winFin = cursorDia.addingTimeInterval(TimeInterval(mFin * 60))

                let segIniTotal = max(winIni, inicioPeriodo)
                let segFinTotal = min(winFin, finExclusivoPeriodo)
                if segFinTotal > segIniTotal {
                    minDispTotal += minutosNetos(segmento: IntervaloDia(start: segIniTotal, end: segFinTotal), bloqueos: bloquesFusionados)
                }

                let segIniHastaHoy = max(winIni, inicioPeriodo)
                let segFinHastaHoy = min(winFin, corteHastaHoy)
                if segFinHastaHoy > segIniHastaHoy {
                    minDispHastaHoy += minutosNetos(segmento: IntervaloDia(start: segIniHastaHoy, end: segFinHastaHoy), bloqueos: bloquesFusionados)
                }
            }

            cursorDia = siguienteDia
        }

        let horasDispTotal = minDispTotal / 60.0
        let horasDispHastaHoy = minDispHastaHoy / 60.0
        let esPeriodoFuturo = horasDispHastaHoy <= 0.01 && horasDispTotal > 0.01

        let ocupacionEfectivaPct: Double
        if esPeriodoFuturo {
            ocupacionEfectivaPct = horasDispTotal > 0 ? ((horasRealizadas + horasAgendadas) / horasDispTotal) * 100.0 : 0.0
        } else if horasDispHastaHoy > 0 {
            ocupacionEfectivaPct = (horasRealizadas / horasDispHastaHoy) * 100.0
        } else {
            ocupacionEfectivaPct = 0.0
        }

        let ocupacionComprometidaPct = horasDispTotal > 0
            ? ((horasRealizadas + horasAgendadas) / horasDispTotal) * 100.0
            : 0.0

        // Métricas financieras del periodo
        let pagosPeriodo = pagos.filter { $0.fecha >= inicioPeriodo && $0.fecha < finExclusivoPeriodo }
        _ = pagosPeriodo.count

        // Promedio por sesión realizada consistente sobre la misma población (nunca divide anticipos entre 0 realizadas)
        var pagosPorCita: [UUID: [Pago]] = [:]
        for p in pagos {
            if let cid = p.citaID {
                pagosPorCita[cid, default: []].append(p)
            }
        }
        let mapaPacientes = Dictionary(pacientes.map { ($0.id, $0) }, uniquingKeysWith: { actual, _ in actual })
        var valorProducidoRealizadas = 0
        for citaRealizada in realizadas {
            let pac = mapaPacientes[citaRealizada.pacienteID]
            let s = SincroniaReglasSesion.saldoCita(citaRealizada, pagosCita: pagosPorCita[citaRealizada.id] ?? [], paciente: pac)
            valorProducidoRealizadas += (s.totalPagado + s.saldoPendiente)
        }
        let promedioBruto = realizadas.isEmpty ? 0 : valorProducidoRealizadas / realizadas.count
        let fechaRefPromedio = min(ahora, finExclusivoPeriodo.addingTimeInterval(-1))
        let promedioLiquido = realizadas.isEmpty
            ? 0
            : CalculadoraHonorarios.calcularDesglose(
                desdeBruto: promedioBruto,
                tipoDocumento: PerfilStorage.regimenActivo.tipoDocumentoAPI,
                tipoRetencion: PerfilStorage.regimenActivo.tipoRetencionAPI,
                fecha: fechaRefPromedio
            ).liquido

        // Clasificación financiera estricta:
        // - Agendada vigente (futura/en curso sin pago) -> Ingreso previsto
        // - Pasada sin confirmar (incluye pagadas y no pagadas) -> Atención pendiente de confirmación
        // - Realizada o inasistencia con cobro acordado, con saldo pendiente > 0 -> Por cobrar
        // - Inasistencia sin cobro / Cancelada -> Sin cobro pendiente
        var montoDeudaEfectiva = 0
        var sesionesDeudaEfectiva = 0
        var montoProyectadoAgendadas = 0
        var sesionesProyectadasAgendadas = 0
        var montoPasadasSinConfirmarGlobal = 0
        var sesionesPasadasSinConfirmarGlobal = 0

        for cita in citas {
            let pac = mapaPacientes[cita.pacienteID]
            let pagosCita = pagosPorCita[cita.id] ?? []
            if cita.habilitaCobroYBoleta {
                let saldo = SincroniaReglasSesion.saldoCita(cita, pagosCita: pagosCita, paciente: pac)
                if saldo.saldoPendiente > 0 {
                    sesionesDeudaEfectiva += 1
                    montoDeudaEfectiva += saldo.saldoPendiente
                }
            } else if SincroniaReglasSesion.esPasadaSinConfirmar(cita, ahora: ahora) {
                sesionesPasadasSinConfirmarGlobal += 1
                if pagosCita.isEmpty {
                    montoPasadasSinConfirmarGlobal += max(0, pac?.valorSesion ?? 35000)
                }
            } else if SincroniaReglasSesion.esAgendadaVigente(cita, ahora: ahora) && pagosCita.isEmpty {
                sesionesProyectadasAgendadas += 1
                montoProyectadoAgendadas += max(0, pac?.valorSesion ?? 35000)
            }
        }

        // Lecturas operativas limpias (sin tarjetas promocionales)
        var insights: [AnaliticaInsight] = []
        if sesionesPasadasSinConfirmarGlobal > 0 || pasadasSinCerrar > 0 {
            let cant = max(pasadasSinCerrar, sesionesPasadasSinConfirmarGlobal)
            insights.append(
                AnaliticaInsight(
                    titulo: "\(SincroniaFormato.plural(cant, "sesión pasada por confirmar", "sesiones pasadas por confirmar"))",
                    detalle: "Confirma si se realizaron, no asistieron o fueron canceladas para mantener al día tu agenda y tus boletas.",
                    icono: "clock.badge.questionmark",
                    color: TemaSalud.advertencia,
                    accion: .regularizarCitasPasadas,
                    etiquetaAccion: "Confirmar sesiones"
                )
            )
        }
        if sesionesDeudaEfectiva > 0 {
            insights.append(
                AnaliticaInsight(
                    titulo: "Por cobrar: \(SincroniaFormato.pesos(montoDeudaEfectiva))",
                    detalle: "Corresponde a \(SincroniaFormato.plural(sesionesDeudaEfectiva, "sesión realizada con pago pendiente", "sesiones realizadas con pago pendiente")).",
                    icono: "exclamationmark.circle.fill",
                    color: TemaSalud.advertencia,
                    accion: .verPorCobrar,
                    etiquetaAccion: "Ir a Por cobrar"
                )
            )
        }
        if cerradasCount >= 3 && tasaCancelacionPct >= 15.0 {
            insights.append(
                AnaliticaInsight(
                    titulo: "Inasistencias y cancelaciones en \(formatearPorcentaje(tasaCancelacionPct))",
                    detalle: "Puedes ajustar recordatorios o la ventana de aviso en tus opciones de Agenda online.",
                    icono: "person.fill.xmark",
                    color: TemaSalud.alerta,
                    accion: .configurarAgenda,
                    etiquetaAccion: "Revisar avisos"
                )
            )
        }
        if !esPeriodoFuturo && horasDispHastaHoy >= 4.0 && ocupacionEfectivaPct >= 85.0 {
            insights.append(
                AnaliticaInsight(
                    titulo: "Alta demanda clínica (\(formatearPorcentaje(ocupacionEfectivaPct)))",
                    detalle: "Tu consulta se acerca a su capacidad semanal definida.",
                    icono: "flame.fill",
                    color: TemaSalud.exito
                )
            )
        }

        return ResumenAnaliticaClinica(
            sesionesRealizadas: realizadas.count,
            sesionesAgendadas: agendadas.count,
            sesionesInasistencia: inasistencias.count,
            sesionesCanceladas: canceladas.count,
            citasPasadasSinCerrar: pasadasSinCerrar,
            minutosRealizados: minutosRealizados,
            minutosAgendados: minutosAgendados,
            horasRealizadas: horasRealizadas,
            horasAgendadas: horasAgendadas,
            horasDisponiblesHastaHoy: horasDispHastaHoy,
            horasDisponiblesPeriodoTotal: horasDispTotal,
            ocupacionEfectivaPct: ocupacionEfectivaPct,
            ocupacionComprometidaPct: ocupacionComprometidaPct,
            esPeriodoFuturoSinRealizadas: esPeriodoFuturo,
            tasaCancelacionPct: tasaCancelacionPct,
            fuenteHoras: fuenteHoras,
            promedioBrutoPorCobro: promedioBruto,
            promedioLiquidoPorCobro: promedioLiquido,
            cobrosCount: pagosPeriodo.count,
            montoDeudaEfectiva: montoDeudaEfectiva,
            sesionesDeudaEfectiva: sesionesDeudaEfectiva,
            montoProyectadoAgendadas: montoProyectadoAgendadas,
            sesionesProyectadasAgendadas: sesionesProyectadasAgendadas,
            montoPasadasSinConfirmarGlobal: montoPasadasSinConfirmarGlobal,
            sesionesPasadasSinConfirmarGlobal: sesionesPasadasSinConfirmarGlobal,
            insights: Array(insights.prefix(3))
        )
    }

    private static func minutosNetos(segmento: IntervaloDia, bloqueos: [IntervaloDia]) -> Double {
        var descontado = 0.0
        for b in bloqueos {
            if b.end <= segmento.start { continue }
            if b.start >= segmento.end { break }
            let overlapIni = max(segmento.start, b.start)
            let overlapFin = min(segmento.end, b.end)
            if overlapFin > overlapIni {
                descontado += overlapFin.timeIntervalSince(overlapIni) / 60.0
            }
        }
        let total = segmento.end.timeIntervalSince(segmento.start) / 60.0
        return max(0.0, total - descontado)
    }
}

// MARK: - Componentes Reutilizables Accesibles (Dynamic Type Friendly)

struct SincroniaPillBadge: View {
    let texto: String
    var icono: String? = nil
    var color: Color = TemaSalud.primario
    var rellenoSolido: Bool = false

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: 5) {
            if let icono {
                Image(systemName: icono)
                    .font(.footnote.weight(.semibold))
            }
            Text(texto)
                .font(.footnote.weight(.bold))
        }
        .foregroundStyle(rellenoSolido ? Color.white : color)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(rellenoSolido ? color : color.opacity(colorScheme == .dark ? 0.22 : 0.14))
        .clipShape(Capsule())
        .lineLimit(2)
        .minimumScaleFactor(0.85)
    }
}

struct SincroniaSeccionCard<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TemaSalud.tarjeta)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct SincroniaBrandMark: View {
    var mostrarTitulo: Bool = true
    var size: CGFloat = 24

    var body: some View {
        HStack(spacing: 6) {
            Image("AppIcon-Master")
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: max(5, size * 0.24), style: .continuous))
                .accessibilityHidden(true)

            if mostrarTitulo {
                Text("Sincronía")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(TemaSalud.primario)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Sincronía")
    }
}

// MARK: - Enlace de Cabecera y Filas Unificadas (A2 / A3 / A4)

struct SincroniaEnlaceTarjetaLabel: View {
    let titulo: String

    var body: some View {
        Text(titulo)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(TemaSalud.primario)
            .multilineTextAlignment(.trailing)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .frame(minHeight: 44, alignment: .trailing)
            .contentShape(Rectangle())
    }
}

struct SincroniaFilaContactoAccion: View {
    let titulo: String
    let valor: String
    let icono: String
    var colorIcono: Color = TemaSalud.primario
    let accion: () -> Void

    var body: some View {
        Button(action: accion) {
            HStack(spacing: 8) {
                Image(systemName: icono)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(colorIcono)
                    .frame(width: 24, height: 24, alignment: .center)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(titulo)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)

                    Text(valor)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 6)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Sistema Único de Botones Sincronía (§04)

struct SincroniaPrimaryButtonStyle: ButtonStyle {
    var color: Color = TemaSalud.primarioFondo
    var minHeight: CGFloat = 50
    var cornerRadius: CGFloat = 15
    var compacto: Bool = false

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(compacto ? .subheadline.weight(.semibold) : .headline.weight(.semibold))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: minHeight)
            .padding(.horizontal, compacto ? 12 : 16)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(isEnabled ? color : color.opacity(0.45))
            )
            .foregroundStyle(Color.white)
            .opacity(configuration.isPressed ? 0.86 : 1.0)
            .scaleEffect(configuration.isPressed ? 0.99 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

struct SincroniaSecondaryButtonStyle: ButtonStyle {
    var color: Color = TemaSalud.primario
    var minHeight: CGFloat = 50
    var cornerRadius: CGFloat = 15
    var compacto: Bool = false

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(compacto ? .subheadline.weight(.semibold) : .headline.weight(.semibold))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: minHeight)
            .padding(.horizontal, compacto ? 12 : 16)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(color.opacity(configuration.isPressed ? 0.18 : 0.11))
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(color.opacity(isEnabled ? 0.28 : 0.14), lineWidth: 1)
            )
            .foregroundStyle(isEnabled ? color : color.opacity(0.45))
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .scaleEffect(configuration.isPressed ? 0.99 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

struct SincroniaDestructiveButtonStyle: ButtonStyle {
    var minHeight: CGFloat = 48
    var cornerRadius: CGFloat = 14

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: minHeight)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(TemaSalud.alerta.opacity(configuration.isPressed ? 0.18 : 0.10))
            )
            .foregroundStyle(isEnabled ? TemaSalud.alerta : TemaSalud.alerta.opacity(0.45))
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

struct SincroniaInlineChipButtonStyle: ButtonStyle {
    var color: Color = TemaSalud.primario

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 12)
            .frame(minWidth: 44, minHeight: 44)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(color.opacity(configuration.isPressed ? 0.20 : 0.12))
            )
            .foregroundStyle(color)
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
