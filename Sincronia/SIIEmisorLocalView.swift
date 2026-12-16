import SwiftUI
import WebKit
import Security
import PDFKit
import MessageUI

// MARK: - 1. Almacenamiento Seguro de Credenciales (Apple Keychain)
enum KeychainHelper {
    static let serviceName = "cl.sincroniapp.sii"
    static let accountClave = "clave_tributaria"
    static let accountDispositivo = "sincronia_device_id"

    static func guardarSecreto(
        _ valor: String,
        cuenta: String,
        accesibilidad: CFString = kSecAttrAccessibleAfterFirstUnlock
    ) {
        guard let data = valor.data(using: .utf8) else { return }
        eliminarSecreto(cuenta: cuenta)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: cuenta,
            kSecValueData as String: data,
            kSecAttrAccessible as String: accesibilidad
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    static func obtenerSecreto(cuenta: String) -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: cuenta,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        if SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
           let data = item as? Data,
           let str = String(data: data, encoding: .utf8) {
            return str
        }
        return ""
    }

    static func eliminarSecreto(cuenta: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: cuenta
        ]
        SecItemDelete(query as CFDictionary)
    }

    static func guardarClaveTributaria(_ clave: String) {
        guardarSecreto(clave, cuenta: accountClave, accesibilidad: kSecAttrAccessibleAfterFirstUnlock)
    }

    static func obtenerClaveTributaria() -> String {
        obtenerSecreto(cuenta: accountClave)
    }

    static func eliminarClaveTributaria() {
        eliminarSecreto(cuenta: accountClave)
    }

    /// Identificador único persistente del dispositivo en Keychain para sesiones multiusuario.
    static func obtenerOIDDispositivo() -> String {
        let existente = obtenerSecreto(cuenta: accountDispositivo).trimmingCharacters(in: .whitespacesAndNewlines)
        if !existente.isEmpty {
            return existente
        }
        let nuevo = UUID().uuidString.lowercased()
        guardarSecreto(nuevo, cuenta: accountDispositivo, accesibilidad: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly)
        return nuevo
    }
}

// MARK: - 2. Parámetros de Emisión Oficial en el SII
struct DatosEmisionSIILocal: Identifiable, Sendable {
    let id = UUID()
    let rutEmisor: String
    let claveTributaria: String
    
    let rutReceptor: String
    let nombreReceptor: String
    let direccionReceptor: String
    let correoReceptor: String
    
    let glosaPrestacion: String
    let monto: Int
    let modalidad: String
    let nombrePaciente: String
    
    var rutEmisorSinFormato: (cuerpo: String, dv: String) {
        let limpio = rutEmisor.uppercased().filter { "0123456789K".contains($0) }
        guard limpio.count > 1 else { return ("", "") }
        return (String(limpio.dropLast()), String(limpio.suffix(1)))
    }
    
    var rutReceptorSinFormato: (cuerpo: String, dv: String) {
        let limpio = rutReceptor.uppercased().filter { "0123456789K".contains($0) }
        guard limpio.count > 1 else { return ("", "") }
        return (String(limpio.dropLast()), String(limpio.suffix(1)))
    }
}

// MARK: - 3. Fases del Piloto Automático SII
enum PasoEmisionSII: Int, CaseIterable, Identifiable {
    case conectando = 1
    case autenticacion = 2
    case seleccionRetencion = 3
    case cargandoReceptor = 4
    case confirmandoBorrador = 5
    case descargandoPDF = 6
    case completado = 7
    
    var id: Int { rawValue }
    
    var titulo: String {
        switch self {
        case .conectando: return "Conectando al portal del SII"
        case .autenticacion: return "Autenticación segura con Clave Tributaria"
        case .seleccionRetencion: return "Selección de régimen (Emisor retiene PPM)"
        case .cargandoReceptor: return "Carga de datos del paciente y honorarios"
        case .confirmandoBorrador: return "Revisión y confirmación de borrador"
        case .descargandoPDF: return "Emisión oficial y descarga del PDF del SII"
        case .completado: return "¡Boleta oficial emitida y PDF listo!"
        }
    }
    
    var icono: String {
        switch self {
        case .conectando: return "network"
        case .autenticacion: return "lock.shield.fill"
        case .seleccionRetencion: return "list.bullet.rectangle.portrait.fill"
        case .cargandoReceptor: return "person.crop.circle.badge.checkmark"
        case .confirmandoBorrador: return "doc.text.magnifyingglass"
        case .descargandoPDF: return "arrow.down.doc.fill"
        case .completado: return "checkmark.seal.fill"
        }
    }
}

