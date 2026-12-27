import Foundation

// Lógica del juego, sin dibujo. Las unidades son puntos de pantalla: el mundo ES el escritorio.
// El control (teclado, piloto automático o la cabeza en v3) solo llena `Mando`.

struct Mando: Equatable {
    var giro: Double = 0        // +1 izquierda, -1 derecha (admite valores intermedios)
    var acelerar = false
    var frenar = false
    var frenoDeMano = false
}

/// Cuánta ayuda da el carro.
enum Nivel: Int, CaseIterable {
    case facil, medio, pro
    var nombre: String { ["Fácil", "Medio", "Pro"][rawValue] }
    var explicacion: String {
        switch self {
        case .facil: return "Gira y derrapa solo. Nunca hace trompo."
        case .medio: return "Toca el freno o el freno de mano en la curva para soltar la cola; con gas la sostienes."
        case .pro: return "Frena antes de la curva, suelta la cola, dale gas y contravolantea. Si te pasas, trompo."
        }
    }
}

struct Punto: Equatable {
    var x, y: Double
    func distancia(_ o: Punto) -> Double { ((x - o.x) * (x - o.x) + (y - o.y) * (y - o.y)).squareRoot() }
}

/// Cada carro se siente distinto: potencia, velocidad máxima y cuánto agarra de lado.
struct Carro {
    let id: String
    let nombre: String
    let estilo: String
    let potencia: Double
    let maxima: Double
    let agarre: Double          // normal; más alto = más pegado al piso
    let agarreDerrape: Double   // derrapando; más bajo = se va más de cola

    static let todos = [
        Carro(id: "rayo", nombre: "Horizonte R", estilo: "Equilibrado", potencia: 470, maxima: 560, agarre: 7.5, agarreDerrape: 2.2),
        Carro(id: "panda", nombre: "Tofu Ocho-Seis", estilo: "Liviano, puro derrape", potencia: 390, maxima: 480, agarre: 5.5, agarreDerrape: 1.6),
        Carro(id: "turbo", nombre: "Sopra Turbo", estilo: "El más rápido en recta", potencia: 540, maxima: 660, agarre: 6.8, agarreDerrape: 2.0),
        Carro(id: "muscle", nombre: "Camarón V8", estilo: "Fuerte y coleador", potencia: 560, maxima: 590, agarre: 5.0, agarreDerrape: 1.7),
        Carro(id: "super", nombre: "Toro Lambrusco", estilo: "Pegado al piso", potencia: 520, maxima: 630, agarre: 9.5, agarreDerrape: 2.9),
        Carro(id: "formula", nombre: "Ferroni Uno", estilo: "Rápido, pegado al piso", potencia: 560, maxima: 660, agarre: 9.5, agarreDerrape: 2.9),
        Carro(id: "gt", nombre: "Porchetta 9-Once", estilo: "De pista, alerón gigante", potencia: 540, maxima: 640, agarre: 9.0, agarreDerrape: 2.6),
        Carro(id: "cupe", nombre: "Bávaro Cuatro", estilo: "Fino y potente", potencia: 520, maxima: 620, agarre: 7.8, agarreDerrape: 2.1),
        Carro(id: "potro", nombre: "Mesteño GT", estilo: "Puro motor", potencia: 560, maxima: 610, agarre: 5.6, agarreDerrape: 1.8),
        Carro(id: "camioneta", nombre: "Fuerte Centella", estilo: "Callejera, cola liviana", potencia: 530, maxima: 580, agarre: 5.2, agarreDerrape: 1.7),
        Carro(id: "copa", nombre: "Relámpago Siete", estilo: "De carreras, número 7", potencia: 550, maxima: 650, agarre: 7.2, agarreDerrape: 2.0),
        Carro(id: "helados", nombre: "El Heladero", estilo: "Se va de cola", potencia: 450, maxima: 500, agarre: 5.0, agarreDerrape: 1.6),
    ]
    static func con(id: String?) -> Carro { todos.first { $0.id == id } ?? todos[0] }
}

/// Una pista es la línea del centro, cerrada, más un ancho. Sin línea = todo el escritorio.
struct Pista {
    enum Tipo: String, CaseIterable {
        case libre, ovalo, ocho, montana, mia, reto
        var nombre: String {
            switch self {
            case .libre: return "Escritorio libre"
            case .ovalo: return "Óvalo rojo"
            case .ocho: return "El ocho"
            case .montana: return "Montaña"
            case .mia: return "Tu pista"
            case .reto: return "Reto de un amigo"
            }
        }
    }

    let tipo: Tipo
    let ancho, alto: Double
    let centro: [Punto]
    let medioAncho: Double
    let angosta: Bool
    /// Franja roja y blanca de la orilla; detrás va el muro.
    var borde: Double { max(2, medioAncho * 0.18) }
    /// En las pistas todo es más pequeño que en el escritorio: caben más carros y sobra calle para derrapar.
    var talla: Double { centro.isEmpty ? 1 : 0.6 }

