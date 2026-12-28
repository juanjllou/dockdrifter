import CoreImage.CIFilterBuiltins
import SwiftUI

/// En el SDK de macOS 27, @State es una macro que solo viene con Xcode. Con este nombre compila también con las herramientas de Apple.
typealias Estado = SwiftUI.State

/// Lo que se escoge antes de arrancar. Se recuerda para la próxima vez.
final class Seleccion: ObservableObject {
    private let caja: UserDefaults
    @Published var carros: [String] { didSet { caja.set(carros, forKey: "carros") } }
    @Published var pista: Pista.Tipo { didSet { aviso = ""; caja.set(pista.rawValue, forKey: "pista") } }
    @Published var jugadores: Int {
        didSet {
            caja.set(jugadores, forKey: "jugadores")
            eligiendo = min(eligiendo, jugadores - 1)
            if jugadores > 2 { control = .telefono }        // en el teclado solo caben dos
            if jugadores != oldValue { alCambiarJugadores?() }
        }
    }
    var varios: Bool { jugadores > 1 }
    var elegido: Carro { Carro.con(id: carros[eligiendo]) }
    @Published var nivel: Nivel { didSet { caja.set(nivel.rawValue, forKey: "nivel") } }
    @Published var suman: Bool { didSet { caja.set(suman, forKey: "choques.suman") } }
    @Published var garaje: Garaje { didSet { caja.set(garaje.favoritos, forKey: "favoritos"); caja.set(garaje.apodos, forKey: "apodos") } }
    @Published var verGaraje = false
    @Published var verPistas = false
    private var antes = ""              // la pista escogida antes de empezar una nueva
    @Published var eligiendo = 0
    @Published var aviso = ""
    /// El teléfono se recuerda, para que el icono guardado en su pantalla de inicio sirva al abrir el juego. La cámara no: siempre hay que escogerla.
    @Published var control = Control.teclado { didSet { if control != oldValue { caja.set(control == .telefono, forKey: "telefono.prendido"); alCambiarControl?(control) } } }
    /// La página de cada jugador, su código y si ya está conectado.
    @Published var enlaces: [String] = [] { didSet { if enlaces != oldValue { codigos = enlaces.map(Seleccion.dibujar) } } }
    private(set) var codigos: [NSImage?] = []
    @Published var conectados: [Bool] = []
    @Published var estado = ""
    let timon = Timon()
    var alCambiarControl: ((Control) -> Void)?, alCambiarJugadores: (() -> Void)?, renovarCodigos: (() -> Void)?
    @Published var version = 0          // sube al volver del editor, para redibujar las muestras

    init(caja: UserDefaults = .standard) {
        self.caja = caja
        let c = caja.stringArray(forKey: "carros") ?? []
        garaje = Garaje(favoritos: caja.stringArray(forKey: "favoritos"), apodos: caja.dictionary(forKey: "apodos") as? [String: String] ?? [:])
        carros = Array(c.prefix(4)) + ["rayo", "muscle", "gt", "camioneta"].dropFirst(c.count)
        pista = Pista.Tipo(rawValue: caja.string(forKey: "pista") ?? "") ?? .libre
        jugadores = min(max(caja.object(forKey: "jugadores") as? Int ?? (caja.bool(forKey: "dos") ? 2 : 1), 1), 4)
        nivel = Nivel(rawValue: caja.integer(forKey: "nivel")) ?? .facil
        suman = caja.bool(forKey: "choques.suman")
        if pista == .reto && Taller.reto == nil { pista = .libre }
        if jugadores > 2 || caja.bool(forKey: "telefono.prendido") { control = .telefono }
    }
    private static func dibujar(_ enlace: String) -> NSImage? {
        let f = CIFilter.qrCodeGenerator()
        f.message = Data(enlace.utf8)
        guard let i = f.outputImage?.transformed(by: CGAffineTransform(scaleX: 8, y: 8)), let g = CIContext().createCGImage(i, from: i.extent) else { return nil }
        return NSImage(cgImage: g, size: i.extent.size)
    }
    func pistaNueva() { antes = Taller.activa; Taller.nueva(); pista = .mia }
    /// Si no se dibujó nada, queda la pista de antes.
    func volverDelEditor() {
        if pista == .mia && Taller.activa.isEmpty { Taller.activa = antes }
        if pista == .mia && Taller.activa.isEmpty { pista = .libre }
        version += 1
    }
    func correr(_ id: String) { Taller.activa = id; pista = .mia; version += 1 }
    func borrarPista(_ id: String) {
        Taller.borrar(id)
        if pista == .mia && Taller.activa.isEmpty { pista = .libre }
        version += 1
    }
    func borrarReto() { Taller.borrarReto(); if pista == .reto { pista = .libre }; version += 1 }
    /// El reto de un amigo se corre en el nivel en que lo hizo.
    func nivelDe(_ t: Pista.Tipo) -> Nivel { t == .reto ? Taller.reto?.nivel ?? nivel : nivel }
    /// Si cada choque suma un segundo. En un reto manda el del amigo.
    func sumanEn(_ t: Pista.Tipo) -> Bool { t == .reto ? Taller.reto?.suman ?? suman : suman }
    var escogidos: [Carro] { carros.prefix(jugadores).map { Carro.con(id: $0) } }
}

