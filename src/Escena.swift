import AppKit

/// Ventana sin marco, transparente y de pantalla completa: el carro anda encima del escritorio y del Dock.
final class VentanaTotal: NSWindow {
    init(_ pantalla: NSScreen, vista: NSView, recibeMouse: Bool) {
        super.init(contentRect: pantalla.frame, styleMask: .borderless, backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isReleasedWhenClosed = false
        level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.dockWindow)) + 1)
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        ignoresMouseEvents = !recibeMouse       // jugando, los clics llegan a lo que haya debajo
        contentView = vista
        setFrame(pantalla.frame, display: false)
    }
    override var canBecomeKey: Bool { true }
}

private final class CapasDeCarro {
    let sombra = CALayer(), todo = CALayer(), delanteras = [CALayer(), CALayer()], freno = CALayer(), llama = CALayer()

    init(_ c: Carro) {
        func poner(_ l: CALayer, _ g: CGImage, _ ancho: Double, _ alto: Double, en padre: CALayer? = nil, x: Double = 0, y: Double = 0) {
            l.contents = g
            l.bounds = CGRect(x: 0, y: 0, width: ancho, height: alto)
            l.position = CGPoint(x: x, y: y)
            l.allowsEdgeAntialiasing = true
            padre?.addSublayer(l)
        }
        poner(sombra, Arte.sombraDe(c), Arte.lienzo.ancho + 40, Arte.lienzo.alto + 40)
        let luz = CALayer(), cuerpo = CALayer(), llanta = Arte.llanta()
        poner(luz, Arte.luzDelantera(), 150, 90, en: todo, x: 122)
        poner(llama, Arte.halo(0x30C8FF), 70, 34, en: todo, x: -66)
        for (i, s) in [-1.0, 1.0].enumerated() {
            let trasera = CALayer()
            poner(trasera, llanta, 20, 10, en: todo, x: -30, y: s * 19.5)
            poner(delanteras[i], llanta, 20, 10, en: todo, x: 29, y: s * 19.5)
        }
        poner(cuerpo, Arte.cuerpo(c), Arte.lienzo.ancho, Arte.lienzo.alto, en: todo)
        poner(freno, Arte.halo(0xFF2010, 0.9), 44, 66, en: todo, x: -50)
    }

    func mover(_ a: Auto) {
        let giro = CATransform3DScale(CATransform3DMakeRotation(a.rumbo, 0, 0, 1), a.escala, a.escala, 1)
        todo.position = CGPoint(x: a.x, y: a.y)
        todo.transform = giro
        sombra.position = CGPoint(x: a.x + 6 * a.talla, y: a.y - 8 * a.talla)
        sombra.transform = giro
        for l in delanteras { l.transform = CATransform3DMakeRotation(a.mandoActual.giro * 0.45, 0, 0, 1) }
        freno.opacity = a.mandoActual.frenar || a.mandoActual.frenoDeMano ? 0.9 : 0
        llama.opacity = a.conTurbo ? 1 : 0
    }
}

/// Muestra un `Juego` con capas. No decide nada del juego: solo copia posiciones.
final class Escena: NSView {
    private(set) var juego: Juego
    var alTeclear: ((UInt16, Bool) -> Void)?

    let fondo = CALayer()                   // oscurece el escritorio mientras se juega
    private let capaMarcas = CALayer(), capaObjetos = CALayer(), capaHumo = CALayer()
    private var carros: [CapasDeCarro] = [], objetos: [CALayer] = [], humo: [CALayer] = []
    private var trazos: [Trazo?] = [], globos: [CATextLayer] = []
    private let tablero = CATextLayer()
    private var anotadas: [Double?] = [], turnoTablero = 0, fiesta = 0.0
    private var golpe = 0.0, vistos: [Int] = []       // el tablero se pone rojo un momento con cada choque
    private let imagenHumo = Arte.halo(0xF2F2F5, 0.75)

