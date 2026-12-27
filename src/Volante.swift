import AVFoundation
import Vision

/// El volante de aire: la cámara mira las manos y la línea entre ellas es el timón. Sirve cualquier objeto, o ninguno.
/// Las imágenes se miran una por una en la memoria de este Mac: no se muestran, no se guardan y no salen.
final class Volante: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    private let cola = DispatchQueue(label: "volante")
    private var camara: AVCaptureSession?       // solo se toca en `cola`
    private var deCola = 0                      // el turno de esa cámara; solo se toca en `cola`
    private var avisos: [NSObjectProtocol] = []
    private static let paciencia = 0.45         // segundos sin ver las manos antes de soltar el carro
    private var turno = 0                       // cambia al prender y apagar: lo que llegue de un turno viejo no cuenta
    private var suave: Double?, cuando = 0.0, vio = false, lector = LectorDeManos()
    var alCambiar: ((String) -> Void)?
    var alGirar: ((Double?) -> Void)?

    /// Al soltar el volante, el carro deja de recibir órdenes.
    var mando: Mando? {
        guard let suave, ProcessInfo.processInfo.systemUptime - cuando < Volante.paciencia else { return nil }
        return Mando(volante: suave)
    }

    func prender() {
        apagar()
        let t = turno
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: abrir(t)
        case .notDetermined:
            alCambiar?("Acepta el permiso de la cámara. La imagen no se guarda ni sale de este Mac.")
            AVCaptureDevice.requestAccess(for: .video) { [weak self] si in
                DispatchQueue.main.async {
                    guard let self, t == self.turno else { return }
                    if si { self.abrir(t) } else { self.sinPermiso() }
                }
            }
        default: sinPermiso()
        }
    }

    func apagar() {
        turno += 1
        (suave, vio) = (nil, false)
        lector.soltar()
        alGirar?(nil)
        avisos.forEach(NotificationCenter.default.removeObserver)
        avisos = []
        cola.async { [self] in
            camara?.stopRunning()
            camara = nil
        }
    }

    private func sinPermiso() { alCambiar?("Falta el permiso: Ajustes del Sistema › Privacidad y seguridad › Cámara. Después escoge Volante otra vez.") }

    private func abrir(_ t: Int) {
        // La del Mac primero: así no se prende por sorpresa la del teléfono.
        let hay = AVCaptureDevice.DiscoverySession(deviceTypes: [.builtInWideAngleCamera, .external], mediaType: .video, position: .unspecified).devices.filter { !$0.isContinuityCamera }
        guard let aparato = hay.first(where: { $0.deviceType == .builtInWideAngleCamera }) ?? hay.first,
              let entrada = try? AVCaptureDeviceInput(device: aparato) else { alCambiar?("No encuentro una cámara en este Mac, o la está usando otra app."); return }
        let s = AVCaptureSession(), salida = AVCaptureVideoDataOutput()
        s.sessionPreset = .vga640x480
        guard s.canAddInput(entrada), s.canAddOutput(salida) else { alCambiar?("No pude prender la cámara."); return }
        s.addInput(entrada)
        s.addOutput(salida)
        salida.alwaysDiscardsLateVideoFrames = true
        if let c = salida.connection(with: .video), c.isVideoMirroringSupported {
            c.automaticallyAdjustsVideoMirroring = false
            c.isVideoMirrored = false
        }
        salida.setSampleBufferDelegate(self, queue: cola)
        alCambiar?("Muéstrale las dos manos a la cámara, como si agarraras un timón.")
        let deSesion = [AVCaptureSession.runtimeErrorNotification, AVCaptureSession.wasInterruptedNotification].map { ($0, s as AnyObject) }
        avisos = (deSesion + [(AVCaptureDevice.wasDisconnectedNotification, aparato)]).map { n, de in
            NotificationCenter.default.addObserver(forName: n, object: de, queue: .main) { [weak self] _ in self?.fallo(t) }
        }
        cola.async { [self] in
            guard DispatchQueue.main.sync(execute: { t == turno }) else { return }
            (camara, deCola) = (s, t)
            s.startRunning()
            if !s.isRunning { DispatchQueue.main.async { [weak self] in self?.fallo(t) } }
        }
    }

    private func fallo(_ t: Int) {
        guard t == turno else { return }
        apagar()
        alCambiar?("La cámara dejó de responder. Revisa que otra app no la esté usando. Luego escoge Teclado y otra vez Volante.")
    }

    func captureOutput(_ o: AVCaptureOutput, didOutput b: CMSampleBuffer, from c: AVCaptureConnection) {
        guard let i = CMSampleBufferGetImageBuffer(b) else { return }
        let v = Volante.mirar(VNImageRequestHandler(cvPixelBuffer: i), aspecto: Double(CVPixelBufferGetWidth(i)) / Double(CVPixelBufferGetHeight(i)))
        let t = deCola
        DispatchQueue.main.async { [weak self] in
            guard let self, t == turno else { return }      // la cámara se apagó mientras se miraba esta imagen
            llego(v.manos, v.munecas)
        }
    }

    private func llego(_ manos: [LectorDeManos.Mano], _ munecas: [(Double, Double)]) {
        let ya = ProcessInfo.processInfo.systemUptime
        guard let g = lector.leer(manos, munecas: munecas) else {
            if suave != nil, ya - cuando > Volante.paciencia { suave = nil; lector.soltar(); alGirar?(nil) }
            return
        }
        suave = suave.map { $0 + (g - $0) * 0.55 } ?? g      // le quita el temblor
        cuando = ya
        alGirar?(suave)
        if !vio { vio = true; alCambiar?("Te veo las manos. Gira para doblar, gira a fondo para derrapar y suelta para frenar.") }
    }

    /// Las manos y las muñecas que hay en una imagen. Las distancias van medidas en alturas de imagen.
    static func mirar(_ imagen: VNImageRequestHandler, aspecto: Double) -> (manos: [LectorDeManos.Mano], munecas: [(Double, Double)]) {
        let r = VNDetectHumanHandPoseRequest(), cuerpo = VNDetectHumanBodyPoseRequest()
        r.maximumHandCount = 2
        try? imagen.perform([r])
        let manos = (r.results ?? []).compactMap { m -> LectorDeManos.Mano? in
            guard let p = try? m.recognizedPoints(.all), let w = p[.wrist], w.confidence > 0.3 else { return nil }
            let n = [.indexMCP, .middleMCP, .ringMCP, .littleMCP].compactMap { p[$0] }.filter { $0.confidence > 0.3 }
            guard n.count >= 2 else { return nil }
            let nx = n.map { Double($0.location.x) }.reduce(0, +) / Double(n.count) * aspecto, ny = n.map { Double($0.location.y) }.reduce(0, +) / Double(n.count)
            let wx = Double(w.location.x) * aspecto, wy = Double(w.location.y)
            return .init(derecha: m.chirality == .unknown ? nil : m.chirality == .right, x: (nx + wx) / 2, y: (ny + wy) / 2, rumbo: atan2(ny - wy, nx - wx))
        }
        if manos.count == 2 { return (manos, []) }
        try? imagen.perform([cuerpo])
        let m = (cuerpo.results ?? []).max { $0.confidence < $1.confidence }
        let w = [VNHumanBodyPoseObservation.JointName.leftWrist, .rightWrist].compactMap { try? m?.recognizedPoint($0) }.filter { $0.confidence > 0.35 }
        return (manos, w.map { (Double($0.location.x) * aspecto, Double($0.location.y)) })
    }
}
