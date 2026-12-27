import SwiftUI

/// Lo que se escoge antes de arrancar. Se recuerda para la próxima vez.
final class Seleccion: ObservableObject {
    private let caja = UserDefaults.standard
    @Published var carros: [String] { didSet { caja.set(carros, forKey: "carros") } }
    @Published var pista: Pista.Tipo { didSet { caja.set(pista.rawValue, forKey: "pista") } }
    @Published var dos: Bool { didSet { caja.set(dos, forKey: "dos"); if !dos { eligiendo = 0 } } }
    @Published var eligiendo = 0
    @Published var version = 0          // sube al volver del editor, para redibujar las muestras

    init() {
        let c = caja.stringArray(forKey: "carros") ?? []
        carros = c.count == 2 ? c : ["skyline", "muscle"]
        pista = Pista.Tipo(rawValue: caja.string(forKey: "pista") ?? "") ?? .libre
        dos = caja.bool(forKey: "dos")
    }
    var escogidos: [Carro] { (dos ? carros : [carros[0]]).map { Carro.con(id: $0) } }
}

struct Menu: View {
    @ObservedObject var s: Seleccion
    let pistaDe: (Pista.Tipo) -> Pista
    let arrancar: () -> Void
    let editar: (Pista.Tipo) -> Void

    private func tarjeta<C: View>(_ activa: Bool, _ marca: String? = nil, _ accion: @escaping () -> Void, @ViewBuilder _ contenido: () -> C) -> some View {
        Button(action: accion) {
            contenido()
                .padding(9)
                .frame(maxWidth: .infinity)
                .background(activa ? Color.accentColor.opacity(0.22) : Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(activa ? Color.accentColor : .clear, lineWidth: 2))
                .overlay(alignment: .topTrailing) {
                    if let marca {
                        Text(marca).font(.caption2.bold()).padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Color.accentColor, in: Capsule()).foregroundStyle(.white).padding(5)
                    }
                }
                .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }

    private func marca(_ id: String) -> String? {
        guard s.dos else { return nil }
        let quienes = [0, 1].filter { s.carros[$0] == id }.map { "J\($0 + 1)" }
        return quienes.isEmpty ? nil : quienes.joined(separator: " ")
    }

    private func muestra(_ t: Pista.Tipo) -> some View {
        Group {
            let p = pistaDe(t)
            if p.centro.isEmpty {
                Image(systemName: t == .mia ? "scribble.variable" : "macwindow").font(.system(size: 34)).foregroundStyle(.secondary)
            } else {
                Image(nsImage: NSImage(size: NSSize(width: p.ancho, height: p.alto), flipped: false) { _ in Arte.pista(p); return true })
                    .resizable().scaledToFit()
            }
        }.frame(height: 72).id("\(t.rawValue)-\(s.version)")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Escoge tu carro").font(.title2.bold())
                Spacer()
                Picker("", selection: $s.dos) {
                    Text("1 jugador").tag(false)
                    Text("2 jugadores").tag(true)
                }.pickerStyle(.segmented).fixedSize()
            }
            if s.dos {
                Picker("", selection: $s.eligiendo) {
                    Text("Jugador 1 · flechas").tag(0)
                    Text("Jugador 2 · WASD").tag(1)
                }.pickerStyle(.segmented).labelsHidden()
            }
            HStack(spacing: 9) {
                ForEach(Carro.todos, id: \.id) { c in
                    tarjeta(s.carros[s.eligiendo] == c.id, marca(c.id), { s.carros[s.eligiendo] = c.id }) {
                        VStack(spacing: 3) {
                            Image(nsImage: Arte.retrato(c)).resizable().scaledToFit().frame(height: 62)
                            Text(c.nombre).font(.callout.bold()).lineLimit(1)
                            Text(c.estilo).font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
                        }
                    }
                }
            }
            Text("Escoge dónde").font(.title2.bold())
            HStack(spacing: 9) {
                ForEach(Pista.Tipo.allCases, id: \.self) { t in
                    tarjeta(s.pista == t, nil, { s.pista = t; if t == .mia && Taller.trazo.isEmpty { editar(t) } }) {
                        VStack(spacing: 5) {
                            muestra(t)
                            Text(t == .mia && Taller.trazo.isEmpty ? "Dibuja la tuya" : t.nombre).font(.callout.bold()).lineLimit(1)
                        }
                    }
                }
            }
            HStack {
                Button(s.pista == .mia ? "Dibujar y poner conos…" : "Poner conos y bloqueos…") { editar(s.pista) }
                Spacer()
                Text(s.dos ? "J1: flechas y Shift derecho · J2: WASD y Shift izquierdo" : "Flechas o WASD · Espacio: más derrape").foregroundStyle(.secondary)
                Button("Arrancar", action: arrancar).buttonStyle(.borderedProminent).controlSize(.large).keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(width: 860)
    }
}