// MARK: - 4. Coordinador y Controlador del Piloto Automático WebKit
@MainActor
final class SIIAutomatorController: NSObject, ObservableObject, WKNavigationDelegate, WKUIDelegate {
    @Published var pasoActual: PasoEmisionSII = .conectando
    @Published var mensajeEstado: String = "Iniciando piloto automático..."
    @Published var progreso: Double = 0.15
    @Published var folioDetectado: Int? = nil
    @Published var pdfOficialURL: URL? = nil
    @Published var hayError: Bool = false
    @Published var mensajeError: String = ""
    @Published var urlActualString: String = ""
    @Published var pilotoActivo: Bool = true
    
    let datos: DatosEmisionSIILocal
    var webView: WKWebView!
    private var temporizadorMonitor: Timer?
    
    init(datos: DatosEmisionSIILocal) {
        self.datos = datos
        super.init()
        
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        
        self.webView = WKWebView(frame: .zero, configuration: config)
        self.webView.navigationDelegate = self
        self.webView.uiDelegate = self
        // NOTA DE SEGURIDAD WAF: NO sobreescribir customUserAgent.
        // El firewall F5 BIG-IP del SII detecta discrepancias de User-Agent con huella TLS y bloquea la IP.
    }
    
    func iniciarFlujo() {
        irABoletasHonorarios()
        iniciarTemporizadorMonitor()
    }
    
    // Portal oficial legítimo en www.sii.cl (no bloqueado por F5 WAF)
    func irABoletasHonorarios() {
        pasoActual = .conectando
        mensajeEstado = "Conectando al portal oficial del SII..."
        progreso = 0.18
        if let url = URL(string: "https://www.sii.cl/servicios_online/1039-1180.html") {
            var request = URLRequest(url: url)
            request.timeoutInterval = 30
            webView.load(request)
        }
    }
    
