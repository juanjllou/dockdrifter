import AppKit

// Todo el arte es propio y hecho con formas: sin logos ni imágenes de terceros.
// Cada cosa se dibuja una vez como imagen; en el juego solo se mueve (lo hace la tarjeta gráfica).

func color(_ hex: Int, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: a)
}

private func caja(_ x: Double, _ y: Double, _ ancho: Double, _ alto: Double, _ radio: Double) -> NSBezierPath {
    NSBezierPath(roundedRect: NSRect(x: x, y: y, width: ancho, height: alto), xRadius: radio, yRadius: radio)
}

private func circulo(_ x: Double, _ y: Double, _ r: Double) -> NSBezierPath {
    NSBezierPath(ovalIn: NSRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
}

/// Curva cerrada y suave por mitad: se da el lado de arriba (de cola a nariz) y se refleja.
private func silueta(_ arriba: [(Double, Double)], _ dureza: Double = 0.72) -> NSBezierPath {
    let p = arriba + arriba.reversed().map { ($0.0, -$0.1) }
    let n = p.count, camino = NSBezierPath()
    func medio(_ a: (Double, Double), _ b: (Double, Double)) -> NSPoint { NSPoint(x: (a.0 + b.0) / 2, y: (a.1 + b.1) / 2) }
    camino.move(to: medio(p[n - 1], p[0]))
    for i in 0..<n {
        let q = NSPoint(x: p[i].0, y: p[i].1), fin = medio(p[i], p[(i + 1) % n]), ini = camino.currentPoint
        camino.curve(to: fin, controlPoint1: NSPoint(x: ini.x + (q.x - ini.x) * dureza, y: ini.y + (q.y - ini.y) * dureza),
                     controlPoint2: NSPoint(x: fin.x + (q.x - fin.x) * dureza, y: fin.y + (q.y - fin.y) * dureza))
    }
    camino.close()
    return camino
}

func imagen(_ ancho: Double, _ alto: Double, escala: Double = 2, _ dibujar: () -> Void) -> CGImage {
    let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(ancho * escala), pixelsHigh: Int(alto * escala), bitsPerSample: 8,
                             samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    r.size = NSSize(width: ancho, height: alto)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: r)
    dibujar()
    NSGraphicsContext.restoreGraphicsState()
    return r.cgImage!
}

private func centrado(_ x: Double, _ y: Double, _ dibujar: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    let t = NSAffineTransform()
    t.translateX(by: x, yBy: y)
    t.concat()
    dibujar()
    NSGraphicsContext.restoreGraphicsState()
}

// MARK: - Carros

/// Lo que cambia de un carro a otro. Todos miran hacia +x y miden unos 96 x 44.
private struct Traje {
    var pintura: Int, sombra: Int, brillo: Int
    var cuerpo: [(Double, Double)]          // mitad de la silueta, de la cola a la nariz
    var cabina: (Double, Double)            // dónde empieza y termina el vidrio
    var techo: Int
    var capo: Int?
    var rayas: Int?
    var aleron: Int                         // 0 nada, 1 bajo, 2 alto
    var stopsRedondos: Bool
    var toma: Bool                          // toma de aire en el capó
    var motorAtras = false
    var dureza = 0.72                       // 1 = esquinas cuadradas
    var salidas = false                     // rejillas en el capó
    var platon = false                      // camioneta: la caja de carga atrás
    var numero: String?                     // de carreras: número en el techo y franja amarilla a los lados
    var helado = false                      // cono gigante en el techo
    var monoplaza = false                   // llantas descubiertas, dos alerones y casco a la vista
}

