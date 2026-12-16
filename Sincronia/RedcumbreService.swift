import Foundation
import SwiftUI
import SwiftData
import PDFKit
import CoreImage.CIFilterBuiltins
import MessageUI
import UIKit

// MARK: - 1. Validador y Formateador Único de RUT Chileno (Módulo 11)
struct ValidadorRUT {
    static func limpiar(_ rut: String) -> String {
        return rut.uppercased().filter { "0123456789K".contains($0) }
    }

    static func claveCanonica(_ rut: String) -> String {
        let limpio = limpiar(rut)
        guard limpio.count >= 7 else { return "" }
        let cuerpo = String(limpio.dropLast())
        let dv = String(limpio.suffix(1))
        var sinCeros = String(cuerpo.drop(while: { $0 == "0" }))
        if sinCeros.isEmpty { sinCeros = "0" }
        return "\(sinCeros)\(dv)"
    }
    
    static func formatear(_ rut: String) -> String {
        let limpio = limpiar(rut)
        guard limpio.count > 1 else { return limpio }
        
        let cuerpo = String(limpio.dropLast())
        let dv = String(limpio.suffix(1))
        
        var invertido = ""
        for (indice, caracter) in cuerpo.reversed().enumerated() {
            if indice > 0 && indice % 3 == 0 {
                invertido.append(".")
            }
            invertido.append(caracter)
        }
        
        let cuerpoFormateado = String(invertido.reversed())
        return "\(cuerpoFormateado)-\(dv)"
    }
    
    static func formatoAPI(_ rut: String) -> String {
        let limpio = limpiar(rut)
        guard limpio.count > 1 else { return limpio }
        let cuerpo = String(limpio.dropLast())
        let dv = String(limpio.suffix(1))
        return "\(cuerpo)-\(dv)"
    }
    
    static func esValido(_ rut: String) -> Bool {
        let limpio = limpiar(rut)
        guard limpio.count >= 7 && limpio.count <= 9 else { return false }
        
        let cuerpoStr = String(limpio.dropLast())
        let dvIngresado = String(limpio.suffix(1))
        guard let cuerpoNum = Int(cuerpoStr), cuerpoNum > 0 else { return false }
        
        var suma = 0
        var multiplicador = 2
        var temp = cuerpoNum
        
        while temp > 0 {
            let digito = temp % 10
            suma += digito * multiplicador
            multiplicador = (multiplicador == 7) ? 2 : (multiplicador + 1)
            temp /= 10
        }
        
        let valorDV = 11 - (suma % 11)
        let dvEsperado: String
        switch valorDV {
        case 11: dvEsperado = "0"
        case 10: dvEsperado = "K"
        default: dvEsperado = String(valorDV)
        }
        
        return dvIngresado == dvEsperado
    }
}

// MARK: - 2. Generador de Boleta de Honorarios PDF (Diseño Oficial 1:1 SII de Chile)
struct DatosBoletaSII {
    let folio: Int
    let fechaEmision: Date
    let emisorNombre: String
    let emisorRut: String
    let emisorGiro: String
    let emisorEspecialidad: String
    let emisorDireccion: String
    let emisorCiudad: String
    let emisorCorreo: String
    let emisorTelefono: String
    
    let receptorNombre: String
    let receptorRut: String
    let receptorDireccion: String
    let nombrePacienteAtendido: String
    
    let glosaPrestacion: String
    let montoBruto: Int
    let retencionSII: Int
    let montoLiquido: Int
    let codigoVerificacionURL: String
    let timbreHash: String
    let tipoDocumento: String
    let tipoRetencion: String
    
    init(
        folio: Int,
        fechaEmision: Date,
        emisorNombre: String,
        emisorRut: String,
        emisorGiro: String,
        emisorEspecialidad: String = "",
        emisorDireccion: String,
        emisorCiudad: String = "Santiago",
        emisorCorreo: String = "",
        emisorTelefono: String = "",
        receptorNombre: String,
        receptorRut: String,
        receptorDireccion: String,
        nombrePacienteAtendido: String = "",
        glosaPrestacion: String,
        montoBruto: Int,
        retencionSII: Int,
        montoLiquido: Int,
        codigoVerificacionURL: String = "",
        timbreHash: String = "",
        tipoDocumento: String = "bhe",
        tipoRetencion: String = "emisor"
    ) {
        self.folio = folio
        self.fechaEmision = fechaEmision
        self.emisorNombre = emisorNombre
        self.emisorRut = emisorRut
        self.emisorGiro = emisorGiro
        self.emisorEspecialidad = emisorEspecialidad
        self.emisorDireccion = emisorDireccion
        self.emisorCiudad = emisorCiudad
        self.emisorCorreo = emisorCorreo
        self.emisorTelefono = emisorTelefono
        self.receptorNombre = receptorNombre
        self.receptorRut = receptorRut
        self.receptorDireccion = receptorDireccion
        self.nombrePacienteAtendido = nombrePacienteAtendido
        self.glosaPrestacion = glosaPrestacion
        self.montoBruto = montoBruto
        self.retencionSII = retencionSII
        self.montoLiquido = montoLiquido
        self.codigoVerificacionURL = codigoVerificacionURL
        self.timbreHash = timbreHash
        self.tipoDocumento = tipoDocumento
        self.tipoRetencion = tipoRetencion
    }
}

