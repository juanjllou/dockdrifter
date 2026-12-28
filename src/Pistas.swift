import Foundation

/// Una pista que viene con el juego: puntos guía de 0 a 1 dentro del espacio libre de la pantalla.
struct PistaLista {
    let id, nombre: String
    var angosta = false
    let guia: [(Double, Double)]

    static let todas = [
        PistaLista(id: "triangulo", nombre: "El Triángulo", guia: [
            (0, 0.22), (0.035, 0.06), (0.12, 0), (0.5, 0), (0.88, 0), (0.965, 0.06), (1, 0.22), (0.92, 0.45), (0.67, 0.86), (0.5, 1),
            (0.33, 0.86), (0.08, 0.45)]),
        PistaLista(id: "herradura", nombre: "La Herradura", guia: [
            (0, 0.5), (0, 0.24), (0.04, 0.07), (0.13, 0), (0.5, 0), (0.87, 0), (0.96, 0.07), (1, 0.24), (1, 0.5), (1, 0.78),
            (0.97, 0.94), (0.9, 1), (0.83, 0.94), (0.8, 0.78), (0.76, 0.58), (0.66, 0.46), (0.5, 0.42), (0.34, 0.46), (0.24, 0.58), (0.2, 0.78),
            (0.17, 0.94), (0.1, 1), (0.03, 0.94), (0, 0.78)]),
        PistaLista(id: "bota", nombre: "La Bota", guia: [
            (0, 0.5), (0, 0.22), (0.03, 0.06), (0.12, 0), (0.5, 0), (0.87, 0), (0.97, 0.07), (1, 0.23), (0.97, 0.39), (0.87, 0.46),
            (0.65, 0.46), (0.5, 0.5), (0.41, 0.62), (0.36, 0.78), (0.28, 0.94), (0.17, 1), (0.05, 0.94), (0, 0.76)]),
        PistaLista(id: "hueso", nombre: "El Hueso", guia: [
            (0, 0.5), (0.03, 0.9), (0.17, 1), (0.3, 0.86), (0.42, 0.7), (0.58, 0.7), (0.7, 0.86), (0.83, 1), (0.97, 0.9), (1, 0.5),
            (0.97, 0.1), (0.83, 0), (0.7, 0.14), (0.58, 0.3), (0.42, 0.3), (0.3, 0.14), (0.17, 0), (0.03, 0.1)]),
        PistaLista(id: "cadena", nombre: "La Cadena", angosta: true, guia: [
            (0, 0.5), (0.03, 0.82), (0.12, 0.97), (0.22, 0.86), (0.333, 0.5), (0.42, 0.16), (0.5, 0.05), (0.58, 0.16), (0.667, 0.5), (0.78, 0.86),
            (0.88, 0.97), (0.97, 0.82), (1, 0.5), (0.97, 0.18), (0.88, 0.03), (0.78, 0.14), (0.667, 0.5), (0.58, 0.84), (0.5, 0.95), (0.42, 0.84),
            (0.333, 0.5), (0.22, 0.14), (0.12, 0.03), (0.03, 0.18)]),
        PistaLista(id: "serpiente", nombre: "La Serpiente", guia: [
            (0, 0.5), (0, 0.22), (0.035, 0.06), (0.14, 0), (0.2, 0.021), (0.26, 0.07), (0.32, 0.119), (0.38, 0.14), (0.44, 0.119), (0.5, 0.07),
            (0.56, 0.021), (0.62, 0), (0.68, 0.021), (0.74, 0.07), (0.8, 0.119), (0.86, 0.14), (0.965, 0.06), (1, 0.22), (1, 0.5), (1, 0.78),
            (0.965, 0.94), (0.86, 1), (0.8, 0.979), (0.74, 0.93), (0.68, 0.881), (0.62, 0.86), (0.56, 0.881), (0.5, 0.93), (0.44, 0.979), (0.38, 1),
            (0.32, 0.979), (0.26, 0.93), (0.2, 0.881), (0.14, 0.86), (0.035, 0.94), (0, 0.78)]),
        PistaLista(id: "premio", nombre: "Gran Premio", angosta: true, guia: [
            (0, 0.5), (0, 0.22), (0.03, 0.06), (0.11, 0), (0.5, 0), (0.88, 0), (0.96, 0.05), (1, 0.165), (0.96, 0.28), (0.88, 0.33),
            (0.68, 0.33), (0.5, 0.33), (0.42, 0.38), (0.38, 0.5), (0.42, 0.62), (0.5, 0.67), (0.68, 0.67), (0.88, 0.67), (0.96, 0.72), (1, 0.835),
            (0.96, 0.95), (0.88, 1), (0.5, 1), (0.11, 1), (0.03, 0.94), (0, 0.78)]),
    ]
}