    /// `piso` y `techo`: franjas del Dock y de la barra de menús que la pista no pisa.
    /// `trazo`: solo para `.mia` y `.reto`, los puntos dibujados, de 0 a 1. `guia`: en su lugar, los de una pista que viene con el juego.
    init(_ tipo: Tipo, ancho: Double, alto: Double, piso: Double = 0, techo: Double = 0, trazo: [Punto] = [], guia: [(Double, Double)] = [], angosta: Bool = false) {
        self.tipo = tipo
        self.ancho = ancho
        self.alto = alto
        let util = alto - piso - techo
        let medio = min(ancho, util) * (angosta || tipo == .montana ? 0.075 : 0.095)
        self.angosta = angosta || tipo == .montana
        medioAncho = medio
        let orilla = medio + min(ancho, util) * 0.03
        let rx = ancho / 2 - orilla, ry = util / 2 - orilla
        let cx = ancho / 2, cy = piso + util / 2

        switch tipo {
        case .libre:
            centro = []
        case .mia, .reto:
            centro = guia.isEmpty ? trazo.map { Punto(x: $0.x * ancho, y: $0.y * alto) } : Pista.encajar(guia, orilla, piso, rx, ry)
        case .ovalo:
            centro = (0..<160).map { i in
                let t = Double(i) / 160 * 2 * .pi
                // Superelipse: rectas largas y curvas redondas.
                func f(_ v: Double) -> Double { (v < 0 ? -1 : 1) * pow(abs(v), 0.62) }
                return Punto(x: cx + rx * f(cos(t)), y: cy + ry * f(sin(t)))
            }
        case .ocho:
            centro = (0..<200).map { i in
                let t = Double(i) / 200 * 2 * .pi
                return Punto(x: cx + rx * cos(t), y: cy + ry * sin(2 * t))
            }
        case .montana:
            let guia: [(Double, Double)] = [(0.0, 0.5), (0.05, 0.92), (0.22, 0.98), (0.34, 0.66), (0.5, 0.48), (0.65, 0.68),
                                            (0.78, 0.98), (0.95, 0.92), (1.0, 0.5), (0.93, 0.06), (0.7, 0.0), (0.5, 0.05), (0.3, 0.0), (0.07, 0.06)]
            centro = Pista.encajar(guia, orilla, piso, rx, ry)
        }
    }
    private static func encajar(_ guia: [(Double, Double)], _ orilla: Double, _ piso: Double, _ rx: Double, _ ry: Double) -> [Punto] {
        suavizar(guia.map { Punto(x: orilla + $0.0 * 2 * rx, y: piso + orilla + $0.1 * 2 * ry) })
    }

    /// Catmull-Rom cerrado: une los puntos guía con curvas.
    static func suavizar(_ p: [Punto], pasos: Int = 14) -> [Punto] {
        let n = p.count
        return (0..<n).flatMap { i -> [Punto] in
            let a = p[(i + n - 1) % n], b = p[i], c = p[(i + 1) % n], d = p[(i + 2) % n]
            return (0..<pasos).map { k in
                let t = Double(k) / Double(pasos), t2 = t * t, t3 = t2 * t
                func eje(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double {
                    0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (3 * b - a - 3 * c + d) * t3)
                }
                return Punto(x: eje(a.x, b.x, c.x, d.x), y: eje(a.y, b.y, c.y, d.y))
            }
        }
    }

    /// Convierte un trazo a mano (puntos de pantalla) en una vuelta cerrada, pareja y sin temblor. nil = muy corto.
    static func desdeTrazo(_ crudo: [Punto]) -> [Punto]? {
        guard crudo.count > 3 else { return nil }
        let vuelta = crudo + [crudo[0]]
        let largo = zip(vuelta, vuelta.dropFirst()).reduce(0) { $0 + $1.0.distancia($1.1) }
        guard largo > 500 else { return nil }
        let n = max(24, Int(largo / 18))
        var p: [Punto] = [], recorrido = 0.0, i = 0
        for k in 0..<n {
            let donde = largo * Double(k) / Double(n)
            while i < vuelta.count - 2 && recorrido + vuelta[i].distancia(vuelta[i + 1]) < donde {
                recorrido += vuelta[i].distancia(vuelta[i + 1])
                i += 1
            }
            let tramo = max(vuelta[i].distancia(vuelta[i + 1]), 0.001), t = min((donde - recorrido) / tramo, 1)
            p.append(Punto(x: vuelta[i].x + (vuelta[i + 1].x - vuelta[i].x) * t, y: vuelta[i].y + (vuelta[i + 1].y - vuelta[i].y) * t))
        }
        for _ in 0..<5 {
            p = p.indices.map { i in
                let a = p[(i + n - 1) % n], b = p[i], c = p[(i + 1) % n]
                return Punto(x: (a.x + 2 * b.x + c.x) / 4, y: (a.y + 2 * b.y + c.y) / 4)
            }
        }
        return p
    }