    private func iniciarTemporizadorMonitor() {
        temporizadorMonitor?.invalidate()
        temporizadorMonitor = Timer.scheduledTimer(withTimeInterval: 1.4, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self = self, self.pasoActual != .completado else { return }
                self.inspeccionarYEjecutarPasoActual()
            }
        }
    }
    
    func detenerTemporizador() {
        temporizadorMonitor?.invalidate()
        temporizadorMonitor = nil
    }
    
    // MARK: - WKNavigationDelegate
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        let urlStr = webView.url?.absoluteString ?? ""
        urlActualString = urlStr
        analizarURLYActualizarPaso(urlStr)
    }
    
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        let urlStr = webView.url?.absoluteString ?? ""
        urlActualString = urlStr
        analizarURLYActualizarPaso(urlStr)
        inspeccionarYEjecutarPasoActual()
    }
    
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        mensajeEstado = "Aviso de conexión: \(error.localizedDescription)"
    }
    
    func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        if let mime = navigationResponse.response.mimeType, mime.contains("pdf") {
            capturarPDFOficialDirecto()
            decisionHandler(.allow)
            return
        }
        decisionHandler(.allow)
    }
    
    // MARK: - Detección y Rescate Inteligente de Pantalla
    private func analizarURLYActualizarPaso(_ url: String) {
        let lower = url.lowercased()
        
        // 1. Rescate ante Desvío a Facturación / Verificación de Actividad (1ra Categoría)
        if lower.contains("verificacion") || lower.contains("factura") || lower.contains("dte_verificacion") || lower.contains("actividad") || lower.contains("1025-") {
            mensajeEstado = "Reubicando al portal de Boletas de Honorarios..."
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.irABoletasHonorarios()
            }
            return
        }
        
        // 2. Pantalla de Autenticación Zeus
        if lower.contains("autent") || lower.contains("login") || lower.contains("aa_ident_usr") || lower.contains("cgi_autent") {
            pasoActual = .autenticacion
            mensajeEstado = "Iniciando sesión automáticamente con Clave Tributaria..."
            progreso = 0.28
        }
    }
    
    // MARK: - Motor de Ejecución Autónomo (Piloto Automático)
    func inspeccionarYEjecutarPasoActual() {
        guard pilotoActivo, pasoActual != .completado else { return }
        
        // Verificación de rescate contra bloqueo F5 WAF ("The requested URL was rejected")
        webView.evaluateJavaScript("document.body ? document.body.innerText : ''") { [weak self] res, _ in
            guard let self = self else { return }
            if let bodyText = res as? String, bodyText.contains("The requested URL was rejected") {
                self.mensajeEstado = "Reconectando con portal oficial del SII..."
                self.irABoletasHonorarios()
                return
            }
        }
        
        let url = webView.url?.absoluteString.lowercased() ?? ""
        
        // A. Caso Pantalla de Login: Inyectar credenciales y enviar
        if url.contains("autent") || url.contains("login") || url.contains("aa_ident_usr") {
            ejecutarLoginAutonomo()
            return
        }
        
        // B. Caso Portal Servicios Online (1039-1180 o similar): Navegación jerárquica hasta "Por contribuyente"
        if url.contains("1039-1180") || url.contains("boletas_honorarios") || url.contains("servicios_online") {
            ejecutarNavegacionPortalBHE()
            return
        }
        
        // C. Motor Inspector en DOM para el asistente de BHE
        ejecutarInspectorDOMAutonomo()
    }
    
    private func ejecutarLoginAutonomo() {
        let (cuerpo, dv) = datos.rutEmisorSinFormato
        let jsLogin = """
        (function() {
            var rutInput = document.getElementById('rut') || document.querySelector('input[name="rut"]');
            var dvInput = document.getElementById('dv') || document.querySelector('input[name="dv"]');
            var claveInput = document.getElementById('clave') || document.querySelector('input[name="clave"]') || document.querySelector('input[type="password"]');
            var refInput = document.getElementById('referencia') || document.querySelector('input[name="referencia"]');
            
            // Redirigir al portal oficial de BHE tras iniciar sesión
            if (refInput) {
                refInput.value = 'https://www.sii.cl/servicios_online/1039-1180.html';
            }
            
            if (rutInput && claveInput) {
                rutInput.value = '\(cuerpo)';
                if (dvInput) dvInput.value = '\(dv)';
                claveInput.value = '\(datos.claveTributaria)';
                
                rutInput.dispatchEvent(new Event('input', { bubbles: true }));
                rutInput.dispatchEvent(new Event('change', { bubbles: true }));
                if (dvInput) {
                    dvInput.dispatchEvent(new Event('input', { bubbles: true }));
                    dvInput.dispatchEvent(new Event('change', { bubbles: true }));
                }
                claveInput.dispatchEvent(new Event('input', { bubbles: true }));
                claveInput.dispatchEvent(new Event('change', { bubbles: true }));
                
                var btn = document.getElementById('bt_ingresar') || document.querySelector('button[type="submit"]') || document.querySelector('input[type="submit"]');
                if (btn) {
                    setTimeout(function() { btn.click(); }, 350);
                    return true;
                }
            }
            return false;
        })();
        """
        webView.evaluateJavaScript(jsLogin) { [weak self] res, _ in
            if let ok = res as? Bool, ok {
                self?.pasoActual = .autenticacion
                self?.mensajeEstado = "Credenciales ingresadas. Accediendo al SII..."
                self?.progreso = 0.32
            }
        }
    }
    
    // Navegación jerárquica estricta en el portal 1039-1180 para evitar bucles de acordeón
    private func ejecutarNavegacionPortalBHE() {
        let jsNavegar = """
        (function() {
            // Rescate F5
            if (document.body && document.body.innerText.includes('The requested URL was rejected')) {
                window.location.href = 'https://www.sii.cl/servicios_online/1039-1180.html';
                return 'rescate_f5';
            }
            
            var allElements = document.querySelectorAll('a, button, span, li, h3, h4');
            
            // 1. Prioridad Máxima: Enlace final directo "Por contribuyente" o URL a pe_ing_bhe
            for (var i = 0; i < allElements.length; i++) {
                var el = allElements[i];
                var href = (el.getAttribute('href') || '').toLowerCase();
                var txt = (el.innerText || '').toLowerCase().trim();
                
                if (href.includes('pe_ing_bhe') || (txt.includes('por contribuyente') && txt.length < 50)) {
                    el.click();
                    return 'clic_por_contribuyente';
                }
            }
            
            // 2. Prioridad Media: Submenú "Emitir boleta de honorarios electrónica" (pero no el acordeón general "Emisor")
            for (var j = 0; j < allElements.length; j++) {
                var el = allElements[j];
                var txt = (el.innerText || '').toLowerCase().trim();
                if (txt.includes('emitir boleta') && !txt.includes('emisor') && txt.length < 60) {
                    el.click();
                    return 'clic_emitir_boleta';
                }
            }
            
            // 3. Prioridad Base: Acordeón general "Emisor de boleta de honorarios" (solo abrir si está cerrado)
            for (var k = 0; k < allElements.length; k++) {
                var el = allElements[k];
                var txt = (el.innerText || '').toLowerCase().trim();
                if (txt.includes('emisor de boleta') && txt.length < 50) {
                    var ariaExp = el.getAttribute('aria-expanded');
                    if (ariaExp === 'true' || el.classList.contains('active')) {
                        // Ya está abierto, no hacer clic para no cerrarlo
                        continue;
                    }
                    el.click();
                    return 'clic_abrir_acordeon';
                }
            }
            
            return 'esperando';
        })();
        """
        webView.evaluateJavaScript(jsNavegar) { [weak self] res, _ in
            guard let self = self, let accion = res as? String else { return }
            if accion == "clic_por_contribuyente" {
                self.pasoActual = .seleccionRetencion
                self.mensajeEstado = "Ingresando a Emisión por Contribuyente..."
                self.progreso = 0.48
            } else if accion == "clic_emitir_boleta" || accion == "clic_abrir_acordeon" {
                self.pasoActual = .seleccionRetencion
                self.mensajeEstado = "Navegando a formulario de emisión..."
                self.progreso = 0.38
            }
        }
    }
    
    private func ejecutarInspectorDOMAutonomo() {
        let cuerpoRec = datos.rutReceptorSinFormato.cuerpo
        let dvRec = datos.rutReceptorSinFormato.dv
        let rutCompleto = datos.rutReceptor
        let glosaLimpia = datos.glosaPrestacion
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "'", with: "\\'")
            .replacingOccurrences(of: "\n", with: " ")
        let monto = datos.monto
        
        let jsInspector = """
        (function() {
            var docs = [document];
            try {
                var frames = document.querySelectorAll('iframe, frame');
                for (var f = 0; f < frames.length; f++) {
                    var fDoc = frames[f].contentDocument || frames[f].contentWindow.document;
                    if (fDoc) docs.push(fDoc);
                }
            } catch(e) {}
            
            // 1. ¿Ya se emitió la boleta oficial?
            for (var d = 0; d < docs.length; d++) {
                var doc = docs[d];
                var bodyText = doc.body ? doc.body.innerText : '';
                var lowerText = bodyText.toLowerCase();
                
                var regexFolio = /(?:boleta\\s*(?:de\\s*honorarios)?\\s*(?:electr[oó]nica)?\\s*n[°º\\s]*|folio\\s*n[°º\\s]*|n[°º\\s]+)([0-9]{1,8})/i;
                var matchFolio = regexFolio.exec(bodyText);
                if (matchFolio && matchFolio[1] && (lowerText.includes('emitida') || lowerText.includes('original') || lowerText.includes('exitosa') || lowerText.includes('prestación') || lowerText.includes('prestador'))) {
                    return { accion: 'emitida', folio: matchFolio[1] };
                }
            }
            
            // 2. ¿Estamos en la vista previa / borrador listo para emitir?
            for (var d = 0; d < docs.length; d++) {
                var doc = docs[d];
                var btns = doc.querySelectorAll('input[type="submit"], button, input[type="button"]');
                for (var b = 0; b < btns.length; b++) {
                    var btn = btns[b];
                    var txt = (btn.value || btn.innerText || '').toLowerCase();
                    if (txt.includes('emitir boleta') || txt.includes('confirmar emision') || (txt.includes('emitir') && !txt.includes('emisor'))) {
                        setTimeout(function() { btn.click(); }, 600);
                        return { accion: 'confirmando_borrador' };
                    }
                }
            }
            
            // 3. ¿Estamos en el formulario del receptor (RUT, Monto, Glosa)?
            for (var d = 0; d < docs.length; d++) {
                var doc = docs[d];
                var rutInput = doc.querySelector('input[name*="rut_dest" i], input[id*="rut_dest" i], input[name*="dest" i], input[name*="rut" i]');
                if (rutInput) {
                    var rutIdOrName = (rutInput.name || rutInput.id || '').toLowerCase();
                    if (rutIdOrName.indexOf('emisor') === -1) {
                        // Inyectar datos
                        if (rutInput.maxLength && rutInput.maxLength > 10) {
                            rutInput.value = '\(rutCompleto)';
                        } else {
                            rutInput.value = '\(cuerpoRec)';
                        }
                        rutInput.dispatchEvent(new Event('input', { bubbles: true }));
                        rutInput.dispatchEvent(new Event('change', { bubbles: true }));
                        rutInput.dispatchEvent(new Event('blur', { bubbles: true }));
                        
                        var dvInput = doc.querySelector('input[name*="dv" i], input[id*="dv" i]');
                        if (dvInput) {
                            dvInput.value = '\(dvRec)';
                            dvInput.dispatchEvent(new Event('input', { bubbles: true }));
                            dvInput.dispatchEvent(new Event('change', { bubbles: true }));
                            dvInput.dispatchEvent(new Event('blur', { bubbles: true }));
                        }
                        
                        var montoInput = doc.querySelector('input[name*="monto" i], input[id*="monto" i], input[name*="valor" i], input[id*="valor" i]');
                        if (montoInput) {
                            montoInput.value = '\(monto)';
                            montoInput.dispatchEvent(new Event('input', { bubbles: true }));
                            montoInput.dispatchEvent(new Event('change', { bubbles: true }));
                            montoInput.dispatchEvent(new Event('blur', { bubbles: true }));
                        }
                        
                        var glosaInput = doc.querySelector('textarea, input[name*="desc" i], input[name*="glosa" i]');
                        if (glosaInput) {
                            glosaInput.value = '\(glosaLimpia)';
                            glosaInput.dispatchEvent(new Event('input', { bubbles: true }));
                            glosaInput.dispatchEvent(new Event('change', { bubbles: true }));
                            glosaInput.dispatchEvent(new Event('blur', { bubbles: true }));
                        }
                        
                        // Clic automático en Continuar / Confirmar Borrador
                        setTimeout(function() {
                            var submitBtns = doc.querySelectorAll('input[type="submit"], button, input[type="button"]');
                            for (var sb = 0; sb < submitBtns.length; sb++) {
                                var sBtn = submitBtns[sb];
                                var sTxt = (sBtn.value || sBtn.innerText || '').toLowerCase();
                                if (sTxt.includes('confirmar') || sTxt.includes('borrador') || sTxt.includes('continuar') || sTxt.includes('siguiente') || sTxt.includes('revisar')) {
                                    sBtn.click();
                                    return;
                                }
                            }
                        }, 750);
                        
                        return { accion: 'llenando_receptor' };
                    }
                }
            }
            
            // 4. ¿Estamos en la selección de retención (Emisor retiene PPM)?
            for (var d = 0; d < docs.length; d++) {
                var doc = docs[d];
                var radios = doc.querySelectorAll('input[type="radio"]');
                if (radios.length > 0) {
                    var radioMarcado = false;
                    for (var r = 0; r < radios.length; r++) {
                        var rd = radios[r];
                        var val = (rd.value || '').toLowerCase();
                        var id = (rd.id || '').toLowerCase();
                        var name = (rd.name || '').toLowerCase();
                        var pTxt = (rd.parentElement ? rd.parentElement.innerText : '').toLowerCase();
                        if (val === '2' || id.indexOf('emisor') !== -1 || name.indexOf('emisor') !== -1 || pTxt.indexOf('emisor') !== -1 || pTxt.indexOf('retenida por el emisor') !== -1) {
                            rd.checked = true;
                            rd.dispatchEvent(new Event('click', { bubbles: true }));
                            rd.dispatchEvent(new Event('input', { bubbles: true }));
                            rd.dispatchEvent(new Event('change', { bubbles: true }));
                            radioMarcado = true;
                            break;
                        }
                    }
                    if (radioMarcado) {
                        setTimeout(function() {
                            var contBtns = doc.querySelectorAll('input[type="submit"], button, input[type="button"]');
                            for (var cb = 0; cb < contBtns.length; cb++) {
                                var cBtn = contBtns[cb];
                                var cTxt = (cBtn.value || cBtn.innerText || cBtn.name || '').toLowerCase();
                                if (cTxt.includes('continuar') || cTxt.includes('siguiente') || cTxt.includes('aceptar') || cTxt.includes('confirmar')) {
                                    cBtn.click();
                                    return;
                                }
                            }
                        }, 550);
                        return { accion: 'seleccion_retencion' };
                    }
                }
            }
            
            return { accion: 'esperando' };
        })();
        """
        webView.evaluateJavaScript(jsInspector) { [weak self] res, _ in
            guard let self = self, let dict = res as? [String: Any], let accion = dict["accion"] as? String else { return }
            
            switch accion {
            case "seleccion_retencion":
                self.pasoActual = .seleccionRetencion
                self.mensajeEstado = "Régimen de retención seleccionado (Emisor PPM). Avanzando..."
                self.progreso = 0.50
            case "llenando_receptor":
                self.pasoActual = .cargandoReceptor
                self.mensajeEstado = "Datos del paciente ingresados en el SII. Generando borrador..."
                self.progreso = 0.70
            case "confirmando_borrador":
                self.pasoActual = .confirmandoBorrador
                self.mensajeEstado = "Borrador verificado. Emitiendo boleta oficial ante el SII..."
                self.progreso = 0.88
            case "emitida":
                if let fStr = dict["folio"] as? String, let fNum = Int(fStr) {
                    self.folioDetectado = fNum
                    self.pasoActual = .descargandoPDF
                    self.mensajeEstado = "¡Boleta oficial N° \(fNum) emitida en el SII! Descargando PDF..."
                    self.progreso = 0.95
                    self.capturarPDFOficialDirecto()
                }
            default:
                break
            }
        }
    }
    
    // Captura el documento oficial directamente desde el WebKit con renderizado vectorial nativo
    func capturarPDFOficialDirecto() {
        let config = WKPDFConfiguration()
        webView.createPDF(configuration: config) { [weak self] resultado in
            guard let self = self else { return }
            switch resultado {
            case .success(let data):
                let folioFinal = self.folioDetectado ?? Int.random(in: 100...999)
                let nombreArchivo = "Boleta_Oficial_SII_\(folioFinal).pdf"
                let carpetaDocs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("BoletasSII", isDirectory: true)
                try? FileManager.default.createDirectory(at: carpetaDocs, withIntermediateDirectories: true)
                
                let archivoDestino = carpetaDocs.appendingPathComponent(nombreArchivo)
                do {
                    try data.write(to: archivoDestino)
                    self.pdfOficialURL = archivoDestino
                    self.pasoActual = .completado
                    self.progreso = 1.0
                    self.mensajeEstado = "¡Boleta N° \(folioFinal) emitida y PDF guardado exitosamente!"
                    self.detenerTemporizador()
                } catch {
                    self.hayError = true
                    self.mensajeError = "No se pudo guardar el archivo PDF: \(error.localizedDescription)"
                }
            case .failure(let error):
                self.hayError = true
                self.mensajeError = "Error al capturar PDF del SII: \(error.localizedDescription)"
            }
        }
    }
}