/// Lo que cada quien arma se guarda en proporción a la pantalla, para que sirva si cambia el monitor.
struct Taller {
    /// Una pista dibujada en este Mac.
    struct Mia: Codable, Equatable { let id: String; var nombre: String; var puntos: [[Double]]; var angosta = false }
    private struct Guardado: Codable { var tipo: String; var x, y, rumbo: Double }
    static var caja = UserDefaults.standard      // las pruebas usan otra

    // MARK: La biblioteca

    static var mias: [Mia] {
        get {
            guard let d = caja.data(forKey: "pistas") else { return mudar() }
            if let l = leidas, l.0 == d { return l.1 }
            let m = (try? JSONDecoder().decode([Mia].self, from: d)) ?? []
            leidas = (d, m)
            return m
        }
        set { caja.set(try? JSONEncoder().encode(newValue), forKey: "pistas") }
    }
    private static var leidas: (Data, [Mia])?       // el tablero pregunta en cada cuadro: no se descifra cada vez
    /// Antes solo cabía una pista: esa pasa a la biblioteca con sus conos y sus tiempos.
    private static func mudar() -> [Mia] {
        let vieja = (caja.array(forKey: "trazo") as? [[Double]] ?? []).filter { $0.count == 2 }
        guard !vieja.isEmpty else { return [] }
        let id = "primera"         // un número chocaría con los tiempos por nivel de antes ("vuelta-mia-1")
        let m = Mia(id: id, nombre: "Mi pista", puntos: vieja)
        mias = [m]
        for (de, a) in [("objetos-mia", "objetos-mia-" + id)] + Nivel.allCases.flatMap({ n -> [(String, String)] in
            let fin = n == .facil ? "" : "-\(n.rawValue)"
            return ["vuelta-", "vuelta-carro-"].map { ($0 + "mia" + fin, $0 + "mia-" + id + fin) }
        }) { if let v = caja.object(forKey: de) { caja.set(v, forKey: a) } }
        activa = id
        return [m]
    }

    /// Cuál se corre cuando se escoge `.mia`: una dibujada o una de las que vienen con el juego. Vacía = una nueva, sin dibujar.
    static var activa: String {
        get {
            let mias = mias, a = caja.string(forKey: "pista.activa") ?? ""
            return mias.contains { $0.id == a } || PistaLista.todas.contains { $0.id == a } ? a : ""
        }
        set { caja.set(newValue, forKey: "pista.activa") }
    }
    static var lista: PistaLista? { let a = activa; return PistaLista.todas.first { $0.id == a } }
    static var mia: Mia? { let a = activa; return mias.first { $0.id == a } }
    static var nombre: String { lista?.nombre ?? mia?.nombre ?? "Dibuja la tuya" }

    /// La forma de una pista de la biblioteca; sin `id`, la activa.
    static func forma(_ id: String? = nil) -> (trazo: [Punto], guia: [(Double, Double)], angosta: Bool) {
        let a = id ?? activa
        if let l = PistaLista.todas.first(where: { $0.id == a }) { return ([], l.guia, l.angosta) }
        let m = mias.first { $0.id == a }
        return ((m?.puntos ?? []).filter { $0.count == 2 }.map { Punto(x: $0[0], y: $0[1]) }, [], m?.angosta ?? false)
    }
    /// Hoja en blanco: la pista nueva solo entra a la biblioteca cuando se dibuja.
    static func nueva() { activa = ""; caja.removeObject(forKey: "objetos-" + clave(.mia)) }

    /// Guarda lo dibujado en la pista activa, o crea una si es nueva.
    static func dibujar(_ p: [Punto]) {
        let puntos = p.map { [$0.x, $0.y] }, a = activa
        var m = mias
        if let i = m.firstIndex(where: { $0.id == a }) { m[i].puntos = puntos; mias = m } else { agregar(puntos, "Mi pista") }
        olvidarRecord(.mia)
    }
    private static func agregar(_ puntos: [[Double]], _ base: String, angosta: Bool = false) {
        var m = mias
        let usados = Set(m.map(\.nombre)), id = UUID().uuidString
        let nombre = usados.contains(base) ? (2...).lazy.map { "\(base) \($0)" }.first { !usados.contains($0) }! : base
        m.append(Mia(id: id, nombre: nombre, puntos: puntos, angosta: angosta))
        mias = m
        activa = id
    }
    static func bautizar(_ id: String, _ nombre: String) {
        let n = String(nombre.split(whereSeparator: \.isWhitespace).joined(separator: " ").prefix(24)).trimmingCharacters(in: .whitespaces)
        var m = mias
        guard !n.isEmpty, let i = m.firstIndex(where: { $0.id == id }) else { return }
        m[i].nombre = n
        mias = m
    }
    /// Se va con sus conos y sus tiempos.
    static func borrar(_ id: String) {
        guard mias.contains(where: { $0.id == id }) else { return }
        let era = activa
        activa = id
        olvidarRecord(.mia)
        caja.removeObject(forKey: "objetos-" + clave(.mia))
        mias.removeAll { $0.id == id }
        activa = era == id ? "" : era
    }
    /// El reto de un amigo queda como una pista más, con sus conos.
    static func quedarseConElReto() {
        guard let r = reto else { return }
        let o = objetos(.reto, 1, 1)
        agregar(r.centro.map { [$0.x, $0.y] }, "Pista de un amigo", angosta: r.angosta)
        guardar(o, .mia, 1, 1)
    }