enum GeneradorBoletaSIIPDF {
    /// Genera un archivo PDF con el diseño oficial 1:1 de la Boleta de Honorarios Electrónica (BHE) emitida por el SII de Chile
    static func generarPDF(datos: DatosBoletaSII) -> URL? {
        let pageWidth: CGFloat = 595.0 // Formato Oficial SII
        let pageHeight: CGFloat = 792.0
        let pageRect = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let data = renderer.pdfData { context in
            context.beginPage()
            let cgContext = context.cgContext
            
            // Helper de trazado de rectángulos
            func strokeRect(_ rect: CGRect, lineWidth: CGFloat = 0.8) {
                cgContext.setStrokeColor(UIColor.black.cgColor)
                cgContext.setLineWidth(lineWidth)
                cgContext.stroke(rect)
            }
            
            // Helper de trazado de líneas
            func strokeLine(x1: CGFloat, y1: CGFloat, x2: CGFloat, y2: CGFloat, lineWidth: CGFloat = 0.8) {
                cgContext.setStrokeColor(UIColor.black.cgColor)
                cgContext.setLineWidth(lineWidth)
                cgContext.beginPath()
                cgContext.move(to: CGPoint(x: x1, y: y1))
                cgContext.addLine(to: CGPoint(x: x2, y: y2))
                cgContext.strokePath()
            }
            
            // Helper de dibujo de texto
            func drawString(_ text: String, in rect: CGRect, font: UIFont, align: NSTextAlignment = .left) {
                let p = NSMutableParagraphStyle()
                p.alignment = align
                p.lineBreakMode = .byWordWrapping
                let attr: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .foregroundColor: UIColor.black,
                    .paragraphStyle: p
                ]
                (text as NSString).draw(in: rect, withAttributes: attr)
            }
            
            let boxX: CGFloat = 91.3
            let boxWidth: CGFloat = 447.2
            let boxTop: CGFloat = 71.0
            let docTipo = datos.tipoDocumento.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let esEBoletaExenta = docTipo == "eboleta_exenta"
            let esEBoletaAfecta = docTipo == "eboleta_afecta"
            let esEBoleta = esEBoletaExenta || esEBoletaAfecta
            let tieneRetencion = !esEBoleta && datos.retencionSII > 0
            let numFilasTotales: CGFloat = (tieneRetencion || esEBoletaAfecta) ? 3.0 : (esEBoletaExenta ? 2.0 : 1.0)
            let boxHeight: CGFloat = numFilasTotales >= 3.0 ? 382.0 : (numFilasTotales >= 2.0 ? 368.0 : 352.0)
            
            // 1. Marco Exterior Principal Oficial
            strokeRect(CGRect(x: boxX, y: boxTop, width: boxWidth, height: boxHeight), lineWidth: 1.0)
            
            // 2. Recuadro Superior Derecho: Doble marco idéntico al SII oficial
            let rightBoxWidth: CGFloat = 122.5
            let rightBoxX = boxX + boxWidth - rightBoxWidth // 416.0
            let rightBoxHeight: CGFloat = 54.0
            strokeRect(CGRect(x: rightBoxX, y: boxTop, width: rightBoxWidth, height: rightBoxHeight), lineWidth: 1.0)
            strokeRect(CGRect(x: rightBoxX + 1.8, y: boxTop + 1.8, width: rightBoxWidth - 3.6, height: rightBoxHeight - 3.6), lineWidth: 0.6)
            
            // Línea divisoria en recuadro derecho
            strokeLine(x1: rightBoxX, y1: boxTop + 33.0, x2: rightBoxX + rightBoxWidth, y2: boxTop + 33.0, lineWidth: 0.8)
            
            let fontHeaderBox = UIFont.boldSystemFont(ofSize: esEBoletaExenta ? 7.6 : 8.5)
            let fontFolioBox = UIFont.boldSystemFont(ofSize: 9.0)
            
            let tituloRecuadro: String = {
                if esEBoletaExenta { return "BOLETA NO AFECTA O\nEXENTA ELECTRONICA" }
                if esEBoletaAfecta { return "BOLETA DE VENTAS\nELECTRONICA" }
                return "BOLETA DE HONORARIOS\nELECTRONICA"
            }()
            drawString(tituloRecuadro, in: CGRect(x: rightBoxX + 2, y: boxTop + 6, width: rightBoxWidth - 4, height: 24), font: fontHeaderBox, align: .center)
            drawString("N ° \(datos.folio)", in: CGRect(x: rightBoxX + 2, y: boxTop + 38, width: rightBoxWidth - 4, height: 14), font: fontFolioBox, align: .center)
            
            // 3. Bloque Emisor (Centrado en el espacio izquierdo)
            let emisorX: CGFloat = boxX + 6
            let emisorW: CGFloat = rightBoxX - emisorX - 6
            
            let fontEmisorNombre = UIFont.boldSystemFont(ofSize: 10.5)
            let fontEmisorRut = UIFont.boldSystemFont(ofSize: 9.0)
            let fontEmisorRegular = UIFont.systemFont(ofSize: 8.5)
            let fontEmisorEsp = UIFont.boldSystemFont(ofSize: 9.5)
            
            drawString(datos.emisorNombre.uppercased(), in: CGRect(x: emisorX, y: boxTop + 18, width: emisorW, height: 14), font: fontEmisorNombre, align: .center)
            drawString("RUT: \(datos.emisorRut)", in: CGRect(x: emisorX, y: boxTop + 49, width: emisorW, height: 12), font: fontEmisorRut, align: .center)
            
            var giroText = "GIRO(S): \(datos.emisorGiro.uppercased())"
            if !giroText.hasSuffix(",") { giroText += "," }
            drawString(giroText, in: CGRect(x: emisorX, y: boxTop + 60, width: emisorW, height: 22), font: fontEmisorRegular, align: .center)
            
            var yEmisorActual = boxTop + 82
            let especialidad = datos.emisorEspecialidad.isEmpty ? datos.emisorGiro : datos.emisorEspecialidad
            if !especialidad.isEmpty {
                drawString(especialidad.uppercased(), in: CGRect(x: emisorX, y: yEmisorActual, width: emisorW, height: 12), font: fontEmisorEsp, align: .center)
                yEmisorActual += 12
            }
            
            var dirEmisorCompleta = datos.emisorDireccion.uppercased()
            if !datos.emisorCiudad.isEmpty && !dirEmisorCompleta.contains(datos.emisorCiudad.uppercased()) {
                dirEmisorCompleta += " , \(datos.emisorCiudad.uppercased())"
            }
            drawString(dirEmisorCompleta, in: CGRect(x: emisorX, y: yEmisorActual, width: emisorW, height: 12), font: fontEmisorRegular, align: .center)
            
            // 4. Fecha de emisión alineada a la derecha
            let cal = Calendar.current
            let dia = cal.component(.day, from: datos.fechaEmision)
            let anio = cal.component(.year, from: datos.fechaEmision)
            let meses = ["Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio", "Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"]
            let mesNombre = meses[max(0, min(11, cal.component(.month, from: datos.fechaEmision) - 1))]
            let fechaStr = String(format: "Fecha: %02d de %@ de %d", dia, mesNombre, anio)
            
            let fontRegular9 = UIFont.systemFont(ofSize: 8.5)
            let fontBold9 = UIFont.boldSystemFont(ofSize: 8.5)
            
            drawString(fechaStr, in: CGRect(x: boxX + 10, y: boxTop + 119, width: boxWidth - 14, height: 12), font: fontRegular9, align: .right)
            
            // 5. Bloque Receptor
            let yReceptor = boxTop + 143
            drawString("Señor(es):", in: CGRect(x: boxX + 6, y: yReceptor, width: 55, height: 12), font: fontBold9, align: .left)
            drawString(datos.receptorNombre.uppercased(), in: CGRect(x: boxX + 62, y: yReceptor, width: 260, height: 12), font: fontRegular9, align: .left)
            
            drawString("Rut:", in: CGRect(x: rightBoxX + 2, y: yReceptor, width: 26, height: 12), font: fontBold9, align: .left)
            drawString(datos.receptorRut.isEmpty ? "No informado" : datos.receptorRut, in: CGRect(x: rightBoxX + 28, y: yReceptor, width: 90, height: 12), font: fontRegular9, align: .left)
            
            drawString("Domicilio:", in: CGRect(x: boxX + 6, y: yReceptor + 11, width: 55, height: 12), font: fontBold9, align: .left)
            drawString(datos.receptorDireccion.uppercased(), in: CGRect(x: boxX + 62, y: yReceptor + 11, width: boxWidth - 70, height: 22), font: fontRegular9, align: .left)
            
            // 6. Sección "Por atención profesional:" y Tabla
            let yTablaTitulo = boxTop + 189
            drawString(esEBoleta ? "Por prestación / servicio:" : "Por atención profesional:", in: CGRect(x: boxX + 6, y: yTablaTitulo, width: 200, height: 12), font: fontRegular9, align: .left)
            
            let yTabla = yTablaTitulo + 11
            let tablaH: CGFloat = 26.0
            let filaTotalH: CGFloat = 14.0
            let totalesH: CGFloat = filaTotalH * numFilasTotales
            
            // Rectángulo del detalle
            strokeRect(CGRect(x: boxX, y: yTabla, width: boxWidth, height: tablaH), lineWidth: 0.8)
            // Línea vertical que divide descripción de valor
            strokeLine(x1: rightBoxX, y1: yTabla, x2: rightBoxX, y2: yTabla + tablaH + totalesH, lineWidth: 0.8)
            // Rectángulo de totales
            strokeRect(CGRect(x: boxX, y: yTabla + tablaH, width: boxWidth, height: totalesH), lineWidth: 0.8)
            
            // Contenido del detalle
            drawString(datos.glosaPrestacion.uppercased(), in: CGRect(x: boxX + 4, y: yTabla + 3, width: rightBoxX - boxX - 8, height: tablaH - 6), font: fontRegular9, align: .left)
            drawString(formatearPesos(datos.montoBruto), in: CGRect(x: rightBoxX + 4, y: yTabla + 3, width: rightBoxWidth - 8, height: 12), font: fontRegular9, align: .right)
            
            if esEBoletaExenta {
                let yFila1 = yTabla + tablaH
                drawString("Monto Exento: $:", in: CGRect(x: boxX + 4, y: yFila1 + 2, width: rightBoxX - boxX - 8, height: 11), font: fontBold9, align: .right)
                drawString(formatearPesos(datos.montoBruto), in: CGRect(x: rightBoxX + 4, y: yFila1 + 2, width: rightBoxWidth - 8, height: 11), font: fontRegular9, align: .right)
                strokeLine(x1: boxX, y1: yFila1 + filaTotalH, x2: boxX + boxWidth, y2: yFila1 + filaTotalH, lineWidth: 0.5)
                let yFila2 = yFila1 + filaTotalH
                drawString("TOTAL: $:", in: CGRect(x: boxX + 4, y: yFila2 + 2, width: rightBoxX - boxX - 8, height: 11), font: fontBold9, align: .right)
                drawString(formatearPesos(datos.montoBruto), in: CGRect(x: rightBoxX + 4, y: yFila2 + 2, width: rightBoxWidth - 8, height: 11), font: fontBold9, align: .right)
            } else if esEBoletaAfecta {
                let netoVal = Int(round(Double(datos.montoBruto) / 1.19))
                let ivaVal = max(0, datos.montoBruto - netoVal)
                let yFila1 = yTabla + tablaH
                drawString("Monto Neto: $:", in: CGRect(x: boxX + 4, y: yFila1 + 2, width: rightBoxX - boxX - 8, height: 11), font: fontBold9, align: .right)
                drawString(formatearPesos(netoVal), in: CGRect(x: rightBoxX + 4, y: yFila1 + 2, width: rightBoxWidth - 8, height: 11), font: fontRegular9, align: .right)
                strokeLine(x1: boxX, y1: yFila1 + filaTotalH, x2: boxX + boxWidth, y2: yFila1 + filaTotalH, lineWidth: 0.5)
                let yFila2 = yFila1 + filaTotalH
                drawString("I.V.A. (19%): $:", in: CGRect(x: boxX + 4, y: yFila2 + 2, width: rightBoxX - boxX - 8, height: 11), font: fontBold9, align: .right)
                drawString(formatearPesos(ivaVal), in: CGRect(x: rightBoxX + 4, y: yFila2 + 2, width: rightBoxWidth - 8, height: 11), font: fontRegular9, align: .right)
                strokeLine(x1: boxX, y1: yFila2 + filaTotalH, x2: boxX + boxWidth, y2: yFila2 + filaTotalH, lineWidth: 0.5)
                let yFila3 = yFila2 + filaTotalH
                drawString("TOTAL: $:", in: CGRect(x: boxX + 4, y: yFila3 + 2, width: rightBoxX - boxX - 8, height: 11), font: fontBold9, align: .right)
                drawString(formatearPesos(datos.montoBruto), in: CGRect(x: rightBoxX + 4, y: yFila3 + 2, width: rightBoxWidth - 8, height: 11), font: fontBold9, align: .right)
            } else if tieneRetencion {
                // 3 filas: Total Honorarios, 15.25% Impuesto Retenido, Total Líquido
                let yFila1 = yTabla + tablaH
                drawString("Total Honorarios: $:", in: CGRect(x: boxX + 4, y: yFila1 + 2, width: rightBoxX - boxX - 8, height: 11), font: fontBold9, align: .right)
                drawString(formatearPesos(datos.montoBruto), in: CGRect(x: rightBoxX + 4, y: yFila1 + 2, width: rightBoxWidth - 8, height: 11), font: fontRegular9, align: .right)
                strokeLine(x1: boxX, y1: yFila1 + filaTotalH, x2: boxX + boxWidth, y2: yFila1 + filaTotalH, lineWidth: 0.5)
                
                let yFila2 = yFila1 + filaTotalH
                drawString("15.25% Impuesto Retenido: $:", in: CGRect(x: boxX + 4, y: yFila2 + 2, width: rightBoxX - boxX - 8, height: 11), font: fontBold9, align: .right)
                drawString(formatearPesos(datos.retencionSII), in: CGRect(x: rightBoxX + 4, y: yFila2 + 2, width: rightBoxWidth - 8, height: 11), font: fontRegular9, align: .right)
                strokeLine(x1: boxX, y1: yFila2 + filaTotalH, x2: boxX + boxWidth, y2: yFila2 + filaTotalH, lineWidth: 0.5)
                
                let yFila3 = yFila2 + filaTotalH
                drawString("Total Líquido: $:", in: CGRect(x: boxX + 4, y: yFila3 + 2, width: rightBoxX - boxX - 8, height: 11), font: fontBold9, align: .right)
                drawString(formatearPesos(datos.montoLiquido), in: CGRect(x: rightBoxX + 4, y: yFila3 + 2, width: rightBoxWidth - 8, height: 11), font: fontRegular9, align: .right)
            } else {
                // 1 sola fila: Total Honorarios (Caso PPM estándar de paciente individual)
                let yFila1 = yTabla + tablaH
                drawString("Total Honorarios: $:", in: CGRect(x: boxX + 4, y: yFila1 + 2, width: rightBoxX - boxX - 8, height: 11), font: fontBold9, align: .right)
                drawString(formatearPesos(datos.montoBruto), in: CGRect(x: rightBoxX + 4, y: yFila1 + 2, width: rightBoxWidth - 8, height: 11), font: fontRegular9, align: .right)
            }
            
            // 7. Timbre Electrónico y Código de Barras (Res. Ex. N° 83 de 30/08/2004)
            let dfEmision = DateFormatter()
            dfEmision.dateFormat = "dd/MM/yyyy HH:mm"
            let fechaHoraStr = "Fecha / Hora Emisión: " + dfEmision.string(from: datos.fechaEmision)
            
            let yTimbre = yTabla + tablaH + totalesH + 12
            drawString(fechaHoraStr, in: CGRect(x: boxX, y: yTimbre, width: boxWidth, height: 12), font: fontRegular9, align: .center)
            
            // Barcode Code 128
            let rutDigitos = datos.emisorRut.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: "-", with: "")
            let folioStr = String(format: "%05d", datos.folio)
            let hashVal = datos.timbreHash.isEmpty ? "E1CCCD5" : datos.timbreHash
            let timbreCode = "\(rutDigitos)\(folioStr)\(hashVal)"
            
