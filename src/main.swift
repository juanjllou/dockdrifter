import AppKit
import Combine
import SwiftUI

final class App: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let seleccion = Seleccion()
    private var menu: NSWindow!
    private var total: VentanaTotal?
    private var barra: NSWindow?
    private var escena: Escena?
    private var reloj: CADisplayLink?
    private var ultimo = 0.0
    private let icono = NSImageView(frame: NSRect(x: 0, y: 0, width: 128, height: 128))
    private var puerta: Timer?
    private var teclas = Set<UInt16>()
    private let telefono = Telefono(), volante = Volante()
    private var parqueando = false
    private var cambios: AnyCancellable?, fichas: [String: Ficha] = [:], turno = 0
    private var activada = 0.0              // cuándo volvió la app al frente
    private var mouseEnDock: Double?        // donde se hizo clic en el icono: de ahí sale el carro

    private var pantalla: NSScreen { NSScreen.screens.first ?? NSScreen.main! }

    // MARK: Arranque y menú

    func applicationDidFinishLaunching(_ n: Notification) {
        recordarIcono()
        crearBarraDeMenus()
        menu = NSWindow(contentRect: .zero, styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
        menu.title = "DockDrifter"
        menu.isReleasedWhenClosed = false
        menu.delegate = self
        menu.contentViewController = NSHostingController(rootView: Menu(alto: pantalla.visibleFrame.height - 30, s: seleccion, pistaDe: { [unowned self] in self.pista($0, $1) },
                                                                       arrancar: { [unowned self] in self.jugar() },
                                                                       editar: { [unowned self] in self.editar($0) },
                                                                       compartir: { [unowned self] in self.compartir($0) },
                                                                       pegarReto: { [unowned self] in self.pegarReto() }))
        menu.center()
        seleccion.alCambiarControl = { [unowned self] in self.usar($0) }
        telefono.alCambiar = { [unowned self] in (seleccion.enlaces, seleccion.conectados, seleccion.estado) = (telefono.enlaces, telefono.conectados, $0) }
        telefono.ficha = { [unowned self] in ficha($0) }
        telefono.jugadores(seleccion.jugadores)
        seleccion.alCambiarJugadores = { [unowned self] in telefono.jugadores(seleccion.jugadores) }
        seleccion.renovarCodigos = { [unowned self] in telefono.renovar() }
        // Los teléfonos muestran el carro y el nombre que se escogen aquí.
        cambios = seleccion.$carros.map { _ in () }.merge(with: seleccion.$garaje.map { _ in () }).receive(on: RunLoop.main).sink { [unowned self] in telefono.presentar() }
        if seleccion.control == .telefono { usar(.telefono) }
        volante.alCambiar = { [unowned self] in self.seleccion.estado = $0 }
        volante.alGirar = { [unowned self] in self.seleccion.timon.giro = $0 }
        jugar()
    }

    private func usar(_ c: Control) {
        telefono.apagar()
        volante.apagar()
        (seleccion.enlaces, seleccion.conectados, seleccion.estado) = ([], [], "")
        switch c {
        case .teclado: break
        case .telefono: telefono.prender()
        case .manos: volante.prender()
        }
    }

    private func ficha(_ i: Int) -> Ficha {
        let c = Carro.con(id: seleccion.carros[i]), llave = "\(i) \(c.id)"
        var f = fichas[llave] ?? Arte.ficha(c, nombre: "", color: Arte.deJugador[i])
        fichas[llave] = f
        f.nombre = seleccion.garaje.nombre(c)
        return f
    }

    /// Diez veces por segundo, cada teléfono recibe lo de su carro.
    private func contar(_ j: Juego) {
        turno += 1
        guard seleccion.control == .telefono, turno % 6 == 0 else { return }
        for (i, a) in j.autos.enumerated() {
            telefono.contar(i, velocidad: a.velocidad, derrapa: a.derrapando, vuelta: a.crono.corrido(a.tiempo).map { Cronometro.texto($0) + (a.crono.choques > 0 ? "  ✕\(a.crono.choques)" : "") } ?? "")
        }
    }

    private func crearBarraDeMenus() {
        let barra = NSMenu(), item = NSMenuItem(), m = NSMenu()
        m.addItem(withTitle: "Escoger carro y pista", action: #selector(mostrarMenu), keyEquivalent: "m")
        m.addItem(withTitle: "Salir de DockDrifter", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.submenu = m
        barra.addItem(item)
        NSApp.mainMenu = barra
    }

    @objc private func mostrarMenu() {
        let abierta = escena != nil
        cerrarTotal()
        seleccion.volverDelEditor()
        let c = seleccion.escogidos[0]
        if abierta { moverPuerta(segundos: 0.5, { Arte.garaje(c, puerta: 1 - $0) }) } else { ponerIcono(Arte.garaje(c, puerta: 0)) }
        NSApp.activate(ignoringOtherApps: true)
        menu.makeKeyAndOrderFront(nil)
    }

    private func ponerIcono(_ g: NSImage) {
        icono.image = g
        if NSApp.dockTile.contentView !== icono { NSApp.dockTile.contentView = icono }
        NSApp.dockTile.display()
    }

    /// Anima el garaje del Dock y llama `fin` al terminar. Una animación nueva reemplaza la anterior.
    private func moverPuerta(segundos: Double, _ cuadro: @escaping (Double) -> NSImage, fin: @escaping () -> Void = {}) {
        puerta?.invalidate()
        let inicio = ProcessInfo.processInfo.systemUptime
        let t = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] t in
            let x = min((ProcessInfo.processInfo.systemUptime - inicio) / segundos, 1)
            self?.ponerIcono(cuadro(x * x * (3 - 2 * x)))
            if x >= 1 { t.invalidate(); fin() }
        }
        RunLoop.main.add(t, forMode: .common)
        puerta = t
    }

    private func cerrarTotal() {
        reloj?.invalidate()
        reloj = nil
        parqueando = false
        escena = nil
        telefono.descansar()
        teclas.removeAll()
        barra?.orderOut(nil)
        barra = nil
        total?.orderOut(nil)
        total = nil
    }

    // MARK: Pantalla y Dock

    /// `id`: una de la biblioteca; sin él, la escogida.
    private func pista(_ t: Pista.Tipo, _ id: String? = nil) -> Pista {
        let f = pantalla.frame, v = pantalla.visibleFrame, r = t == .reto ? Taller.reto : nil
        let (trazo, guia, angosta) = t == .mia ? Taller.forma(id) : (r?.centro ?? [], [], r?.angosta ?? false)
        return Pista(t, ancho: f.width, alto: f.height, piso: v.minY - f.minY, techo: f.maxY - v.maxY, trazo: trazo, guia: guia, angosta: angosta)
    }

    private func recordarIcono() {
        let p = NSEvent.mouseLocation, f = pantalla.frame, v = pantalla.visibleFrame
        guard f.contains(p), !v.contains(p), p.y < v.maxY else { return }
        mouseEnDock = v.minY > f.minY ? p.x - f.minX : p.y - f.minY
    }

    /// De dónde sale el carro y hacia dónde mira, según el lado en que esté el Dock.
    private func salida() -> (Punto, Double) {
        let f = pantalla.frame, v = pantalla.visibleFrame
        if v.minX - f.minX > 5 { return (Punto(x: 25, y: mouseEnDock ?? f.height / 2), 0) }
        if f.maxX - v.maxX > 5 { return (Punto(x: f.width - 25, y: mouseEnDock ?? f.height / 2), .pi) }
        return (Punto(x: mouseEnDock ?? f.width / 2, y: 30), .pi / 2)
    }

    /// El puesto pintado en la pantalla, justo afuera del garaje.
    private func puesto() -> Punto {
        let (p, rumbo) = salida(), v = pantalla.visibleFrame, f = pantalla.frame
        if rumbo == 0 { return Punto(x: v.minX - f.minX + 62, y: p.y) }
        if rumbo == .pi { return Punto(x: v.maxX - f.minX - 62, y: p.y) }
        return Punto(x: p.x, y: max(v.minY - f.minY, 0) + 62)
    }

    /// Sobre el Dock los clics pasan de largo: así se puede tocar el garaje mientras se juega.
    private func mouseSobreElDock() -> Bool {
        let f = pantalla.frame, v = pantalla.visibleFrame, m = NSEvent.mouseLocation
        if v.minX - f.minX > 5 { return m.x < v.minX }
        if f.maxX - v.maxX > 5 { return m.x > v.maxX }
        return m.y < f.minY + (v.minY - f.minY > 5 ? v.minY - f.minY : 90)
    }

    /// El carro entra al garaje, se cierra la puerta y se escoge otro.
    private func parquear() {
        guard let e = escena, !parqueando else { return }
        if e.adentro { mostrarMenu(); return }
        parqueando = true
        reloj?.invalidate()
        reloj = nil
        e.guardar(en: salida().0) { [weak self, weak e] in
            guard let self, let e, self.escena === e else { return }
            self.mostrarMenu()
        }
    }

    // MARK: Jugar

    private func jugar() {
        cerrarTotal()
        menu.orderOut(nil)
        let p = pista(seleccion.pista), (desde, rumbo) = salida()
        let e = Escena(Juego(carros: seleccion.escogidos, pista: p, objetos: Taller.objetos(p.tipo, p.ancho, p.alto), salida: desde, rumbo: rumbo, nivel: seleccion.nivelDe(p.tipo), castigo: seleccion.sumanEn(p.tipo) ? 1 : 0), puesto: puesto(), rumbo: rumbo)
        e.alTeclear = { [weak self] in self?.tecla($0, $1) }
        let w = VentanaTotal(pantalla, vista: e, recibeMouse: true)
        escena = e
        total = w
        w.makeKeyAndOrderFront(nil)
        w.makeFirstResponder(e)
        NSApp.activate(ignoringOtherApps: true)
        e.modoJuego(true)
        entrar(e)
        ayuda(e)

        // Se abre la puerta, se prenden las luces y el carro sale del icono a la pantalla.
        e.adentro = true
        let c = seleccion.escogidos[0]
        moverPuerta(segundos: 0.75, { Arte.garaje(c, puerta: $0) }) { [weak self, weak e] in
            guard let self, let e, self.escena === e else { return }
            self.moverPuerta(segundos: 0.3, { Arte.garaje(c, puerta: 1, salio: $0) })
            e.adentro = false
            self.arrancarReloj()
        }
    }

    private func entrar(_ e: Escena) {
        let a = CABasicAnimation(keyPath: "opacity")
        a.fromValue = 0
        a.toValue = 1
        a.duration = 0.6
        e.layer?.add(a, forKey: "entrar")
    }

    private func ayuda(_ e: Escena) {
        let manejo: String
        switch seleccion.control {
        case .teclado: manejo = seleccion.varios ? "J1: flechas + Shift derecho   ·   J2: WASD + Shift izquierdo" : "Flechas o WASD: manejar   ·   Espacio: freno de mano"
        case .telefono: manejo = seleccion.varios ? "Cada uno con su teléfono   ·   J1: flechas   ·   J2: WASD" : "Maneja con tu teléfono"
        case .manos: manejo = seleccion.varios ? "J1: teclado   ·   J2: volante de aire" : "Gira las manos para doblar   ·   A fondo: derrapa   ·   Suelta: frena"
        }
        let v = NSHostingView(rootView: Text(manejo + "   ·   P: que maneje solo   ·   R: reiniciar   ·   " + (seleccion.pista == .libre ? "Parquea en la P (o Esc)" : "Esc") + ": cambiar de carro")
            .font(.system(size: 14, weight: .medium)).foregroundStyle(.white)
            .padding(.horizontal, 18).padding(.vertical, 10).background(.black.opacity(0.65), in: Capsule()).fixedSize())
        v.setFrameSize(v.fittingSize)
        v.setFrameOrigin(NSPoint(x: e.bounds.midX - v.frame.width / 2, y: e.bounds.maxY - 90))
        e.addSubview(v)
        DispatchQueue.main.asyncAfter(deadline: .now() + 7) {
            NSAnimationContext.runAnimationGroup({ $0.duration = 0.8; v.animator().alphaValue = 0 }, completionHandler: { v.removeFromSuperview() })
        }
    }

    private func arrancarReloj() {
        guard reloj == nil, !parqueando, let e = escena, !e.adentro else { return }
        ultimo = 0
        let r = e.displayLink(target: self, selector: #selector(cuadro(_:)))
        r.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        r.add(to: .main, forMode: .common)
        reloj = r
    }

    @objc private func cuadro(_ r: CADisplayLink) {
        let dt = ultimo == 0 ? 1.0 / 60 : min(r.timestamp - ultimo, 1.0 / 20)     // un tirón del sistema no teletransporta el carro
        ultimo = r.timestamp
        guard let e = escena else { return }
        e.paso(dt, mandos())
        contar(e.juego)
        if NSApp.isActive {
            total?.ignoresMouseEvents = mouseSobreElDock()
            if e.juego.parqueado(en: puesto()) { parquear() }
        }
    }

    // Teclas físicas: A=0 S=1 D=2 W=13, flechas 123-126, espacio 49, Shift 56/60.
    private func mandos() -> [Mando] {
        func hay(_ c: UInt16...) -> Bool { c.contains { teclas.contains($0) } }
        let flechas = Mando(giro: (hay(123) ? 1 : 0) - (hay(124) ? 1 : 0), acelerar: hay(126), frenar: hay(125), frenoDeMano: hay(60))
        let wasd = Mando(giro: (hay(0) ? 1 : 0) - (hay(2) ? 1 : 0), acelerar: hay(13), frenar: hay(1), frenoDeMano: hay(56))
        if seleccion.varios {
            let deTecla = [flechas, wasd]
            return (0..<seleccion.jugadores).map { i in
                let m = i < 2 ? deTecla[i] : Mando()
                let otro = seleccion.control == .telefono ? telefono.mando(i) : seleccion.control == .manos && i == 1 ? volante.mando : nil
                return otro.map(m.junto) ?? m
            }
        }
        let otro = (seleccion.control == .telefono ? telefono.mando(0) : seleccion.control == .manos ? volante.mando : nil) ?? Mando()
        let m = Mando(giro: min(max(flechas.giro + wasd.giro, -1), 1), acelerar: flechas.acelerar || wasd.acelerar,
                      frenar: flechas.frenar || wasd.frenar, frenoDeMano: hay(49, 56, 60))
        // Con solo teclado no se usa `junto`: ahí gas y freno a la vez siguen contando los dos, como siempre.
        return [seleccion.control == .teclado ? m : m.junto(otro)]
    }

    private func tecla(_ codigo: UInt16, _ abajo: Bool) {
        guard abajo else { teclas.remove(codigo); return }
        teclas.insert(codigo)
        switch codigo {
        case 53: parquear()                     // Esc
        case 15: escena?.reiniciar()     // R
        case 35: escena?.alternarPiloto()       // P
        default: break
        }
    }

    // MARK: Retos

    /// Abre el menú de compartir del Mac con la imagen y el código. Nada se envía hasta que la persona escoge a quién.
    private func compartir(_ t: Pista.Tipo) {
        let nivel = seleccion.nivelDe(t), suman = seleccion.sumanEn(t)
        guard let r = Taller.record(t, nivel, suman: suman, de: seleccion.elegido), let vista = menu.contentView else { return }
        let p = pista(t), c = Carro.con(id: r.carro)
        let objetos = Taller.objetos(t, 1, 1)
        let reto = Reto(centro: p.centro.map { Punto(x: $0.x / p.ancho, y: $0.y / p.alto) }, angosta: p.angosta,
                        objetos: objetos, tiempo: r.tiempo, carro: c.id, nivel: nivel, choques: r.choques ?? 0, suman: suman)
        let golpes = r.choques.map { ", " + Cronometro.contados($0) } ?? ""
        let f = FileManager.default.temporaryDirectory.appendingPathComponent("DockDrifter-reto.png")
        try? NSBitmapImageRep(cgImage: Arte.postal(p, c, r.tiempo, nivel, golpes)).representation(using: .png, properties: [:])?.write(to: f)
        let donde = t == .mia ? Taller.nombre : t.nombre
        let texto = "Hice \(Cronometro.texto(r.tiempo)) s con \(c.nombre) en DockDrifter, pista «\(donde)», nivel \(nivel.nombre)\(golpes). ¿Me ganas? Copia este mensaje y toca «Pegar reto»:\n\(reto.codigo)"
        // Encima del botón, que está abajo a la derecha.
        let y = vista.isFlipped ? vista.bounds.height - 58 : 58
        NSSharingServicePicker(items: [texto, f]).show(relativeTo: NSRect(x: vista.bounds.width - 220, y: y, width: 1, height: 1), of: vista, preferredEdge: vista.isFlipped ? .minY : .maxY)
    }

    private func pegarReto() {
        guard let r = NSPasteboard.general.string(forType: .string).flatMap({ Reto(mensaje: $0) }) else {
            seleccion.aviso = Reto.esViejo(NSPasteboard.general.string(forType: .string) ?? "") ? "Ese reto es de una versión anterior. Pídele a tu amigo que actualice DockDrifter y lo mande otra vez."
                : "No hay un reto copiado. Copia el mensaje completo de tu amigo."
            return
        }
        Taller.reto = r
        Taller.guardar(r.objetos, .reto, 1, 1)
        Taller.olvidarRecord(.reto)
        seleccion.pista = .reto
        seleccion.version += 1
        seleccion.aviso = "¡Reto listo! Tienes que bajar de \(Cronometro.texto(r.tiempo)) s en \(r.nivel.nombre)." + (r.suman ? " Cada choque suma 1 s." : "")
    }

    // MARK: Editor

    private func editar(_ t: Pista.Tipo) {
        cerrarTotal()
        menu.orderOut(nil)
        let ed = Editor(tipo: t, tamano: pantalla.frame.size) { [unowned self] in self.pista(t) }
        ed.alSalir = { [weak self] in self?.mostrarMenu() }
        let w = VentanaTotal(pantalla, vista: ed, recibeMouse: true)
        total = w
        w.makeKeyAndOrderFront(nil)
        w.makeFirstResponder(ed)
        let v = NSHostingView(rootView: BarraEditor(estado: ed.estado, dibuja: t == .mia && Taller.lista == nil, limpiar: { [weak ed] in ed?.limpiar() },
                                                    listo: { [weak self] in self?.mostrarMenu() }))
        let tam = v.fittingSize, area = pantalla.visibleFrame
        let b = NSPanel(contentRect: NSRect(x: area.midX - tam.width / 2, y: area.maxY - tam.height - 12, width: tam.width, height: tam.height),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        b.isOpaque = false
        b.backgroundColor = .clear
        b.isReleasedWhenClosed = false
        b.level = NSWindow.Level(rawValue: w.level.rawValue + 1)
        b.isMovableByWindowBackground = true
        b.contentView = v
        b.orderFront(nil)
        barra = b
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: Foco y cierre

    func applicationDidBecomeActive(_ n: Notification) {
        activada = ProcessInfo.processInfo.systemUptime
        if seleccion.control == .manos { volante.prender() }
        total?.makeKey()
        escena?.alphaValue = 1
        escena?.modoJuego(true)
        arrancarReloj()
    }

    /// Si maneja solo, sigue dando vueltas mientras trabajas; si lo manejabas tú, se pausa.
    func applicationDidResignActive(_ n: Notification) {
        teclas.removeAll()
        volante.apagar()        // la cámara solo mira mientras el juego está al frente
        guard let e = escena else { return }
        e.modoJuego(false)
        if e.juego.autos.allSatisfy(\.piloto) { return }
        reloj?.invalidate()
        reloj = nil
        telefono.descansar()
        e.alphaValue = 0.45
    }

    func applicationShouldHandleReopen(_ app: NSApplication, hasVisibleWindows: Bool) -> Bool {
        recordarIcono()
        // Clic en el garaje: si está cerrado se abre y a manejar; si estás manejando, el carro se guarda.
        if total == nil { jugar() } else if escena != nil, ProcessInfo.processInfo.systemUptime - activada > 0.6 { parquear() }
        return false
    }

    func windowShouldClose(_ w: NSWindow) -> Bool {
        NSApp.terminate(nil)
        return false
    }

    func applicationWillTerminate(_ n: Notification) {
        telefono.apagar()
        volante.apagar()
        cerrarTotal()
        NSApp.dockTile.contentView = nil
        NSApp.dockTile.display()
    }
}

// Mide la ventana real del menú, como la ve la gente: 0 si está completa con todas las opciones y en una pantalla pequeña.
if CommandLine.arguments.contains("--revisar-menu") {
    NSApplication.shared.setActivationPolicy(.prohibited)
    exit(Menu.seVeCompleto() ? 0 : 1)
}

if let i = CommandLine.arguments.firstIndex(of: "--icono"), CommandLine.arguments.count > i + 1 {
    Arte.escribirIcono(en: CommandLine.arguments[i + 1])
    exit(0)
}

// Una foto de cada carro, para ver cómo quedó uno nuevo sin abrir el juego.
if let i = CommandLine.arguments.firstIndex(of: "--retratos"), CommandLine.arguments.count > i + 1 {
    Arte.escribirRetratos(en: CommandLine.arguments[i + 1])
    exit(0)
}

let app = NSApplication.shared
let delegado = App()
app.delegate = delegado
app.setActivationPolicy(.regular)
app.run()
