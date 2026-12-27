import Foundation

/// Mide vueltas completas. La vuelta empieza y termina en la meta, y cortar camino no cuenta.
struct Cronometro {
    private var lugar: Int?             // tramo de la pista por donde va
    private var avance = 0
    private(set) var inicio: Double?
    private(set) var ultima: Double?
    private(set) var mejor: Double?
    /// Segundos que suma cada choque; 0 = solo se cuentan.
    var castigo = 0.0
    private(set) var choques = 0            // en la vuelta que va corriendo
    private(set) var ultimosChoques = 0     // en la última completa

    mutating func chocar() { if inicio != nil { choques += 1 } }
    /// Lo que lleva la vuelta en curso, con sus castigos.
    func corrido(_ tiempo: Double) -> Double? { inicio.map { tiempo - $0 + castigo * Double(choques) } }
    static func contados(_ n: Int) -> String { n == 0 ? "sin choques" : n == 1 ? "1 choque" : "\(n) choques" }

    /// Olvida la vuelta en curso, no los tiempos.
    mutating func soltar() { lugar = nil; inicio = nil; avance = 0; choques = 0 }

    mutating func seguir(_ p: Punto, _ tiempo: Double, _ pista: Pista) {
        let c = pista.centro, n = c.count, limite = pista.medioAncho * 1.3
        guard n > 40 else { return }
        if let i = lugar {
            // Solo mira cerca de donde iba: en el cruce del ocho no salta al otro lado.
            let k = (-12...12).map { (i + $0 + n) % n }.min { c[$0].distancia(p) < c[$1].distancia(p) }!
            if c[k].distancia(p) < limite {
                var d = k - i
                if d > n / 2 { d -= n } else if d < -n / 2 { d += n }
                avance += d
                lugar = k
                if abs(avance) >= n, let desde = inicio {
                    let t = tiempo - desde + castigo * Double(choques)
                    (ultimosChoques, choques) = (choques, 0)
                    ultima = t
                    mejor = min(mejor ?? t, t)
                    inicio = tiempo
                    avance = 0
                }
                return
            }
        }
        // Afuera o sin empezar: la vuelta arranca al pasar por la meta.
        let k = c.indices.min { c[$0].distancia(p) < c[$1].distancia(p) }!
        if k < 3 && c[k].distancia(p) < limite { lugar = k; avance = 0; inicio = tiempo; choques = 0 }
    }

    /// Centésimas completas. El margen evita que 9,87 (que en binario es 9,8699…) baje a 9,86.
    static func centesimas(_ s: Double) -> Int { Int((s * 100 + 1e-6).rounded(.down)) }

    static func texto(_ s: Double) -> String {
        let c = centesimas(s)
        let resto = String(format: "%02d,%02d", c / 100 % 60, c % 100)
        return c >= 6000 ? "\(c / 6000):" + resto : String(format: "%d,%02d", c / 100, c % 100)
    }
}

/// La pista de alguien, con sus objetos y su mejor tiempo, en un texto corto que cabe en un chat.
struct Reto: Equatable {
    var centro: [Punto]             // de 0 a 1
    var angosta: Bool
    var objetos: [Objeto]           // x, y de 0 a 1
    var tiempo: Double
    var carro: String
    var nivel = Nivel.facil
    var choques = 0, suman = false  // cuántos tuvo, y si cada uno sumó tiempo

    private struct Plano: Codable { var p: [Int]; var a: Bool; var o: [[Int]]; var t: Int; var c: String; var n: Int?; var x: Int?; var s: Bool? }
    /// Sube cuando cambia la física: un tiempo de antes no se puede comparar con uno de ahora.
    private static let marca = "DR2."
    static func esViejo(_ mensaje: String) -> Bool { mensaje.contains("DR1.") }

    var codigo: String {
        let cada = Swift.max(1, centro.count / 70)
        let p = stride(from: 0, to: centro.count, by: cada).flatMap { [Int((centro[$0].x * 2000).rounded()), Int((centro[$0].y * 2000).rounded())] }
        let o = objetos.map { [Objeto.Tipo.allCases.firstIndex(of: $0.tipo)!, Int($0.x * 2000), Int($0.y * 2000), Int($0.rumbo * 100)] }
        let d = try! JSONEncoder().encode(Plano(p: p, a: angosta, o: o, t: Cronometro.centesimas(tiempo), c: carro, n: nivel.rawValue, x: choques, s: suman))
        return Reto.marca + d.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    /// Lee un reto dentro de cualquier mensaje. Viene de afuera: todo se revisa y lo raro se rechaza.
    init?(mensaje: String) {
        guard mensaje.utf8.count < 60_000, let r = mensaje.range(of: NSRegularExpression.escapedPattern(for: Reto.marca) + "[A-Za-z0-9_-]{40,20000}", options: .regularExpression) else { return nil }
        var b = mensaje[r].dropFirst(Reto.marca.count).replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while b.count % 4 != 0 { b += "=" }
        guard let d = Data(base64Encoded: b), let g = try? JSONDecoder().decode(Plano.self, from: d),
              g.p.count % 2 == 0, (24...400).contains(g.p.count), g.p.allSatisfy({ (0...2000).contains($0) }),
              g.o.count <= 200, let nivel = Nivel(rawValue: g.n ?? 0), (100...360_000).contains(g.t), (0...999).contains(g.x ?? 0) else { return nil }
        var objetos: [Objeto] = []
        for o in g.o {
            guard o.count == 4, Objeto.Tipo.allCases.indices.contains(o[0]), (0...2000).contains(o[1]), (0...2000).contains(o[2]),
                  abs(o[3]) < 100_000 else { return nil }
            objetos.append(Objeto(tipo: Objeto.Tipo.allCases[o[0]], x: Double(o[1]) / 2000, y: Double(o[2]) / 2000, rumbo: Double(o[3]) / 100))
        }
        let puntos = stride(from: 0, to: g.p.count, by: 2).map { Punto(x: Double(g.p[$0]) / 2000, y: Double(g.p[$0 + 1]) / 2000) }
        centro = Pista.suavizar(puntos, pasos: Swift.max(1, 160 / puntos.count + 1))
        angosta = g.a
        self.objetos = objetos
        tiempo = Double(g.t) / 100
        carro = Carro.con(id: g.c).id
        self.nivel = nivel
        (choques, suman) = (g.x ?? 0, g.s ?? false)
    }

    init(centro: [Punto], angosta: Bool, objetos: [Objeto], tiempo: Double, carro: String, nivel: Nivel = .facil, choques: Int = 0, suman: Bool = false) {
        self.centro = centro; self.angosta = angosta; self.objetos = objetos; self.tiempo = tiempo; self.carro = carro; self.nivel = nivel; self.choques = choques; self.suman = suman
    }
}