private let trajes: [String: Traje] = [
    "rayo": Traje(pintura: 0x1450E0, sombra: 0x07267A, brillo: 0x6FA0FF,
                     cuerpo: [(-49, 19), (-34, 23), (-16, 20.5), (8, 20.5), (24, 23), (42, 21), (49, 14)],
                     cabina: (-27, 14), techo: 0x1A5BF0, capo: nil, rayas: nil, aleron: 2, stopsRedondos: true, toma: false, dureza: 0.95),
    "panda": Traje(pintura: 0xF1F2F4, sombra: 0x9AA0A8, brillo: 0xFFFFFF,
                   cuerpo: [(-46, 18), (-32, 20), (0, 19.5), (26, 20), (42, 18.5), (47, 15)],
                   cabina: (-30, 11), techo: 0xF1F2F4, capo: 0x17181B, rayas: nil, aleron: 0, stopsRedondos: false, toma: false, dureza: 0.98),
    "turbo": Traje(pintura: 0xFF7A12, sombra: 0xA63C00, brillo: 0xFFC27A,
                   cuerpo: [(-48, 17), (-33, 24), (-14, 21), (8, 20), (26, 23), (43, 17), (50, 8)],
                   cabina: (-24, 13), techo: 0xFF861F, capo: nil, rayas: nil, aleron: 2, stopsRedondos: true, toma: true),
    "muscle": Traje(pintura: 0xD3151F, sombra: 0x6E0610, brillo: 0xFF6B70,
                    cuerpo: [(-49, 20), (-32, 22.5), (-10, 21), (14, 21), (32, 22), (47, 20), (50, 15)],
                    cabina: (-32, 4), techo: 0xD3151F, capo: nil, rayas: 0xF6F3EA, aleron: 1, stopsRedondos: false, toma: true, dureza: 0.9),
    "super": Traje(pintura: 0xFFD400, sombra: 0xA87E00, brillo: 0xFFF3A0,
                   cuerpo: [(-48, 20), (-32, 25), (-10, 21), (12, 20), (28, 22), (43, 15), (52, 5)],
                   cabina: (-12, 22), techo: 0x1A1A1C, capo: nil, rayas: nil, aleron: 1, stopsRedondos: false, toma: false, motorAtras: true),
    "gt": Traje(pintura: 0x6CCB1F, sombra: 0x2C6A06, brillo: 0xD2FF9A,
                cuerpo: [(-48, 19), (-36, 25), (-20, 23.5), (0, 19.5), (18, 20), (32, 22.5), (43, 18), (50, 8)],
                cabina: (-28, 15), techo: 0x17181B, capo: nil, rayas: nil, aleron: 3, stopsRedondos: false, toma: false, motorAtras: true, dureza: 0.8, salidas: true),
    "cupe": Traje(pintura: 0x5B2BB5, sombra: 0x270A5C, brillo: 0xB79BFF,
                  cuerpo: [(-49, 18), (-36, 23.5), (-14, 21), (10, 20.5), (28, 22.5), (43, 20), (50, 13)],
                  cabina: (-30, 9), techo: 0x141518, capo: nil, rayas: nil, aleron: 1, stopsRedondos: false, toma: false, dureza: 0.88, salidas: true),
    "potro": Traje(pintura: 0x24262B, sombra: 0x08090B, brillo: 0x9AA2B0,
                   cuerpo: [(-49, 20), (-34, 23.5), (-14, 21), (12, 21), (32, 23), (47, 21), (51, 15)],
                   cabina: (-33, 1), techo: 0x24262B, capo: nil, rayas: 0xE9EBEF, aleron: 1, stopsRedondos: false, toma: true, dureza: 0.92),
    "camioneta": Traje(pintura: 0xC9101C, sombra: 0x5E040B, brillo: 0xFF7A7E,
                       cuerpo: [(-51, 21), (-38, 22), (-10, 22), (16, 22), (34, 22.5), (47, 20), (51, 15)],
                       cabina: (-10, 18), techo: 0xC9101C, capo: nil, rayas: nil, aleron: 0, stopsRedondos: false, toma: true, dureza: 0.98, platon: true),
    "copa": Traje(pintura: 0xE3121D, sombra: 0x7A0510, brillo: 0xFF8A80,
                  cuerpo: [(-49, 20), (-34, 23.5), (-12, 22), (12, 21.5), (30, 23), (45, 18), (51, 9)],
                  cabina: (-26, 12), techo: 0xE3121D, capo: nil, rayas: nil, aleron: 2, stopsRedondos: true, toma: false, dureza: 0.86, numero: "7"),
    "helados": Traje(pintura: 0xFF7EB6, sombra: 0xB0356E, brillo: 0xFFD0E4,
                     cuerpo: [(-49, 21), (-36, 23), (-10, 23), (16, 23), (34, 22), (45, 20), (49, 15)],
                     cabina: (6, 34), techo: 0xFFF1D6, capo: nil, rayas: nil, aleron: 0, stopsRedondos: false, toma: false, dureza: 0.98, helado: true),
    "formula": Traje(pintura: 0xE10E17, sombra: 0x74040B, brillo: 0xFF7A70,
                     cuerpo: [(-44, 7), (-24, 9), (-16, 17), (6, 16), (15, 7), (32, 5.5), (50, 5)],
                     cabina: (-12, 10), techo: 0xF6F3EA, capo: nil, rayas: nil, aleron: 0, stopsRedondos: false, toma: false, monoplaza: true),
]

enum Arte {
    static let lienzo = (ancho: 124.0, alto: 68.0)
    /// El color de cada jugador, en la pantalla y en su teléfono.
    static let deJugador = [0x2F8BFF, 0xFF4D4D, 0x22B866, 0xF0A500]