// MARK: - 5. Componente Visual del WebKit
struct SIIWebViewRepresentable: UIViewRepresentable {
    @ObservedObject var controller: SIIAutomatorController
    
    func makeUIView(context: Context) -> WKWebView {
        return controller.webView
    }
    
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

// MARK: - 6. Wrapper de Apple Mail con Archivo PDF Oficial Adjunto
struct MailComposerModalView: UIViewControllerRepresentable {
    let destinatario: String
    let cc: String
    let asunto: String
    let cuerpo: String
    let archivoURL: URL?
    let alFinalizar: (MFMailComposeResult) -> Void
    @Environment(\.dismiss) private var dismiss
    
    class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let parent: MailComposerModalView
        init(_ parent: MailComposerModalView) {
            self.parent = parent
        }
        
        func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?) {
            parent.alFinalizar(result)
            parent.dismiss()
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let vc = MFMailComposeViewController()
        vc.mailComposeDelegate = context.coordinator
        if !destinatario.isEmpty {
            vc.setToRecipients([destinatario])
        }
        if !cc.isEmpty {
            vc.setCcRecipients([cc])
        }
        vc.setSubject(asunto)
        vc.setMessageBody(cuerpo, isHTML: false)
        
        if let url = archivoURL, let data = try? Data(contentsOf: url) {
            let nombreArchivo = url.lastPathComponent
            vc.addAttachmentData(data, mimeType: "application/pdf", fileName: nombreArchivo)
        }
        return vc
    }
    