    /// El sitio con menos calle debajo para poner un letrero de ese tamaño.
    func claro(_ w: Double, _ h: Double) -> Punto {
        var mejor = (Punto(x: ancho / 2, y: alto / 2), -Double.infinity)
        for fila in 0...10 { for col in 0...12 {
            let p = Punto(x: w / 2 + 20 + (ancho - w - 40) * Double(col) / 12, y: h / 2 + 110 + (alto - h - 170) * Double(fila) / 10)
            var libre = Double.infinity
            for u in [-0.5, -0.25, 0, 0.25, 0.5] { for v in [-0.5, 0, 0.5] { libre = min(libre, cercano(Punto(x: p.x + w * u, y: p.y + h * v)).distancia) } }
            libre = min(libre, medioAncho + borde * 2 + 30) - p.distancia(Punto(x: ancho / 2, y: alto / 2)) * 0.001      // si varios sirven, el más centrado
            if libre > mejor.1 { mejor = (p, libre) }
        } }
        return mejor.0
    }
    /// Hacia dónde va la pista en ese punto de la línea central.
    func sentido(_ i: Int) -> Double {
        let n = centro.count, a = centro[(i + n - 1) % n], b = centro[(i + 1) % n]
        return atan2(b.y - a.y, b.x - a.x)
    }
    /// Índice que queda a `metros` de `i` por la línea central, hacia adelante o hacia atrás.
    func seguir(_ i: Int, _ metros: Double) -> Int {
        let n = centro.count, paso = metros < 0 ? n - 1 : 1
        var k = i, falta = abs(metros)
        for _ in 0..<n where falta > 0 { let s = (k + paso) % n; falta -= centro[k].distancia(centro[s]); k = s }
        return k
    }

    /// Punto de la línea central más cercano y a qué distancia está. Con `cerca`, solo mira los tramos junto a ese.
    func cercano(_ p: Punto, cerca: Int? = nil) -> (punto: Punto, distancia: Double, indice: Int) {
        var mejor = (punto: p, distancia: Double.infinity, indice: 0)
        let n = centro.count
        for i in cerca.map({ c in (0..<min(25, n)).map { (c + n - 12 + $0) % n } }) ?? Array(centro.indices) {
            let a = centro[i], b = centro[(i + 1) % centro.count]
            let dx = b.x - a.x, dy = b.y - a.y
            let largo = dx * dx + dy * dy
            let t = largo == 0 ? 0 : min(max(((p.x - a.x) * dx + (p.y - a.y) * dy) / largo, 0), 1)
            let q = Punto(x: a.x + dx * t, y: a.y + dy * t)
            let d = p.distancia(q)
            if d < mejor.distancia { mejor = (q, d, i) }
        }
        return mejor
    }
}

struct Humo { var x, y, edad: Double }

/// Lo que el jugador pone sobre la pantalla. Los conos vuelan; llantas y barreras frenan; el turbo empuja.
struct Objeto: Equatable {
    enum Tipo: String, CaseIterable { case cono, llantas, barrera, turbo }
    let tipo: Tipo
    var x, y: Double
    var rumbo = 0.0
    var vx = 0.0, vy = 0.0, vueltas = 0.0
    var tumbado = false

    static let medioLargo = 42.0        // de la barrera
    var radio: Double {
        switch tipo {
        case .cono: return 11
        case .llantas: return 27
        case .barrera: return 9
        case .turbo: return 34
        }
    }
    /// Punto del objeto más cercano a `p` (la barrera es una línea; lo demás, un punto).
    func cercano(_ p: Punto, talla: Double = 1) -> Punto {
        guard tipo == .barrera else { return Punto(x: x, y: y) }
        let t = min(max((p.x - x) * cos(rumbo) + (p.y - y) * sin(rumbo), -Objeto.medioLargo * talla), Objeto.medioLargo * talla)
        return Punto(x: x + cos(rumbo) * t, y: y + sin(rumbo) * t)
    }
}

/// Un carro en movimiento.
struct Auto {
    static let vidaDelHumo = 0.9
    static let duracionSalida = 0.8
    static let radio = 27.0
    static let anguloMaximo = 0.85      // tope del derrape: el carro nunca hace trompo

