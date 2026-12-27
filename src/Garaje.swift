import Foundation

/// Los carros que se ven en la pantalla principal y los nombres que les pone cada quien. Se guarda en este Mac.
struct Garaje: Equatable {
    static let cupo = 5
    private(set) var favoritos: [String]
    private(set) var apodos: [String: String]

    init(favoritos: [String]? = nil, apodos: [String: String] = [:]) {
        var vistos = Set<String>()
        let hay = Set(Carro.todos.map(\.id))
        self.favoritos = Array((favoritos ?? Carro.todos.prefix(Garaje.cupo).map(\.id)).filter { hay.contains($0) && vistos.insert($0).inserted }.prefix(Garaje.cupo))
        self.apodos = apodos.filter { hay.contains($0.key) }.compactMapValues(Garaje.limpio)
    }

    /// La fila de siempre: los favoritos, y el que se está usando aunque no lo sea.
    func fila(_ enUso: [String]) -> [Carro] {
        Carro.todos.filter { favoritos.contains($0.id) || enUso.contains($0.id) }
    }
    /// Pone o quita la estrella. Dice si se pudo: con el cupo lleno hay que quitar una primero.
    mutating func estrella(_ id: String) -> Bool {
        if let i = favoritos.firstIndex(of: id) { favoritos.remove(at: i); return true }
        guard favoritos.count < Garaje.cupo else { return false }
        favoritos.append(id)
        return true
    }
    func nombre(_ c: Carro) -> String { apodos[c.id] ?? c.nombre }
    /// Un nombre vacío devuelve el original.
    mutating func bautizar(_ id: String, _ nombre: String) { apodos[id] = Garaje.limpio(nombre) }

    private static func limpio(_ s: String) -> String? {
        let t = String(s.split(whereSeparator: \.isWhitespace).joined(separator: " ").prefix(20)).trimmingCharacters(in: .whitespaces)
        return t.isEmpty ? nil : t
    }
}