    private static func carroceria(_ c: Carro) {
        let t = trajes[c.id] ?? trajes["rayo"]!
        let cuerpo = silueta(t.cuerpo, t.dureza)

        if t.monoplaza {
            monoplaza(t, cuerpo)
            return
        }

        // Espejos.
        color(t.sombra).setFill()
        for s in [-1.0, 1.0] { caja(t.cabina.1 - 5, s * 23.5 - 2.5, 7, 5, 2).fill() }

        // Lámina: oscura en los bordes, clara en el centro, como si le diera la luz de arriba.
        NSGradient(colors: [color(t.sombra), color(t.pintura), color(t.pintura), color(t.sombra)],
                   atLocations: [0, 0.2, 0.8, 1], colorSpace: .sRGB)!.draw(in: cuerpo, angle: 90)
        NSGraphicsContext.saveGraphicsState()
        cuerpo.addClip()
        if let capo = t.capo {
            color(capo).setFill()
            caja(t.cabina.1 - 2, -17, 34, 34, 5).fill()
        }
        if let rayas = t.rayas {
            color(rayas).setFill()
            for y in [-7.5, 2.5] { NSRect(x: -52, y: y, width: 104, height: 5).fill() }
        }
        if t.numero != nil {
            // Franja que se abre hacia la cola, a cada lado.
            color(0xFFC21A).setFill()
            for s in [-1.0, 1.0] {
                let f = NSBezierPath()
                f.move(to: NSPoint(x: 40, y: s * 15.5))
                f.line(to: NSPoint(x: -50, y: s * 12))
                f.line(to: NSPoint(x: -50, y: s * 21))
                f.close()
                f.fill()
            }
        }
        if t.salidas {
            color(0x0B0C0F, 0.85).setFill()
            for s in [-1.0, 1.0] { caja(t.cabina.1 + 8, s * 7 - 2, 12, 4, 2).fill() }
        }
        // Reflejo suave a lo largo.
        NSGradient(colors: [color(t.brillo, 0), color(t.brillo, 0.55), color(t.brillo, 0)])!
            .draw(in: NSRect(x: -44, y: 8, width: 88, height: 8), angle: 90)
        // Líneas del capó y del baúl.
        color(t.sombra, 0.75).setStroke()
        for s in [-1.0, 1.0] {
            let l = NSBezierPath()
            l.move(to: NSPoint(x: t.cabina.1 + 2, y: s * 15))
            l.line(to: NSPoint(x: 43, y: s * 11))
            l.lineWidth = 1
            l.stroke()
        }
        let puerta = NSBezierPath()
        puerta.move(to: NSPoint(x: t.cabina.0 - 6, y: -20))
        puerta.line(to: NSPoint(x: t.cabina.0 - 6, y: 20))
        puerta.lineWidth = 0.8
        puerta.stroke()
        if t.toma {
            color(0x0B0C0F).setFill()
            caja(t.cabina.1 + 9, -5, 10, 10, 3).fill()
        }
        if t.motorAtras {
            color(0x0B0C0F).setFill()
            for i in 0..<4 { caja(-40 + Double(i) * 6, -11, 3.5, 22, 1.5).fill() }
        }
        NSGraphicsContext.restoreGraphicsState()
        color(t.sombra).setStroke()
        cuerpo.lineWidth = 1.2
        cuerpo.stroke()

        // Vidrios y techo.
        let (a, b) = t.cabina
        let vidrio = silueta([(a, 13), (a + 7, 17.5), (b - 8, 18.5), (b, 14)])
        NSGradient(starting: color(0x0A1220), ending: color(0x2C4566))!.draw(in: vidrio, angle: 20)
        let techo = silueta([(a + 8, 11.5), (a + 12, 14), (b - 15, 14), (b - 11, 11.5)])
        NSGradient(starting: color(t.techo), ending: color(t.techo).blended(withFraction: 0.25, of: .white)!)!.draw(in: techo, angle: 90)
        color(0xFFFFFF, 0.30).setStroke()
        let destello = NSBezierPath()
        destello.move(to: NSPoint(x: b - 8, y: 11))
        destello.line(to: NSPoint(x: b - 5, y: -4))
        destello.lineWidth = 1.6
        destello.lineCapStyle = .round
        destello.stroke()

        if t.platon {
            // Caja de carga: honda, con canales a lo largo.
            color(t.sombra).setFill()
            caja(-46, -18, 34, 36, 2.5).fill()
            NSGradient(starting: color(0x15161A), ending: color(0x34373F))!.draw(in: caja(-44, -16, 30, 32, 1.5), angle: 0)
            color(0x000000, 0.45).setFill()
            for i in 0..<5 { NSRect(x: -43, y: -12.5 + Double(i) * 6, width: 28, height: 1.4).fill() }
        }
        if let n = t.numero {
            let techo = NSPoint(x: (a + b) / 2 - 1.5, y: 0)
            color(0xFFFFFF).setFill()
            circulo(techo.x, 0, 9).fill()
            let s = NSAttributedString(string: n, attributes: [.font: NSFont.systemFont(ofSize: 15, weight: .black), .foregroundColor: color(0x14151A)]), g = NSAffineTransform()
            NSGraphicsContext.saveGraphicsState()
            g.translateX(by: techo.x, yBy: 0)
            g.rotate(byDegrees: -90)
            g.concat()
            s.draw(at: NSPoint(x: -s.size().width / 2, y: -s.size().height / 2))
            NSGraphicsContext.restoreGraphicsState()
        }

        // Luces.
        color(0xFFF6CF).setFill()
        for s in [-1.0, 1.0] {
            let y = c.id == "super" ? 11.5 : 14.0
            caja(c.id == "super" ? 38 : 42, s * y - 3.2, 6, 6.4, 2.6).fill()
        }
        for s in [-1.0, 1.0] {
            if t.stopsRedondos {
                for y in [8.5, 15.5] {
                    color(0xE01010).setFill()
                    circulo(-47, s * y, 3).fill()
                    color(0xFF9A80).setFill()
                    circulo(-47, s * y, 1.2).fill()
                }
            } else {
                color(0xE01010).setFill()
                caja(-49, s * 12.5 - 5, 3.5, 10, 1.4).fill()
            }
        }

        // Cono de helado acostado sobre la caja, con la punta hacia la cola.
        if t.helado {
            let galleta = NSBezierPath()
            galleta.move(to: NSPoint(x: -37, y: 0))
            galleta.line(to: NSPoint(x: -13, y: 11))
            galleta.line(to: NSPoint(x: -13, y: -11))
            galleta.close()
            color(0xD99A4E).setFill()
            galleta.fill()
            color(0x8A5A24).setStroke()
            galleta.lineWidth = 1
            galleta.stroke()
            for (x, y, r, tinta) in [(-9.0, 6.5, 8.0, 0xFFF6E0), (-9.0, -6.5, 8.0, 0x8FE3C8), (-1.0, 0.0, 9.0, 0xFF4F9A)] {
                color(tinta).setFill()
                circulo(x, y, r).fill()
                color(0xFFFFFF, 0.55).setFill()
                circulo(x - 2, y + 3, r * 0.25).fill()
            }
        }

        // Alerón.
        if t.aleron == 3 {
            // Gigante: más ancho que el carro, con soportes de cuello de cisne.
            color(0x000000, 0.35).setFill()
            caja(-45, -24, 13, 48, 2).fill()
            color(0x0F1013).setFill()
            for s in [-1.0, 1.0] { caja(-46, s * 11 - 1.5, 16, 3, 1).fill() }
            NSGradient(starting: color(0x2B2E35), ending: color(0x0F1013))!.draw(in: caja(-51, -25.5, 13, 51, 2), angle: 180)
            color(t.pintura).setFill()
            for s in [-1.0, 1.0] { caja(-52, s * 25 - 1.5, 15, 3, 1).fill() }
        } else if t.aleron > 0 {
            let x = t.aleron == 2 ? -48.0 : -45.0, ancho = t.aleron == 2 ? 9.0 : 5.0
            if t.aleron == 2 {
                color(0x000000, 0.35).setFill()
                caja(x + 4, -21, ancho, 42, 2).fill()
                color(t.sombra).setFill()
                for s in [-1.0, 1.0] { caja(x + 3, s * 13 - 1.5, 9, 3, 1).fill() }
            }
            NSGradient(starting: color(t.pintura), ending: color(t.sombra))!.draw(in: caja(x, -22, ancho, 44, 2), angle: 180)
        }
    }