    /// Una marca de llantas en curso; al terminar se desvanece sola.
    private final class Trazo {
        let capa = CAShapeLayer()
        var izquierda: [CGPoint] = [], derecha: [CGPoint] = []
        init(_ ancho: Double) {
            capa.fillColor = nil
            capa.strokeColor = color(0x08080A, 0.5).cgColor
            capa.lineWidth = ancho
            capa.lineCap = .round
            capa.lineJoin = .round
        }
        func agregar(_ r: (Punto, Punto)) {
            izquierda.append(CGPoint(x: r.0.x, y: r.0.y))
            derecha.append(CGPoint(x: r.1.x, y: r.1.y))
            let p = CGMutablePath()
            p.addLines(between: izquierda)
            p.addLines(between: derecha)
            capa.path = p
        }
        func desvanecer() {
            let a = CABasicAnimation(keyPath: "opacity")
            a.fromValue = 1
            a.toValue = 0
            a.duration = 4
            a.beginTime = CACurrentMediaTime() + 6
            a.fillMode = .both
            a.isRemovedOnCompletion = false
            capa.add(a, forKey: "fin")
            DispatchQueue.main.asyncAfter(deadline: .now() + 10.1) { [capa] in capa.removeFromSuperlayer() }
        }
    }

    init(_ juego: Juego, puesto: Punto? = nil, rumbo: Double = .pi / 2) {
        self.juego = juego
        super.init(frame: NSRect(x: 0, y: 0, width: juego.pista.ancho, height: juego.pista.alto))
        wantsLayer = true
        let raiz = CALayer()
        layer = raiz
        fondo.frame = bounds
        fondo.backgroundColor = color(0x05070C, 0.38).cgColor
        raiz.addSublayer(fondo)
        if !juego.pista.centro.isEmpty {
            let l = CALayer()
            l.frame = bounds
            l.contents = Arte.imagenDePista(juego.pista)
            l.opacity = 0.9
            raiz.addSublayer(l)
        }
        // En las pistas no hay puesto: quedaría encima de la calle.
        if let puesto, juego.pista.centro.isEmpty {
            let l = CALayer()
            l.contents = Arte.puesto()
            l.bounds = CGRect(x: 0, y: 0, width: 76, height: 112)
            l.position = CGPoint(x: puesto.x, y: puesto.y)
            l.transform = CATransform3DMakeRotation(rumbo - .pi / 2, 0, 0, 1)
            raiz.addSublayer(l)
        }
        for l in [capaMarcas, capaObjetos] { l.frame = bounds; raiz.addSublayer(l) }
        for o in juego.objetos {
            let l = CALayer()
            l.contents = Arte.objeto(o.tipo)
            l.bounds = CGRect(x: 0, y: 0, width: (o.tipo == .barrera ? 110 : 80) * juego.pista.talla, height: 80 * juego.pista.talla)
            capaObjetos.addSublayer(l)
            objetos.append(l)
        }
        for a in juego.autos {
            let c = CapasDeCarro(a.carro)
            carros.append(c)
            raiz.addSublayer(c.sombra)
        }
        capaHumo.frame = bounds
        raiz.addSublayer(capaHumo)
        for c in carros { raiz.addSublayer(c.todo) }
        // Con varios jugadores cada carro lleva su número y su color, los mismos del teléfono.
        if juego.autos.count > 1 {
            for i in juego.autos.indices {
                let g = CATextLayer()
                g.string = "\(i + 1)"
                g.font = NSFont.systemFont(ofSize: 15, weight: .heavy)
                g.fontSize = 15
                g.alignmentMode = .center
                g.contentsScale = 2
                g.bounds = CGRect(x: 0, y: 0, width: 22, height: 22)
                g.cornerRadius = 11
                g.backgroundColor = color(Arte.deJugador[i % 4]).cgColor
                g.foregroundColor = .white
                raiz.addSublayer(g)
                globos.append(g)
            }
        }
        trazos = juego.autos.map { _ in nil }
        anotadas = trazos.map { _ in nil }
        if !juego.pista.centro.isEmpty {
            let ancho = juego.autos.count > 1 ? 350.0 : 460.0, alto = 25 * Double(max(juego.autos.count, 2)) + 8
            let c = juego.pista.claro(ancho, alto)
            tablero.frame = CGRect(x: c.x - ancho / 2, y: c.y - alto / 2, width: ancho, height: alto)
            tablero.backgroundColor = color(0x05070C, 0.7).cgColor
            tablero.cornerRadius = 12
            tablero.font = NSFont.monospacedDigitSystemFont(ofSize: 20, weight: .semibold)
            tablero.fontSize = 20
            tablero.alignmentMode = .center
            tablero.contentsScale = 2
            raiz.addSublayer(tablero)
        }
        pintar()
    }
    required init?(coder: NSCoder) { nil }

