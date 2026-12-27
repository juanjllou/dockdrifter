import Foundation

/// Con qué se maneja, además del teclado.
enum Control: String, CaseIterable {
    case teclado, telefono, manos
    var nombre: String { ["teclado": "Teclado", "telefono": "Teléfono", "manos": "Volante de aire"][rawValue]! }
}

extension Mando {
    /// Lo que manda el teléfono: "giro,botones". Giro de -1 (derecha) a 1 (izquierda); botones: 1 gas, 2 freno, 4 freno de mano.
    /// Viene de afuera: lo que no tenga exactamente esa forma se rechaza.
    init?(telefono s: String) {
        guard s.utf8.count <= 12 else { return nil }
        let p = s.split(separator: ",", omittingEmptySubsequences: false)
        guard p.count == 2, p[0].allSatisfy({ "-.0123456789".contains($0) }), let g = Double(p[0]), abs(g) <= 1,
              p[1].count == 1, let b = Int(p[1]), (0...7).contains(b) else { return nil }
        self.init(giro: g, acelerar: b & 1 != 0, frenar: b & 2 != 0, frenoDeMano: b & 4 != 0)
    }

    /// Las manos dan la dirección y el carro acelera solo; girar a fondo tira el freno de mano. `volante`: radianes hacia la derecha.
    init(volante: Double) {
        let quieto = 0.09, tope = 0.6      // 5 grados no hacen nada, con 34 dobla del todo y con 43 derrapa
        let g = min(max((abs(volante) - quieto) / (tope - quieto), 0), 1)
        self.init(giro: volante > 0 ? -g : g, acelerar: true, frenoDeMano: Mando.derrapa(volante))
    }

    static func derrapa(_ volante: Double) -> Bool { abs(volante) > 0.75 }

    /// El ángulo entre las dos manos, vistas de frente y sin espejo: la mano derecha sale a la izquierda de la imagen.
    /// Con las manos casi juntas no hay ángulo que valga.
    static func inclinacion(_ a: (Double, Double), _ b: (Double, Double)) -> Double? {
        let (derecha, izquierda) = a.0 < b.0 ? (a, b) : (b, a)
        let ancho = izquierda.0 - derecha.0, alto = izquierda.1 - derecha.1
        guard (ancho * ancho + alto * alto).squareRoot() > 0.08 else { return nil }
        return atan2(alto, ancho)
    }

    /// Dos controles para el mismo carro: el teclado sigue sirviendo.
    func junto(_ o: Mando) -> Mando {
        let freno = frenar || o.frenar
        return Mando(giro: min(max(giro + o.giro, -1), 1), acelerar: (acelerar || o.acelerar) && !freno, frenar: freno, frenoDeMano: frenoDeMano || o.frenoDeMano)
    }
}

/// Saca el giro del volante de lo que ve la cámara. Con un objeto pequeño los dedos se tapan y a ratos se pierde una mano:
/// ahí sirven las muñecas o, como las dos manos agarran lo mismo, cuánto rotó la única que se ve.
struct LectorDeManos {
    struct Mano: Equatable {
        var derecha: Bool?, x: Double, y: Double
        var rumbo: Double       // hacia dónde apunta, de la muñeca a los nudillos
    }
    private var base: [Bool: Double] = [:]      // rumbo de cada mano con el volante derecho
    private var antes: Double?

