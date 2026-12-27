import Foundation

// Lógica del juego, sin dibujo. El control (teclado hoy, cabeza en v2) solo llena `Mando`.

struct Mando {
    var giro: Double = 0        // +1 izquierda, -1 derecha (admite valores intermedios)
    var acelerar = false
    var frenar = false
    var frenoDeMano = false
}

// Pista ovalada: una recta central de (-recta,0) a (recta,0) rodeada a distancia `radio`.
struct Pista {
    let recta = 225.0
    let radio = 72.0
    let medioAncho = 40.0

    /// Distancia al eje de la pista (negativa = hacia adentro) y dirección hacia afuera.
    func separacion(x: Double, y: Double) -> (fuera: Double, nx: Double, ny: Double) {
        let cx = min(max(x, -recta), recta)
        let dx = x - cx, dy = y
        let d = (dx * dx + dy * dy).squareRoot()
        if d < 0.0001 { return (-radio, 0, 1) }
        return (d - radio, dx / d, dy / d)
    }
}

struct Marca {
    var x1, y1, x2, y2: Double
}

struct Humo {
    var x, y, edad: Double
}

struct Juego {
    static let velocidadMaxima = 260.0
    static let vidaDelHumo = 0.6

    let pista = Pista()
    var mando = Mando()
    private(set) var x = 0.0
    private(set) var y = -72.0
    private(set) var rumbo = 0.0        // radianes, 0 = hacia la derecha
    private(set) var vx = 0.0
    private(set) var vy = 0.0
    private(set) var derrapando = false
    private(set) var marcas: [Marca] = []
    private(set) var humo: [Humo] = []
    private var ruedasAnteriores: [(Double, Double)]?

    var velocidad: Double { (vx * vx + vy * vy).squareRoot() }

    mutating func reiniciar() { self = Juego() }

    mutating func avanzar(_ dt: Double) {
        let antes = vx * cos(rumbo) + vy * sin(rumbo)
        // El carro solo gira si rueda; en reversa el giro se invierte.
        let agarreDeGiro = min(max(antes / 70, -1), 1)
        rumbo += min(max(mando.giro, -1), 1) * 3.2 * agarreDeGiro * dt

        // La velocidad se separa en "hacia adelante" y "de lado". Lo de lado es el derrape.
        let fx = cos(rumbo), fy = sin(rumbo)
        var adelante = vx * fx + vy * fy
        var lado = -vx * fy + vy * fx

        if mando.acelerar { adelante += 230 * dt }
        if mando.frenar { adelante -= 320 * dt }
        adelante *= exp(-(mando.frenoDeMano ? 1.3 : 0.6) * dt)
        adelante = min(max(adelante, -80), Juego.velocidadMaxima)

        // Menos agarre lateral = la cola se va. Pasa con freno de mano o girando rápido.
        let forzando = mando.frenoDeMano || (abs(mando.giro) > 0.5 && adelante > 160)
        lado *= exp(-(forzando ? 2.6 : 8.0) * dt)

        vx = adelante * fx - lado * fy
        vy = adelante * fy + lado * fx
        x += vx * dt
        y += vy * dt
        chocarConBordes(dt)

        derrapando = abs(lado) > 40 && velocidad > 60
        dejarRastro(dt)
    }

    private mutating func chocarConBordes(_ dt: Double) {
        let s = pista.separacion(x: x, y: y)
        let limite = pista.medioAncho - 9
        guard abs(s.fuera) > limite else { return }
        let signo = s.fuera > 0 ? 1.0 : -1.0
        let sobra = abs(s.fuera) - limite
        x -= s.nx * sobra * signo
        y -= s.ny * sobra * signo
        // Se quita solo la parte de la velocidad que empuja contra el muro.
        let contra = (vx * s.nx + vy * s.ny) * signo
        if contra > 0 {
            vx -= s.nx * contra * signo
            vy -= s.ny * contra * signo
        }
        let roce = exp(-1.5 * dt)
        vx *= roce
        vy *= roce
    }

    private mutating func dejarRastro(_ dt: Double) {
        for i in humo.indices { humo[i].edad += dt }
        humo.removeAll { $0.edad > Juego.vidaDelHumo }

        guard derrapando else { ruedasAnteriores = nil; return }
        let fx = cos(rumbo), fy = sin(rumbo)
        let ruedas = [-1.0, 1.0].map { lado in
            (x - fx * 14 - fy * 8 * lado, y - fy * 14 + fx * 8 * lado)
        }
        if let previas = ruedasAnteriores {
            for (a, b) in zip(previas, ruedas) {
                marcas.append(Marca(x1: a.0, y1: a.1, x2: b.0, y2: b.1))
            }
        }
        ruedasAnteriores = ruedas
        for r in ruedas { humo.append(Humo(x: r.0, y: r.1, edad: 0)) }
        if marcas.count > 500 { marcas.removeFirst(marcas.count - 500) }
    }
}
