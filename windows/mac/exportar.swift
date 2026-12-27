// Saca del juego de Mac lo que usa la versión de Windows: los dibujos, la página del teléfono y las corridas para comparar el manejo. Se usa con exportar.sh
import AppKit
import SwiftUI

@main struct Exportar {
    static let salida = CommandLine.arguments[1]
    static func png(_ g: CGImage, _ n: String) { try! NSBitmapImageRep(cgImage: g).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(salida)/arte/\(n).png")) }
    static func png(_ i: NSImage, _ n: String, _ lado: Double) { png(imagen(lado, lado, escala: 1) { i.draw(in: NSRect(x: 0, y: 0, width: lado, height: lado)) }, n) }

    static func main() {
        for c in Carro.todos {
            png(Arte.cuerpo(c), "cuerpo-" + c.id)
            png(Arte.sombraDe(c), "sombra-" + c.id)
            let f = Arte.ficha(c, nombre: "", color: 0)
            try! f.carro.write(to: URL(fileURLWithPath: "\(salida)/arte/retrato-\(c.id).png"))
            try! f.icono.write(to: URL(fileURLWithPath: "\(salida)/arte/icono-\(c.id).png"))
            png(Arte.garaje(c, puerta: 0), "cerrado-" + c.id, 128)
            png(Arte.garaje(c, puerta: 1, salio: 1), "abierto-" + c.id, 128)
        }
        for i in 0...8 { png(Arte.garaje(nil, puerta: Double(i) / 8), "puerta-\(i)", 192) }
        png(Arte.garaje(Carro.todos[0], puerta: 1), "app", 512)
        png(Arte.llanta(), "llanta"); png(Arte.luzDelantera(), "luz"); png(Arte.puesto(), "puesto")
        png(Arte.halo(0x30C8FF), "halo-turbo"); png(Arte.halo(0xFF2010, 0.9), "halo-freno"); png(Arte.halo(0xF2F2F5, 0.75), "humo")
        for t in Objeto.Tipo.allCases { png(Arte.objeto(t), "objeto-" + t.rawValue) }
        let pagina = Telefono.pagina.replacingOccurrences(of: "el Mac", with: "el computador").replacingOccurrences(of: "tu Mac", with: "tu pantalla")
        try! pagina.write(toFile: salida + "/pagina.html", atomically: true, encoding: .utf8)
        try! JSONSerialization.data(withJSONObject: corridas(), options: [.sortedKeys]).write(to: URL(fileURLWithPath: salida + "/pruebas/mac.json"))
    }

    /// Veinte segundos de cada combinación con el mismo volante: igual.js los repite y compara.
    static func corridas() -> [[String: Any]] {
        var todas: [[String: Any]] = []
        let W = 1536.0, H = 864.0, piso = 48.0
        let pistas = ["libre", "ovalo", "ocho", "montana"] + PistaLista.todas.map(\.id)
        for (n, id) in pistas.enumerated() { for nivel in Nivel.allCases {
            let l = PistaLista.todas.first { $0.id == id }
            let p = Pista(l == nil ? Pista.Tipo(rawValue: id)! : .mia, ancho: W, alto: H, piso: piso, guia: l?.guia ?? [], angosta: l?.angosta ?? false)
            let cuantos = n % 3 == 0 ? 2 : n % 4 == 1 ? 4 : 1
            let ids = (0..<cuantos).map { Carro.todos[(n * 3 + nivel.rawValue + $0 * 5) % 12].id }
            let cosas: [(Objeto.Tipo, Double, Double, Double)] = p.centro.isEmpty
                ? [(.cono, 700, 400, 0), (.cono, 760, 300, 0), (.llantas, 1100, 500, 0), (.barrera, 500, 600, 0.7), (.turbo, 900, 620, 0)]
                : [(.cono, p.centro[40].x, p.centro[40].y, 0), (.llantas, p.centro[75].x, p.centro[75].y + 12, 0), (.turbo, p.centro[110].x, p.centro[110].y, 0)]
            var j = Juego(carros: ids.map { Carro.con(id: $0) }, pista: p, objetos: cosas.map { Objeto(tipo: $0.0, x: $0.1, y: $0.2, rumbo: $0.3) }, salida: Punto(x: W / 2, y: 30), nivel: nivel, castigo: nivel == .medio ? 1 : 0)
            var filas: [[[Double]]] = []
            for k in 0..<1200 {
                let t = Double(k) / 60
                for i in j.autos.indices {
                    j.autos[i].piloto = t < 3 || i == 1
                    let g = sin(t * 0.9 + Double(i)) + 0.5 * sin(t * 2.3)
                    j.autos[i].mando = Mando(giro: (min(max(g, -1), 1) * 100).rounded() / 100, acelerar: k % 100 < 80, frenar: k % 100 > 90, frenoDeMano: k % 170 > 150)
                }
                j.avanzar(1.0 / 60)
                if k % 40 == 39 { filas.append(j.autos.map { [$0.x, $0.y, $0.vx, $0.vy, $0.rumbo, Double($0.crono.choques), $0.crono.ultima ?? -1, Double($0.humo.count), $0.trompo ? 1 : 0].map { ($0 * 1e6).rounded() / 1e6 } }) }
            }
            todas.append(["pista": id, "nivel": nivel.rawValue, "carros": ids, "objetos": cosas.map { [$0.0.rawValue, $0.1, $0.2, $0.3] as [Any] }, "filas": filas])
        } }
        let r = Reto(centro: Pista(.ocho, ancho: 1, alto: 1).centro, angosta: false, objetos: [Objeto(tipo: .barrera, x: 0.3, y: 0.4, rumbo: 1.2)], tiempo: 12.34, carro: "gt", nivel: .pro, choques: 2, suman: true)
        todas.append(["reto": "¿Me ganas?\n" + r.codigo])
        return todas
    }
}