/// El giro va aparte para no redibujar todo el menú treinta veces por segundo.
final class Timon: ObservableObject { @Published var giro: Double? }

/// Un timón que copia las manos: así se sabe que la cámara las ve, sin mostrar la imagen.
struct VistaTimon: View {
    @ObservedObject var t: Timon
    var body: some View {
        let a = Mando.derrapa(t.giro ?? 0)
        Image(systemName: "steeringwheel").resizable().scaledToFit().frame(width: 72, height: 72).padding(10)
            .foregroundStyle(t.giro == nil ? Color.secondary.opacity(0.5) : a ? .orange : .accentColor)
            .rotationEffect(.radians(t.giro ?? 0))
            .accessibilityLabel(t.giro == nil ? "No se ven las manos" : a ? "Derrapando" : "Se ven las dos manos")
    }
}

/// Mide lo que mide su contenido, hasta un tope. Sin esto la ventana se encoge al mínimo, porque lo que se desliza puede medir cero.
private struct Tope: Layout {
    var alto: Double
    func sizeThatFits(proposal p: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let t = subviews[0].sizeThatFits(ProposedViewSize(width: p.width, height: nil))
        return CGSize(width: t.width, height: min(t.height, alto))
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews[0].place(at: b.origin, proposal: ProposedViewSize(b.size))
    }
}

struct Menu: View {
    /// Lo que cabe entre la barra de menús y el Dock.
    var alto = 2000.0
    @ObservedObject var s: Seleccion
    let pistaDe: (Pista.Tipo, String?) -> Pista
    let arrancar: () -> Void
    let editar: (Pista.Tipo) -> Void
    let compartir: (Pista.Tipo) -> Void
    let pegarReto: () -> Void

