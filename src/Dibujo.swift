import AppKit

// Todo el arte es propio y hecho con formas: sin logos ni imágenes de terceros.

private func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: r, green: g, blue: b, alpha: a)
}

private func caja(_ x: Double, _ y: Double, _ ancho: Double, _ alto: Double, _ radio: Double) -> NSBezierPath {
    NSBezierPath(roundedRect: NSRect(x: x, y: y, width: ancho, height: alto), xRadius: radio, yRadius: radio)
}

private func poligono(_ puntos: [(Double, Double)]) -> NSBezierPath {
    let p = NSBezierPath()
    p.move(to: NSPoint(x: puntos[0].0, y: puntos[0].1))
    for q in puntos.dropFirst() { p.line(to: NSPoint(x: q.0, y: q.1)) }
    p.close()
    return p
}

enum Dibujo {
    /// Cupé azul visto desde arriba, mirando hacia +x, centrado en (0,0). Mide unos 46 x 24.
    static func carro(giro: Double) {
        // Llantas; las delanteras giran con el mando.
        color(0.05, 0.05, 0.06).setFill()
        for lado in [-1.0, 1.0] {
            caja(-17, lado * 10 - 3, 10, 6, 2).fill()
            NSGraphicsContext.saveGraphicsState()
            let t = NSAffineTransform()
            t.translateX(by: 13, yBy: CGFloat(lado * 10))
            t.rotate(byRadians: CGFloat(giro * 0.4))
            t.concat()
            caja(-5, -3, 10, 6, 2).fill()
            NSGraphicsContext.restoreGraphicsState()
        }

        // Carrocería: nariz chata, guardafangos anchos y cola cuadrada.
        let cuerpo = poligono([(-22, -10), (-17, -11.5), (-7, -10), (5, -10), (10, -11.5), (18, -11), (23, -7),
                               (23, 7), (18, 11), (10, 11.5), (5, 10), (-7, 10), (-17, 11.5), (-22, 10)])
        color(0.02, 0.28, 0.86).setFill()
        cuerpo.fill()
        color(0.01, 0.10, 0.40).setStroke()
        cuerpo.lineWidth = 1
        cuerpo.stroke()

        // Capó largo con dos nervios.
        color(0.35, 0.62, 1.0).setStroke()
        for lado in [-1.0, 1.0] {
            let n = NSBezierPath()
            n.move(to: NSPoint(x: 8, y: lado * 5))
            n.line(to: NSPoint(x: 20, y: lado * 3.5))
            n.lineWidth = 0.9
            n.stroke()
        }

        // Cabina: vidrios oscuros y techo azul.
        color(0.04, 0.07, 0.13).setFill()
        poligono([(-12, -7), (7, -8.5), (7, 8.5), (-12, 7)]).fill()
        color(0.04, 0.36, 0.95).setFill()
        caja(-8, -6.5, 10, 13, 2.5).fill()

        // Espejos.
        color(0.02, 0.28, 0.86).setFill()
        caja(4, -13.5, 4, 3, 1).fill()
        caja(4, 10.5, 4, 3, 1).fill()

        // Alerón trasero alto con sus dos soportes.
        color(0.01, 0.10, 0.40).setFill()
        caja(-21, -6, 4, 2, 0).fill()
        caja(-21, 4, 4, 2, 0).fill()
        color(0.03, 0.22, 0.70).setFill()
        caja(-23.5, -12, 5, 24, 1.5).fill()

        // Cuatro stops redondos, la firma de la cola.
        for y in [-9.0, -5.0, 5.0, 9.0] {
            color(1, 0.18, 0.12).setFill()
            NSBezierPath(ovalIn: NSRect(x: -25.8, y: y - 1.8, width: 3.6, height: 3.6)).fill()
            color(1, 0.75, 0.55).setFill()
            NSBezierPath(ovalIn: NSRect(x: -24.8, y: y - 0.8, width: 1.6, height: 1.6)).fill()
        }

        // Farolas.
        color(1, 0.96, 0.75).setFill()
        caja(20.5, -9, 2.5, 4.5, 1).fill()
        caja(20.5, 4.5, 2.5, 4.5, 1).fill()
    }