    /// Carro de carreras de un puesto. Las llantas van por fuera, en el mismo sitio de todos.
    private static func monoplaza(_ t: Traje, _ cuerpo: NSBezierPath) {
        // Brazos de la suspensión.
        color(0x1A1A1E).setStroke()
        for x in [-30.0, 29.0] {
            for s in [-1.0, 1.0] {
                for dx in [-6.0, 6.0] {
                    let brazo = NSBezierPath()
                    brazo.move(to: NSPoint(x: x + dx, y: s * 4))
                    brazo.line(to: NSPoint(x: x, y: s * 17))
                    brazo.lineWidth = 1.6
                    brazo.stroke()
                }
            }
        }
        // Alerón delantero.
        color(0x141418).setFill()
        caja(42, -23, 8, 46, 2).fill()
        color(t.pintura).setFill()
        for s in [-1.0, 1.0] { caja(40, s * 22 - 2, 10, 4, 1.5).fill() }

        NSGradient(colors: [color(t.sombra), color(t.pintura), color(t.pintura), color(t.sombra)],
                   atLocations: [0, 0.2, 0.8, 1], colorSpace: .sRGB)!.draw(in: cuerpo, angle: 90)
        color(t.sombra).setStroke()
        cuerpo.lineWidth = 1.2
        cuerpo.stroke()
        // Franja blanca de la nariz y entradas de aire a los lados.
        color(t.techo).setFill()
        caja(14, -1.5, 34, 3, 1.5).fill()
        color(0x0B0C0F).setFill()
        for s in [-1.0, 1.0] { caja(2, s * 11.5 - 2.5, 5, 5, 2).fill() }
        // Puesto del piloto y casco.
        caja(t.cabina.0, -6.5, t.cabina.1 - t.cabina.0, 13, 6).fill()
        color(t.techo).setFill()
        circulo(-2, 0, 5).fill()
        color(0x16233A).setFill()
        caja(0, -3.5, 3, 7, 1.5).fill()
        // Alerón trasero.
        color(0x000000, 0.35).setFill()
        caja(-44, -20, 9, 40, 2).fill()
        NSGradient(starting: color(t.pintura), ending: color(t.sombra))!.draw(in: caja(-49, -21, 9, 42, 2), angle: 180)
        color(t.techo).setFill()
        NSRect(x: -45.5, y: -19, width: 2, height: 38).fill()
    }