    private func tarjeta<C: View>(_ activa: Bool, _ marca: String? = nil, tono: Color = .accentColor, _ accion: @escaping () -> Void, @ViewBuilder _ contenido: () -> C) -> some View {
        Button(action: accion) {
            contenido()
                .padding(9)
                .frame(maxWidth: .infinity)
                .background(activa ? Color.accentColor.opacity(0.22) : Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(activa ? Color.accentColor : .clear, lineWidth: 2))
                .overlay(alignment: .topTrailing) {
                    if let marca {
                        Text(marca).font(.caption2.bold()).padding(.horizontal, 6).padding(.vertical, 2)
                            .background(tono, in: Capsule()).foregroundStyle(.white).padding(5)
                    }
                }
                .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }

    @ViewBuilder private var conQue: some View {
        HStack(spacing: 12) {
            Text("Manejar con").font(.title2.bold())
            Picker("", selection: $s.control) { ForEach(Control.allCases, id: \.self) { Text($0.nombre).tag($0) } }
                .pickerStyle(.segmented).labelsHidden().fixedSize().disabled(s.jugadores > 2)
            if s.jugadores > 2 { Text("Con 3 o 4, cada uno con su teléfono. J1 y J2 también pueden usar el teclado.").font(.callout).foregroundStyle(.secondary) }
            if s.control == .teclado { Text("Teclado, tu teléfono, o las manos frente a la cámara.").font(.callout).foregroundStyle(.secondary) }
        }
        if s.control != .teclado {
            HStack(spacing: 14) {
                if s.control == .telefono { ForEach(Array(s.codigos.enumerated()), id: \.offset) { i, q in codigo(i, q) } }
                if s.control == .manos { VistaTimon(t: s.timon) }
                VStack(alignment: .leading, spacing: 6) {
                    Text(s.estado).font(.callout.bold()).fixedSize(horizontal: false, vertical: true)
                    if s.varios, s.control == .manos { Text("Maneja el jugador 2.").font(.callout).foregroundStyle(.secondary) }
                    if s.control == .manos {
                        Text("Agarra lo que quieras: el estuche de los AirPods, un plato, un cuaderno, o nada. La cámara solo mira mientras juegas; no guarda ni envía la imagen.")
                            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    if s.control == .telefono {
                        Text("El teléfono y el Mac van en el mismo Wi-Fi. Guarda la página en la pantalla de inicio y la próxima vez solo tocas el icono. Si el Wi-Fi de la oficina o el colegio no deja, usa la zona Wi-Fi del teléfono.")
                            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        Button("Cambiar los códigos") { s.renovarCodigos?() }.controlSize(.small).help("Los códigos y los iconos guardados de antes dejan de servir")
                    }
                }
                Spacer(minLength: 0)
            }.padding(12).background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
        }
    }

    /// El código de un jugador, con su color. Al conectarse queda un visto en vez del código.
    private func codigo(_ i: Int, _ q: NSImage?) -> some View {
        let color = Color(nsColor: color(Arte.deJugador[i])), listo = s.conectados.indices.contains(i) && s.conectados[i], lado = s.varios ? 112.0 : 132.0
        return VStack(spacing: 5) {
            ZStack {
                if let q { Image(nsImage: q).interpolation(.none).resizable().opacity(listo ? 0.12 : 1) }
                if listo { Image(systemName: "checkmark.circle.fill").font(.system(size: 50)).foregroundStyle(color) }
            }
            .frame(width: lado, height: lado).padding(7).background(.white, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(s.varios ? color : .clear, lineWidth: 3))
            if s.varios { Text("Jugador \(i + 1)").font(.caption.bold()).padding(.horizontal, 8).padding(.vertical, 2).background(color, in: Capsule()).foregroundStyle(.white) }
        }.accessibilityElement(children: .ignore).accessibilityLabel("Jugador \(i + 1): " + (listo ? "teléfono conectado" : "código para abrir el control en el teléfono"))
    }

    /// La marca lleva el color del jugador; si dos escogen el mismo carro, el del sistema.
    private func tono(_ id: String) -> Color {
        let quienes = (0..<s.jugadores).filter { s.carros[$0] == id }
        return quienes.count == 1 ? Color(nsColor: color(Arte.deJugador[quienes[0]])) : .accentColor
    }

    private func marca(_ id: String) -> String? {
        guard s.varios else { return nil }
        let quienes = (0..<s.jugadores).filter { s.carros[$0] == id }.map { "J\($0 + 1)" }
        return quienes.isEmpty ? nil : quienes.joined(separator: " ")
    }

    private func tiempo(_ t: Pista.Tipo) -> String {
        if t == .libre { return "sin reloj" }
        let mio = Taller.record(t, s.nivelDe(t), suman: s.sumanEn(t)).map { r in "mejor " + Cronometro.texto(r.tiempo) + (t == .reto ? "" : r.choques.map { " · " + Cronometro.contados($0) } ?? "") } ?? "sin tiempo"
        return t == .reto ? "a ganar " + Cronometro.texto(Taller.reto?.tiempo ?? 0) + " · " + mio : mio
    }

    /// Se comparte lo del carro escogido: el mismo tiempo que sale debajo de él.
    private var botonCompartir: some View {
        let mio = s.pista == .libre ? nil : Taller.record(s.pista, s.nivelDe(s.pista), suman: s.sumanEn(s.pista), de: s.elegido)
        return Button { compartir(s.pista) } label: { Label("Compartir mi tiempo" + (mio.map { ": " + Cronometro.texto($0.tiempo) } ?? ""), systemImage: "square.and.arrow.up") }
            .controlSize(.large).disabled(mio == nil)
            .help(mio == nil ? "Primero completa una vuelta con este carro en una pista" : "Manda tu tiempo y la pista, para que un amigo intente ganarte")
    }

    private func muestra(_ t: Pista.Tipo) -> some View {
        Group {
            let p = pistaDe(t, nil)
            if p.centro.isEmpty {
                Image(systemName: t == .mia ? "scribble.variable" : "macwindow").font(.system(size: 34)).foregroundStyle(.secondary)
            } else {
                Image(nsImage: NSImage(size: NSSize(width: p.ancho, height: p.alto), flipped: false) { _ in Arte.pista(p); return true })
                    .resizable().scaledToFit()
            }
        }.frame(height: 72).id("\(t.rawValue)-\(s.version)-\(t == .mia ? Taller.activa : "")")
    }

    private var opciones: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Escoge tu carro").font(.title2.bold())
                Button("Abrir el garaje (\(Carro.todos.count) carros)…") { s.verGaraje = true }
                Spacer()
                Text("Jugadores").foregroundStyle(.secondary)
                Picker("", selection: $s.jugadores) { ForEach(1..<5) { Text("\($0)").tag($0) } }.pickerStyle(.segmented).labelsHidden().fixedSize()
            }
            if s.varios {
                Picker("", selection: $s.eligiendo) {
                    ForEach(0..<s.jugadores, id: \.self) { i in Text("Jugador \(i + 1): " + s.garaje.nombre(Carro.con(id: s.carros[i]))).tag(i) }
                }.pickerStyle(.segmented).labelsHidden()
            }
            HStack(spacing: 9) {
                ForEach(s.garaje.fila(Array(s.carros.prefix(s.jugadores))), id: \.id) { c in
                    tarjeta(s.carros[s.eligiendo] == c.id, marca(c.id), tono: tono(c.id), { s.carros[s.eligiendo] = c.id }) {
                        VStack(spacing: 3) {
                            Image(nsImage: Arte.retrato(c)).resizable().scaledToFit().frame(height: 62)
                            Text(s.garaje.nombre(c)).font(.callout.bold()).lineLimit(1).minimumScaleFactor(0.7)
                            Text(c.estilo).font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
                            if s.pista != .libre {
                                Text(Taller.record(s.pista, s.nivelDe(s.pista), suman: s.sumanEn(s.pista), de: c).map { "mejor " + Cronometro.texto($0.tiempo) } ?? "sin tiempo")
                                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary).lineLimit(1)
                            }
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
            HStack {
                Text("Escoge dónde").font(.title2.bold())
                Button("Biblioteca de pistas (\(3 + PistaLista.todas.count + Taller.mias.count))…") { s.verPistas = true }
                Spacer()
                Text("Los choques").foregroundStyle(.secondary)
                Picker("", selection: Binding(get: { s.sumanEn(s.pista) }, set: { s.suman = $0 })) { Text("solo se cuentan").tag(false); Text("suman 1 s").tag(true) }
                    .pickerStyle(.segmented).labelsHidden().fixedSize().disabled(s.pista == .reto || s.pista == .libre)
                    .help("Golpear el muro, un cono, las llantas o una barrera. Cada forma guarda su mejor tiempo aparte")
            }
            HStack(spacing: 9) {
                ForEach(Pista.Tipo.allCases.filter { $0 != .reto || Taller.reto != nil }, id: \.self) { t in
                    tarjeta(s.pista == t, nil, { if t == .mia && Taller.activa.isEmpty { s.pistaNueva(); editar(t) } else { s.pista = t } }) {
                        VStack(spacing: 5) {
                            muestra(t)
                            Text(t == .mia ? Taller.nombre : t.nombre).font(.callout.bold()).lineLimit(1).minimumScaleFactor(0.7)
                            Text(tiempo(t)).font(.caption.monospacedDigit()).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
                        }
                    }
                }
            }
            HStack {
                Button(s.pista == .mia && Taller.lista == nil ? "Dibujar y poner conos…" : "Poner conos y bloqueos…") { editar(s.pista) }.disabled(s.pista == .reto)
                Button("Pegar reto", action: pegarReto).help("Copia el mensaje de tu amigo y toca aquí")
                Spacer()
            }
        }.padding(.horizontal, 22).padding(.top, 22)
    }

    var body: some View {
        VStack(spacing: 14) {
            // En una pantalla pequeña las opciones se deslizan y Arrancar queda siempre a la vista.
            Tope(alto: alto - 70) {
                ViewThatFits(in: .vertical) {
                    opciones
                    ScrollView { opciones }
                }
            }
            HStack {
                if s.aviso.isEmpty {
                    Text(s.varios ? "J1: flechas y Shift derecho · J2: WASD y Shift izquierdo" : "Flechas o WASD · Espacio: freno de mano").foregroundStyle(.secondary)
                } else { Text(s.aviso).foregroundStyle(.orange) }
                Spacer()
                botonCompartir
                Button("Arrancar", action: arrancar).buttonStyle(.borderedProminent).controlSize(.large).keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 22)
        }
        .padding(.bottom, 22)
        .frame(width: 860)
        .sheet(isPresented: $s.verGaraje) { TodosLosCarros(s: s) }
        .sheet(isPresented: $s.verPistas) { TodasLasPistas(s: s, alto: min(alto - 190, 560), pistaDe: pistaDe, editar: editar) }
    }
}

/// La biblioteca: las que dibujaste, el reto de un amigo y las que vienen con el juego.
struct TodasLasPistas: View {
    @ObservedObject var s: Seleccion
    let alto: CGFloat
    let pistaDe: (Pista.Tipo, String?) -> Pista
    let editar: (Pista.Tipo) -> Void
    @Estado private var bautizando: String?
    @Estado private var nombre = ""
    @Estado private var borrando: (id: String, nombre: String)?

    private func ver(_ t: Pista.Tipo, _ id: String?) -> some View {
        let p = pistaDe(t, id)
        return Image(nsImage: NSImage(size: NSSize(width: p.ancho, height: p.alto), flipped: false) { _ in Arte.pista(p); return true }).resizable().scaledToFit().frame(height: 84)
    }
    private func carta(_ t: Pista.Tipo, _ id: String?, _ titulo: String, _ escoger: @escaping () -> Void) -> some View {
        let activa = s.pista == t && (id == nil || Taller.activa == id)
        let mejor = Taller.record(t, s.nivelDe(t), suman: s.sumanEn(t), id).map { r in "mejor " + Cronometro.texto(r.tiempo) + (r.choques.map { " · " + Cronometro.contados($0) } ?? "") } ?? "sin tiempo"
        return Button { escoger(); s.verPistas = false } label: {
            VStack(spacing: 4) {
                ver(t, id)
                Text(titulo).font(.headline).lineLimit(1).minimumScaleFactor(0.7)
                Text(mejor).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }.frame(maxWidth: .infinity).padding(.top, 14).contentShape(Rectangle())
        }.buttonStyle(.plain).help("Correr en esta pista").padding(10)
            .background(activa ? Color.accentColor.opacity(0.22) : Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(activa ? Color.accentColor : .clear, lineWidth: 2))
    }
    private func boton(_ icono: String, _ que: String, _ accion: @escaping () -> Void) -> some View {
        Button(action: accion) { Image(systemName: icono).font(.system(size: 14)).foregroundStyle(.secondary).padding(9).contentShape(Rectangle()) }
            .buttonStyle(.plain).help(que).accessibilityLabel(que)
    }
    private func rejilla<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10, content: c)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Biblioteca de pistas").font(.title.bold())
                Text("Toca una para correr.").foregroundStyle(.secondary)
                Spacer()
                Button("Listo") { s.verPistas = false }.keyboardShortcut(.defaultAction)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Tus pistas").font(.title3.bold())
                    rejilla {
                        Button {
                            s.verPistas = false
                            s.pistaNueva()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { editar(.mia) }      // primero se cierra esta hoja
                        } label: {
                            VStack(spacing: 8) { Image(systemName: "scribble.variable").font(.system(size: 34)); Text("Dibujar una nueva").font(.headline) }
                                .frame(maxWidth: .infinity, minHeight: 156).contentShape(Rectangle())
                        }.buttonStyle(.plain).background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
                        ForEach(Taller.mias, id: \.id) { m in
                            carta(.mia, m.id, m.nombre) { s.correr(m.id) }
                                .overlay(alignment: .topLeading) { boton("pencil", "Cambiarle el nombre") { nombre = m.nombre; bautizando = m.id } }
                                .overlay(alignment: .topTrailing) { boton("trash", "Borrar \(m.nombre)") { borrando = (m.id, m.nombre) } }
                        }
                        if Taller.reto != nil {
                            carta(.reto, nil, Pista.Tipo.reto.nombre) { s.pista = .reto }
                                .overlay(alignment: .topLeading) { boton("square.and.arrow.down", "Guardarla en tus pistas") { Taller.quedarseConElReto(); s.correr(Taller.activa) } }
                                .overlay(alignment: .topTrailing) { boton("trash", "Borrar el reto") { borrando = ("", "el reto de tu amigo") } }
                        }
                    }
                    Text("Listas para correr").font(.title3.bold())
                    rejilla {
                        ForEach([Pista.Tipo.ovalo, .ocho, .montana], id: \.self) { t in carta(t, nil, t.nombre) { s.pista = t } }
                        ForEach(PistaLista.todas, id: \.id) { l in carta(.mia, l.id, l.nombre) { s.correr(l.id) } }
                    }
                }.padding(.trailing, 8).id(s.version)
            }.frame(height: alto)
        }
        .padding(22)
        .frame(width: 820)
        .alert("Nombre de la pista", isPresented: Binding(get: { bautizando != nil }, set: { if !$0 { bautizando = nil } })) {
            TextField("Nombre", text: $nombre)
            Button("Guardar") { if let id = bautizando { Taller.bautizar(id, nombre); s.version += 1 } }
            Button("Cancelar", role: .cancel) {}
        }
        .alert("¿Borrar \(borrando?.nombre ?? "")?", isPresented: Binding(get: { borrando != nil }, set: { if !$0 { borrando = nil } })) {
            Button("Borrar", role: .destructive) { if let b = borrando { if b.id.isEmpty { s.borrarReto() } else { s.borrarPista(b.id) } } }
            Button("Cancelar", role: .cancel) {}
        } message: { Text("Se borran también sus conos y sus tiempos. No se puede deshacer.") }
    }
}