            if let barcodeImg = generarBarcode(mensaje: timbreCode) {
                let bW: CGFloat = 255
                let bH: CGFloat = 30
                let bX = boxX + (boxWidth - bW) / 2
                let bY = yTimbre + 14
                
                cgContext.saveGState()
                cgContext.interpolationQuality = .none
                barcodeImg.draw(in: CGRect(x: bX, y: bY, width: bW, height: bH))
                cgContext.restoreGState()
            }
            
            let yTextoTimbre = yTimbre + 48
            drawString(timbreCode, in: CGRect(x: boxX, y: yTextoTimbre, width: boxWidth, height: 11), font: fontRegular9, align: .center)
            drawString(esEBoleta ? "Res. Ex. SII N° 74 / e-Boleta Primera Categoría" : "Res. Ex. N° 83 de 30/08/2004", in: CGRect(x: boxX, y: yTextoTimbre + 11, width: boxWidth, height: 11), font: fontRegular9, align: .center)
            drawString("Verifique este documento en www.sii.cl", in: CGRect(x: boxX, y: yTextoTimbre + 22, width: boxWidth, height: 11), font: fontRegular9, align: .center)
            
            // 8. Nota legal inferior y línea divisoria fina
            let yLineaLegal = boxTop + boxHeight - 14
            strokeLine(x1: boxX, y1: yLineaLegal, x2: boxX + boxWidth, y2: yLineaLegal, lineWidth: 0.5)
            
