import Foundation
import Network
import SystemConfiguration

/// Lo que el teléfono de un jugador muestra de su carro.
struct Ficha {
    var nombre: String, color: String       // color en #rrggbb
    var carro: Data, icono: Data            // PNG
}

/// Los teléfonos como cabina de carreras. Mientras está prendido, el juego sirve una página por jugador en el Wi-Fi de la casa.
/// Sin la clave del código QR no se abre la página ni se maneja nada; no sale nada a internet.
/// La clave y el puerto se guardan en este Mac: así el icono que alguien deja en su teléfono sirve la próxima vez.
final class Telefono {
    static let maximo = 4

    private struct Puesto {
        var clave: String
        var mano: NWConnection?
        var ultimo = Mando(), cuando = 0.0
        var enviando = false
    }
    private var puestos: [Puesto]
    private var activos = 1
    private var paginas: NWListener?, timon: NWListener?
    private var visitas: [ObjectIdentifier: NWConnection] = [:]
    private var entrando: [ObjectIdentifier: NWConnection] = [:]      // timones que aún no dicen su clave
    private var red: NWPathMonitor?, ip: String?, puertoLibre = false, intentos = 0
    private let caja: UserDefaults

    private(set) var enlaces: [String] = []
    var conectados: [Bool] { puestos.prefix(activos).map { $0.mano != nil } }
    private var corte = Corte()
    var direccion: () -> String? = Telefono.direccion, espera = 6.0      // las pruebas las cambian
    var alCambiar: ((String) -> Void)?
    var ficha: ((Int) -> Ficha)?

    init(caja: UserDefaults = .standard) {
        self.caja = caja
        let hay = (caja.stringArray(forKey: "telefono.claves") ?? []).filter(Peticion.esClave)
        puestos = (0..<Telefono.maximo).map { Puesto(clave: hay.count == Telefono.maximo ? hay[$0] : Peticion.clave()) }
        guardarClaves()
    }
    private func guardarClaves() { caja.set(puestos.map(\.clave), forKey: "telefono.claves") }

    /// Si el teléfono se bloquea o se va, sus órdenes vencen: el carro no queda acelerando solo.
    func mando(_ i: Int) -> Mando? {
        guard puestos.indices.contains(i), i < activos, puestos[i].mano != nil, ProcessInfo.processInfo.systemUptime - puestos[i].cuando < 0.4 else { return nil }
        return puestos[i].ultimo
    }

    /// Cuántos códigos hay. Los que sobran dejan de servir hasta que haya más jugadores.
    func jugadores(_ n: Int) {
        activos = min(max(n, 1), Telefono.maximo)
        for i in puestos.indices where i >= activos { soltar(i) }
        if paginas?.port != nil, !enlaces.isEmpty { armarEnlaces() }
        presentar()
        if !enlaces.isEmpty { avisar() }
    }

    /// Quien tenía un código guardado deja de poder entrar.
    func renovar() {
        for i in puestos.indices { soltar(i); puestos[i].clave = Peticion.clave() }
        guardarClaves()
        if red != nil { cerrar(); deNuevo() }
    }

    func prender() {
        apagar()
        // Si el Mac cambia de red, la dirección vieja ya no sirve: se abre otra vez.
        let r = NWPathMonitor()
        r.pathUpdateHandler = { [weak self, weak r] _ in
            // Un corte corto que vuelve con la misma dirección no cambia nada: el teléfono se reconecta solo.
            guard let self, let r, r === self.red else { return }
            self.cambioLaRed()
        }
        red = r
        deNuevo()
        r.start(queue: .main)
    }

    func cambioLaRed() {
        switch corte.cambio(ahora: direccion(), antes: ip, abierto: paginas != nil) {
        case .nada: break
        case .abrir: cerrar(); deNuevo()
        case .esperar(let n):
            // Sin red por un rato largo: los códigos ya no sirven, y el menú lo dice en vez de seguir mostrándolos.
            DispatchQueue.main.asyncAfter(deadline: .now() + espera) { [weak self] in
                guard let self, red != nil, paginas != nil, corte.vencio(n, ahora: direccion(), antes: ip) else { return }
                cerrar()
                deNuevo()
            }
        }
    }