    let carro: Carro
    let nivel: Nivel
    let talla: Double                   // 1 en el escritorio, menos en las pistas; la velocidad se mide igual en las dos
    private let desde: Punto, desdeRumbo: Double, parrilla: (punto: Punto, rumbo: Double)?
    var mando = Mando()
    var piloto = true                   // maneja solo hasta que alguien toque una tecla
    private(set) var mandoActual = Mando()
    fileprivate(set) var x, y: Double
    fileprivate(set) var vx, vy: Double
    private(set) var rumbo: Double
    private(set) var tiempo = 0.0
    private(set) var ruedas: (Punto, Punto)?    // llantas traseras, solo si derrapa
    private(set) var humo: [Humo] = []
    private var apoyo = 1.0             // cuánto más agarra el piso
    private var lugar: Int?             // tramo de la pista por donde va
    private(set) var crono = Cronometro()
    private var golpeado = -9.0          // cuándo fue el último golpe
    private(set) var cola = false       // Medio y Pro: la cola va suelta
    private(set) var trompo = false     // Pro: perdió el carro
    private var vira = 0.0, volante = 0.0
    private var esperaHumo = 0.0, quieto = 0.0, reversa = 0.0

    var velocidad: Double { (vx * vx + vy * vy).squareRoot() }
    var derrapando: Bool { ruedas != nil }
    var saliendo: Bool { tiempo < Auto.duracionSalida }
    var punto: Punto { Punto(x: x, y: y) }
    /// Sale chiquito del Dock y crece hasta su tamaño.
    var escala: Double {
        let t = min(tiempo / Auto.duracionSalida, 1)
        return (0.3 + 0.7 * t * t * (3 - 2 * t)) * talla
    }

    /// `parrilla`: en una pista, el sitio donde cae al salir del Dock, ya mirando hacia adelante.
    init(carro: Carro, salida: Punto, rumbo: Double, nivel: Nivel = .facil, talla: Double = 1, castigo: Double = 0, parrilla: (punto: Punto, rumbo: Double)? = nil) {
        crono.castigo = castigo
        self.carro = carro
        self.talla = talla
        self.parrilla = parrilla
        desde = salida
        desdeRumbo = rumbo
        self.nivel = nivel
        x = salida.x
        y = salida.y
        self.rumbo = rumbo
        vx = cos(rumbo) * 230
        vy = sin(rumbo) * 230
    }

    fileprivate mutating func paso(_ dt: Double, _ pista: Pista) {
        tiempo += dt
        if let p = parrilla, saliendo {
            let t = tiempo / Auto.duracionSalida, s = t * t * (3 - 2 * t), d = p.rumbo - desdeRumbo
            x = desde.x + (p.punto.x - desde.x) * s
            y = desde.y + (p.punto.y - desde.y) * s
            rumbo = desdeRumbo + atan2(sin(d), cos(d)) * s
            vx = cos(p.rumbo) * 160
            vy = sin(p.rumbo) * 160
            mandoActual = Mando(acelerar: true)
            return
        }
        mandoActual = saliendo ? Mando(acelerar: true) : piloto ? pilotear(dt, pista) : mando
        let m = mandoActual
        var giro = min(max(m.giro, -1), 1)
        giro = guiar(giro, pista)
        // En Fácil la pista agarra más; la cola se suelta con el freno de mano.
        apoyo = conRiel(pista) && !m.frenoDeMano ? 2.2 : 1

        // El piloto automático y la salida del Dock siempre van con la física fácil.
        let conAyuda = nivel == .facil || piloto || saliendo
        if conAyuda { cola = false; trompo = false; vira = 0; volante = 0; manejarFacil(m, giro, dt) } else { manejarSerio(m, giro, dt) }
        x += vx * dt * talla
        y += vy * dt * talla
        darLaVuelta(pista)
        if piloto || saliendo { crono.soltar() } else { crono.seguir(punto, tiempo, pista) }   // solo cuentan las vueltas de una persona
        let lado = abs(-vx * sin(rumbo) + vy * cos(rumbo))
        dejarRastro(dt, derrapa: lado > 70 && velocidad > 110 && (conAyuda || cola || trompo))
    }

    private mutating func manejarFacil(_ m: Mando, _ giro: Double, _ dt: Double) {
        let antes = vx * cos(rumbo) + vy * sin(rumbo)
        // El carro solo gira si rueda; en reversa el giro se invierte.
        rumbo += giro * (m.frenoDeMano ? 3.0 : 2.6) * min(max(antes / 150, -1), 1) * dt

        // Derrape fácil: la nariz nunca se abre más de `anguloMaximo` respecto a hacia dónde va el carro.
        if velocidad > 90 && antes > 0 {
            let camino = atan2(vy, vx)
            let abierto = atan2(sin(rumbo - camino), cos(rumbo - camino))
            if abs(abierto) > Auto.anguloMaximo { rumbo = camino + (abierto < 0 ? -1 : 1) * Auto.anguloMaximo }
        }

        // La velocidad se separa en "hacia adelante" y "de lado". Lo de lado es el derrape.
        let fx = cos(rumbo), fy = sin(rumbo)
        var adelante = vx * fx + vy * fy
        var lado = -vx * fy + vy * fx
        if m.acelerar { adelante += carro.potencia * dt }
        if m.frenar { adelante -= 700 * dt }
        adelante *= exp(-(m.frenoDeMano ? 0.8 : m.acelerar ? 0.55 : 1.2) * dt)

        // Basta girar con algo de velocidad para que la cola se vaya; el freno de mano solo lo exagera.
        let forzando = m.frenoDeMano || (abs(giro) > 0.5 && adelante > carro.maxima * 0.38)
        let ladoAntes = lado
        lado *= exp(-(forzando ? carro.agarreDerrape : carro.agarre) * apoyo * dt)
        // Lo que se pierde de lado empuja hacia adelante: derrapar no frena.
        if adelante > 0 { adelante = (adelante * adelante + 0.8 * (ladoAntes * ladoAntes - lado * lado)).squareRoot() }
        let tope = carro.maxima * (tiempo < turboHasta ? 1.6 : 1)
        adelante = adelante > tope ? tope + (adelante - tope) * exp(-3 * dt) : max(adelante, -170)

        vx = adelante * fx - lado * fy
        vy = adelante * fy + lado * fx
    }