    /// En modo juego la pantalla es de la app; en modo adorno el carro anda encima y los clics pasan de largo.
    func modoJuego(_ si: Bool) {
        fondo.opacity = si ? 1 : 0
        window?.ignoresMouseEvents = !si
    }

    override var acceptsFirstResponder: Bool { true }
    override func keyDown(with e: NSEvent) { if !e.isARepeat { alTeclear?(e.keyCode, true) } }
    override func keyUp(with e: NSEvent) { alTeclear?(e.keyCode, false) }
    override func flagsChanged(with e: NSEvent) {
        // Shift izquierdo (56) y derecho (60) llegan aparte: son el derrape de cada jugador.
        let mascara: UInt = e.keyCode == 56 ? 0x2 : 0x4
        if e.keyCode == 56 || e.keyCode == 60 { alTeclear?(e.keyCode, e.modifierFlags.rawValue & mascara != 0) }
    }

    func paso(_ dt: Double, _ mandos: [Mando]) {
        for i in juego.autos.indices {
            if mandos[i] != Mando() { juego.autos[i].piloto = false }
            juego.autos[i].mando = mandos[i]
        }
        juego.avanzar(dt)
        pintar()
        cronometrar(dt)
    }

    /// Los carros se meten al garaje: van al icono del Dock y se achican.
    func guardar(en p: Punto, fin: @escaping () -> Void) {
        CATransaction.begin()
        CATransaction.setAnimationDuration(0.55)
        CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeInEaseOut))
        CATransaction.setCompletionBlock(fin)
        for g in globos { g.opacity = 0 }
        for (c, a) in zip(carros, juego.autos) {
            let t = CATransform3DScale(CATransform3DMakeRotation(a.rumbo, 0, 0, 1), 0.25 * a.talla, 0.25 * a.talla, 1)
            for l in [c.todo, c.sombra] { l.position = CGPoint(x: p.x, y: p.y); l.transform = t }
        }
        fondo.opacity = 0
        CATransaction.commit()
    }

    /// Los carros no se ven hasta que la puerta del garaje está arriba.
    var adentro = false {
        didSet { for c in carros { c.todo.isHidden = adentro; c.sombra.isHidden = adentro }; for g in globos { g.isHidden = adentro } }
    }

    func reiniciar() {
        juego.reiniciar()
        pintar()
    }

    private func cronometrar(_ dt: Double) {
        guard !juego.pista.centro.isEmpty else { return }
        fiesta -= dt
        golpe -= dt
        let van = juego.autos.map(\.crono.choques)
        if zip(van, vistos).contains(where: { $0 > $1 }) { golpe = 0.5 }
        vistos = van
        for (i, a) in juego.autos.enumerated() {
            guard let v = a.crono.ultima, v != anotadas[i] else { continue }
            anotadas[i] = v
            if Taller.anotar(v, a.carro, juego.pista.tipo, juego.nivel, suman: juego.castigo > 0, choques: a.crono.ultimosChoques) { fiesta = 4 }
        }
        turnoTablero += 1
        guard turnoTablero % 3 == 1 else { return }
        let deTodos = Taller.record(juego.pista.tipo, juego.nivel, suman: juego.castigo > 0), meta = juego.pista.tipo == .reto ? Taller.reto?.tiempo : nil
        let lineas = juego.autos.enumerated().map { i, a -> String in
            var t = juego.autos.count > 1 ? "J\(i + 1)  " : ""
            if a.piloto { return t + (juego.autos.count > 1 ? "Maneja solo hasta que aceleres" : "Toca una tecla para correr contra el reloj") }
            if a.trompo { return t + "¡Trompo!" }
            t += a.crono.corrido(a.tiempo).map(Cronometro.texto) ?? "Cruza la meta para empezar"
            if let u = a.crono.ultima { t += "   última " + Cronometro.texto(u) }
            if juego.autos.count > 1 { return t + (a.crono.inicio == nil ? "" : "   ✕\(a.crono.choques)") }
            let mio = Taller.record(juego.pista.tipo, juego.nivel, suman: juego.castigo > 0, de: a.carro)
            if let mio { t += "   mejor " + Cronometro.texto(mio.tiempo) }
            if let r = deTodos, r.tiempo < mio?.tiempo ?? .infinity { t += "   récord " + Cronometro.texto(r.tiempo) }     // lo tiene otro carro
            if let meta { t += "   reto " + Cronometro.texto(meta) }
            if a.crono.inicio != nil {
                let n = a.crono.choques
                t += "\n" + (n == 0 ? "Sin choques" : Cronometro.contados(n) + (juego.castigo > 0 ? ": +\(Int(juego.castigo) * n) s" : ""))
                if a.crono.ultima != nil { t += "   ·   la última, " + Cronometro.contados(a.crono.ultimosChoques) }
            }
            return t
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        tablero.string = lineas.joined(separator: "\n")
        tablero.foregroundColor = (golpe > 0 ? color(0xFF6B5E) : fiesta > 0 ? color(0x5CFF9A) : .white).cgColor
        CATransaction.commit()
    }

    func alternarPiloto() {
        let prender = !juego.autos.allSatisfy(\.piloto)
        for i in juego.autos.indices { juego.autos[i].piloto = prender }
    }

    private func pintar() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for (i, a) in juego.autos.enumerated() {
            carros[i].mover(a)
            if i < globos.count { globos[i].position = CGPoint(x: a.x, y: a.y + 8 + 44 * a.talla); globos[i].isHidden = adentro }
            marcar(i, a.ruedas)
        }
        for (l, o) in zip(objetos, juego.objetos) {
            l.position = CGPoint(x: o.x, y: o.y)
            l.transform = CATransform3DMakeRotation(o.rumbo, 0, 0, 1)
        }
        let nubes = juego.autos.flatMap(\.humo)
        while humo.count < nubes.count {
            let l = CALayer()
            l.contents = imagenHumo
            l.bounds = CGRect(x: 0, y: 0, width: 64, height: 64)
            capaHumo.addSublayer(l)
            humo.append(l)
        }
        for (i, l) in humo.enumerated() {
            guard i < nubes.count else { l.isHidden = true; continue }
            let t = nubes[i].edad / Auto.vidaDelHumo, tam = (0.35 + 1.25 * t) * juego.pista.talla
            l.isHidden = false
            l.position = CGPoint(x: nubes[i].x, y: nubes[i].y)
            l.transform = CATransform3DMakeScale(tam, tam, 1)
            l.opacity = Float(0.42 * (1 - t))
        }
        CATransaction.commit()
    }

    private func marcar(_ i: Int, _ ruedas: (Punto, Punto)?) {
        if let t = trazos[i] {
            let salto = ruedas.map { hypot($0.0.x - t.izquierda.last!.x, $0.0.y - t.izquierda.last!.y) > 120 } ?? true
            if salto || t.izquierda.count > 90 {
                t.desvanecer()
                trazos[i] = nil
            }
        }
        guard let r = ruedas else { return }
        if trazos[i] == nil {
            let t = Trazo(7 * juego.pista.talla)
            capaMarcas.addSublayer(t.capa)
            trazos[i] = t
        }
        trazos[i]!.agregar(r)
    }
}
