import CoreImage.CIFilterBuiltins
import SwiftUI

/// Lo que se escoge antes de arrancar. Se recuerda para la próxima vez.
final class Seleccion: ObservableObject {
    private let caja = UserDefaults.standard
    @Published var carros: [String] { didSet { caja.set(carros, forKey: "carros") } }
    @Published var pista: Pista.Tipo { didSet { aviso = ""; caja.set(pista.rawValue, forKey: "pista") } }
    @Published var dos: Bool { didSet { caja.set(dos, forKey: "dos"); if !dos { eligiendo = 0 } } }
    @Published var nivel: Nivel { didSet { caja.set(nivel.rawValue, forKey: "nivel") } }
    @Published var eligiendo = 0
    @Published var aviso = ""
    /// Siempre empieza en teclado: el teléfono y los AirPods se prenden solo cuando alguien los escoge.
    @Published var control = Control.teclado { didSet { if control != oldValue { alCambiarControl?(control) } } }
    @Published var enlace: String?      // la página del teléfono
    @Published var estado = ""
    var alCambiarControl: ((Control) -> Void)?
    @Published var version = 0          // sube al volver del editor, para redibujar las muestras

    init() {
        let c = caja.stringArray(forKey: "carros") ?? []
        carros = c.count == 2 ? c : ["rayo", "muscle"]
        pista = Pista.Tipo(rawValue: caja.string(forKey: "pista") ?? "") ?? .libre
        dos = caja.bool(forKey: "dos")
        nivel = Nivel(rawValue: caja.integer(forKey: "nivel")) ?? .facil
        if pista == .reto && Taller.reto == nil { pista = .libre }
    }
    /// El reto de un amigo se corre en el nivel en que lo hizo.
    func nivelDe(_ t: Pista.Tipo) -> Nivel { t == .reto ? Taller.reto?.nivel ?? nivel : nivel }
    var escogidos: [Carro] { (dos ? carros : [carros[0]]).map { Carro.con(id: $0) } }
}

struct Menu: View {
    @ObservedObject var s: Seleccion
    let pistaDe: (Pista.Tipo) -> Pista
    let arrancar: () -> Void
    let editar: (Pista.Tipo) -> Void
    let compartir: (Pista.Tipo) -> Void
    let pegarReto: () -> Void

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

    private func codigo(_ enlace: String) -> NSImage? {
        let f = CIFilter.qrCodeGenerator()
        f.message = Data(enlace.utf8)
        guard let i = f.outputImage?.transformed(by: CGAffineTransform(scaleX: 8, y: 8)), let g = CIContext().createCGImage(i, from: i.extent) else { return nil }
        return NSImage(cgImage: g, size: i.extent.size)
    }

    @ViewBuilder private var conQue: some View {
        HStack(spacing: 12) {
            Text("Manejar con").font(.title2.bold())
            Picker("", selection: $s.control) { ForEach(Control.allCases, id: \.self) { Text($0.nombre).tag($0) } }
                .pickerStyle(.segmented).labelsHidden().fixedSize()
            if s.control == .teclado { Text("Teclado, tu teléfono o tus AirPods.").font(.callout).foregroundStyle(.secondary) }
        }
        if s.control != .teclado {
            HStack(spacing: 14) {
                if s.control == .telefono, let e = s.enlace, let q = codigo(e) {
                    Image(nsImage: q).interpolation(.none).resizable().frame(width: 132, height: 132).padding(8)
                        .background(.white, in: RoundedRectangle(cornerRadius: 10)).accessibilityLabel("Código para abrir el control en el teléfono")
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text(s.estado).font(.callout.bold()).fixedSize(horizontal: false, vertical: true)
                    if s.dos { Text("Maneja el jugador 2.").font(.callout).foregroundStyle(.secondary) }
                    if s.control == .telefono {
                        Text("No instala nada en el teléfono y no sale a internet. En redes de oficina o colegio puede estar bloqueado: usa la zona Wi-Fi de tu teléfono.")
                            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 0)
            }.padding(12).background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
        }
    }

    private func marca(_ id: String) -> String? {
        guard s.dos else { return nil }
        let quienes = [0, 1].filter { s.carros[$0] == id }.map { "J\($0 + 1)" }
        return quienes.isEmpty ? nil : quienes.joined(separator: " ")
    }

    private func tiempo(_ t: Pista.Tipo) -> String {
        if t == .libre { return "sin reloj" }
        let mio = Taller.record(t, s.nivelDe(t)).map { "mejor " + Cronometro.texto($0.tiempo) } ?? "sin tiempo"
        return t == .reto ? "a ganar " + Cronometro.texto(Taller.reto?.tiempo ?? 0) + " · " + mio : mio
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
            HStack(spacing: 12) {
                Text("Nivel").font(.title2.bold())
                Picker("", selection: Binding(get: { s.nivelDe(s.pista) }, set: { s.nivel = $0 })) {
                    ForEach(Nivel.allCases, id: \.self) { Text($0.nombre).tag($0) }
                }.pickerStyle(.segmented).labelsHidden().fixedSize().disabled(s.pista == .reto)
                Text(s.nivelDe(s.pista).explicacion).font(.callout).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
            }
            conQue
            Text("Escoge dónde").font(.title2.bold())
            HStack(spacing: 9) {
                ForEach(Pista.Tipo.allCases.filter { $0 != .reto || Taller.reto != nil }, id: \.self) { t in
                    tarjeta(s.pista == t, nil, { s.pista = t; if t == .mia && Taller.trazo.isEmpty { editar(t) } }) {
                        VStack(spacing: 5) {
                            muestra(t)
                            Text(t == .mia && Taller.trazo.isEmpty ? "Dibuja la tuya" : t.nombre).font(.callout.bold()).lineLimit(1).minimumScaleFactor(0.7)
                            Text(tiempo(t)).font(.caption.monospacedDigit()).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
                        }
                    }
                }
            }
            HStack {
                Button(s.pista == .mia ? "Dibujar y poner conos…" : "Poner conos y bloqueos…") { editar(s.pista) }.disabled(s.pista == .reto)
                Button("Retar a un amigo…") { compartir(s.pista) }.disabled(Taller.record(s.pista, s.nivelDe(s.pista)) == nil)
                    .help("Comparte tu mejor vuelta y la pista")
                Button("Pegar reto", action: pegarReto).help("Copia el mensaje de tu amigo y toca aquí")
                Spacer()
            }
            HStack {
                Text(s.aviso).foregroundStyle(.orange)
                Spacer()
                Text(s.dos ? "J1: flechas y Shift derecho · J2: WASD y Shift izquierdo" : "Flechas o WASD · Espacio: freno de mano").foregroundStyle(.secondary)
                Button("Arrancar", action: arrancar).buttonStyle(.borderedProminent).controlSize(.large).keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(width: 860)
    }
}