    /// Medio y Pro: con agarre el carro va por donde apunta y, si entra muy rápido, se abre. La cola solo se suelta si la provocas.
    private mutating func manejarSerio(_ m: Mando, _ giro: Double, _ dt: Double) {
        let pro = nivel == .pro
        let antes = vx * cos(rumbo) + vy * sin(rumbo)
        var abierto = 0.0                       // ángulo entre la nariz y hacia dónde va el carro
        if velocidad > 60 { let c = atan2(vy, vx); abierto = atan2(sin(rumbo - c), cos(rumbo - c)) }

        // Soltar la cola: freno de mano, o frenar girando con velocidad.
        let provoca = velocidad > 130 && antes > 0 && (m.frenoDeMano || (m.frenar && abs(giro) > 0.4 && antes > carro.maxima * 0.3))
        if provoca { cola = true }
        else if cola && !trompo && (velocidad < 90 || (abs(abierto) < 0.12 && (pro || abs(giro) < 0.5 || !m.acelerar))) { cola = false }

        // El volante no llega de golpe: con teclas se puede dosificar a toques.
        volante += min(max(giro - volante, -9 * dt), 9 * dt)
        let rueda = min(max(antes / 150, -1), 1)
        let limite = min(1, (pro ? 340 : 420) / max(abs(antes), 1))      // rápido, dobla menos
        if !cola {
            vira += (volante * 2.6 * rueda * limite - vira) * min(12 * dt, 1)
        } else if !pro {
            vira = volante * 2.7
        } else if trompo {
            vira *= exp(-0.7 * dt)
        } else {
            // La cola suelta quiere seguir de largo: más gas o freno de mano, más se abre. Solo el contravolante la sostiene.
            let empuje = m.frenoDeMano ? 11.0 : m.acelerar ? 14.0 : 2.0
            vira += (3 * (volante * 2.6 * rueda - vira) + empuje * sin(abierto)) * dt
        }
        rumbo += vira * dt
        abierto += vira * dt
        if !pro && cola && velocidad > 90 && abs(abierto) > 1.0 { rumbo -= abierto - (abierto < 0 ? -1.0 : 1.0) }
        if pro && cola && !trompo && abs(abierto) > 1.15 && velocidad > 90 {     // ya casi de lado: no hay quien lo salve
            trompo = true
            vira = (abierto < 0 ? -1 : 1) * max(abs(vira), 5.5)
        }

        let fx = cos(rumbo), fy = sin(rumbo)
        var adelante = vx * fx + vy * fy
        var lado = -vx * fy + vy * fx
        if m.acelerar && !trompo { adelante += carro.potencia * dt }
        if m.frenar && !trompo { adelante -= (cola ? 260 : 760) * dt }
        adelante *= exp(-(m.frenoDeMano ? 0.9 : m.acelerar ? 0.55 : 1.2) * dt)
        let ladoAntes = lado
        lado *= exp(-(trompo ? 1.7 : cola ? carro.agarreDerrape : carro.agarre * 2.5) * dt)
        // Derrapar cuesta velocidad, más en Pro.
        if adelante > 0 && !trompo { adelante = (adelante * adelante + (cola ? (pro ? 0.45 : 0.6) : 0.8) * (ladoAntes * ladoAntes - lado * lado)).squareRoot() }
        if trompo {
            adelante *= exp(-1.7 * dt)
            if velocidad < 80 { trompo = false; cola = false; vira = 0 }
        } else {
            let tope = carro.maxima * (tiempo < turboHasta ? 1.6 : 1)
            adelante = adelante > tope ? tope + (adelante - tope) * exp(-3 * dt) : max(adelante, -170)
        }
        vx = adelante * fx - lado * fy
        vy = adelante * fy + lado * fx
    }