    static func pista(_ pista: Pista) {
        func ovalo(_ extra: Double) -> NSBezierPath {
            let r = pista.radio + extra
            return caja(-pista.recta - r, -r, (pista.recta + r) * 2, r * 2, r)
        }
        let afuera = ovalo(pista.medioAncho), adentro = ovalo(-pista.medioAncho)
        color(0.74, 0.09, 0.10).setFill()
        afuera.fill()
        color(0.10, 0.11, 0.14).setFill()
        adentro.fill()

        // Bordes tipo piano: blanco con trazos rojos.
        for borde in [afuera, adentro] {
            borde.lineWidth = 5
            color(0.95, 0.95, 0.95).setStroke()
            borde.stroke()
            borde.setLineDash([9, 9], count: 2, phase: 0)
            color(0.90, 0.12, 0.10).setStroke()
            borde.stroke()
        }
        let eje = ovalo(0)
        eje.lineWidth = 1.5
        eje.setLineDash([10, 14], count: 2, phase: 0)
        color(1, 1, 1, 0.35).setStroke()
        eje.stroke()

        // Meta a cuadros.
        for fila in 0..<10 {
            for col in 0..<2 {
                ((fila + col) % 2 == 0 ? color(1, 1, 1) : color(0.08, 0.08, 0.08)).setFill()
                let alto = pista.medioAncho * 2 / 10
                NSRect(x: 40 + Double(col) * alto, y: -pista.radio - pista.medioAncho + Double(fila) * alto,
                       width: alto, height: alto).fill()
            }
        }
    }

    /// Dibuja el mundo en coordenadas del juego (el llamador ya puso la cámara).
    static func mundo(_ juego: Juego) {
        pista(juego.pista)

        let rastro = NSBezierPath()
        for m in juego.marcas {
            rastro.move(to: NSPoint(x: m.x1, y: m.y1))
            rastro.line(to: NSPoint(x: m.x2, y: m.y2))
        }
        rastro.lineWidth = 3.5
        rastro.lineCapStyle = .round
        color(0.05, 0.02, 0.02, 0.6).setStroke()
        rastro.stroke()

        for h in juego.humo {
            let t = h.edad / Juego.vidaDelHumo
            let r = 3 + 9 * t
            color(0.92, 0.92, 0.94, CGFloat(0.45 * max(0, 1 - t))).setFill()
            NSBezierPath(ovalIn: NSRect(x: h.x - r, y: h.y - r, width: r * 2, height: r * 2)).fill()
        }

        NSGraphicsContext.saveGraphicsState()
        let t = NSAffineTransform()
        t.translateX(by: CGFloat(juego.x), yBy: CGFloat(juego.y))
        t.rotate(byRadians: CGFloat(juego.rumbo))
        t.concat()
        carro(giro: juego.mando.giro)
        NSGraphicsContext.restoreGraphicsState()
    }
}

/// Vista completa: toda la pista.
final class VistaPista: NSView {
    var juego = Juego()
    var alTeclear: ((UInt16, Bool) -> Void)?

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with e: NSEvent) { alTeclear?(e.keyCode, true) }
    override func keyUp(with e: NSEvent) { alTeclear?(e.keyCode, false) }

    override func draw(_ sucio: NSRect) {
        color(0.10, 0.11, 0.14).setFill()
        bounds.fill()
        NSGraphicsContext.saveGraphicsState()
        let p = juego.pista
        let escala = min(bounds.width / CGFloat((p.recta + p.radio + p.medioAncho + 8) * 2),
                         bounds.height / CGFloat((p.radio + p.medioAncho + 8) * 2))
        let t = NSAffineTransform()
        t.translateX(by: bounds.midX, yBy: bounds.midY)
        t.scale(by: escala)
        t.concat()
        Dibujo.mundo(juego)
        NSGraphicsContext.restoreGraphicsState()

        let texto = "Flechas o WASD: manejar · Espacio: derrapar · R: reiniciar · ⌘Q: salir" as NSString
        let estilo: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 11),
                                                     .foregroundColor: color(1, 1, 1, 0.6)]
        let medida = texto.size(withAttributes: estilo)
        texto.draw(at: NSPoint(x: bounds.midX - medida.width / 2, y: bounds.midY - 7), withAttributes: estilo)
    }
}

/// El icono del Dock: cámara encima del carro, para que se vea grande.
final class VistaDock: NSView {
    var juego = Juego()

    override func draw(_ sucio: NSRect) {
        NSGraphicsContext.saveGraphicsState()
        let marco = bounds.insetBy(dx: bounds.width * 0.04, dy: bounds.height * 0.04)
        NSBezierPath(roundedRect: marco, xRadius: marco.width * 0.22, yRadius: marco.width * 0.22).addClip()
        color(0.10, 0.11, 0.14).setFill()
        marco.fill()
        let escala = marco.width / 82       // el carro ocupa algo más de la mitad del icono
        let t = NSAffineTransform()
        t.translateX(by: bounds.midX, yBy: bounds.midY)
        t.scale(by: escala)
        t.translateX(by: CGFloat(-juego.x), yBy: CGFloat(-juego.y))
        t.concat()
        Dibujo.mundo(juego)
        NSGraphicsContext.restoreGraphicsState()
    }
}