    static func llanta() -> CGImage {
        imagen(20, 10, escala: 3) {
            color(0x0C0C0E).setFill()
            caja(1, 1, 18, 8, 2.5).fill()
            color(0x3A3A40).setFill()
            for i in 0..<4 { NSRect(x: 4 + Double(i) * 4, y: 1.5, width: 1, height: 7).fill() }
        }
    }

    static func cuerpo(_ c: Carro) -> CGImage {
        imagen(lienzo.ancho, lienzo.alto, escala: 3) { centrado(lienzo.ancho / 2, lienzo.alto / 2) { carroceria(c) } }
    }

    static func sombraDe(_ c: Carro) -> CGImage {
        imagen(lienzo.ancho + 40, lienzo.alto + 40, escala: 1) {
            let s = NSShadow()
            s.shadowColor = color(0x000000, 0.6)
            s.shadowBlurRadius = 9
            // El cuerpo se dibuja fuera del lienzo: solo queda la sombra.
            s.shadowOffset = NSSize(width: 400, height: 0)
            s.set()
            color(0x000000).setFill()
            centrado(-400 + lienzo.ancho / 2 + 20, lienzo.alto / 2 + 20) { let t = trajes[c.id] ?? trajes["rayo"]!; silueta(t.cuerpo, t.dureza).fill() }
        }
    }

    /// Carro completo con llantas, para el menú y el icono.
    static func retrato(_ c: Carro) -> NSImage {
        let g = imagen(lienzo.ancho, lienzo.alto, escala: 4) {
            centrado(lienzo.ancho / 2, lienzo.alto / 2) {
                color(0x0C0C0E).setFill()
                for x in [-39.0, 20.0] { for s in [-1.0, 1.0] { caja(x, s * 19.5 - 4, 18, 8, 2.5).fill() } }
                carroceria(c)
            }
        }
        return NSImage(cgImage: g, size: NSSize(width: lienzo.ancho, height: lienzo.alto))
    }

    static func luzDelantera() -> CGImage {
        imagen(150, 90, escala: 1) {
            let cono = NSBezierPath()
            cono.move(to: NSPoint(x: 0, y: 41))
            cono.line(to: NSPoint(x: 150, y: 88))
            cono.line(to: NSPoint(x: 150, y: 2))
            cono.line(to: NSPoint(x: 0, y: 49))
            cono.close()
            NSGradient(starting: color(0xFFF3C0, 0.38), ending: color(0xFFF3C0, 0))!.draw(in: cono, angle: 0)
        }
    }

    static func halo(_ hex: Int, _ alfa: CGFloat = 1) -> CGImage {
        imagen(64, 64, escala: 1) {
            NSGradient(colors: [color(hex, alfa), color(hex, alfa * 0.45), color(hex, 0)])!
                .draw(in: circulo(32, 32, 32), relativeCenterPosition: .zero)
        }
    }

    // MARK: - Objetos

    static func objeto(_ tipo: Objeto.Tipo) -> CGImage {
        let lado = tipo == .barrera ? 110.0 : 80.0
        return imagen(lado, 80, escala: 2) {
            centrado(lado / 2, 40) {
                let sombra = NSShadow()
                sombra.shadowColor = color(0x000000, 0.5)
                sombra.shadowBlurRadius = 5
                sombra.shadowOffset = NSSize(width: 3, height: -4)
                if tipo != .turbo { NSGraphicsContext.saveGraphicsState(); sombra.set() }
                switch tipo {
                case .cono:
                    color(0x2A2A2E).setFill()
                    caja(-12, -12, 24, 24, 5).fill()
                    NSGraphicsContext.restoreGraphicsState()
                    for (r, c) in [(10.0, 0xFF6A00), (7.2, 0xFFFFFF), (5.0, 0xFF6A00), (2.2, 0xFFB070)] {
                        color(c).setFill()
                        circulo(0, 0, r).fill()
                    }
                case .llantas:
                    color(0x141416).setFill()
                    circulo(0, 0, 27).fill()
                    NSGraphicsContext.restoreGraphicsState()
                    for i in 0..<6 {
                        let a = Double(i) * .pi / 3
                        color(i % 2 == 0 ? 0xE8E8E8 : 0xD0202A).setFill()
                        circulo(cos(a) * 17, sin(a) * 17, 9).fill()
                        color(0x141416).setFill()
                        circulo(cos(a) * 17, sin(a) * 17, 4.5).fill()
                    }
                    color(0x2A2A2E).setFill()
                    circulo(0, 0, 9).fill()
                case .barrera:
                    color(0xF4F4F4).setFill()
                    caja(-51, -9, 102, 18, 5).fill()
                    NSGraphicsContext.restoreGraphicsState()
                    caja(-51, -9, 102, 18, 5).addClip()
                    color(0xE0202A).setFill()
                    for i in 0..<6 {
                        let x = -56 + Double(i) * 20, p = NSBezierPath()
                        p.move(to: NSPoint(x: x, y: -10)); p.line(to: NSPoint(x: x + 10, y: -10))
                        p.line(to: NSPoint(x: x + 18, y: 10)); p.line(to: NSPoint(x: x + 8, y: 10))
                        p.fill()
                    }
                case .turbo:
                    NSGradient(starting: color(0x00E5FF, 0.85), ending: color(0x0060FF, 0.55))!.draw(in: circulo(0, 0, 32), angle: 90)
                    color(0xFFFFFF).setStroke()
                    for x in [-14.0, -1, 12] {
                        let f = NSBezierPath()
                        f.move(to: NSPoint(x: x - 5, y: -12)); f.line(to: NSPoint(x: x + 6, y: 0)); f.line(to: NSPoint(x: x - 5, y: 12))
                        f.lineWidth = 5
                        f.lineCapStyle = .round
                        f.lineJoinStyle = .round
                        f.stroke()
                    }
                }
            }
        }
    }