    private var turboHasta = -1.0
    fileprivate mutating func turbo() {
        guard tiempo > turboHasta - 0.6 else { return }
        turboHasta = tiempo + 1.1
        vx += cos(rumbo) * 320
        vy += sin(rumbo) * 320
    }
    var conTurbo: Bool { tiempo < turboHasta }

    /// Sin paredes: el que se sale por un lado de la pantalla entra por el otro.
    private mutating func darLaVuelta(_ pista: Pista) {
        let fuera = 55.0
        if x < -fuera { x = pista.ancho + fuera } else if x > pista.ancho + fuera { x = -fuera }
        if y < -fuera { y = pista.alto + fuera } else if y > pista.alto + fuera { y = -fuera }
    }

    /// Sigue el tramo más próximo; en un cruce (el ocho) solo mira cerca de donde iba.
    private mutating func ubicar(_ pista: Pista) -> Int {
        let c = pista.centro, n = c.count
        func masCerca(_ r: [Int]) -> Int { r.min { c[$0].distancia(punto) < c[$1].distancia(punto) } ?? 0 }
        var k = lugar.map { i in masCerca((0..<25).map { (i + n - 12 + $0) % n }) } ?? masCerca(Array(c.indices))
        if c[k].distancia(punto) > pista.medioAncho * 1.3 { k = masCerca(Array(c.indices)) }
        lugar = k
        return k
    }

    /// Fácil: el carro sigue la pista solo y quien maneja lo lleva hacia un lado o el otro de la calle, sin tener que atinarle a la curva.
    /// En contravía no se mete.
    private mutating func guiar(_ giro: Double, _ pista: Pista) -> Double {
        guard conRiel(pista), velocidad > 40 else { return giro }
        let i = ubicar(pista), v = atan2(vy, vx)
        guard cos(v - pista.sentido(i)) > 0 else { return giro }
        let k = pista.seguir(i, 45 + velocidad * 0.2), s = pista.sentido(k), lado = giro * 0.45 * pista.medioAncho
        let falta = atan2(pista.centro[k].y + cos(s) * lado - y, pista.centro[k].x - sin(s) * lado - x) - v
        return min(max(giro * 0.2 + min(max(atan2(sin(falta), cos(falta)) * 1.8, -1), 1), -1), 1)
    }
    private func conRiel(_ pista: Pista) -> Bool { nivel == .facil && !piloto && !saliendo && !pista.centro.isEmpty }

    /// Cada cono tumbado es un choque, aunque caigan varios seguidos.
    fileprivate mutating func tumbar() { if !piloto && !saliendo { crono.chocar() } }

    /// Un golpe seco cuenta como choque; ir rozando el muro, no. Los rebotes de un mismo golpe son uno solo.
    fileprivate mutating func golpe(_ fuerza: Double) {
        guard fuerza > 90, !piloto, !saliendo else { return }
        if tiempo - golpeado > 0.5 { crono.chocar() }
        golpeado = tiempo
    }

    /// El muro de la orilla: nadie se sale de la pista. En Fácil además endereza el carro, para seguir sin echar reversa.
    fileprivate mutating func contener(_ pista: Pista) {
        // En el cruce del ocho, en Fácil nadie se va por el brazo que no es; en Medio y Pro el cruce queda abierto.
        let (q, d, i) = pista.cercano(punto, cerca: nivel == .facil ? ubicar(pista) : nil), limite = pista.medioAncho + pista.borde * 0.5 - Auto.radio * talla
        guard d > limite else { return }
        let nx = (q.x - x) / d, ny = (q.y - y) / d
        rebotar(nx, ny, d - limite, rebote: nivel == .facil || piloto ? 1.1 : 1.35)
        let s = pista.sentido(i), hacia = cos(rumbo - s) > -0.25 ? s : s + .pi
        let falta = atan2(sin(hacia - rumbo), cos(hacia - rumbo)), tope = (nivel == .facil || piloto ? 0.06 : 0.025)
        if mandoActual.acelerar { rumbo += min(max(falta, -tope), tope) }
    }