            let fontLegal = UIFont.systemFont(ofSize: 5.5)
            let textoPPM: String = {
                if esEBoletaExenta {
                    return "Boleta de Ventas y Servicios No Afecta o Exenta Electrónica (DTE 41)."
                }
                if esEBoletaAfecta {
                    return "Boleta de Ventas y Servicios Electrónica (DTE 39) • IVA 19% incluido."
                }
                if datos.tipoRetencion == "sin_retencion" || !tieneRetencion {
                    return "Sociedad de Profesionales / Emisor sin retención (Art. 42 N° 2 LIR)."
                }
                return "El contribuyente receptor de esta boleta debe retener y enterar el porcentaje correspondiente según la normativa vigente."
            }()
            drawString(textoPPM, in: CGRect(x: boxX + 4, y: yLineaLegal + 2, width: boxWidth - 85, height: 10), font: fontLegal, align: .left)
            
            let dfNum = DateFormatter()
            dfNum.dateFormat = "MMyyyyMMddHHmm"
            let seqFiscal = dfNum.string(from: datos.fechaEmision)
            drawString(seqFiscal, in: CGRect(x: boxX + boxWidth - 75, y: yLineaLegal + 2, width: 71, height: 10), font: fontLegal, align: .right)
            
            // 9. Fuera del marco: Pie de Impresión y Número de Página
            let yImpresion = boxTop + boxHeight + 6
            let fechaImpresionStr = "Fecha / Hora Impresión: " + dfEmision.string(from: datos.fechaEmision)
            drawString(fechaImpresionStr, in: CGRect(x: boxX, y: yImpresion, width: 250, height: 12), font: fontRegular9, align: .left)
            
