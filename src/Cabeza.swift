import CoreMotion

/// Los AirPods dicen cuánto se inclina la cabeza. macOS pide permiso la primera vez; el dato no sale del Mac ni se guarda.
final class Cabeza {
    private let sensor = CMHeadphoneMotionManager()
    private var centro: Double?
    private var ahora = 0.0, cuando = 0.0
    var alCambiar: ((String) -> Void)?

    /// Solo cuenta si el dato es reciente: al quitarse los AirPods el carro deja de recibir órdenes.
    var mando: Mando? {
        guard let centro, ProcessInfo.processInfo.systemUptime - cuando < 0.5 else { return nil }
        return Mando(cabeza: ahora - centro)
    }

    func prender() {
        guard sensor.isDeviceMotionAvailable else { alCambiar?("Este Mac no puede leer los AirPods."); return }
        if sinPermiso() { return }
        alCambiar?("Ponte los AirPods (Pro, Max o de 3.ª generación en adelante) y conéctalos a este Mac.")
        sensor.startDeviceMotionUpdates(to: .main) { [weak self] m, error in
            guard let self else { return }
            guard let g = m?.gravity else {
                if !sinPermiso(), error != nil { alCambiar?("No llegan datos de los AirPods. Vuelve a conectarlos a este Mac y escoge AirPods otra vez.") }
                return
            }
            ahora = atan2(g.x, (g.y * g.y + g.z * g.z).squareRoot())
            cuando = ProcessInfo.processInfo.systemUptime
            if centro == nil { centro = ahora; alCambiar?("Listo. Inclina la cabeza hacia un lado para girar; el carro acelera solo. R: volver a centrar.") }
        }
    }
    private func sinPermiso() -> Bool {
        let p = CMHeadphoneMotionManager.authorizationStatus()
        guard p == .denied || p == .restricted else { return false }
        alCambiar?("Falta el permiso: Ajustes del Sistema › Privacidad y seguridad › Movimiento y actividad física.")
        return true
    }
    func apagar() { sensor.stopDeviceMotionUpdates(); centro = nil }
    /// La posición de ahora pasa a ser "derecho".
    func centrar() { if centro != nil { centro = ahora } }
}