    /// Piloto automático: apunta un poco más adelante en la pista. Si se atasca contra algo, echa reversa.
    private mutating func pilotear(_ dt: Double, _ pista: Pista) -> Mando {
        quieto = velocidad < 40 && reversa <= 0 ? quieto + dt : 0
        if quieto > 0.5 { reversa = 0.8 }
        if reversa > 0 {
            reversa -= dt
            return Mando(giro: 0.9, frenar: true)
        }
        let metas: [Punto]
        let cerca: Double
        if pista.centro.isEmpty {
            // Un ocho grande por todo el escritorio.
            metas = [(0.80, 0.78), (0.90, 0.45), (0.72, 0.22), (0.50, 0.50), (0.28, 0.78), (0.10, 0.50), (0.28, 0.22), (0.50, 0.52)]
                .map { Punto(x: $0.0 * pista.ancho, y: $0.1 * pista.alto) }
            cerca = min(pista.ancho, pista.alto) * 0.17
        } else {
            metas = pista.centro
            cerca = pista.medioAncho * 1.25
        }
        var i = pista.centro.isEmpty ? lugar ?? 0 : ubicar(pista)
        for _ in 0..<metas.count where metas[i % metas.count].distancia(punto) < cerca { i = (i + 1) % metas.count }
        if pista.centro.isEmpty { lugar = i }
        let m = metas[i]
        var falta = atan2(m.y - y, m.x - x) - atan2(vy, vx)
        if velocidad < 60 { falta = atan2(m.y - y, m.x - x) - rumbo }
        falta = atan2(sin(falta), cos(falta))
        // Cuánto dobla la pista de aquí a unos metros: en lo trabado baja la velocidad antes de llegar.
        var ideal = 470.0
        if !pista.centro.isEmpty {
            let n = metas.count, a = metas[(i + n - 3) % n], b = metas[(i + 5) % n], c = metas[(i + 13) % n]
            let curva = atan2(c.y - b.y, c.x - b.x) - atan2(b.y - a.y, b.x - a.x)
            ideal = (450 - 190 * min(abs(atan2(sin(curva), cos(curva))), 1.1)) * min(carro.agarreDerrape / 2.2, 1).squareRoot()
        }
        let rapido = velocidad > 240
        return Mando(giro: min(max(falta * 2.6, -1), 1),
                     acelerar: !(abs(falta) > 0.7 && rapido) && velocidad < ideal,
                     frenar: rapido && (abs(falta) > 1.2 || velocidad > ideal + 50),
                     frenoDeMano: abs(falta) > (pista.centro.isEmpty ? 0.55 : 0.8) && rapido)
    }

    private mutating func dejarRastro(_ dt: Double, derrapa: Bool) {
        for i in humo.indices { humo[i].edad += dt }
        humo.removeAll { $0.edad > Auto.vidaDelHumo }
        guard derrapa else { ruedas = nil; esperaHumo = 0; return }
        let fx = cos(rumbo), fy = sin(rumbo)
        func rueda(_ lado: Double) -> Punto { Punto(x: x + (-fx * 29 - fy * 17 * lado) * talla, y: y + (-fy * 29 + fx * 17 * lado) * talla) }
        let r = (rueda(-1), rueda(1))
        ruedas = r
        esperaHumo -= dt
        if esperaHumo <= 0 {
            esperaHumo = 1.0 / 40
            humo.append(Humo(x: r.0.x, y: r.0.y, edad: 0))
            humo.append(Humo(x: r.1.x, y: r.1.y, edad: 0))
        }
    }

    /// Saca el carro de algo sólido. (nx, ny) apunta del obstáculo hacia el carro.
    fileprivate mutating func rebotar(_ nx: Double, _ ny: Double, _ sobra: Double, rebote: Double = 1.35) {
        x += nx * sobra
        y += ny * sobra
        let contra = vx * nx + vy * ny
        if contra < 0 {
            golpe(-contra)
            vx -= nx * contra * rebote
            vy -= ny * contra * rebote
        }
    }
}

/// Todo lo que pasa en la pantalla: de uno a cuatro carros, la pista y los objetos.
struct Juego {
    let pista: Pista
    private let salida: Punto, rumbo: Double
    let nivel: Nivel
    let castigo: Double                 // segundos que suma cada choque
    private let objetosIniciales: [Objeto]
    var autos: [Auto]
    private(set) var objetos: [Objeto]

    init(carros: [Carro], pista: Pista, objetos: [Objeto] = [], salida: Punto, rumbo: Double = .pi / 2, nivel: Nivel = .facil, castigo: Double = 0) {
        self.pista = pista
        self.castigo = castigo
        self.nivel = nivel
        self.salida = salida
        self.rumbo = rumbo
        self.objetos = objetos
        objetosIniciales = objetos
        if !pista.centro.isEmpty {
            // En una pista salen por parejas del tramo más cercano al garaje, como en una parrilla.
            let c = pista.centro, i0 = c.indices.min { c[$0].distancia(salida) < c[$1].distancia(salida) }!
            autos = carros.enumerated().map { i, carro in
                let k = pista.seguir(i0, -Double(i / 2) * 75), s = pista.sentido(k), lado = carros.count == 1 ? 0 : (i % 2 == 0 ? 1 : -1) * pista.medioAncho * 0.45
                return Auto(carro: carro, salida: salida, rumbo: rumbo, nivel: nivel, talla: pista.talla, castigo: castigo, parrilla: (Punto(x: c[k].x - sin(s) * lado, y: c[k].y + cos(s) * lado), s))
            }
            return
        }
        // Los carros salen lado a lado, y juntos se corren si el garaje queda contra una esquina.
        let mitad = Double(carros.count - 1) * 40 + 30
        func cabe(_ v: Double, _ largo: Double, _ cuanto: Double) -> Double { cuanto < 0.5 || largo < mitad * 2 ? v : min(max(v, mitad), largo - mitad) }
        let salida = Punto(x: cabe(salida.x, pista.ancho, abs(sin(rumbo))), y: cabe(salida.y, pista.alto, abs(cos(rumbo))))
        autos = carros.enumerated().map { i, c in
            let corrido = (Double(i) - Double(carros.count - 1) / 2) * 80
            return Auto(carro: c, salida: Punto(x: salida.x + sin(rumbo) * corrido, y: salida.y - cos(rumbo) * corrido), rumbo: rumbo, nivel: nivel)
        }
    }

