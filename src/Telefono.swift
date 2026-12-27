import Foundation
import Network

/// El teléfono como timón. Mientras está prendido, el juego sirve una sola página en el Wi-Fi de la casa.
/// Sin la clave del código QR no se abre la página ni se maneja nada; no sale nada a internet.
final class Telefono {
    private var paginas: NWListener?, timon: NWListener?
    private var visitas: [ObjectIdentifier: NWConnection] = [:]
    private var entrando: [ObjectIdentifier: NWConnection] = [:]      // timones que aún no terminan de conectarse
    private var mano: NWConnection?
    private var red: NWPathMonitor?, ip: String?
    private var clave = "", ultimo = Mando(), cuando = 0.0
    private(set) var enlace: String?
    var alCambiar: ((String?, String) -> Void)?      // enlace para el QR y estado

    /// Si el teléfono se bloquea o se va, sus órdenes vencen: el carro no queda acelerando solo.
    var mando: Mando? { mano != nil && ProcessInfo.processInfo.systemUptime - cuando < 0.4 ? ultimo : nil }

    func prender() {
        apagar()
        // Si el Mac cambia de red, la dirección vieja ya no sirve: se abre otra vez, con código nuevo.
        let r = NWPathMonitor()
        r.pathUpdateHandler = { [weak self, weak r] _ in
            // Un corte corto que vuelve con la misma dirección no cambia el código: el teléfono se reconecta solo.
            guard let self, let r, r === self.red, let d = Telefono.direccion(), d != self.ip || self.paginas == nil else { return }
            self.cerrar()
            self.abrir()
        }
        red = r
        abrir()
        r.start(queue: .main)
    }