            drawString("1", in: CGRect(x: boxX + boxWidth - 15, y: pageHeight - 48, width: 15, height: 12), font: fontRegular9, align: .right)
        }
        
        let nombreArchivo = "Boleta_SII_Folio_\(datos.folio).pdf"
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(nombreArchivo)
        do {
            try data.write(to: tempURL)
            return tempURL
        } catch {
            return nil
        }
    }
    
    private static func formatearPesos(_ valor: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = "."
        return f.string(from: NSNumber(value: valor)) ?? "\(valor)"
    }
    
    private static func generarBarcode(mensaje: String) -> UIImage? {
        guard let filter = CIFilter(name: "CICode128BarcodeGenerator") else { return nil }
        filter.setValue(mensaje.data(using: .ascii), forKey: "inputMessage")
        filter.setValue(0.0, forKey: "inputQuietSpace")
        guard let outputImage = filter.outputImage else { return nil }
        let context = CIContext()
        if let cgImage = context.createCGImage(outputImage, from: outputImage.extent) {
            return UIImage(cgImage: cgImage)
        }
        return nil
    }
}

// MARK: - 5. Visor Rápido de Boleta Estilo SII y Envío con PDF Adjunto
struct DatosCorreoBoleta: Identifiable, Sendable {
    let id = UUID()
    var pagoID: UUID? = nil
    let destinatario: String
    let cc: String
    let asunto: String
    let cuerpo: String
    let archivoURL: URL
}

