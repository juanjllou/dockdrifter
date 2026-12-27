import AppKit
import SwiftUI

/// Lo que el jugador armó: su pista y los objetos de cada pista. Se guarda de 0 a 1 para que sirva en cualquier pantalla.
struct Taller {
    private struct Guardado: Codable { var tipo: String; var x, y, rumbo: Double }
    private static let caja = UserDefaults.standard

    static var trazo: [Punto] {
        get { (caja.array(forKey: "trazo") as? [[Double]] ?? []).filter { $0.count == 2 }.map { Punto(x: $0[0], y: $0[1]) } }
        set { caja.set(newValue.map { [$0.x, $0.y] }, forKey: "trazo") }
    }
    static func objetos(_ t: Pista.Tipo, _ ancho: Double, _ alto: Double) -> [Objeto] {
        guard let d = caja.data(forKey: "objetos-" + t.rawValue), let g = try? JSONDecoder().decode([Guardado].self, from: d) else { return [] }
        return g.compactMap { o in Objeto.Tipo(rawValue: o.tipo).map { Objeto(tipo: $0, x: o.x * ancho, y: o.y * alto, rumbo: o.rumbo) } }
    }
    static func guardar(_ o: [Objeto], _ t: Pista.Tipo, _ ancho: Double, _ alto: Double) {
        let g = o.map { Guardado(tipo: $0.tipo.rawValue, x: $0.x / ancho, y: $0.y / alto, rumbo: $0.rumbo) }
        caja.set(try? JSONEncoder().encode(g), forKey: "objetos-" + t.rawValue)
    }

    // Mejor vuelta de cada pista. Si la pista cambia, el tiempo ya no vale; por eso los de antes de los muros ("tiempo-") no cuentan.
    private static func clave(_ t: Pista.Tipo, _ n: Nivel) -> String { t.rawValue + (n == .facil ? "" : "-\(n.rawValue)") }
    static func record(_ t: Pista.Tipo, _ n: Nivel) -> (tiempo: Double, carro: String)? {
        let v = caja.double(forKey: "vuelta-" + clave(t, n))
        return v > 0 ? (v, caja.string(forKey: "vuelta-carro-" + clave(t, n)) ?? "rayo") : nil
    }
    /// true si es la mejor hasta ahora en ese nivel.
    @discardableResult static func anotar(_ v: Double, _ c: Carro, _ t: Pista.Tipo, _ n: Nivel) -> Bool {
        if let r = record(t, n), r.tiempo <= v { return false }
        caja.set(v, forKey: "vuelta-" + clave(t, n))
        caja.set(c.id, forKey: "vuelta-carro-" + clave(t, n))
        return true
    }
    static func olvidarRecord(_ t: Pista.Tipo) { for n in Nivel.allCases { caja.removeObject(forKey: "vuelta-" + clave(t, n)) } }

    static var reto: Reto? {
        get { caja.string(forKey: "reto").flatMap { Reto(mensaje: $0) } }
        set { caja.set(newValue?.codigo, forKey: "reto") }
    }
}

final class EstadoEditor: ObservableObject {
    enum Herramienta: Hashable { case dibujar, poner(Objeto.Tipo), borrar }
    @Published var herramienta: Herramienta
    @Published var aviso: String
    init(dibuja: Bool) {
        herramienta = dibuja ? .dibujar : .poner(.cono)
        aviso = dibuja ? "Mantén presionado el mouse y dibuja la vuelta. Al soltar se cierra sola." : "Clic para poner. Arrastra para mover."
    }
}

/// Pantalla completa donde se dibuja la pista con el mouse y se ponen conos y bloqueos.
final class Editor: NSView {
    let tipo: Pista.Tipo
    let estado: EstadoEditor
    private let hacerPista: ([Punto]) -> Pista
    private(set) var pista: Pista
    private(set) var objetos: [Objeto]
    private var alEntrar: [Objeto]
    private var crudo: [Punto] = []
    private var agarrado: Int?, movido = false
    var alSalir: (() -> Void)?

    init(tipo: Pista.Tipo, tamano: NSSize, hacerPista: @escaping ([Punto]) -> Pista) {
        self.tipo = tipo
        self.hacerPista = hacerPista
        pista = hacerPista(Taller.trazo)
        objetos = Taller.objetos(tipo, tamano.width, tamano.height)
        alEntrar = objetos
        estado = EstadoEditor(dibuja: tipo == .mia)
        super.init(frame: NSRect(origin: .zero, size: tamano))
    }
    required init?(coder: NSCoder) { nil }

    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    override func keyDown(with e: NSEvent) { if e.keyCode == 53 || e.keyCode == 36 { alSalir?() } }

    override func draw(_ sucio: NSRect) {
        color(0x000000, 0.35).setFill()
        bounds.fill()
        if crudo.isEmpty {
            Arte.pista(pista)
        } else {
            let c = NSBezierPath()
            c.move(to: NSPoint(x: crudo[0].x, y: crudo[0].y))
            for p in crudo.dropFirst() { c.line(to: NSPoint(x: p.x, y: p.y)) }
            c.lineWidth = pista.medioAncho * 2
            c.lineCapStyle = .round
            c.lineJoinStyle = .round
            color(0x2B2D33, 0.9).setStroke()
            c.stroke()
        }
        for o in objetos {
            NSGraphicsContext.saveGraphicsState()
            let t = NSAffineTransform()
            t.translateX(by: o.x, yBy: o.y)
            t.rotate(byRadians: o.rumbo)
            t.concat()
            let ancho = (o.tipo == .barrera ? 110.0 : 80.0) * pista.talla, alto = 80 * pista.talla
            NSImage(cgImage: Arte.objeto(o.tipo), size: NSSize(width: ancho, height: alto)).draw(in: NSRect(x: -ancho / 2, y: -alto / 2, width: ancho, height: alto))
            NSGraphicsContext.restoreGraphicsState()
        }
    }