    // MARK: Conos y tiempos de cada pista

    private static func clave(_ t: Pista.Tipo, _ id: String? = nil) -> String { t == .mia ? "mia-" + (id ?? activa) : t.rawValue }
    /// Con los choques sumando, el tiempo va aparte: no se compara con uno que solo los cuenta.
    private static func clave(_ t: Pista.Tipo, _ n: Nivel, _ suman: Bool, _ id: String? = nil) -> String { clave(t, id) + (n == .facil ? "" : "-\(n.rawValue)") + (suman ? "-suman" : "") }

    static func objetos(_ t: Pista.Tipo, _ ancho: Double, _ alto: Double) -> [Objeto] {
        guard let d = caja.data(forKey: "objetos-" + clave(t)), let g = try? JSONDecoder().decode([Guardado].self, from: d) else { return [] }
        return g.compactMap { o in Objeto.Tipo(rawValue: o.tipo).map { Objeto(tipo: $0, x: o.x * ancho, y: o.y * alto, rumbo: o.rumbo) } }
    }
    static func guardar(_ o: [Objeto], _ t: Pista.Tipo, _ ancho: Double, _ alto: Double) {
        let g = o.map { Guardado(tipo: $0.tipo.rawValue, x: $0.x / ancho, y: $0.y / alto, rumbo: $0.rumbo) }
        caja.set(try? JSONEncoder().encode(g), forKey: "objetos-" + clave(t))
    }

    // Mejor vuelta de cada pista. Si la pista cambia, el tiempo ya no vale; por eso los de antes de los muros ("tiempo-") no cuentan.
    /// `choques` es nil en los tiempos de antes, cuando no se contaban.
    static func record(_ t: Pista.Tipo, _ n: Nivel, suman: Bool = false, _ id: String? = nil) -> (tiempo: Double, carro: String, choques: Int?)? {
        let c = clave(t, n, suman, id), v = caja.double(forKey: "vuelta-" + c)
        return v > 0 ? (v, caja.string(forKey: "vuelta-carro-" + c) ?? "rayo", caja.object(forKey: "vuelta-choques-" + c) as? Int) : nil
    }
    /// La mejor vuelta de un carro. Los tiempos de antes solo guardaban el mejor de la pista: ese cuenta para el carro que lo hizo.
    static func record(_ t: Pista.Tipo, _ n: Nivel, suman: Bool = false, de carro: Carro) -> (tiempo: Double, carro: String, choques: Int?)? {
        let c = clave(t, n, suman) + "@" + carro.id, v = caja.double(forKey: "vuelta-" + c)
        if v > 0 { return (v, carro.id, caja.object(forKey: "vuelta-choques-" + c) as? Int) }
        return record(t, n, suman: suman).flatMap { $0.carro == carro.id ? $0 : nil }
    }
    /// true si es la mejor hasta ahora de ese carro en ese nivel.
    @discardableResult static func anotar(_ v: Double, _ carro: Carro, _ t: Pista.Tipo, _ n: Nivel, suman: Bool = false, choques: Int = 0) -> Bool {
        if let r = record(t, n, suman: suman, de: carro), r.tiempo <= v { return false }
        let c = clave(t, n, suman), r = record(t, n, suman: suman)
        func deCarro(_ id: String, _ v: Double, _ choques: Int?) {
            caja.set(v, forKey: "vuelta-" + c + "@" + id)
            caja.set(choques, forKey: "vuelta-choques-" + c + "@" + id)
        }
        // Un tiempo de antes pasa a su carro primero, para no perderlo si otro lo supera.
        if let r, caja.object(forKey: "vuelta-" + c + "@" + r.carro) == nil { deCarro(r.carro, r.tiempo, r.choques) }
        deCarro(carro.id, v, choques)
        if r.map({ v < $0.tiempo }) ?? true {
            caja.set(v, forKey: "vuelta-" + c)
            caja.set(carro.id, forKey: "vuelta-carro-" + c)
            caja.set(choques, forKey: "vuelta-choques-" + c)
        }
        return true
    }
    static func olvidarRecord(_ t: Pista.Tipo) {
        for n in Nivel.allCases { for s in [false, true] { for k in ["vuelta-", "vuelta-carro-", "vuelta-choques-"] { for de in [""] + Carro.todos.map({ "@" + $0.id }) { caja.removeObject(forKey: k + clave(t, n, s) + de) } } } }
    }

    static var reto: Reto? {
        get { caja.string(forKey: "reto").flatMap { Reto(mensaje: $0) } }
        set { caja.set(newValue?.codigo, forKey: "reto") }
    }
    static func borrarReto() { reto = nil; guardar([], .reto, 1, 1); olvidarRecord(.reto) }
}