    private func abrir() {
        ip = Telefono.direccion()
        guard let ip else { alCambiar?(nil, "Conecta este Mac al Wi-Fi. El código aparece solo."); return }
        clave = Peticion.clave()
        let ws = NWProtocolWebSocket.Options()
        ws.autoReplyPing = true
        ws.maximumMessageSize = 64
        let secreta = clave
        ws.setClientRequestHandler(.main) { subs, _ in
            subs.contains(secreta) ? .init(status: .accept, subprotocol: secreta) : .init(status: .reject, subprotocol: nil)
        }
        let conTimon = NWParameters.tcp, soloPagina = NWParameters.tcp
        conTimon.defaultProtocolStack.applicationProtocols.insert(ws, at: 0)
        for p in [conTimon, soloPagina] { p.requiredLocalEndpoint = .hostPort(host: NWEndpoint.Host(ip), port: .any) }     // solo esa red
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
            if case .failed = e { self.fallo() }
            if case .ready = e, let puerto = p.port?.rawValue {
                self.enlace = "http://\(ip):\(puerto)/\(self.clave)"
                self.avisar()
            }
        }
        t.start(queue: .main)
    }

    func apagar() {
        red?.cancel()
        red = nil
        cerrar()
    }

    private func cerrar() {
        [paginas, timon].forEach { $0?.cancel() }
        visitas.values.forEach { $0.cancel() }
        entrando.values.forEach { $0.cancel() }
        mano?.cancel()
        (paginas, timon, mano, enlace) = (nil, nil, nil, nil)
        (visitas, entrando) = ([:], [:])
    }

    private func fallo() { cerrar(); alCambiar?(nil, "No se pudo abrir el control. Escoge Teclado y luego Teléfono otra vez.") }
    private func avisar() {
        alCambiar?(enlace, mano != nil ? "Teléfono conectado. Toca Arrancar y maneja." : "Escanea el código con la cámara. El teléfono y el Mac deben estar en el mismo Wi-Fi.")
    }

    // MARK: El timón

    private func entraTimon(_ c: NWConnection) {
        guard entrando.count < 8 else { c.cancel(); return }
        let id = ObjectIdentifier(c)
        entrando[id] = c
        c.stateUpdateHandler = { [weak self, weak c] e in
            guard let self, let c else { return }
            switch e {
            case .ready:                    // la clave ya se revisó; el último teléfono que entra maneja
                guard entrando.removeValue(forKey: id) != nil else { c.cancel(); return }     // se apagó mientras entraba
                let antes = mano
                (mano, ultimo) = (c, Mando())
                if let antes { despedir(antes) }
                avisar()
                oir(c)
            case .failed, .cancelled:
                entrando[id] = nil
                if mano === c { mano = nil; avisar() }
            default: break
            }
        }
        c.start(queue: .main)
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { if c.state != .ready { c.cancel() } }
    }

    /// Le avisa al teléfono anterior que otro maneja, para que no vuelva a entrar solo y se peleen el carro.
    private func despedir(_ c: NWConnection) {
        let texto = NWConnection.ContentContext(identifier: "fuera", metadata: [NWProtocolWebSocket.Metadata(opcode: .text)])
        c.send(content: Data("fuera".utf8), contentContext: texto, isComplete: true, completion: .contentProcessed { _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { c.cancel() }
        })
    }

    private func oir(_ c: NWConnection) {
        c.receiveMessage { [weak self] d, _, _, e in
            guard let self, mano === c else { return }
            guard e == nil, let d, let s = String(data: d, encoding: .utf8) else { c.cancel(); return }
            if let m = Mando(telefono: s) { ultimo = m; cuando = ProcessInfo.processInfo.systemUptime }
            oir(c)
        }
    }

    // MARK: La página

    private func entraVisita(_ c: NWConnection) {
        guard visitas.count < 8 else { c.cancel(); return }
        let id = ObjectIdentifier(c)
        visitas[id] = c
        c.stateUpdateHandler = { [weak self] e in
            switch e { case .failed, .cancelled: self?.visitas[id] = nil; default: break }
        }
        c.start(queue: .main)
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { c.cancel() }     // nadie se queda ocupando un puesto
        c.receive(minimumIncompleteLength: 16, maximumLength: 2048) { [weak self] d, _, _, _ in
            guard let self, let d, let puerto = timon?.port?.rawValue else { c.cancel(); return }
            let bien = Peticion.ruta(d) == clave
            let cuerpo = Data((bien ? Telefono.pagina.replacingOccurrences(of: "PUERTO", with: "\(puerto)") : "No está aquí. Escanea otra vez el código del juego.").utf8)
            let cabeza = "HTTP/1.1 \(bien ? "200 OK" : "404 Not Found")\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: \(cuerpo.count)\r\nConnection: close\r\nCache-Control: no-store\r\nReferrer-Policy: no-referrer\r\nX-Content-Type-Options: nosniff\r\nContent-Security-Policy: default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; connect-src ws:; frame-ancestors 'none'\r\n\r\n"
            c.send(content: Data(cabeza.utf8) + cuerpo, isComplete: true, completion: .contentProcessed { _ in c.cancel() })
        }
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

    static let pagina = #"""
    <!doctype html><html lang=es><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1,maximum-scale=1,viewport-fit=cover"><title>DockDrifter</title>
    <style>
    *{box-sizing:border-box;margin:0;-webkit-user-select:none;user-select:none;-webkit-touch-callout:none;-webkit-tap-highlight-color:transparent}
    html,body{height:100%;overflow:hidden;overscroll-behavior:none;touch-action:none;background:#1c1e24;color:#fff;font:700 18px -apple-system,system-ui,sans-serif}
    body{display:flex;flex-direction:column;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)}
    #e{height:44px;display:flex;align-items:center;justify-content:center;font-size:15px;background:repeating-linear-gradient(90deg,#d8232a 0 34px,#fff 34px 68px) bottom/100% 7px no-repeat;color:#ffd43a;padding-bottom:7px}
    #m{flex:1;display:flex;min-height:0}#t{flex:1.15;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:14px;touch-action:none}
    #v{width:min(42vw,66vh,300px);aspect-ratio:1}#t p{font-size:15px;font-weight:600;color:#b9bec9}
    #p{flex:1;display:grid;grid-template:1fr 1.5fr/1fr 1fr;gap:12px;padding:14px}
    #p div{border-radius:22px;display:flex;align-items:center;justify-content:center;font-size:20px;font-weight:800;touch-action:none;background:#33363f;box-shadow:inset 0 -7px 0 #0005}
    #p #g{grid-column:1/3;background:#1f9d55;font-size:30px}#p #d{background:#ff7a1a}#p .on{filter:brightness(1.35);box-shadow:none;transform:scale(.97)}
    @media(orientation:portrait){#m{flex-direction:column}#v{width:min(62vw,34vh)}}
    </style>
    <div id=e>Conectando…</div><div id=m><div id=t><svg id=v viewBox="-100 -100 200 200"><circle r=84 fill=none stroke=#0b0c10 stroke-width=30 /><circle r=84 fill=none stroke=#3d414c stroke-width=20 /><path d="M-84 0H84M0 0V84" stroke=#3d414c stroke-width=22 /><circle r=27 fill=#d8232a /><path d="M0-96V-72" stroke=#ffd43a stroke-width=12 /></svg><p>Arrastra el dedo para girar</p></div>
    <div id=p><div id=f>Freno</div><div id=d>Derrape</div><div id=g>Gas</div></div></div>
    <script>
    const $=i=>document.getElementById(i),est=$('e'),b={g:1,f:2,d:4};let giro=0,bot=0,x0=0,quien=null,w,vivo=0,otro=0
    const t=$('t'),mover=v=>{giro=Math.max(-1,Math.min(1,v));$('v').style.transform=`rotate(${giro*95}deg)`;manda()}
    t.onpointerdown=e=>{if(quien!==null)return;quien=e.pointerId;x0=e.clientX;t.setPointerCapture(quien)}
    t.onpointermove=e=>{if(e.pointerId===quien)mover((e.clientX-x0)/Math.min(110,innerWidth*.16))}
    t.onpointerup=t.onpointercancel=e=>{if(e.pointerId===quien){quien=null;mover(0)}}
    for(const k in b){const n=$(k),s=v=>{bot=v?bot|b[k]:bot&~b[k];n.classList.toggle('on',v);manda()};n.onpointerdown=e=>{n.setPointerCapture(e.pointerId);s(true)};n.onpointerup=n.onpointercancel=()=>s(false)}
    function manda(){if(vivo)w.send((-giro).toFixed(2)+','+bot)}
    setInterval(manda,60)
    function abre(){otro=0;w=new WebSocket(`ws://${location.hostname}:PUERTO/`,location.pathname.slice(1));w.onopen=()=>{vivo=1;est.textContent='Conectado: mira la pantalla del Mac'};w.onmessage=e=>{if(e.data==='fuera')otro=1};w.onclose=()=>{vivo=0;est.textContent=otro?'Otro teléfono está manejando. Toca aquí para volver':'Sin conexión. Si no vuelve, escanea otra vez el código';if(!otro)setTimeout(abre,1200)}}
    est.onclick=()=>{if(otro)abre()}
    abre();document.oncontextmenu=e=>e.preventDefault();document.addEventListener('visibilitychange',()=>{if(document.hidden){quien=null;bot=0;mover(0)}})
    </script></html>
    """#
}