    private func punto(_ e: NSEvent) -> Punto { let p = convert(e.locationInWindow, from: nil); return Punto(x: p.x, y: p.y) }
    private func tocado(_ p: Punto) -> Int? { objetos.lastIndex { $0.cercano(p, talla: pista.talla).distancia(p) < max($0.radio * pista.talla, 16) } }

    override func mouseDown(with e: NSEvent) {
        let p = punto(e)
        movido = false
        switch estado.herramienta {
        case .dibujar:
            crudo = [p]
        case .poner(let t):
            if let i = tocado(p) { agarrado = i } else {
                // La barrera y el turbo nacen alineados con la pista.
                var rumbo = 0.0
                if let i = pista.centro.indices.min(by: { pista.centro[$0].distancia(p) < pista.centro[$1].distancia(p) }) {
                    let a = pista.centro[i], b = pista.centro[(i + 1) % pista.centro.count]
                    rumbo = atan2(b.y - a.y, b.x - a.x) + (t == .barrera ? .pi / 2 : 0)
                }
                objetos.append(Objeto(tipo: t, x: p.x, y: p.y, rumbo: rumbo))
                agarrado = objetos.count - 1
                movido = true
            }
        case .borrar:
            if let i = tocado(p) { objetos.remove(at: i) }
        }
        needsDisplay = true
    }

    override func mouseDragged(with e: NSEvent) {
        let p = punto(e)
        if estado.herramienta == .dibujar {
            if let u = crudo.last, u.distancia(p) > 6 { crudo.append(p) }
        } else if estado.herramienta == .borrar {
            if let i = tocado(p) { objetos.remove(at: i) }
        } else if let i = agarrado, movido || Punto(x: objetos[i].x, y: objetos[i].y).distancia(p) > 5 {
            movido = true
            objetos[i].x = p.x
            objetos[i].y = p.y
        }
        needsDisplay = true
    }

    override func mouseUp(with e: NSEvent) {
        if estado.herramienta == .dibujar {
            if let nueva = Pista.desdeTrazo(crudo) {
                Taller.trazo = nueva.map { Punto(x: $0.x / bounds.width, y: $0.y / bounds.height) }
                pista = hacerPista(Taller.trazo)
                Taller.olvidarRecord(tipo)
                estado.aviso = "¡Lista! Vuelve a dibujar para cambiarla, o ponle conos y bloqueos."
            } else {
                estado.aviso = "Muy corta: dibuja una vuelta más grande."
            }
            crudo = []
        } else if let i = agarrado, !movido {
            objetos[i].rumbo += .pi / 4         // clic sobre algo que ya está: lo gira
        }
        agarrado = nil
        guardar()
        needsDisplay = true
    }

    func limpiar() {
        objetos = []
        guardar()
        needsDisplay = true
    }
    private func guardar() {
        if objetos != alEntrar { Taller.olvidarRecord(tipo) }
        alEntrar = objetos
        Taller.guardar(objetos, tipo, bounds.width, bounds.height)
    }
}

struct BarraEditor: View {
    @ObservedObject var estado: EstadoEditor
    let dibuja: Bool
    let limpiar: () -> Void
    let listo: () -> Void

    private func boton(_ h: EstadoEditor.Herramienta, _ texto: String, _ icono: String? = nil, _ objeto: Objeto.Tipo? = nil) -> some View {
        Button { estado.herramienta = h } label: {
            VStack(spacing: 3) {
                if let objeto {
                    Image(nsImage: NSImage(cgImage: Arte.objeto(objeto), size: NSSize(width: objeto == .barrera ? 110 : 80, height: 80)))
                        .resizable().scaledToFit().frame(width: 40, height: 30)
                } else {
                    Image(systemName: icono ?? "circle").font(.system(size: 20)).frame(height: 30)
                }
                Text(texto).font(.caption)
            }
            .frame(width: 66, height: 54)
            .background(estado.herramienta == h ? Color.accentColor.opacity(0.35) : Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 9))
        }.buttonStyle(.plain)
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 7) {
                if dibuja { boton(.dibujar, "Dibujar", "scribble.variable") }
                boton(.poner(.cono), "Cono", nil, .cono)
                boton(.poner(.llantas), "Llantas", nil, .llantas)
                boton(.poner(.barrera), "Barrera", nil, .barrera)
                boton(.poner(.turbo), "Turbo", nil, .turbo)
                boton(.borrar, "Borrar", "eraser")
                Divider().frame(height: 46)
                Button("Quitar todo", action: limpiar)
                Button("Listo", action: listo).buttonStyle(.borderedProminent)
            }
            Text(estado.aviso + "  Clic sobre algo puesto lo gira.").font(.callout).foregroundStyle(.secondary)
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .fixedSize()
    }
}