    /// Siempre el mismo puerto. Solo si otro programa lo tiene se usa uno prestado, sin olvidar el de siempre.
    private var puerto: NWEndpoint.Port {
        if puertoLibre { return .any }
        var p = caja.integer(forKey: "telefono.puerto")
        if !(20_000..<30_000).contains(p) { p = Int.random(in: 20_000..<30_000); caja.set(p, forKey: "telefono.puerto") }
        return NWEndpoint.Port(rawValue: UInt16(p))!
    }

    /// Cada apertura vuelve a probar primero el puerto de siempre, que es el que conocen los iconos guardados.
    private func deNuevo() { (puertoLibre, intentos) = (false, 0); abrir() }

    private func abrir() {
        ip = direccion()
        guard let ip else { alCambiar?("Conecta este Mac al Wi-Fi. Los códigos aparecen solos."); return }
        let ws = NWProtocolWebSocket.Options()
        ws.autoReplyPing = true
        ws.maximumMessageSize = 64
        ws.setClientRequestHandler(.main) { [weak self] subs, _ in
            guard let self, let s = subs.first(where: { self.puesto($0) != nil }) else { return .init(status: .reject, subprotocol: nil) }
            return .init(status: .accept, subprotocol: s)
        }
        let conTimon = NWParameters.tcp, soloPagina = NWParameters.tcp
        conTimon.defaultProtocolStack.applicationProtocols.insert(ws, at: 0)
        soloPagina.allowLocalEndpointReuse = true
        conTimon.requiredLocalEndpoint = .hostPort(host: NWEndpoint.Host(ip), port: .any)       // solo esa red
        soloPagina.requiredLocalEndpoint = .hostPort(host: NWEndpoint.Host(ip), port: puerto)
        guard let t = try? NWListener(using: conTimon), let p = try? NWListener(using: soloPagina) else { fallo(); return }
        (timon, paginas) = (t, p)
        t.newConnectionHandler = { [weak self] in self?.entraTimon($0) }
        p.newConnectionHandler = { [weak self] in self?.entraVisita($0) }
        t.stateUpdateHandler = { [weak self, weak t] e in
            guard let self, let t, t === self.timon else { return }
            if case .failed = e { self.fallo() }
            if case .ready = e { self.paginas?.start(queue: .main) }
        }
        p.stateUpdateHandler = { [weak self, weak p] e in
            guard let self, let p, p === self.paginas else { return }
            if case .failed = e {
                guard case .failed(.posix(.EADDRINUSE)) = e, !self.puertoLibre else { self.fallo(); return }
                // Puede ser el cierre anterior que aún no termina: se insiste antes de usar uno prestado.
                self.intentos += 1
                self.puertoLibre = self.intentos > 3
                self.cerrar()
                let red = self.red
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in if let self, self.red === red, red != nil, self.paginas == nil { self.abrir() } }
            }
            if case .ready = e { self.armarEnlaces(); self.avisar() }
        }
        t.start(queue: .main)
    }

    private func armarEnlaces() {
        guard let ip, let n = paginas?.port?.rawValue else { return }
        enlaces = puestos.prefix(activos).map { "http://\(ip):\(n)/\($0.clave)" }
    }

    func apagar() {
        red?.cancel()
        red = nil
        corte.olvidar()
        cerrar()
    }

    private func cerrar() {
        [paginas, timon].forEach { $0?.cancel() }
        visitas.values.forEach { $0.cancel() }
        entrando.values.forEach { $0.cancel() }
        for i in puestos.indices { soltar(i) }
        (paginas, timon, enlaces) = (nil, nil, [])
        (visitas, entrando) = ([:], [:])
    }
    private func soltar(_ i: Int) {
        let c = puestos[i].mano
        (puestos[i].mano, puestos[i].ultimo, puestos[i].enviando) = (nil, Mando(), false)
        c?.cancel()
    }
    private func puesto(_ clave: String) -> Int? { Peticion.jugador(clave, puestos.map(\.clave), activos: activos) }

    private func fallo() { cerrar(); alCambiar?("No se pudo abrir el control. Escoge Teclado y luego Teléfono otra vez.") }
    private func avisar() {
        let n = conectados.filter { $0 }.count
        if activos == 1 { alCambiar?(n == 1 ? "Teléfono conectado. Toca Arrancar y maneja." : "Escanea el código con la cámara de tu teléfono.") }
        else { alCambiar?(n == activos ? "¡Todos conectados! Toca Arrancar." : "Cada jugador escanea su código. Conectados: \(n) de \(activos).") }
    }

    // MARK: El timón

    private func entraTimon(_ c: NWConnection) {
        guard entrando.count < 12 else { c.cancel(); return }
        let id = ObjectIdentifier(c)
        entrando[id] = c
        c.stateUpdateHandler = { [weak self, weak c] e in
            guard let self, let c else { return }
            switch e {
            case .ready: saludo(c)
            case .failed, .cancelled:
                entrando[id] = nil
                if let i = puestos.firstIndex(where: { $0.mano === c }) { puestos[i].mano = nil; avisar() }
            default: break
            }
        }
        c.start(queue: .main)
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in if self?.entrando[id] === c { c.cancel() } }
    }

    /// Lo primero que dice el teléfono es su clave, y ella dice qué carro maneja. El último que entra se queda con el carro.
    private func saludo(_ c: NWConnection) {
        c.receiveMessage { [weak self] d, _, _, e in
            guard let self, e == nil, let d, let s = String(data: d, encoding: .utf8), let i = puesto(s),
                  entrando.removeValue(forKey: ObjectIdentifier(c)) != nil else { c.cancel(); return }
            let antes = puestos[i].mano
            (puestos[i].mano, puestos[i].ultimo, puestos[i].enviando) = (c, Mando(), false)
            if let antes { despedir(antes) }
            presentar(i)
            avisar()
            oir(c, i)
        }
    }

    private static let texto = NWConnection.ContentContext(identifier: "texto", metadata: [NWProtocolWebSocket.Metadata(opcode: .text)])

    /// Le avisa al teléfono anterior que otro maneja, para que no vuelva a entrar solo y se peleen el carro.
    private func despedir(_ c: NWConnection) {
        c.send(content: Data(#"{"fuera":1}"#.utf8), contentContext: Telefono.texto, isComplete: true, completion: .contentProcessed { _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { c.cancel() }
        })
    }

    private func oir(_ c: NWConnection, _ i: Int) {
        c.receiveMessage { [weak self] d, _, _, e in
            guard let self, puestos[i].mano === c else { return }
            guard e == nil, let d, let s = String(data: d, encoding: .utf8) else { c.cancel(); return }
            if let m = Mando(telefono: s) { puestos[i].ultimo = m; puestos[i].cuando = ProcessInfo.processInfo.systemUptime }
            oir(c, i)
        }
    }

    // MARK: Lo que ve el jugador

    private func enviar(_ i: Int, _ d: [String: Any]) {
        guard let c = puestos[i].mano, let j = try? JSONSerialization.data(withJSONObject: d) else { return }
        c.send(content: j, contentContext: Telefono.texto, isComplete: true, completion: .contentProcessed { [weak self] _ in
            DispatchQueue.main.async { if let self, self.puestos[i].mano === c { self.puestos[i].enviando = false } }
        })
    }

    /// Qué carro le tocó a cada uno. Se repite cuando alguien cambia de carro.
    func presentar() { for i in 0..<activos { presentar(i) } }
    private func presentar(_ i: Int) {
        guard puestos[i].mano != nil, let f = ficha?(i) else { return }
        enviar(i, ["j": i + 1, "de": activos, "nombre": f.nombre, "color": f.color])
    }

    /// El tablero: velocidad, si derrapa y los tiempos. Si la red va lenta se salta el dato, no se hace fila.
    func contar(_ i: Int, velocidad: Double, derrapa: Bool, vuelta: String) {
        guard puestos.indices.contains(i), puestos[i].mano != nil, !puestos[i].enviando else { return }
        puestos[i].enviando = true
        enviar(i, ["v": Int(velocidad), "d": derrapa ? 1 : 0, "t": vuelta])
    }
    /// Se acabó o se pausó la carrera: el tablero vuelve a cero, aunque haya un dato en camino.
    func descansar() { for i in puestos.indices { enviar(i, ["v": 0, "d": 0, "t": ""]) } }

    // MARK: La página

    private func entraVisita(_ c: NWConnection) {
        guard visitas.count < 24 else { c.cancel(); return }
        let id = ObjectIdentifier(c)
        visitas[id] = c
        c.stateUpdateHandler = { [weak self] e in
            switch e { case .failed, .cancelled: self?.visitas[id] = nil; default: break }
        }
        c.start(queue: .main)
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { c.cancel() }     // nadie se queda ocupando un puesto
        c.receive(minimumIncompleteLength: 16, maximumLength: 2048) { [weak self] d, _, _, _ in
            guard let self, let d else { c.cancel(); return }
            let (tipo, cuerpo) = responder(Peticion.ruta(d) ?? "")
            let cabeza = "HTTP/1.1 \(tipo == nil ? "404 Not Found" : "200 OK")\r\nContent-Type: \(tipo ?? "text/plain; charset=utf-8")\r\nContent-Length: \(cuerpo.count)\r\nConnection: close\r\nCache-Control: no-store\r\nReferrer-Policy: no-referrer\r\nX-Content-Type-Options: nosniff\r\nContent-Security-Policy: default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; img-src 'self'; manifest-src 'self'; connect-src 'self' ws:\(tipo == nil ? "" : fijo.map { " http://\($0)" } ?? ""); frame-ancestors 'none'\r\n\r\n"
            c.send(content: Data(cabeza.utf8) + cuerpo, isComplete: true, completion: .contentProcessed { _ in c.cancel() })
        }
    }

    private func responder(_ ruta: String) -> (String?, Data) {
        guard let p = Peticion.partes(ruta), let i = puesto(p.clave), let n = timon?.port?.rawValue, let f = ficha?(i) else {
            return (nil, Data("No está aquí. Escanea otra vez el código del juego.".utf8))
        }
        switch p.archivo {
        case "":
            var h = Telefono.pagina
            for (a, b) in [("PUERTO", "\(n)"), ("CLAVE", p.clave), ("FIJO", fijo ?? ""), ("COLOR", f.color), ("JUGADOR", "\(i + 1)")] { h = h.replacingOccurrences(of: "{{\(a)}}", with: b) }
            return ("text/html; charset=utf-8", Data(h.utf8))
        case "icono.png": return ("image/png", f.icono)
        case "carro.png": return ("image/png", f.carro)
        case "aqui": return ("text/plain; charset=utf-8", Data("si".utf8))
        case "app.json":
            let m: [String: Any] = ["name": "DockDrifter", "short_name": activos > 1 ? "Drifter J\(i + 1)" : "DockDrifter", "start_url": "/\(p.clave)", "scope": "/\(p.clave)", "display": "fullscreen", "orientation": "landscape",
                                    "background_color": "#0b0c10", "theme_color": "#0b0c10", "icons": [["src": "/\(p.clave)/icono.png", "sizes": "180x180", "type": "image/png"]]]
            return ("application/manifest+json", (try? JSONSerialization.data(withJSONObject: m)) ?? Data())
        default: return (nil, Data())
        }
    }

    /// El nombre del Mac en la red (algo.local). La dirección con números cambia de un día a otro; el nombre no.
    private var fijo: String? {
        guard let s = SCDynamicStoreCopyLocalHostName(nil) as String?, s.range(of: "^[A-Za-z0-9-]{1,63}$", options: .regularExpression) != nil,
              let n = paginas?.port?.rawValue else { return nil }
        return "\(s.lowercased()).local:\(n)"
    }

    /// La dirección de este Mac en el Wi-Fi o el cable. Solo redes privadas: nunca una dirección abierta a internet.
    static func direccion() -> String? {
        var lista: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&lista) == 0 else { return nil }
        defer { freeifaddrs(lista) }
        var hay: [(String, String)] = []
        var i = lista
        while let a = i?.pointee {
            defer { i = a.ifa_next }
            guard let s = a.ifa_addr, s.pointee.sa_family == UInt8(AF_INET), a.ifa_flags & UInt32(IFF_UP | IFF_LOOPBACK) == UInt32(IFF_UP) else { continue }
            var t = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            guard getnameinfo(s, socklen_t(s.pointee.sa_len), &t, socklen_t(t.count), nil, 0, NI_NUMERICHOST) == 0 else { continue }
            let nombre = String(cString: a.ifa_name), ip = String(cString: t)
            if nombre.hasPrefix("en"), Peticion.privada(ip) { hay.append((nombre, ip)) }
        }
        return hay.min { $0.0 < $1.0 }?.1
    }
}
