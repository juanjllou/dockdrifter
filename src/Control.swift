import Foundation

/// Con qué se maneja, además del teclado.
enum Control: String, CaseIterable {
    case teclado, telefono, cabeza
    var nombre: String { ["teclado": "Teclado", "telefono": "Teléfono", "cabeza": "AirPods"][rawValue]! }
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

    /// La cabeza da la dirección y el carro acelera solo. `inclinada`: radianes hacia la derecha desde la posición cómoda.
    init(cabeza inclinada: Double) {
        let quieta = 0.07, tope = 0.38      // 4 grados no hacen nada; con 22 el timón va a fondo
        let g = min(max((abs(inclinada) - quieta) / (tope - quieta), 0), 1)
        self.init(giro: inclinada > 0 ? -g : g, acelerar: true)
    }

    /// Dos controles para el mismo carro: el teclado sigue sirviendo.
    func junto(_ o: Mando) -> Mando {
        let freno = frenar || o.frenar
        return Mando(giro: min(max(giro + o.giro, -1), 1), acelerar: (acelerar || o.acelerar) && !freno, frenar: freno, frenoDeMano: frenoDeMano || o.frenoDeMano)
    }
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
    /// 128 bits al azar, nuevos cada vez que se prende el control del teléfono.
    static func clave() -> String {
        var g = SystemRandomNumberGenerator()
        return (0..<16).map { _ in String(format: "%02x", UInt8.random(in: 0...255, using: &g)) }.joined()
    }
}