    // MARK: - Pista

    static func camino(_ p: Pista) -> NSBezierPath {
        let c = NSBezierPath()
        guard let primero = p.centro.first else { return c }
        c.move(to: NSPoint(x: primero.x, y: primero.y))
        for q in p.centro.dropFirst() { c.line(to: NSPoint(x: q.x, y: q.y)) }
        c.close()
        c.lineJoinStyle = .round
        return c
    }

    static func pista(_ p: Pista) {
        guard !p.centro.isEmpty else { return }
        let c = camino(p), ancho = p.medioAncho * 2, borde = p.borde
        func trazar(_ grosor: Double, _ tinta: NSColor, _ guion: [CGFloat] = []) {
            c.lineWidth = grosor
            c.setLineDash(guion.isEmpty ? nil : guion, count: guion.count, phase: 0)
            tinta.setStroke()
            c.stroke()
        }
        // El muro: sombra, lámina de metal con su filo de luz y postes.
        let muro = max(3, borde * 0.55), afuera = ancho + borde * 2
        trazar(afuera + muro * 3.6, color(0x000000, 0.3))
        trazar(afuera + muro * 2, color(0x6B7480))
        trazar(afuera + muro * 1.5, color(0xDDE2E8))
        trazar(afuera + muro * 0.9, color(0x98A1AD))
        trazar(afuera + muro * 2, color(0x2F353D), [muro * 0.5, muro * 5])
        trazar(ancho + borde * 2, color(0xF5F5F5))
        trazar(ancho + borde * 2, color(0xE0202A), [borde * 3, borde * 3])
        trazar(ancho, p.tipo == .ovalo ? color(0xB81519) : color(0x2B2D33))
        trazar(max(1, borde * 0.35), color(0xFFFFFF, 0.55), [ancho * 0.18, ancho * 0.22])
        c.setLineDash(nil, count: 0, phase: 0)

        // Meta a cuadros, atravesada al sentido de la pista.
        let a = p.centro[0], b = p.centro[1], cuadro = ancho / 8
        NSGraphicsContext.saveGraphicsState()
        let t = NSAffineTransform()
        t.translateX(by: a.x, yBy: a.y)
        t.rotate(byRadians: atan2(b.y - a.y, b.x - a.x))
        t.concat()
        for fila in 0..<8 {
            for col in 0..<2 {
                color((fila + col) % 2 == 0 ? 0xFFFFFF : 0x111111).setFill()
                NSRect(x: Double(col) * cuadro, y: -ancho / 2 + Double(fila) * cuadro, width: cuadro, height: cuadro).fill()
            }
        }
        NSGraphicsContext.restoreGraphicsState()
    }

    static func imagenDePista(_ p: Pista) -> CGImage { imagen(p.ancho, p.alto) { pista(p) } }

    static func puesto() -> CGImage {
        imagen(76, 112) {
            color(0x15171C, 0.55).setFill()
            caja(2, 2, 72, 108, 10).fill()
            color(0xFFD43A).setStroke()
            let l = NSBezierPath()
            l.move(to: NSPoint(x: 5, y: 106)); l.line(to: NSPoint(x: 5, y: 5))
            l.move(to: NSPoint(x: 71, y: 106)); l.line(to: NSPoint(x: 71, y: 5))
            l.lineWidth = 4
            l.lineCapStyle = .round
            l.stroke()
            let p = NSAttributedString(string: "P", attributes: [.font: NSFont.systemFont(ofSize: 44, weight: .heavy), .foregroundColor: color(0xFFD43A)])
            p.draw(at: NSPoint(x: 38 - p.size().width / 2, y: 56 - p.size().height / 2))
        }
    }