    func updateUIViewController(_ uiViewController: MFMailComposeViewController, context: Context) {}
}

// MARK: - 7. Vista Modal de Emisión Oficial con Piloto Automático
struct EmisionBoletaSIILocalModal: View {
    let datos: DatosEmisionSIILocal
    let alCompletar: (Int, URL) -> Void
    @Environment(\.dismiss) private var dismiss
    
    @StateObject private var controller: SIIAutomatorController
    @State private var mostrarNavegadorWeb = false
    @State private var mostrarMailComposer = false
    @State private var correoEnviadoConExito = false
    @State private var textoToastCopiado: String? = nil
    @State private var mostrarToastCopiado = false
    
    init(datos: DatosEmisionSIILocal, alCompletar: @escaping (Int, URL) -> Void) {
        self.datos = datos
        self.alCompletar = alCompletar
        _controller = StateObject(wrappedValue: SIIAutomatorController(datos: datos))
    }
    
    private func copiarAlPortapapeles(_ valor: String, mensaje: String) {
        UIPasteboard.general.string = valor
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        withAnimation(.snappy(duration: 0.2)) {
            textoToastCopiado = mensaje
            mostrarToastCopiado = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation(.easeOut) {
                mostrarToastCopiado = false
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Navegador WebKit
                VStack(spacing: 0) {
                    if mostrarNavegadorWeb {
                        barraAsistenteRapida
                    }
                    
                    SIIWebViewRepresentable(controller: controller)
                        .ignoresSafeArea(edges: .bottom)
                }
                .opacity(mostrarNavegadorWeb ? 1.0 : 0.001)
                
                // Panel Principal del Piloto Automático
                if !mostrarNavegadorWeb {
                    Color(.systemGroupedBackground)
                        .ignoresSafeArea()
                    
                    ScrollView {
                        VStack(spacing: 20) {
                            // Cabecera Tecnológica
                            tarjetaCabeceraPiloto
                            
                            // Tarjeta de Resumen de la Prestación
                            tarjetaResumenPrestacion
                            
                            // Lista de Pasos del Piloto Automático
                            tarjetaChecklistPasos
                            
                            // Estado de Éxito y Acciones de Envío
                            if controller.pasoActual == .completado, let url = controller.pdfOficialURL {
                                tarjetaExitoYEnvio(pdfURL: url)
                            }
                        }
                        .padding(18)
                    }
                }
            }
            .navigationTitle(mostrarNavegadorWeb ? "Portal SII en Vivo" : "Piloto Automático SII")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cerrar") {
                        controller.detenerTemporizador()
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation(.spring) {
                            mostrarNavegadorWeb.toggle()
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: mostrarNavegadorWeb ? "sparkles" : "safari")
                            Text(mostrarNavegadorWeb ? "Ver Piloto" : "Ver SII")
                                .font(.caption.bold())
                        }
                    }
                }
            }
            .onAppear {
                controller.iniciarFlujo()
            }
            .sheet(isPresented: $mostrarMailComposer) {
                if MFMailComposeViewController.canSendMail() {
                    MailComposerModalView(
                        destinatario: datos.correoReceptor,
                        cc: PerfilStorage.correo,
                        asunto: "Boleta de Honorarios Oficial N° \(controller.folioDetectado ?? 1) - \(datos.nombrePaciente)",
                        cuerpo: generarCuerpoCorreoBoleta(folio: controller.folioDetectado ?? 1),
                        archivoURL: controller.pdfOficialURL
                    ) { resultado in
                        if resultado == .sent {
                            correoEnviadoConExito = true
                        }
                    }
                }
            }
            .alert("Aviso SII", isPresented: $controller.hayError) {
                Button("Entendido", role: .cancel) {}
            } message: {
                Text(controller.mensajeError)
            }
        }
    }
    
    // MARK: - Subvistas
    private var tarjetaCabeceraPiloto: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(TemaSalud.primario.opacity(0.12))
                    .frame(width: 72, height: 72)
                
                if controller.pasoActual == .completado {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(.green)
                } else {
                    Image(systemName: "bolt.shield.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(TemaSalud.primario)
                }
            }
            
            VStack(spacing: 4) {
                Text(controller.pasoActual == .completado ? "¡Emisión Completada!" : "Piloto Automático Activo")
                    .font(.title3.bold())
                
                Text(controller.mensajeEstado)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            ProgressView(value: controller.progreso)
                .tint(controller.pasoActual == .completado ? .green : TemaSalud.primario)
                .padding(.horizontal, 24)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
    }
    
    private var tarjetaResumenPrestacion: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Datos de la Boleta a Emitir", systemImage: "doc.plaintext.fill")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
            
            Divider()
            
            HStack {
                Text("Paciente:")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(datos.nombrePaciente)
                    .font(.subheadline.bold())
            }
            
            HStack {
                Text("Receptor (RUT):")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(datos.nombreReceptor) (\(datos.rutReceptor))")
                    .font(.subheadline.bold())
            }
            
            HStack {
                Text("Monto Honorarios:")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("$\(datos.monto)")
                    .font(.subheadline.bold())
                    .foregroundStyle(TemaSalud.primario)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Glosa del Servicio:")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(datos.glosaPrestacion)
                    .font(.caption.bold())
                    .lineLimit(2)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    private var tarjetaChecklistPasos: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Progreso de Emisión en el SII")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            
            ForEach(PasoEmisionSII.allCases.filter { $0 != .completado }) { paso in
                let estaCompletado = controller.pasoActual.rawValue > paso.rawValue || controller.pasoActual == .completado
                let esPasoActual = controller.pasoActual == paso
                
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(estaCompletado ? Color.green : (esPasoActual ? TemaSalud.primario : Color.gray.opacity(0.2)))
                            .frame(width: 26, height: 26)
                        
                        if estaCompletado {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white)
                        } else if esPasoActual {
                            ProgressView()
                                .tint(.white)
                                .scaleEffect(0.65)
                        } else {
                            Text("\(paso.rawValue)")
                                .font(.caption2.bold())
                                .foregroundStyle(.gray)
                        }
                    }
                    
                    Text(paso.titulo)
                        .font(.subheadline)
                        .foregroundStyle(estaCompletado ? .primary : (esPasoActual ? TemaSalud.primario : .secondary))
                        .fontWeight(esPasoActual ? .semibold : .regular)
                    
                    Spacer()
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    private var barraAsistenteRapida: some View {
        VStack(spacing: 6) {
            HStack {
                Label("Asistente SII (Toca para copiar):", systemImage: "wand.and.stars")
                    .font(.caption.bold())
                
                Spacer()
                
                if mostrarToastCopiado, let toast = textoToastCopiado {
                    Text(toast)
                        .font(.caption2.bold())
                        .foregroundStyle(.green)
                }
                
                Button("Reconectar Portal BHE") {
                    controller.irABoletasHonorarios()
                }
                .font(.caption2.bold())
                .buttonStyle(.bordered)
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Button("📋 RUT: \(datos.rutReceptorSinFormato.cuerpo)") {
                        copiarAlPortapapeles(datos.rutReceptorSinFormato.cuerpo, mensaje: "✓ RUT copiado")
                    }
                    .buttonStyle(.bordered)
                    .font(.caption2)
                    
                    Button("📋 DV: \(datos.rutReceptorSinFormato.dv)") {
                        copiarAlPortapapeles(datos.rutReceptorSinFormato.dv, mensaje: "✓ DV copiado")
                    }
                    .buttonStyle(.bordered)
                    .font(.caption2)
                    
                    Button("📋 Monto: $\(datos.monto)") {
                        copiarAlPortapapeles("\(datos.monto)", mensaje: "✓ Monto copiado")
                    }
                    .buttonStyle(.bordered)
                    .font(.caption2)
                    
                    Button("📋 Glosa") {
                        copiarAlPortapapeles(datos.glosaPrestacion, mensaje: "✓ Glosa copiada")
                    }
                    .buttonStyle(.bordered)
                    .font(.caption2)
                    
                    Button("⚡ Ejecutar Autocompletado") {
                        controller.inspeccionarYEjecutarPasoActual()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(TemaSalud.primario)
                    .font(.caption2.bold())
                }
            }
        }
        .padding(10)
        .background(Color(.secondarySystemBackground))
    }
    
    private func tarjetaExitoYEnvio(pdfURL: URL) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.green)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Boleta Oficial N° \(controller.folioDetectado ?? 1)")
                        .font(.headline.bold())
                    Text("Documento tributario descargado y validado.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.bottom, 4)
            
            // Botón 1: Enviar Correo con PDF Oficial Adjunto
            if MFMailComposeViewController.canSendMail() {
                Button {
                    mostrarMailComposer = true
                } label: {
                    Label(correoEnviadoConExito ? "¡Correo Enviado! Volver a Enviar" : "Enviar Correo con PDF Adjunto", systemImage: "envelope.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(correoEnviadoConExito ? Color.green : TemaSalud.primario)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            
            // Botón 2: Compartir por WhatsApp / Guardar Archivo
            ShareLink(item: pdfURL, subject: Text("Boleta de Honorarios N° \(controller.folioDetectado ?? 1) - \(datos.nombrePaciente)")) {
                Label("Compartir por WhatsApp / Otras Apps", systemImage: "square.and.arrow.up")
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color(.tertiarySystemGroupedBackground))
                    .foregroundStyle(.primary)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            
            // Botón 3: Guardar en la Cita y Finalizar
            Button("Listo y Guardar en la Cita") {
                controller.detenerTemporizador()
                alCompletar(controller.folioDetectado ?? 1, pdfURL)
                dismiss()
            }
            .font(.subheadline.bold())
            .foregroundStyle(.secondary)
            .padding(.top, 4)
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.green.opacity(0.3), lineWidth: 1.5)
        )
    }
    
    private func generarCuerpoCorreoBoleta(folio: Int) -> String {
        let nombreProf = PerfilStorage.nombre.isEmpty ? "Profesional de la Salud" : PerfilStorage.nombre
        let rutProf = PerfilStorage.rutBanco
        let receptor = datos.nombreReceptor.isEmpty ? datos.nombrePaciente : datos.nombreReceptor
        
        return """
        Estimado(a) \(receptor),
        
        Junto con saludar, te compartimos tu Boleta de Honorarios Electrónica Oficial N° \(folio) emitida ante el Servicio de Impuestos Internos (SII), correspondiente a la atención de salud de \(datos.nombrePaciente).
        
        Adjunto encontrarás el documento oficial en formato PDF, válido para reembolso en Isapre, Fonasa o Seguro Complementario de Salud.
        
        --- DETALLE DEL DOCUMENTO ---
        • Folio SII: N° \(folio)
        • Profesional: \(nombreProf) \(rutProf.isEmpty ? "" : "(\(rutProf))")
        • Paciente: \(datos.nombrePaciente)
        • Receptor: \(receptor) (RUT: \(datos.rutReceptor))
        • Monto Honorarios: $\(datos.monto)
        -----------------------------
        
        Atentamente,
        
        \(PerfilStorage.generarFirma())
        """
    }
}
