import AppKit

final class App: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var juego = Juego()
    private let vista = VistaPista(frame: NSRect(x: 0, y: 0, width: 690, height: 232))
    private let icono = VistaDock(frame: NSRect(x: 0, y: 0, width: 128, height: 128))
    private var ventana: NSWindow!
    private var reloj: Timer?
    private var teclas = Set<UInt16>()
    private var ultimo = 0.0
    private var cuadro = 0

    func applicationDidFinishLaunching(_ n: Notification) {
        crearMenu()
        ventana = NSWindow(contentRect: vista.frame, styleMask: [.titled, .closable, .miniaturizable],
                           backing: .buffered, defer: false)
        ventana.title = "DockRacer"
        ventana.contentView = vista
        ventana.level = .floating
        ventana.delegate = self
        ventana.isReleasedWhenClosed = false
        // Pegada justo encima del Dock (visibleFrame ya lo descuenta).
        if let area = NSScreen.main?.visibleFrame {
            ventana.setFrameOrigin(NSPoint(x: area.midX - ventana.frame.width / 2, y: area.minY + 4))
        }
        vista.alTeclear = { [weak self] tecla, abajo in self?.tecla(tecla, abajo) }
        NSApp.dockTile.contentView = icono
        ventana.makeKeyAndOrderFront(nil)
        ventana.makeFirstResponder(vista)
        NSApp.activate(ignoringOtherApps: true)
        refrescar()
        arrancar()
    }

    private func crearMenu() {
        let barra = NSMenu(), item = NSMenuItem(), menu = NSMenu()
        menu.addItem(withTitle: "Salir de DockRacer", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.submenu = menu
        barra.addItem(item)
        NSApp.mainMenu = barra
    }

    private func arrancar() {
        guard reloj == nil else { return }
        ultimo = ProcessInfo.processInfo.systemUptime
        let t = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in self?.paso() }
        RunLoop.main.add(t, forMode: .common)
        reloj = t
    }

    // Sin foco no hay teclado: el juego se pausa y no gasta batería.
    private func pausar() {
        reloj?.invalidate()
        reloj = nil
        teclas.removeAll()
    }

    func applicationDidBecomeActive(_ n: Notification) { arrancar() }
    func applicationDidResignActive(_ n: Notification) { pausar() }
    func applicationShouldTerminateAfterLastWindowClosed(_ app: NSApplication) -> Bool { true }

    func applicationShouldHandleReopen(_ app: NSApplication, hasVisibleWindows: Bool) -> Bool {
        ventana.makeKeyAndOrderFront(nil)
        return true
    }

    func applicationWillTerminate(_ n: Notification) {
        pausar()
        NSApp.dockTile.contentView = nil
        NSApp.dockTile.display()
    }

    private func tecla(_ codigo: UInt16, _ abajo: Bool) {
        if abajo {
            if codigo == 15 { juego.reiniciar() }       // R
            teclas.insert(codigo)
        } else {
            teclas.remove(codigo)
        }
    }

    private func hay(_ codigos: UInt16...) -> Bool { codigos.contains { teclas.contains($0) } }

    private func paso() {
        let ahora = ProcessInfo.processInfo.systemUptime
        let dt = min(ahora - ultimo, 1.0 / 20)      // un tirón del sistema no teletransporta el carro
        ultimo = ahora
        // Teclas físicas: A=0 S=1 D=2 W=13, flechas 123-126, espacio 49.
        juego.mando = Mando(giro: (hay(123, 0) ? 1 : 0) - (hay(124, 2) ? 1 : 0),
                            acelerar: hay(126, 13), frenar: hay(125, 1), frenoDeMano: hay(49))
        juego.avanzar(dt)
        refrescar()
    }

    private func refrescar() {
        vista.juego = juego
        vista.needsDisplay = true
        cuadro += 1
        if cuadro % 2 == 1 {        // el icono del Dock va a 30 cuadros por segundo
            icono.juego = juego
            NSApp.dockTile.display()
        }
    }
}

let app = NSApplication.shared
let delegado = App()
app.delegate = delegado
app.setActivationPolicy(.regular)
app.run()