/// El garaje completo: escoger, marcar favoritos y ponerles nombre.
struct TodosLosCarros: View {
    @ObservedObject var s: Seleccion
    @Estado private var aviso = ""
    @Estado private var bautizando: String?
    @Estado private var nombre = ""

    private func carro(_ c: Carro) -> some View {
        let favorito = s.garaje.favoritos.contains(c.id), activo = s.carros[s.eligiendo] == c.id
        return VStack(spacing: 4) {
            Button { s.carros[s.eligiendo] = c.id; s.verGaraje = false } label: {
                VStack(spacing: 4) {
                    Image(nsImage: Arte.retrato(c)).resizable().scaledToFit().frame(height: 84)
                    Text(s.garaje.nombre(c)).font(.headline).lineLimit(1).minimumScaleFactor(0.7)
                    Text(c.estilo).font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
                }.frame(maxWidth: .infinity).contentShape(Rectangle())
            }.buttonStyle(.plain).help("Manejar este carro")
        }
        .padding(10)
        .background(activo ? Color.accentColor.opacity(0.22) : Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(activo ? Color.accentColor : .clear, lineWidth: 2))
        .overlay(alignment: .topTrailing) {
            Button { aviso = s.garaje.estrella(c.id) ? "" : "Ya tienes \(Garaje.cupo) favoritos. Quítale la estrella a uno para poner otro." } label: {
                Image(systemName: favorito ? "star.fill" : "star").font(.system(size: 16)).foregroundStyle(favorito ? .yellow : .secondary).padding(9).contentShape(Rectangle())
            }.buttonStyle(.plain).help(favorito ? "Quitar de favoritos" : "Poner en favoritos").accessibilityLabel(favorito ? "Quitar de favoritos" : "Poner en favoritos")
        }
        .overlay(alignment: .topLeading) {
            Button { nombre = s.garaje.nombre(c); bautizando = c.id } label: {
                Image(systemName: "pencil").font(.system(size: 14)).foregroundStyle(.secondary).padding(9).contentShape(Rectangle())
            }.buttonStyle(.plain).help("Cambiarle el nombre").accessibilityLabel("Cambiarle el nombre")
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Tu garaje").font(.title.bold())
                Text("Toca un carro para manejarlo. Los de estrella salen en la pantalla principal.").foregroundStyle(.secondary)
                Spacer()
                Button("Listo") { s.verGaraje = false }.keyboardShortcut(.defaultAction)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                ForEach(Carro.todos, id: \.id) { carro($0) }
            }
            Text(aviso.isEmpty ? " " : aviso).foregroundStyle(.orange)
        }
        .padding(22)
        .frame(width: 820)
        .alert("Nombre del carro", isPresented: Binding(get: { bautizando != nil }, set: { if !$0 { bautizando = nil } })) {
            TextField("Nombre", text: $nombre)
            Button("Guardar") { if let id = bautizando { s.garaje.bautizar(id, nombre) } }
            Button("Cancelar", role: .cancel) {}
        } message: { Text("Solo cambia en este Mac. Déjalo vacío para volver al original.") }
    }
}