    mutating func leer(_ manos: [Mano], munecas: [(Double, Double)]) -> Double? {
        var g: Double?
        if manos.count == 2 { g = Mando.inclinacion((manos[0].x, manos[0].y), (manos[1].x, manos[1].y)) }
        if g == nil, munecas.count == 2 { g = Mando.inclinacion(munecas[0], munecas[1]) }
        let dosPuntas = g != nil
        // Al pasar de la vertical las manos se cruzan y el ángulo saltaría al otro lado: se sigue por donde venía.
        if let n = g, let a = antes { g = a + remainder(n - a, .pi) }
        if !dosPuntas, manos.count == 1, let d = manos[0].derecha, let b = base[d] {
            g = LectorDeManos.vuelta(manos[0].rumbo - b)
        }
        // Un salto de más de 60 grados entre dos imágenes es un error de lectura, no una mano.
        // Más allá de 126 grados nadie gira un volante sin soltarlo: también es un error.
        if let n = g, abs(n) > 2.2 || antes.map({ abs(LectorDeManos.vuelta(n - $0)) > 1.05 }) == true { antes = nil; return nil }
        if dosPuntas, let g { for m in manos { if let d = m.derecha { base[d] = m.rumbo - g } } }
        antes = g ?? antes
        return g
    }
    /// Al soltar el volante se olvida todo: con una sola mano no se empieza.
    mutating func soltar() { (base, antes) = ([:], nil) }

    private static func vuelta(_ a: Double) -> Double { atan2(sin(a), cos(a)) }
}

/// Lo mínimo de una petición web: solo "GET /clave". Cualquier otra cosa no recibe la página.
enum Peticion {
    static func ruta(_ d: Data) -> String? {
        guard let s = String(data: d.prefix(2048), encoding: .utf8), let linea = s.split(separator: "\r\n", omittingEmptySubsequences: false).first else { return nil }
        let p = linea.split(separator: " ", omittingEmptySubsequences: false)
        guard p.count == 3, p[0] == "GET", p[2].hasPrefix("HTTP/1."), p[1].hasPrefix("/") else { return nil }
        return String(p[1].dropFirst())
    }
    /// Solo redes de casa u oficina: nunca una dirección abierta a internet.
    static func privada(_ ip: String) -> Bool {
        let n = ip.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) ?? -1 }
        guard n.count == 4, n.allSatisfy({ (0...255).contains($0) }) else { return false }
        return n[0] == 10 || (n[0] == 172 && (16...31).contains(n[1])) || (n[0] == 192 && n[1] == 168)
    }
    /// Qué jugador entra con esa clave. Las de puestos sin usar no sirven.
    static func jugador(_ clave: String, _ claves: [String], activos: Int) -> Int? { claves.prefix(activos).firstIndex(of: clave) }
    /// `clave` o `clave/archivo`; lo demás no existe.
    static func partes(_ ruta: String) -> (clave: String, archivo: String)? {
        let p = ruta.prefix { $0 != "?" }.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        return p.count > 2 || p.isEmpty ? nil : (p[0], p.count == 2 ? p[1] : "")
    }
    static func esClave(_ s: String) -> Bool { s.utf8.count == 32 && s.utf8.allSatisfy { (48...57).contains($0) || (97...102).contains($0) } }
    /// 128 bits al azar: uno por jugador.
    static func clave() -> String {
        var g = SystemRandomNumberGenerator()
        return (0..<16).map { _ in String(format: "%02x", UInt8.random(in: 0...255, using: &g)) }.joined()
    }
}

/// Qué hacer cuando cambia la red. Un corte corto que vuelve con la misma dirección no toca nada: el teléfono se reconecta solo.
struct Corte {
    enum Paso: Equatable { case nada, abrir, esperar(Int) }
    private var numero = 0, sinRed = false

    mutating func cambio(ahora: String?, antes: String?, abierto: Bool) -> Paso {
        guard let ahora else {
            if sinRed || !abierto { return .nada }      // ya se está contando este corte
            sinRed = true
            numero += 1
            return .esperar(numero)
        }
        sinRed = false
        return ahora != antes || !abierto ? .abrir : .nada
    }
    /// Se cumplió la espera: true si ese mismo corte no ha terminado, o si la red volvió sin avisar con otra dirección.
    mutating func vencio(_ n: Int, ahora: String?, antes: String?) -> Bool {
        guard sinRed, n == numero else { return false }
        if ahora != nil { sinRed = false }
        return ahora != antes
    }
    /// El control se apagó: la cuenta que venía corriendo ya no vale.
    mutating func olvidar() { sinRed = false }
}