    /// Alguien paró su carro en el puesto del garaje. Pasar rápido por encima no cuenta, ni el piloto automático.
    /// Con tres o cuatro jugadores solo cuenta el primero: que nadie acabe la carrera de los demás sin querer.
    /// En una pista tampoco: el puesto queda encima de la calle.
    func parqueado(en puesto: Punto) -> Bool {
        pista.centro.isEmpty && (autos.count > 2 ? autos[..<1] : autos[...]).contains { !$0.piloto && $0.tiempo > 3 && $0.velocidad < 130 && $0.punto.distancia(puesto) < 52 }
    }

    /// Todos vuelven al Dock y los conos a su puesto.
    mutating func reiniciar() {
        let pilotos = autos.map(\.piloto)
        self = Juego(carros: autos.map(\.carro), pista: pista, objetos: objetosIniciales, salida: salida, rumbo: rumbo, nivel: nivel, castigo: castigo)
        for i in autos.indices { autos[i].piloto = pilotos[i] }
    }

    mutating func avanzar(_ dt: Double) {
        // Pasos cortos y parejos: igual en pantallas de 60 y de 120 Hz.
        let n = max(1, Int((dt * 120).rounded(.up)))
        for _ in 0..<n { paso(dt / Double(n)) }
    }

    private mutating func paso(_ dt: Double) {
        for i in autos.indices {
            autos[i].paso(dt, pista)
            if !autos[i].saliendo { tocarObjetos(i); if !pista.centro.isEmpty { autos[i].contener(pista) } }
        }
        for i in autos.indices { for k in autos.indices where k > i && !autos[i].saliendo && !autos[k].saliendo { chocar(i, k) } }
        for k in objetos.indices where objetos[k].vx != 0 || objetos[k].vy != 0 {
            objetos[k].x += objetos[k].vx * dt
            objetos[k].y += objetos[k].vy * dt
            objetos[k].rumbo += objetos[k].vueltas * dt
            let roce = exp(-2.4 * dt)
            objetos[k].vx *= roce
            objetos[k].vy *= roce
            objetos[k].vueltas *= roce
            if abs(objetos[k].vx) + abs(objetos[k].vy) < 4 { objetos[k].vx = 0; objetos[k].vy = 0; objetos[k].vueltas = 0 }
        }
    }

    private mutating func tocarObjetos(_ i: Int) {
        for k in objetos.indices {
            let o = objetos[k], c = o.cercano(autos[i].punto, talla: pista.talla)
            let d = max(autos[i].punto.distancia(c), 0.001), junto = (o.radio + Auto.radio) * pista.talla
            guard d < junto else { continue }
            let nx = (autos[i].x - c.x) / d, ny = (autos[i].y - c.y) / d
            switch o.tipo {
            case .turbo:
                autos[i].turbo()
            case .cono:
                guard autos[i].velocidad > 30 else { continue }
                if !o.tumbado { autos[i].tumbar() }
                objetos[k].vx = (autos[i].vx * 1.1 - nx * 90) * pista.talla
                objetos[k].vy = (autos[i].vy * 1.1 - ny * 90) * pista.talla
                objetos[k].vueltas = (nx * autos[i].vy - ny * autos[i].vx) > 0 ? 14 : -14
                objetos[k].tumbado = true
            case .llantas, .barrera:
                autos[i].rebotar(nx, ny, junto - d)
            }
        }
    }

    private mutating func chocar(_ a: Int, _ b: Int) {
        let d = max(autos[a].punto.distancia(autos[b].punto), 0.001), junto = Auto.radio * 2 * pista.talla
        guard d < junto else { return }
        let nx = (autos[a].x - autos[b].x) / d, ny = (autos[a].y - autos[b].y) / d
        let acercan = (autos[a].vx - autos[b].vx) * nx + (autos[a].vy - autos[b].vy) * ny
        for (i, signo) in [(a, 1.0), (b, -1.0)] {
            autos[i].x += nx * signo * (junto - d) / 2
            autos[i].y += ny * signo * (junto - d) / 2
            if acercan < 0 {
                autos[i].vx -= nx * signo * acercan * 0.75
                autos[i].vy -= ny * signo * acercan * 0.75
            }
        }
    }
}