extension Menu {
    /// Arma la ventana igual que la app y revisa que no se encoja ni se salga de la pantalla.
    static func seVeCompleto() -> Bool {
        [820.0, 560.0].allSatisfy { alto in
            let s = Seleccion(caja: UserDefaults(suiteName: "co.myzima.dockdrifter.revision")!)
            (s.jugadores, s.control) = (1, .teclado)
            let w = NSWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
            w.isReleasedWhenClosed = false
            w.contentViewController = NSHostingController(rootView: Menu(alto: alto, s: s, pistaDe: { t, _ in Pista(t, ancho: 1040, alto: 700) }, arrancar: {}, editar: { _ in }, compartir: { _ in }, pegarReto: {}))
            func mide(_ minimo: Double) -> Bool {
                // Se espera a que la ventana se acomode; en un Mac ocupado tarda más.
                var h = 0.0, bien = false
                for _ in 0..<20 where !bien {
                    RunLoop.main.run(until: Date().addingTimeInterval(0.25))
                    h = Double(w.contentView?.frame.height ?? 0)
                    bien = h >= min(minimo, alto - 10) && h <= alto
                }
                print(bien ? "ok" : "FALLA", "menú de \(s.jugadores) con \(s.control.nombre): \(Int(h)) de \(Int(alto))")
                return bien
            }
            let teclado = mide(480)
            (s.control, s.enlaces, s.conectados) = (.telefono, ["http://a/b"], [false])
            let telefono = mide(620)
            (s.jugadores, s.enlaces) = (4, (0..<4).map { "http://a/\($0)" })
            let cuatro = mide(680)
            return teclado && telefono && cuatro
        }
    }
}