    /// La imagen que se comparte: la pista, el carro y el tiempo.
    static func postal(_ p: Pista, _ c: Carro, _ tiempo: Double, _ nivel: Nivel, _ golpes: String = "") -> CGImage {
        imagen(1080, 1080, escala: 1) {
            NSGradient(starting: color(0x0D1018), ending: color(0x243250))!.draw(in: NSRect(x: 0, y: 0, width: 1080, height: 1080), angle: 90)
            func texto(_ t: String, _ tam: Double, _ y: Double, _ tinta: NSColor, _ peso: NSFont.Weight = .bold) {
                let a = NSAttributedString(string: t, attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: tam, weight: peso), .foregroundColor: tinta])
                a.draw(at: NSPoint(x: 540 - a.size().width / 2, y: y))
            }
            texto("DockDrifter", 44, 985, color(0xFFD43A), .heavy)
            NSGraphicsContext.saveGraphicsState()
            let k = min(960 / p.ancho, 560 / p.alto), t = NSAffineTransform()
            t.translateX(by: 540 - p.ancho * k / 2, yBy: 680 - p.alto * k / 2)
            t.scale(by: k)
            t.concat()
            pista(p)
            NSGraphicsContext.restoreGraphicsState()
            retrato(c).draw(in: NSRect(x: 540 - 124, y: 290, width: 248, height: 136))
            texto(Cronometro.texto(tiempo) + " s", 130, 130, .white, .heavy)
            texto("Nivel \(nivel.nombre)\(golpes) · ¿Me ganas?", golpes.isEmpty ? 52 : 38, 55, color(0x9DB4E0))
        }
    }

    // MARK: - Icono del Dock: el garaje

    /// El carro visto de frente, parado en el garaje. `luces` de 0 a 1.
    private static func frente(_ c: Carro, luces: Double) {
        let t = trajes[c.id] ?? trajes["rayo"]!
        color(0x000000, 0.45).setFill()
        NSBezierPath(ovalIn: NSRect(x: -33, y: -4, width: 66, height: 8)).fill()
        color(0x0C0C0E).setFill()
        for s in [-1.0, 1.0] { caja(s * 24 - 6, 0, 12, 13, 3).fill() }
        if t.monoplaza {
            // De frente: llantas grandes, alerón bajo, nariz angosta y el casco arriba.
            for s in [-1.0, 1.0] { caja(s * 27 - 8, 0, 16, 26, 5).fill() }
            color(t.sombra).setFill()
            caja(-22, 13, 44, 3, 1).fill()
            NSGradient(starting: color(t.sombra), ending: color(t.pintura))!.draw(in: caja(-11, 8, 22, 22, 8), angle: 90)
            color(t.techo).setFill()
            circulo(0, 34, 7).fill()
            color(0x16233A).setFill()
            caja(-5, 32, 10, 4, 2).fill()
            color(t.pintura).setFill()
            caja(-31, 3, 62, 5, 2).fill()
            color(0xFFF6CF).blended(withFraction: 1 - luces, of: color(0x7C8088))!.setFill()
            caja(-4, 16, 8, 5, 2).fill()
            return
        }
        // Cabina.
        let cabina = NSBezierPath()
        cabina.move(to: NSPoint(x: -25, y: 24)); cabina.line(to: NSPoint(x: -17, y: 40))
        cabina.line(to: NSPoint(x: 17, y: 40)); cabina.line(to: NSPoint(x: 25, y: 24))
        cabina.close()
        cabina.lineWidth = 5
        cabina.lineJoinStyle = .round
        color(t.pintura).setStroke()
        cabina.stroke()
        NSGradient(starting: color(0x0A1220), ending: color(0x3A5578))!.draw(in: cabina, angle: 70)
        if t.helado {
            let galleta = NSBezierPath()
            galleta.move(to: NSPoint(x: 0, y: 39))
            galleta.line(to: NSPoint(x: -7, y: 50))
            galleta.line(to: NSPoint(x: 7, y: 50))
            galleta.close()
            color(0xD99A4E).setFill()
            galleta.fill()
            color(0xFF4F9A).setFill()
            circulo(0, 53, 8).fill()
        }
        // Trompa y bómper.
        NSGradient(starting: color(t.sombra), ending: color(t.pintura))!.draw(in: caja(-32, 5, 64, 22, 7), angle: 90)
        if let capo = t.capo { color(capo).setFill(); caja(-20, 19, 40, 8, 3).fill() }
        if let rayas = t.rayas { color(rayas).setFill(); for x in [-7.0, 2] { NSRect(x: x, y: 17, width: 5, height: 10).fill() } }
        color(0x0B0C0F).setFill()
        caja(-15, 7, 30, 7, 2.5).fill()
        for s in [-1.0, 1.0] {
            color(0xFFF6CF).blended(withFraction: 1 - luces, of: color(0x7C8088))!.setFill()
            caja(s * 23 - 6, 15, 12, 6, 2.5).fill()
            if luces > 0 {
                NSGradient(starting: color(0xFFF3C0, 0.85 * luces), ending: color(0xFFF3C0, 0))!
                    .draw(in: circulo(s * 23, 18, 17), relativeCenterPosition: .zero)
            }
        }
    }

    /// Para el teléfono: el carro visto desde arriba y el icono de la pantalla de inicio (180 puntos, sin esquinas transparentes).
    static func ficha(_ c: Carro, nombre: String, color hex: Int) -> Ficha {
        func png(_ g: CGImage) -> Data { NSBitmapImageRep(cgImage: g).representation(using: .png, properties: [:]) ?? Data() }
        let r = retrato(c), g = garaje(c, puerta: 1)
        return Ficha(nombre: nombre, color: String(format: "#%06x", hex),
                     carro: png(imagen(r.size.width, r.size.height, escala: 3) { r.draw(in: NSRect(origin: .zero, size: r.size)) }),
                     icono: png(imagen(180, 180, escala: 1) {
                         color(0x2A3040).setFill()
                         NSRect(x: 0, y: 0, width: 180, height: 180).fill()
                         g.draw(in: NSRect(x: -9, y: -9, width: 198, height: 198))
                     }))
    }

    /// `puerta`: 0 cerrada, 1 arriba. `salio`: 0 parqueado, 1 ya se fue. Sin carro = garaje vacío.
    static func garaje(_ c: Carro?, puerta: Double, salio: Double = 0) -> NSImage {
        let g = imagen(128, 128, escala: 2) {
            let marco = caja(6, 6, 116, 116, 27)
            NSGradient(starting: color(0x2A3040), ending: color(0x5B6B8A))!.draw(in: marco, angle: 90)
            marco.addClip()
            // Piso con líneas de parqueo.
            color(0x3A3C42).setFill()
            NSRect(x: 0, y: 0, width: 128, height: 24).fill()
            color(0xFFD43A).setFill()
            for x in [20.0, 104.0] { NSRect(x: x, y: 6, width: 4, height: 16).fill() }

            // Adentro, con la luz prendida al abrir.
            let hueco = NSRect(x: 20, y: 22, width: 88, height: 72)
            NSGraphicsContext.saveGraphicsState()
            NSBezierPath(rect: hueco).addClip()
            NSGradient(starting: color(0x15171C), ending: color(0x4A4334))!.draw(in: hueco, angle: 90)
            NSGradient(starting: color(0xFFE2A0, 0.55 * puerta), ending: color(0xFFE2A0, 0))!
                .draw(in: circulo(64, 92, 50), relativeCenterPosition: .zero)
            NSGraphicsContext.restoreGraphicsState()
            if let c, salio < 1 {
                NSGraphicsContext.saveGraphicsState()
                if salio == 0 { NSBezierPath(rect: NSRect(x: 20, y: 14, width: 88, height: 80)).addClip() }
                let t = NSAffineTransform(), tam = 1.1 + 0.6 * salio
                t.translateX(by: 64, yBy: 25 - 34 * salio)
                t.scale(by: tam)
                t.concat()
                frente(c, luces: min(1, puerta * 1.4))
                NSGraphicsContext.restoreGraphicsState()
            }
            // Puerta de láminas que sube.
            NSGraphicsContext.saveGraphicsState()
            NSBezierPath(rect: hueco).addClip()
            for i in 0..<6 {
                let y = 22 + Double(i) * 12 + puerta * 66
                NSGradient(starting: color(0xB9C0CC), ending: color(0xEEF1F6))!.draw(in: NSRect(x: 20, y: y, width: 88, height: 11.2), angle: 90)
                color(0x7F8896).setFill()
                NSRect(x: 20, y: y - 0.8, width: 88, height: 1.2).fill()
            }
            color(0x4A5260).setFill()
            caja(56, 25 + puerta * 66, 16, 3.5, 1.5).fill()
            NSGraphicsContext.restoreGraphicsState()
            // Marco y techo.
            color(0xE4483B).setFill()
            NSRect(x: 12, y: 94, width: 104, height: 10).fill()
            color(0xFFFFFF, 0.9).setFill()
            for x in [14.0, 108.0] { NSRect(x: x, y: 22, width: 6, height: 72).fill() }
        }
        return NSImage(cgImage: g, size: NSSize(width: 128, height: 128))
    }

    static func escribirRetratos(en carpeta: String) {
        try? FileManager.default.createDirectory(atPath: carpeta, withIntermediateDirectories: true)
        for c in Carro.todos {
            let r = retrato(c), g = imagen(r.size.width, r.size.height, escala: 4) { r.draw(in: NSRect(origin: .zero, size: r.size)) }
            try? NSBitmapImageRep(cgImage: g).representation(using: .png, properties: [:])?
                .write(to: URL(fileURLWithPath: carpeta + "/\(c.id).png"))
        }
    }

    /// Las imágenes que `iconutil` convierte en el icono fijo de la app (garaje cerrado).
    static func escribirIcono(en carpeta: String) {
        let base = garaje(nil, puerta: 0)
        for (nombre, lado) in [("16x16", 16), ("16x16@2x", 32), ("32x32", 32), ("32x32@2x", 64), ("128x128", 128), ("128x128@2x", 256),
                               ("256x256", 256), ("256x256@2x", 512), ("512x512", 512), ("512x512@2x", 1024)] {
            let g = imagen(Double(lado), Double(lado), escala: 1) { base.draw(in: NSRect(x: 0, y: 0, width: lado, height: lado)) }
            try? NSBitmapImageRep(cgImage: g).representation(using: .png, properties: [:])?
                .write(to: URL(fileURLWithPath: carpeta + "/icon_\(nombre).png"))
        }
    }
}