struct ShareFileItem: Identifiable {
    let id = UUID()
    var pagoID: UUID? = nil
    let url: URL
}

struct ShareSheetModal: UIViewControllerRepresentable {
    let items: [Any]
    var onShared: ((UIActivity.ActivityType?) -> Void)? = nil
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let vc = UIActivityViewController(activityItems: items, applicationActivities: nil)
        vc.completionWithItemsHandler = { activityType, completed, _, _ in
            if completed {
                onShared?(activityType)
            }
        }
        return vc
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct CorreoBoletaPresenterModifier: ViewModifier {
    @Binding var datosCorreo: DatosCorreoBoleta?
    var onSent: (() -> Void)? = nil

    @Environment(\.modelContext) private var context
    @State private var correoComposerItem: DatosCorreoBoleta?
    @State private var correoSinMailItem: DatosCorreoBoleta?
    @State private var mostrarAvisoSinMail = false
    @State private var shareFileItem: ShareFileItem?

    private func registrarEnvioEnContexto(pagoID: UUID?, canal: String) {
        guard let targetID = pagoID else { return }
        let descriptor = FetchDescriptor<Pago>(predicate: #Predicate { $0.id == targetID })
        if let pago = try? context.fetch(descriptor).first {
            pago.registrarEnvioDocumento(canal: canal)
            try? context.save()
        }
    }

    func body(content: Content) -> some View {
        content
            .onChange(of: datosCorreo?.id) { _, _ in
                guard let solicitud = datosCorreo else { return }
                datosCorreo = nil
                if MFMailComposeViewController.canSendMail() {
                    correoComposerItem = solicitud
                } else {
                    UIPasteboard.general.string = solicitud.destinatario
                    correoSinMailItem = solicitud
                    mostrarAvisoSinMail = true
                }
            }
            .sheet(item: $correoComposerItem) { item in
                MailComposerModalView(
                    destinatario: item.destinatario,
                    cc: item.cc,
                    asunto: item.asunto,
                    cuerpo: item.cuerpo,
                    archivoURL: item.archivoURL
                ) { resultado in
                    if resultado == .sent {
                        registrarEnvioEnContexto(pagoID: item.pagoID, canal: "Correo electrónico")
                        onSent?()
                    }
                }
            }
            .sheet(item: $shareFileItem) { item in
                ShareSheetModal(items: [item.url]) { activityType in
                    let canal = (activityType?.rawValue.localizedCaseInsensitiveContains("whatsapp") == true)
                        ? "WhatsApp"
                        : "Compartir / Correo"
                    registrarEnvioEnContexto(pagoID: item.pagoID, canal: canal)
                    onSent?()
                }
            }
            .alert("Enviar Boleta con PDF Adjunto", isPresented: $mostrarAvisoSinMail) {
                if SincroniaDemoManager.shared.modoDemoActivo {
                    Button("Simular envío por Correo (Demo)") {
                        registrarEnvioEnContexto(pagoID: correoSinMailItem?.pagoID, canal: "Correo electrónico (Demo)")
                        onSent?()
                    }
                }
                if let url = correoSinMailItem?.archivoURL {
                    Button("Compartir PDF (Gmail / WhatsApp)") {
                        shareFileItem = ShareFileItem(pagoID: correoSinMailItem?.pagoID, url: url)
                    }
                }
                Button("Cerrar", role: .cancel) { }
            } message: {
                Text(
                    SincroniaDemoManager.shared.modoDemoActivo
                        ? "Estás en Modo Demo. Puedes simular el envío por correo para marcar el documento como enviado o compartir el PDF ficticio."
                        : "Copiamos el correo '\(correoSinMailItem?.destinatario ?? "")' al portapapeles.\n\n" +
                        "Pulsa 'Compartir PDF' para adjuntar la boleta directo en tu app Gmail o WhatsApp y pega el correo.\n\n" +
                        "Consejo: si agregas tu Gmail en Ajustes del iPhone > Apps > Mail > Cuentas, la app abrirá el correo listo con destinatario y PDF adjunto en 1 toque."
                )
            }
    }
}

struct VisorBoletaModalItem: Identifiable {
    let id = UUID()
    var pagoID: UUID? = nil
    let urlPDF: URL
    let folio: Int
    var estadoEnvioCorreo: String? = nil
    var correoExitoso: Bool = true
    var datosCorreo: DatosCorreoBoleta? = nil

    @MainActor
    static func crearDesdePago(
        _ pago: Pago,
        paciente: Paciente?,
        fechaReferencia: Date,
        modalidad: String?,
        estadoEnvioCorreo: String? = nil,
        correoExitoso: Bool = true
    ) -> VisorBoletaModalItem? {
        let receptor = paciente?.receptorFiscal ?? ReceptorFiscal(
            nombre: pago.nombrePaciente,
            rut: "Sin RUT",
            correo: "",
            direccion: "Santiago",
            esApoderado: false
        )
        guard let url = SincroniaBHEService.obtenerOGenerarPDF(
            para: pago,
            paciente: paciente,
            receptor: receptor,
            fechaReferencia: fechaReferencia,
            modalidad: modalidad
        ) else { return nil }

        return crearConArchivo(
            urlPDF: url,
            folio: pago.folioBoleta ?? 1,
            pago: pago,
            paciente: paciente,
            modalidad: modalidad ?? "Atención profesional",
            estadoEnvioCorreo: estadoEnvioCorreo,
            correoExitoso: correoExitoso
        )
    }

    @MainActor
    static func crearConArchivo(
        urlPDF: URL,
        folio: Int,
        pago: Pago,
        paciente: Paciente?,
        modalidad: String,
        estadoEnvioCorreo: String? = nil,
        correoExitoso: Bool = true
    ) -> VisorBoletaModalItem {
        let datosCorreo: DatosCorreoBoleta?
        if let pac = paciente, !pac.receptorFiscal.correo.isEmpty {
            datosCorreo = SincroniaBHEService.construirDatosCorreoBoleta(
                pago: pago,
                paciente: pac,
                receptor: pac.receptorFiscal,
                modalidad: modalidad,
                archivoURL: urlPDF
            )
        } else {
            datosCorreo = nil
        }

        return VisorBoletaModalItem(
            pagoID: pago.id,
            urlPDF: urlPDF,
            folio: folio,
            estadoEnvioCorreo: estadoEnvioCorreo,
            correoExitoso: correoExitoso,
            datosCorreo: datosCorreo
        )
    }
}

struct VisorBoletaSIIView: View {
    var pagoID: UUID? = nil
    let urlPDF: URL
    let folio: Int
    var estadoEnvioCorreo: String? = nil
    var correoExitoso: Bool = true
    var datosCorreo: DatosCorreoBoleta? = nil
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var solicitudCorreo: DatosCorreoBoleta? = nil
    @State private var compartirModalURL: ShareFileItem? = nil
    @State private var correoEnviadoManual = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let estado = estadoEnvioCorreo, !estado.isEmpty {
                    HStack(spacing: 8) {
                        Image(systemName: correoExitoso ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(correoExitoso ? .green : .orange)
                        Text(estado)
                            .font(.caption.bold())
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(correoExitoso ? Color.green.opacity(0.12) : Color.orange.opacity(0.14))
                }
                PDFKitRepresentedView(url: urlPDF)
                    .ignoresSafeArea(edges: .bottom)
            }
            .safeAreaInset(edge: .bottom) {
                if let correo = datosCorreo, !correo.destinatario.isEmpty {
                    VStack(spacing: 6) {
                        Button {
                            solicitudCorreo = correo
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: correoEnviadoManual ? "checkmark.circle.fill" : "paperplane.fill")
                                Text(correoEnviadoManual ? "¡Correo Enviado! Volver a Enviar PDF" : "Enviar con PDF Adjunto a \(correo.destinatario)")
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(correoEnviadoManual ? TemaSalud.exito : TemaSalud.primario)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial)
                }
            }
            .modifier(CorreoBoletaPresenterModifier(datosCorreo: $solicitudCorreo) {
                correoEnviadoManual = true
            })
            .sheet(item: $compartirModalURL) { item in
                ShareSheetModal(items: [item.url]) { activityType in
                    guard let targetID = item.pagoID ?? pagoID else { return }
                    let canal = (activityType?.rawValue.localizedCaseInsensitiveContains("whatsapp") == true)
                        ? "WhatsApp"
                        : "Compartir / Correo"
                    let descriptor = FetchDescriptor<Pago>(predicate: #Predicate { $0.id == targetID })
                    if let pago = try? context.fetch(descriptor).first {
                        pago.registrarEnvioDocumento(canal: canal)
                        try? context.save()
                    }
                }
            }
            .navigationTitle("Boleta SII N° \(folio)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cerrar") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        compartirModalURL = ShareFileItem(pagoID: pagoID, url: urlPDF)
                    } label: {
                        Label("Compartir / Enviar", systemImage: "square.and.arrow.up")
                            .font(.subheadline.bold())
                    }
                }
            }
        }
    }
}

struct PDFKitRepresentedView: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.backgroundColor = .secondarySystemBackground
        pdfView.document = PDFDocument(url: url)
        return pdfView
    }
    func updateUIView(_ uiView: PDFView, context: Context) {
        if uiView.document?.documentURL != url {
            uiView.document = PDFDocument(url: url)
        }
    }
}
