import Foundation

var fallas = 0
func comprobar(_ ok: Bool, _ que: String) {
    print(ok ? "ok    " : "FALLA ", que)
    if !ok { fallas += 1 }
}

let ancho = 1470.0, alto = 956.0
let trazoCrudo = (0..<60).map { i -> Punto in
    let t = Double(i) / 60 * 2 * .pi
    return Punto(x: 735 + (430 + 90 * sin(3 * t)) * cos(t), y: 480 + (260 + 50 * cos(2 * t)) * sin(t))
}
let trazo = Pista.desdeTrazo(trazoCrudo)!.map { Punto(x: $0.x / ancho, y: $0.y / alto) }
func nuevo(_ tipo: Pista.Tipo, _ carros: [Carro] = [Carro.todos[0]], _ objetos: [Objeto] = []) -> Juego {
    Juego(carros: carros, pista: Pista(tipo, ancho: ancho, alto: alto, piso: 80, techo: 30, trazo: trazo),
          objetos: objetos, salida: Punto(x: 735, y: 30))
}
func correr(_ j: inout Juego, _ segundos: Double, _ cada: (Juego) -> Void = { _ in }) {
    for _ in 0..<Int(segundos * 60) { j.avanzar(1.0 / 60); cada(j) }
}
/// Un juego ya fuera del Dock y manejado a mano.
func aMano(_ carros: [Carro] = [Carro.todos[0]], _ objetos: [Objeto] = [], _ nivel: Nivel = .facil) -> Juego {
    var j = Juego(carros: carros, pista: nuevo(.libre).pista, objetos: objetos, salida: Punto(x: 735, y: 30), nivel: nivel)
    correr(&j, Auto.duracionSalida + 0.05)
    for i in j.autos.indices { j.autos[i].piloto = false }
    return j
}

var j = nuevo(.libre)
let chico = j.autos[0].escala
correr(&j, Auto.duracionSalida + 0.05)
comprobar(chico < 0.4 && j.autos[0].escala == 1 && j.autos[0].y > 150, "sale del Dock hacia arriba y crece")

// Derrape fácil: solo girar, sin freno de mano, con todos los carros. No se frena ni hace trompo.
for carro in Carro.todos {
    var d = aMano([carro])
    d.autos[0].mando = Mando(acelerar: true)
    correr(&d, 0.8)
    let antes = d.autos[0].velocidad
    d.autos[0].mando = Mando(giro: 1, acelerar: true)
    var cuadros = 0, abierto = 0.0
    correr(&d, 3) { g in
        let a = g.autos[0]
        if a.derrapando { cuadros += 1 }
        let v = a.rumbo - atan2(a.vy, a.vx)
        abierto = max(abierto, abs(atan2(sin(v), cos(v))))
    }
    let bien = cuadros > 120 && abierto < 1.0 && d.autos[0].velocidad > antes * 0.7
    comprobar(bien, "derrapar es solo girar · \(carro.nombre)" + (bien ? "" : "  cuadros=\(cuadros) abierto=\(abierto) v=\(antes)->\(d.autos[0].velocidad)"))
    d.autos[0].mando = Mando(acelerar: true)
    correr(&d, 0.7)
    comprobar(!d.autos[0].derrapando, "al soltar el giro se endereza solo · \(carro.nombre)")
}

var recta = aMano(), derrapo = false
recta.autos[0].mando = Mando(acelerar: true)
correr(&recta, 1.2) { derrapo = derrapo || $0.autos[0].derrapando }
comprobar(!derrapo, "en recta no derrapa")

// Sin paredes: sale por arriba y entra por abajo, sin perder velocidad.
var salto = false, previo = recta.autos[0].y, lento = false
correr(&recta, 4) { g in
    if g.autos[0].y < previo - 500 { salto = true }
    previo = g.autos[0].y
    lento = lento || g.autos[0].velocidad < 400
}
comprobar(salto && !lento, "sin paredes: sale por un lado de la pantalla y entra por el otro")

recta.autos[0].mando = Mando()
correr(&recta, 10)
comprobar(recta.autos[0].humo.isEmpty && recta.autos[0].velocidad < 10, "sin teclas se detiene y el humo se va")

// El piloto recorre cada pista con cada carro.
for tipo in Pista.Tipo.allCases where tipo != .reto {
    for carro in Carro.todos {
        var k = nuevo(tipo, [carro])
        var derrapes = 0, quieto = 0, peor = 0, lejos = 0, cuadros = 0
        var zonas = Set<Int>()
        correr(&k, 40) { g in
            let a = g.autos[0]
            cuadros += 1
            if cuadros > 240 && !g.pista.centro.isEmpty && g.pista.cercano(a.punto).distancia > g.pista.medioAncho { lejos += 1 }
            if a.derrapando { derrapes += 1 }
            quieto = a.velocidad < 25 ? quieto + 1 : 0
            peor = max(peor, quieto)
            zonas.insert(Int(a.x / ancho * 4) * 10 + Int(a.y / alto * 3))
        }
        let bien = derrapes > 60 && peor < 60 && zonas.count >= 8 && Double(lejos) < Double(cuadros) * 0.15
        comprobar(bien, "piloto · \(tipo.nombre) · \(carro.nombre)" + (bien ? "" : "  derrapes=\(derrapes) quieto=\(peor) zonas=\(zonas.count) afuera=\(lejos)/\(cuadros)"))
    }
}

// Pista dibujada a mano.
comprobar(Pista.desdeTrazo([Punto(x: 0, y: 0), Punto(x: 5, y: 5), Punto(x: 9, y: 0), Punto(x: 3, y: 2)]) == nil, "un rayón corto no es una pista")
let pasos = trazo.indices.map { i in
    Punto(x: trazo[i].x * ancho, y: trazo[i].y * alto).distancia(Punto(x: trazo[(i + 1) % trazo.count].x * ancho, y: trazo[(i + 1) % trazo.count].y * alto))
}
comprobar(pasos.max()! < 40, "la pista dibujada queda cerrada y pareja")

// Objetos. El carro va derecho hacia arriba desde x=735.
var c = aMano([Carro.todos[0]], [Objeto(tipo: .cono, x: 740, y: 500)])
c.autos[0].mando = Mando(acelerar: true)
correr(&c, 1.4)
comprobar(c.objetos[0].tumbado && c.objetos[0].y != 500 && c.autos[0].velocidad > 400, "el cono sale volando y el carro sigue")
c.reiniciar()
comprobar(!c.objetos[0].tumbado && c.objetos[0].y == 500 && c.autos[0].saliendo, "R devuelve los conos y el carro al Dock")

for tipo in [Objeto.Tipo.llantas, .barrera] {
    var b = aMano([Carro.todos[0]], [Objeto(tipo: tipo, x: 735, y: 520)])
    b.autos[0].mando = Mando(acelerar: true)
    var hundido = false
    correr(&b, 1.6) { hundido = hundido || $0.objetos[0].cercano($0.autos[0].punto).distancia($0.autos[0].punto) < $0.objetos[0].radio + Auto.radio - 4 }
    comprobar(!hundido, "el bloqueo frena al carro · \(tipo.rawValue)")
}
var t = aMano([Carro.todos[0]], [Objeto(tipo: .turbo, x: 735, y: 400)])
t.autos[0].mando = Mando(acelerar: true)
var tope = 0.0
correr(&t, 1.2) { tope = max(tope, $0.autos[0].velocidad) }
comprobar(tope > Carro.todos[0].maxima * 1.15, "el turbo empuja por encima de la máxima")

// Dos jugadores.
var dos = aMano([Carro.todos[0], Carro.todos[3]])
comprobar(dos.autos[0].punto.distancia(dos.autos[1].punto) > 60, "dos carros salen lado a lado")
dos.autos[0].mando = Mando(acelerar: true)
correr(&dos, 1)
comprobar(dos.autos[0].velocidad > dos.autos[1].velocidad + 200, "cada jugador maneja solo su carro")
var pegados = false
dos = aMano([Carro.todos[0], Carro.todos[3]])
dos.autos[0].mando = Mando(giro: -0.5, acelerar: true)
dos.autos[1].mando = Mando(giro: 0.5, acelerar: true)
correr(&dos, 3) { pegados = pegados || $0.autos[0].punto.distancia($0.autos[1].punto) < Auto.radio * 1.7 }
comprobar(!pegados, "los carros chocan, no se atraviesan")

// Niveles.
func abierto(_ a: Auto) -> Double { let c = atan2(a.vy, a.vx); return atan2(sin(a.rumbo - c), cos(a.rumbo - c)) }
/// Alguien que reacciona con `demora` cuadros y solo tiene teclas: gira hacia adentro o contravolantea para sostener `meta`.
func sostener(_ g: inout Juego, _ segundos: Double, meta: Double = 0.45, demora: Int = 7, _ cada: (Auto) -> Void) {
    var visto: [Double] = []
    for _ in 0..<Int(segundos * 60) {
        visto.append(abierto(g.autos[0]))
        let v = visto[max(0, visto.count - 1 - demora)], antes = visto[max(0, visto.count - 7 - demora)]
        let pide = (meta - v) * 3 - (v - antes) * 6
        g.autos[0].mando = Mando(giro: pide > 0.25 ? 1 : pide < -0.25 ? -1 : 0, acelerar: true)
        g.avanzar(1.0 / 60)
        cada(g.autos[0])
    }
}
for carro in Carro.todos {
    for nivel in [Nivel.medio, .pro] {
        var g = aMano([carro], [], nivel), solo = false
        g.autos[0].mando = Mando(acelerar: true); correr(&g, 0.8)
        g.autos[0].mando = Mando(giro: 1, acelerar: true)
        correr(&g, 2) { solo = solo || $0.autos[0].derrapando || $0.autos[0].cola }
        comprobar(!solo, "girar con gas no derrapa solo · \(nivel.nombre) · \(carro.nombre)")
        for freno in [true, false] {
            var g = aMano([carro], [], nivel), cuadros = 0, peor = 0.0
            g.autos[0].mando = Mando(acelerar: true); correr(&g, 0.8)
            g.autos[0].mando = Mando(giro: 1, frenar: freno, frenoDeMano: !freno); correr(&g, 0.25)
            comprobar(g.autos[0].cola, "\(freno ? "frenar girando" : "el freno de mano") suelta la cola · \(nivel.nombre) · \(carro.nombre)")
            if nivel == .medio {
                g.autos[0].mando = Mando(giro: 1, acelerar: true)
                correr(&g, 3) { if $0.autos[0].derrapando { cuadros += 1 }; peor = max(peor, abs(abierto($0.autos[0]))) }
                comprobar(cuadros > 120 && peor < 1.1, "con gas se sostiene y no hace trompo · Medio · \(carro.nombre)" + (cuadros > 120 && peor < 1.1 ? "" : " \(cuadros) \(peor)"))
                g.autos[0].mando = Mando(acelerar: true); correr(&g, 1.2)
                comprobar(!g.autos[0].cola, "soltar el volante lo endereza · Medio · \(carro.nombre)")
            } else {
                var trompos = 0, contra = 0, h = g
                sostener(&g, 5) { if $0.derrapando { cuadros += 1 }; if $0.trompo { trompos += 1 }; if $0.mando.giro < 0 { contra += 1 } }
                let bien = cuadros > 200 && trompos == 0 && contra > 30
                comprobar(bien, "contravolanteando se sostiene el derrape · Pro · \(carro.nombre)" + (bien ? "" : " derrape=\(cuadros) trompo=\(trompos) contra=\(contra)"))
                h.autos[0].mando = Mando(giro: 1, acelerar: true)
                var perdio = false
                var vueltas = 0.0, previo = h.autos[0].rumbo
                correr(&h, 3) { if $0.autos[0].trompo { perdio = true; vueltas += abs($0.autos[0].rumbo - previo) }; previo = $0.autos[0].rumbo }
                comprobar(vueltas > 3, "el trompo da al menos media vuelta · \(carro.nombre)" + (vueltas > 3 ? "" : " \(vueltas)"))
                comprobar(perdio, "sin contravolante hace trompo · Pro · \(carro.nombre)")
                h.autos[0].mando = Mando(acelerar: true); correr(&h, 4)
                comprobar(!h.autos[0].trompo && h.autos[0].velocidad > 250, "después del trompo vuelve a arrancar · Pro · \(carro.nombre)")
            }
        }
    }
}
func radio(_ v: Double) -> Double {       // Pro: el mismo giro, entrando lento o rápido
    var g = aMano([Carro.todos[0]], [], .pro)
    g.autos[0].mando = Mando(acelerar: true)
    correr(&g, 3) { if $0.autos[0].velocidad > v { return } }
    while g.autos[0].velocidad > v { g.autos[0].mando = Mando(frenar: true); g.avanzar(1.0 / 60) }
    g.autos[0].mando = Mando(giro: 1); correr(&g, 0.3)
    let r0 = g.autos[0].rumbo, vel = g.autos[0].velocidad
    correr(&g, 0.1)
    return vel * 0.1 / max(g.autos[0].rumbo - r0, 0.001)
}
comprobar(radio(520) > radio(300) * 1.6, "en Pro entrar rápido abre la curva: hay que frenar antes")

// Parquear.
var g = aMano()
let puesto = Punto(x: g.autos[0].x, y: g.autos[0].y)
correr(&g, 0.1)
comprobar(!g.parqueado(en: puesto), "recién salido no cuenta como parqueado")
correr(&g, 9)
let quietoEn = g.autos[0].punto
comprobar(g.parqueado(en: quietoEn) && !g.parqueado(en: Punto(x: quietoEn.x + 90, y: quietoEn.y)), "parar en el puesto lo parquea; al lado no")
g.autos[0].mando = Mando(acelerar: true)
var conto = false
correr(&g, 1.5) { if $0.autos[0].velocidad > 200 { conto = conto || $0.parqueado(en: $0.autos[0].punto) } }
comprobar(!conto, "pasar rápido por el puesto no lo parquea")

// Cronómetro: se sigue la línea a velocidad fija y se compara con el largo real.
for tipo in [Pista.Tipo.ovalo, .ocho, .montana, .mia] {
    let p = nuevo(tipo).pista, c = p.centro, n = c.count
    let largo = c.indices.reduce(0) { $0 + c[$1].distancia(c[($1 + 1) % n]) }
    func recorrer(_ k: inout Cronometro, _ indices: [Int], _ t: inout Double) {
        for i in indices {
            let a = c[i % n], b = c[(i + 1) % n], d = a.distancia(b)
            for q in 0..<4 {
                k.seguir(Punto(x: a.x + (b.x - a.x) * Double(q) / 4, y: a.y + (b.y - a.y) * Double(q) / 4), t, p)
                t += d / 4 / 400
            }
        }
    }
    var k = Cronometro(), t = 10.0
    recorrer(&k, Array((n / 2)...(n * 2 + 4)), &t)
    let real = largo / 400
    let bien = k.ultima.map { abs($0 - real) < real * 0.04 } ?? false
    comprobar(bien, "mide la vuelta completa · \(tipo.nombre)" + (bien ? "" : " \(String(describing: k.ultima)) vs \(real)"))
    var corto = Cronometro()
    recorrer(&corto, Array(0...(n / 4)) + Array((n * 3 / 4)...(n + 3)), &t)
    comprobar(corto.ultima == nil, "cortar camino no cuenta · \(tipo.nombre)")
}
var solo = nuevo(.ovalo)
correr(&solo, 30)
comprobar(solo.autos[0].crono.ultima == nil, "las vueltas del piloto automático no cuentan")
comprobar(Cronometro.texto(9.876) == "9,87" && Cronometro.texto(75.5) == "1:15,50", "el tiempo se lee bien")

comprobar((1...20000).allSatisfy { Cronometro.centesimas(Double($0) / 100) == $0 }, "ningún tiempo pierde una centésima al mostrarse")

// Retos entre amigos.
let mio = nuevo(.montana).pista
let reto = Reto(centro: mio.centro.map { Punto(x: $0.x / ancho, y: $0.y / alto) }, angosta: true,
                objetos: [Objeto(tipo: .cono, x: 0.5, y: 0.25), Objeto(tipo: .barrera, x: 0.1, y: 0.9, rumbo: -1.5)], tiempo: 12.34, carro: "turbo")
let leido = Reto(mensaje: "Hola, ¿me ganas?\n\(reto.codigo)\nchao")
let suya = Pista(.reto, ancho: ancho, alto: alto, piso: 80, techo: 30, trazo: leido?.centro ?? [], angosta: true)
let error = suya.centro.map { mio.cercano($0).distancia }.max() ?? 999
comprobar(leido?.nivel == .facil && Reto(mensaje: Reto(centro: reto.centro, angosta: true, objetos: [], tiempo: 9, carro: "panda", nivel: .pro).codigo)?.nivel == .pro, "el reto dice en qué nivel se hizo")
comprobar(leido?.tiempo == 12.34 && leido?.carro == "turbo" && leido?.objetos.count == 2 && leido?.objetos[1].tipo == .barrera, "el reto llega con tiempo, carro y objetos")
comprobar(error < 8 && suya.medioAncho == mio.medioAncho && suya.centro.count > 40, "la pista del amigo queda igual (máximo \(Int(error)) puntos de diferencia)")
comprobar(reto.codigo.count < 1500 && Reto(mensaje: leido?.codigo ?? "") != nil, "el código es corto y se puede reenviar")
func malo(_ json: String) -> Bool { Reto(mensaje: "DR2." + Data(json.utf8).base64EncodedString().replacingOccurrences(of: "=", with: "")) == nil }
let pts = Array(repeating: "5", count: 40).joined(separator: ",")
comprobar(Reto(mensaje: "hola") == nil && Reto(mensaje: String(reto.codigo.prefix(200))) == nil && malo("{\"p\":[\(pts),99999,1],\"a\":false,\"o\":[],\"t\":900,\"c\":\"x\"}")
          && malo("{\"p\":[\(pts)],\"a\":false,\"o\":[[9,1,1,1]],\"t\":900,\"c\":\"x\"}") && malo("{\"p\":[\(pts)],\"a\":false,\"o\":[],\"t\":-5,\"c\":\"x\"}"),
          "un reto dañado o tramposo se rechaza")

// Garaje: favoritos y nombres.
var g5 = Garaje()
comprobar(g5.favoritos == ["rayo", "panda", "turbo", "muscle", "super"] && g5.fila(["rayo"]).count == 5, "al empezar se ven los cinco carros de siempre")
comprobar(!g5.estrella("gt") && g5.favoritos.count == 5 && g5.estrella("super") && g5.estrella("gt") && g5.favoritos.contains("gt") && !g5.favoritos.contains("super"), "caben cinco favoritos y se cambian con la estrella")
comprobar(g5.fila(["formula", "helados"]).map(\.id).contains("formula") && g5.fila(["formula", "helados"]).count == 7, "el carro en uso siempre se ve")
g5.bautizar("gt", "  Mi \n carro   de los domingos por la tarde ")
let gt = Carro.con(id: "gt"), conApodo = g5.nombre(gt)
g5.bautizar("gt", "   ")
comprobar(conApodo == "Mi carro de los domi" && g5.nombre(gt) == gt.nombre, "el nombre propio se acorta y vacío vuelve al original")
comprobar(Garaje(favoritos: ["gt", "gt", "fantasma"], apodos: ["fantasma": "x", "gt": ""]) == Garaje(favoritos: ["gt"]), "un garaje guardado con basura se limpia")
comprobar(Set(Carro.todos.map(\.id)).count == Carro.todos.count && Set(Carro.todos.map(\.nombre)).count == Carro.todos.count, "cada carro tiene su nombre")

// Teléfono y volante de aire.
comprobar(Mando(telefono: "-0.50,5") == Mando(giro: -0.5, acelerar: true, frenoDeMano: true) && Mando(telefono: "0.00,0") == Mando() && Mando(telefono: "1.00,2") == Mando(giro: 1, frenar: true), "el teléfono manda giro, gas, freno y freno de mano")
comprobar(["", ",", "0.5", "2,1", "-1.01,1", "nan,1", "inf,1", "0x1,1", "1e0,1", "0.5,8", "0.5,-1", "0.5,11", "0.5,1,1", " 0.5,1", "0.5,1\n", "0.5,١", String(repeating: "0", count: 500) + ",1"].allSatisfy { Mando(telefono: $0) == nil }, "una orden rara del teléfono se rechaza")
comprobar(Mando(volante: 0.05).giro == 0 && Mando(volante: 0.65).giro == -1 && Mando(volante: -0.65).giro == 1 && Mando(volante: 0.3).giro < -0.3 && Mando(volante: 0.3).giro > -0.6 && Mando(volante: 0).acelerar, "girar las manos dobla hacia ese lado, sin temblar en el centro")
comprobar(!Mando(volante: 0.6).frenoDeMano && Mando(volante: 0.9).frenoDeMano && Mando(volante: -0.9).frenoDeMano, "girar el volante a fondo derrapa")
let dGiro = Mando.inclinacion((0.3, 0.4), (0.9, 0.6)), iGiro = Mando.inclinacion((0.9, 0.4), (0.3, 0.6))
comprobar(dGiro! > 0.3 && dGiro! < 0.35 && abs(dGiro! + iGiro!) < 1e-9 && Mando.inclinacion((0.9, 0.6), (0.3, 0.4)) == dGiro && Mando.inclinacion((0.5, 0.5), (0.53, 0.52)) == nil, "bajar la mano derecha es girar a la derecha, sin importar qué mano se vio primero")
comprobar(Mando(giro: 1, frenar: true).junto(Mando(giro: 0.5, acelerar: true)) == Mando(giro: 1, frenar: true) && Mando(frenoDeMano: true).junto(Mando(volante: 0)) == Mando(acelerar: true, frenoDeMano: true), "el teclado ayuda al otro control, y el freno le gana al gas")
func pide(_ s: String) -> String? { Peticion.ruta(Data(s.utf8)) }
comprobar(pide("GET /abc HTTP/1.1\r\nHost: x\r\n\r\n") == "abc" && ["POST /abc HTTP/1.1\r\n", "GET abc HTTP/1.1\r\n", "GET /abc", "", "GET /a b HTTP/1.1\r\n"].allSatisfy { pide($0) == nil } && Peticion.ruta(Data([0xff, 0xfe, 0x00])) == nil, "solo se atiende una petición web sencilla")
comprobar(["10.0.0.4", "172.16.0.1", "172.31.9.9", "192.168.1.40"].allSatisfy(Peticion.privada) && ["8.8.8.8", "172.32.0.1", "192.169.1.1", "127.0.0.1", "169.254.1.1", "10.0.0", "10.0.0.999", "10..0.1", ""].allSatisfy { !Peticion.privada($0) }, "el teléfono solo se atiende en redes privadas")
let claves = Set((0..<500).map { _ in Peticion.clave() })
comprobar(claves.count == 500 && claves.allSatisfy { $0.count == 32 }, "la clave del teléfono cambia cada vez")
var ojo = LectorDeManos()
func dos(_ g: Double) -> [LectorDeManos.Mano] { [.init(derecha: true, x: 0.6 - 0.2 * cos(g), y: 0.5 - 0.2 * sin(g), rumbo: 1 + g), .init(derecha: false, x: 0.6 + 0.2 * cos(g), y: 0.5 + 0.2 * sin(g), rumbo: 2 + g)] }
comprobar(ojo.leer([dos(0.2)[0]], munecas: []) == nil, "con una sola mano no se empieza a manejar")
let con2 = ojo.leer(dos(0.2), munecas: [])!, con1 = ojo.leer([dos(0.5)[1]], munecas: [])!, conW = ojo.leer([], munecas: [(0.4, 0.4), (0.8, 0.6)])!
comprobar(abs(con2 - 0.2) < 1e-9 && abs(con1 - 0.5) < 1e-9 && abs(conW - atan2(0.2, 0.4)) < 1e-9, "si se tapa una mano el volante sigue con la otra o con las muñecas")
comprobar(ojo.leer(dos(-1), munecas: []) == nil && ojo.leer(dos(-1), munecas: []) != nil, "un salto imposible se ignora una vez")
ojo.soltar()
let barrido = stride(from: 0.0, through: 1.9, by: 0.1).map { ojo.leer(dos($0), munecas: []) }, vuelta = stride(from: 1.9, through: -1.9, by: -0.1).map { ojo.leer(dos($0), munecas: []) }
comprobar(zip(barrido, stride(from: 0.0, through: 1.9, by: 0.1)).allSatisfy { abs(($0 ?? 9) - $1) < 1e-9 } && zip(vuelta, stride(from: 1.9, through: -1.9, by: -0.1)).allSatisfy { abs(($0 ?? 9) - $1) < 1e-9 }, "pasarse de la vertical no voltea el timón")
ojo.soltar()
_ = ojo.leer(dos(0.1), munecas: [])
let malo = ojo.leer([dos(0.1)[0], .init(derecha: false, x: 0.5, y: 0.9, rumbo: 2.1)], munecas: []), sigue = ojo.leer([dos(0.2)[1]], munecas: [])
comprobar(malo == nil && abs((sigue ?? 9) - 0.2) < 1e-9, "una mano falsa no daña el control con una sola mano")
ojo.soltar()
comprobar(ojo.leer([dos(0.5)[1]], munecas: []) == nil, "al soltar el volante se olvida cómo estaban las manos")
var conVolante = aMano()
conVolante.autos[0].mando = Mando(volante: 0.4)
let rumboAntes = conVolante.autos[0].rumbo
correr(&conVolante, 1)
comprobar(conVolante.autos[0].rumbo < rumboAntes - 0.3 && conVolante.autos[0].velocidad > 150, "con el volante a la derecha el carro acelera y dobla a la derecha")

// Cuatro jugadores.
let mesa = Pista(.libre, ancho: 1440, alto: 900, piso: 80, techo: 30, trazo: [])
var cuatro = Juego(carros: ["rayo", "gt", "copa", "potro"].map(Carro.con(id:)), pista: mesa, salida: Punto(x: 720, y: 30))
comprobar(cuatro.autos.count == 4 && Set(cuatro.autos.map { Int($0.x) }).count == 4, "cuatro carros salen lado a lado")
for i in 0..<4 { cuatro.autos[i].piloto = false; cuatro.autos[i].mando = Mando(giro: i < 2 ? -0.4 : 0.4, acelerar: true) }
var juntos = Double.infinity
for _ in 0..<900 { cuatro.avanzar(1.0 / 60); for i in 0..<4 { for k in (i + 1)..<4 where !cuatro.autos[i].saliendo { juntos = min(juntos, cuatro.autos[i].punto.distancia(cuatro.autos[k].punto)) } } }
comprobar(juntos > 30 && juntos < 60, "los cuatro se chocan y ninguno se mete en otro (\(Int(juntos)))")
// Cada uno se detiene en su carril, bien lejos de los demás.
func enFila(_ n: Int) -> Juego {
    var j = Juego(carros: ["rayo", "gt", "copa", "potro"].prefix(n).map(Carro.con(id:)), pista: mesa, salida: Punto(x: 720, y: 30))
    for i in 0..<n { j.autos[i] = Auto(carro: j.autos[i].carro, salida: Punto(x: 200 + Double(i) * 300, y: 200), rumbo: .pi / 2); j.autos[i].piloto = false }
    for _ in 0..<600 { j.avanzar(1.0 / 60) }
    comprobar((1..<n).allSatisfy { j.autos[$0].punto.distancia(j.autos[$0 - 1].punto) > 200 }, "\(n) carros quietos y separados")
    return j
}
let quieta = enFila(4), pareja = enFila(2)
comprobar(quieta.parqueado(en: quieta.autos[0].punto) && (1..<4).allSatisfy { !quieta.parqueado(en: quieta.autos[$0].punto) }, "con cuatro, solo el primer jugador acaba la carrera al parquear")
comprobar((0..<2).allSatisfy { pareja.parqueado(en: pareja.autos[$0].punto) }, "con dos, cualquiera puede parquear, como siempre")
let llaves = (0..<4).map { _ in Peticion.clave() }
comprobar((0..<4).allSatisfy { Peticion.jugador(llaves[$0], llaves, activos: 4) == $0 }, "cada código maneja su propio carro")
comprobar(Peticion.jugador(llaves[2], llaves, activos: 2) == nil && Peticion.jugador(Peticion.clave(), llaves, activos: 4) == nil && Peticion.jugador("", llaves, activos: 4) == nil,
          "un puesto sin usar, un código cambiado o vacío no entran")
comprobar(Peticion.partes("k").map { $0.clave + "|" + $0.archivo } == "k|" && Peticion.partes("k/carro.png?3").map { $0.clave + "|" + $0.archivo } == "k|carro.png" && Peticion.partes("k/../x") == nil, "la ruta se parte en clave y archivo, nada más")
let esquina = Juego(carros: ["rayo", "gt", "copa", "potro"].map(Carro.con(id:)), pista: mesa, salida: Punto(x: 25, y: 40), rumbo: 0)
comprobar(esquina.autos.allSatisfy { $0.y > 20 && $0.y < 880 && $0.x == 25 }, "con el Dock a un lado, los cuatro salen dentro de la pantalla")
comprobar(Peticion.esClave(Peticion.clave()) && ["", "abc", String(repeating: "g", count: 32), String(repeating: "A", count: 32), String(repeating: "0", count: 33)].allSatisfy { !Peticion.esClave($0) }, "una clave guardada con basura no se usa")

// El piloto se zafa de un bloqueo en la mitad de la pista.
let bloqueos = [Objeto(tipo: .barrera, x: 1000, y: 700), Objeto(tipo: .llantas, x: 500, y: 300), Objeto(tipo: .barrera, x: 300, y: 600, rumbo: 1.57)]
var z = nuevo(.ovalo, [Carro.todos[0]], bloqueos), quieto = 0, peor = 0
correr(&z, 40) { quieto = $0.autos[0].velocidad < 25 ? quieto + 1 : 0; peor = max(peor, quieto) }
comprobar(peor < 120 && z.autos[0].humo.count < 90, "el piloto no se queda atascado")

// Las pistas: con muro, con carros más pequeños y fáciles de completar.
/// Alguien que apenas empieza: teclas enteras, ve el carro con 0,23 s de atraso y casi nunca suelta el gas.
func principiante(_ p: Pista, _ carro: Carro, _ nivel: Nivel, gira: Bool = true, segundos: Int = 45) -> (vueltas: Int, afuera: Int, quieto: Int) {
    let c = p.centro
    var j = Juego(carros: [carro], pista: p, salida: Punto(x: 735, y: 30), nivel: nivel), visto: [(Punto, Double, Double)] = []
    var mando = Mando(acelerar: true), k = -1, vueltas = 0, antes: Double?, afuera = 0, quieto = 0
    for q in 0..<(segundos * 60) {
        let a = j.autos[0]
        visto.append((a.punto, a.velocidad > 50 ? atan2(a.vy, a.vx) : a.rumbo, a.velocidad))
        if q % 7 == 0 && gira && !a.saliendo {
            let (donde, va, v) = visto[max(0, visto.count - 14)]
            k = k < 0 || c[k].distancia(donde) > 300 ? p.cercano(donde).indice : p.cercano(donde, cerca: k).indice
            let m = c[p.seguir(k, 110 + v * 0.22)], f = atan2(m.y - donde.y, m.x - donde.x) - va, e = atan2(sin(f), cos(f))
            mando = Mando(giro: e > 0.22 ? 1 : e < -0.22 ? -1 : 0, acelerar: abs(e) < 1.1 || v < 160, frenar: nivel != .facil && abs(e) > 1 && v > 300)
        }
        j.autos[0].piloto = a.saliendo
        j.autos[0].mando = mando
        j.avanzar(1.0 / 60)
        if let u = j.autos[0].crono.ultima, u != antes { antes = u; vueltas += 1 }
        if !j.autos[0].saliendo && p.cercano(j.autos[0].punto).distancia > p.medioAncho { afuera += 1 }
        quieto = j.autos[0].velocidad < 25 ? quieto + 1 : quieto
    }
    return (vueltas, afuera, quieto)
}
for t in [Pista.Tipo.ovalo, .ocho, .montana, .mia] {
    let todos = Carro.todos.map { principiante(nuevo(t).pista, $0, .facil) }
    comprobar(todos.allSatisfy { $0.vueltas >= 2 && $0.afuera == 0 && $0.quieto < 60 }, "un principiante completa la pista con cualquier carro · \(t.nombre) \(todos.map(\.vueltas))")
    comprobar(principiante(nuevo(t).pista, Carro.todos[0], .facil, gira: false).vueltas >= 2, "en Fácil, con solo el gas también se llega · \(t.nombre)")
    for nivel in [Nivel.medio, .pro] {
        let r = Carro.todos.map { principiante(nuevo(t).pista, $0, nivel) }
        comprobar(r.allSatisfy { $0.afuera == 0 && $0.quieto < 300 }, "el muro no deja salir ni atrapa · \(nivel.nombre) · \(t.nombre) \(r.map(\.quieto).max()!)")
    }
}
// A fondo y contra el muro, en cualquier dirección y con cualquier carro.
for t in [Pista.Tipo.ovalo, .ocho, .montana, .mia] {
    var peorSalida = 0.0
    for nivel in Nivel.allCases { for giro in [-1.0, -0.3, 0, 0.3, 1] {
        var b = Juego(carros: [Carro.con(id: "formula")], pista: nuevo(t).pista, salida: Punto(x: 735, y: 30), nivel: nivel)
        correr(&b, 12) { _ in }
        b.autos[0].piloto = false
        b.autos[0].mando = Mando(giro: giro, acelerar: true)
        correr(&b, 8) { peorSalida = max(peorSalida, $0.pista.cercano($0.autos[0].punto).distancia - $0.pista.medioAncho) }
    } }
    comprobar(peorSalida < 1, "nadie atraviesa el muro · \(t.nombre) (\(Int(peorSalida)))")
}
var enParrilla = Juego(carros: ["rayo", "gt", "copa", "potro"].map(Carro.con(id:)), pista: nuevo(.ovalo).pista, salida: Punto(x: 735, y: 30))
correr(&enParrilla, Auto.duracionSalida)
comprobar(enParrilla.autos.allSatisfy { a in
    let q = enParrilla.pista.cercano(a.punto)
    return q.distancia < enParrilla.pista.medioAncho * 0.6 && cos(a.rumbo - enParrilla.pista.sentido(q.indice)) > 0.95 && a.escala < 0.7
}, "en una pista todos caen adentro, derechos y más pequeños")
comprobar((0..<4).allSatisfy { i in (0..<i).allSatisfy { enParrilla.autos[i].punto.distancia(enParrilla.autos[$0].punto) > Auto.radio * 2 * 0.6 } }, "en la parrilla nadie sale encima de otro")
comprobar(nuevo(.libre).autos[0].talla == 1 && nuevo(.ovalo).pista.talla < 1, "en el escritorio libre el carro sigue de su tamaño")
var parado = Juego(carros: [Carro.todos[0]], pista: nuevo(.ovalo).pista, salida: Punto(x: 735, y: 30))
correr(&parado, 1); parado.autos[0].piloto = false; correr(&parado, 6)
comprobar(parado.autos[0].velocidad < 30 && !parado.parqueado(en: parado.autos[0].punto), "en una pista, frenar no cierra la carrera")
comprobar(Reto.esViejo("x DR1.abc") && !Reto.esViejo(reto.codigo) && Reto(mensaje: reto.codigo.replacingOccurrences(of: "DR2.", with: "DR1.")) == nil, "un reto de la versión anterior se reconoce y no se mezcla")

// La red del teléfono: un corte corto no molesta a nadie, uno largo sí se avisa.
var corte = Corte()
comprobar(corte.cambio(ahora: "10.0.0.2", antes: "10.0.0.2", abierto: true) == .nada, "la misma red no reinicia el control")
comprobar(corte.cambio(ahora: nil, antes: "10.0.0.2", abierto: true) == .esperar(1) && corte.vencio(1, ahora: nil, antes: "10.0.0.2"), "sin red se espera antes de quitar los códigos")
comprobar(corte.cambio(ahora: nil, antes: "10.0.0.2", abierto: true) == .nada && corte.vencio(1, ahora: nil, antes: "10.0.0.2"), "otro aviso del mismo corte no vuelve a empezar la cuenta")
comprobar(corte.cambio(ahora: "10.0.0.2", antes: "10.0.0.2", abierto: true) == .nada && !corte.vencio(1, ahora: nil, antes: "10.0.0.2"), "si la red vuelve a tiempo, todo sigue igual")
comprobar(corte.cambio(ahora: nil, antes: "10.0.0.2", abierto: true) == .esperar(2) && !corte.vencio(1, ahora: nil, antes: "10.0.0.2") && corte.vencio(2, ahora: nil, antes: "10.0.0.2"), "un segundo corte cuenta desde cero")
comprobar(!corte.vencio(2, ahora: "10.0.0.2", antes: "10.0.0.2") && !corte.vencio(2, ahora: nil, antes: "10.0.0.2"), "si la red volvió sin avisar, nadie se desconecta")
comprobar(corte.cambio(ahora: nil, antes: "10.0.0.2", abierto: true) == .esperar(3), "y el corte siguiente se vuelve a contar")
corte.olvidar()
comprobar(!corte.vencio(3, ahora: nil, antes: "10.0.0.2") && corte.cambio(ahora: nil, antes: "10.0.0.2", abierto: true) == .esperar(4), "apagar el control borra la cuenta que venía")
comprobar(corte.vencio(4, ahora: "10.0.0.7", antes: "10.0.0.2") && !corte.vencio(4, ahora: nil, antes: "10.0.0.2"), "si la red volvió sin avisar con otra dirección, los códigos se renuevan")
comprobar(corte.cambio(ahora: "10.0.0.2", antes: nil, abierto: false) == .abrir, "después de un corte largo se abre otra vez")
comprobar(corte.cambio(ahora: "10.0.0.7", antes: "10.0.0.2", abierto: true) == .abrir, "con otra dirección se abre otra vez")

// Un pulgar en el teléfono: ve tarde, corrige de más y no cae donde quiere. En Fácil no puede vivir contra el muro.
func pulgar(_ p: Pista, _ carro: Carro) -> (vueltas: Int, muro: Double) {
    let c = p.centro
    var j = Juego(carros: [carro], pista: p, salida: Punto(x: 735, y: 30)), visto: [(Punto, Double, Double)] = []
    var k = -1, x = 0.0, meta = 0.0, vueltas = 0, antes: Double?, muro = 0, azar: UInt64 = 77
    for q in 0..<2700 {
        let a = j.autos[0]
        visto.append((a.punto, a.velocidad > 50 ? atan2(a.vy, a.vx) : a.rumbo, a.velocidad))
        if q % 6 == 0 && !a.saliendo {
            let (d, va, v) = visto[max(0, visto.count - 17)]
            k = k < 0 || c[k].distancia(d) > 300 ? p.cercano(d).indice : p.cercano(d, cerca: k).indice
            let m = c[p.seguir(k, 100 + v * 0.22)], f = atan2(m.y - d.y, m.x - d.x) - va, e = atan2(sin(f), cos(f))
            azar = azar &* 6364136223846793005 &+ 1442695040888963407
            meta = min(max(e / 0.7 + (Double(azar >> 40) / Double(1 << 24) - 0.5) * 0.3, -1), 1)
        }
        x += min(max(meta - x, -0.13), 0.13)
        j.autos[0].piloto = a.saliendo
        j.autos[0].mando = Mando(giro: x, acelerar: true)
        j.avanzar(1.0 / 60)
        if let u = j.autos[0].crono.ultima, u != antes { antes = u; vueltas += 1 }
        if p.cercano(j.autos[0].punto).distancia > p.medioAncho - 20 { muro += 1 }
    }
    return (vueltas, Double(muro) / 27)
}
for t in [Pista.Tipo.ovalo, .ocho, .montana, .mia] {
    let r = Carro.todos.map { pulgar(nuevo(t).pista, $0) }
    comprobar(r.allSatisfy { $0.vueltas >= 2 && $0.muro < 25 }, "con un pulgar torpe, en Fácil el carro va por la calle · \(t.nombre) (muro \(r.map { Int($0.muro) }) %)")
}
var conFreno = Juego(carros: [Carro.todos[0]], pista: nuevo(.ovalo).pista, salida: Punto(x: 735, y: 30)), deLado = [0, 0]
for q in 0..<1200 {
    let conMano = q >= 600 && q % 90 < 45
    conFreno.autos[0].piloto = conFreno.autos[0].saliendo
    conFreno.autos[0].mando = Mando(giro: conMano ? 0.6 : 0, acelerar: true, frenoDeMano: conMano)
    conFreno.avanzar(1.0 / 60)
    if conFreno.autos[0].derrapando { deLado[q / 600] += 1 }
}
comprobar(deLado[1] > 100 && deLado[1] > deLado[0], "en Fácil el freno de mano sigue soltando la cola \(deLado)")

// Choques: se cuentan por vuelta y, si uno quiere, cada uno suma un segundo.
/// Da vueltas a mano, solo con el gas, y devuelve cada vuelta con sus choques.
func vueltas(_ t: Pista.Tipo, _ objetos: [Objeto], castigo: Double, piloto: Bool = false) -> [(tiempo: Double, choques: Int)] {
    var j = Juego(carros: [Carro.todos[0]], pista: nuevo(t).pista, objetos: objetos, salida: Punto(x: 735, y: 30), castigo: castigo), r: [(Double, Int)] = []
    for _ in 0..<(40 * 60) {
        j.autos[0].piloto = piloto || j.autos[0].saliendo
        j.autos[0].mando = Mando(acelerar: true)
        j.avanzar(1.0 / 60)
        if let u = j.autos[0].crono.ultima, u != r.last?.0 { r.append((u, j.autos[0].crono.ultimosChoques)) }
    }
    return r
}
let calle = nuevo(.ovalo).pista, choque = calle.centro[calle.centro.count / 4]
let muralla = [Objeto(tipo: .llantas, x: choque.x, y: choque.y)], conito = [Objeto(tipo: .cono, x: choque.x, y: choque.y)]
let limpias = vueltas(.ovalo, [], castigo: 0), golpeadas = vueltas(.ovalo, muralla, castigo: 0), caras = vueltas(.ovalo, muralla, castigo: 1)
comprobar(limpias.count >= 2 && limpias.allSatisfy { $0.choques == 0 }, "manejando limpio no hay choques \(limpias.map(\.choques))")
comprobar(!golpeadas.isEmpty && golpeadas.allSatisfy { (1...4).contains($0.choques) }, "estrellarse contra las llantas cuenta, y un golpe es uno solo \(golpeadas.map(\.choques))")
comprobar(golpeadas.count == caras.count && zip(golpeadas, caras).allSatisfy { abs($1.tiempo - $0.tiempo - Double($0.choques)) < 1e-6 && $0.choques == $1.choques }, "si suman, cada choque vale un segundo exacto; si no, el tiempo no cambia")
comprobar(vueltas(.ovalo, conito, castigo: 0).reduce(0) { $0 + $1.choques } == 1, "un cono tumbado cuenta una vez, no cada vez que se pisa")
let fila = (0..<3).map { k in let c = calle.centro[calle.seguir(calle.centro.count / 4, Double(k) * 45)]; return Objeto(tipo: .cono, x: c.x, y: c.y) }
comprobar(vueltas(.ovalo, fila, castigo: 0).first?.choques == 3, "tres conos seguidos son tres choques")
comprobar(vueltas(.ovalo, muralla, castigo: 1, piloto: true).isEmpty, "el piloto automático no suma choques")
var marcador = Cronometro()
marcador.castigo = 1
marcador.chocar()
comprobar(marcador.choques == 0 && marcador.corrido(5) == nil, "antes de la meta no se cuentan")
comprobar(Cronometro.contados(0) == "sin choques" && Cronometro.contados(1) == "1 choque" && Cronometro.contados(4) == "4 choques", "los choques se leen bien")
let conGolpes = Reto(centro: reto.centro, angosta: true, objetos: [], tiempo: 14, carro: "gt", choques: 3, suman: true)
comprobar(Reto(mensaje: conGolpes.codigo)?.choques == 3 && Reto(mensaje: conGolpes.codigo)?.suman == true && leido?.choques == 0 && leido?.suman == false, "el reto dice cuántos choques tuvo y si sumaban")

// La biblioteca. Las que vienen con el juego se pueden correr de verdad, en la pantalla de un portátil y en una grande.
var informe = [[(Bool, String)]](repeating: [], count: PistaLista.todas.count)
let candado = NSLock()
DispatchQueue.concurrentPerform(iterations: PistaLista.todas.count) { q in
    let l = PistaLista.todas[q]
    var r: [(Bool, String)] = []
    for (w, h) in [(1470.0, 956.0), (2560.0, 1080.0)] {
        let p = Pista(.mia, ancho: w, alto: h, piso: 80, techo: 30, guia: l.guia, angosta: l.angosta), donde = "\(l.nombre) · \(Int(w))×\(Int(h))"
        r.append((p.centro.allSatisfy { $0.x > p.medioAncho && $0.x < w - p.medioAncho && $0.y > 80 + p.medioAncho * 0.9 && $0.y < h - 30 - p.medioAncho * 0.9 }, "cabe en la pantalla · " + donde))
        // En una pantalla grande la vuelta es más larga.
        let f = Carro.todos.map { principiante(p, $0, .facil, segundos: w > 2000 ? 100 : 45) }, d = Carro.todos.map { pulgar(p, $0) }
        r.append((f.allSatisfy { $0.vueltas >= 1 && $0.afuera == 0 && $0.quieto < 60 }, "un principiante la completa con cualquier carro · \(donde) \(f.map(\.vueltas))"))
        r.append((d.allSatisfy { $0.muro < 35 }, "con el pulgar va por la calle · \(donde) (muro \(d.map { Int($0.muro) }) %)"))
        let s = [Nivel.medio, .pro].flatMap { n in ["rayo", "formula", "helados"].map { principiante(p, Carro.con(id: $0), n) } }
        r.append((s.allSatisfy { $0.afuera == 0 && $0.quieto < 300 }, "en Medio y Pro nadie se sale ni queda atrapado · \(donde) \(s.map(\.quieto).max()!)"))
        let solos = Carro.todos.map { c -> Int in
            var j = Juego(carros: [c], pista: p, salida: Punto(x: w / 2, y: 30)), zonas = Set<Int>()
            correr(&j, 40) { zonas.insert($0.pista.cercano($0.autos[0].punto).indice * 12 / p.centro.count) }
            return zonas.count
        }
        r.append((solos.allSatisfy { $0 == 12 }, "el piloto automático le da la vuelta · \(donde)"))
    }
    candado.lock(); informe[q] = r; candado.unlock()
}
for r in informe.joined() { comprobar(r.0, r.1) }

// Lo guardado: la pista que ya existía no se pierde, y borrar una no toca las otras.
let cajon = "dockdrifter-pruebas-\(UUID().uuidString)", prueba = UserDefaults(suiteName: cajon)!
Taller.caja = prueba
comprobar(Taller.mias.isEmpty && Taller.activa.isEmpty, "sin pistas dibujadas la biblioteca empieza vacía")
prueba.set(trazo.map { [$0.x, $0.y] }, forKey: "trazo")
prueba.set(Data(#"[{"tipo":"cono","x":0.5,"y":0.25,"rumbo":0}]"#.utf8), forKey: "objetos-mia")
prueba.set(21.5, forKey: "vuelta-mia"); prueba.set("gt", forKey: "vuelta-carro-mia")
prueba.set(33.25, forKey: "vuelta-mia-1"); prueba.set("copa", forKey: "vuelta-carro-mia-1")
comprobar(Taller.mias.count == 1 && Taller.forma().trazo.count == trazo.count && Taller.objetos(.mia, 1, 1).count == 1, "la pista de antes pasa a la biblioteca con sus conos")
comprobar(Taller.record(.mia, .facil)?.tiempo == 21.5 && Taller.record(.mia, .facil)?.carro == "gt" && Taller.record(.mia, .medio)?.tiempo == 33.25 && Taller.record(.mia, .pro) == nil, "y con el tiempo de cada nivel")
let primera = Taller.activa
Taller.nueva()
comprobar(Taller.activa.isEmpty && Taller.mias.count == 1 && Taller.objetos(.mia, 1, 1).isEmpty && Taller.record(.mia, .facil) == nil, "una pista nueva empieza en blanco y no entra hasta dibujarla")
Taller.dibujar(trazo.reversed())
Taller.guardar([Objeto(tipo: .turbo, x: 0.2, y: 0.2)], .mia, 1, 1)
Taller.anotar(9.5, Carro.todos[0], .mia, .facil)
let segunda = Taller.activa
comprobar(Taller.mias.map(\.nombre) == ["Mi pista", "Mi pista 2"] && segunda != primera && Taller.record(.mia, .facil, primera)?.tiempo == 21.5 && Taller.record(.mia, .facil)?.tiempo == 9.5, "cada pista tiene su nombre y sus tiempos")
Taller.bautizar(segunda, "  La   del\nbarrio  "); Taller.bautizar(primera, "   ")
comprobar(Taller.mias.map(\.nombre) == ["Mi pista", "La del barrio"], "se le cambia el nombre, y uno vacío no cuenta")
Taller.dibujar(trazo)
comprobar(Taller.mias.count == 2 && Taller.record(.mia, .facil) == nil && Taller.record(.mia, .facil, primera)?.tiempo == 21.5, "volver a dibujar una solo borra los tiempos de esa")
Taller.activa = primera
Taller.borrar(segunda)
comprobar(Taller.activa == primera && Taller.mias.count == 1 && Taller.objetos(.mia, 1, 1).count == 1 && prueba.object(forKey: "objetos-mia-" + segunda) == nil, "borrar otra no toca la que estás usando")
Taller.reto = reto; Taller.guardar(reto.objetos, .reto, 1, 1)
Taller.quedarseConElReto()
comprobar(Taller.mia?.nombre == "Pista de un amigo" && Taller.mia?.angosta == true && Taller.objetos(.mia, 1, 1).count == 2 && Taller.forma().trazo.count > 40, "la pista de un amigo se puede guardar")
Taller.borrarReto()
comprobar(Taller.reto == nil && Taller.objetos(.reto, 1, 1).isEmpty && Taller.mias.count == 2, "borrar el reto deja la copia guardada")
Taller.activa = "bota"
Taller.anotar(15, Carro.todos[0], .mia, .pro)
comprobar(Taller.nombre == "La Bota" && Taller.forma().trazo.isEmpty && !Taller.forma().guia.isEmpty && Taller.record(.mia, .pro, "bota")?.tiempo == 15, "una de las listas guarda tus tiempos")
Taller.borrar("bota")
comprobar(Taller.activa == "bota" && Taller.record(.mia, .pro)?.tiempo == 15, "las que vienen con el juego no se borran")
for m in Taller.mias { Taller.borrar(m.id) }
Taller.activa = primera
comprobar(Taller.mias.isEmpty && Taller.activa.isEmpty, "borrada la última, la pista de antes no revive")
// Cada carro guarda su propio tiempo en cada pista, y el de la pista sigue siendo el mejor de todos.
let (carroA, carroB) = (Carro.todos[0], Carro.todos[1])
prueba.set(30.0, forKey: "vuelta-ocho"); prueba.set(carroA.id, forKey: "vuelta-carro-ocho"); prueba.set(1, forKey: "vuelta-choques-ocho")
comprobar(Taller.record(.ocho, .facil, de: carroA)?.tiempo == 30 && Taller.record(.ocho, .facil, de: carroB) == nil, "el tiempo guardado antes cuenta para el carro que lo hizo")
comprobar(Taller.anotar(25, carroB, .ocho, .facil), "un carro nuevo guarda su tiempo")
comprobar(Taller.record(.ocho, .facil)?.carro == carroB.id && Taller.record(.ocho, .facil, de: carroA)?.tiempo == 30 && Taller.record(.ocho, .facil, de: carroA)?.choques == 1, "y no borra el del otro carro")
comprobar(Taller.anotar(28, carroA, .ocho, .facil) && Taller.record(.ocho, .facil, de: carroA)?.tiempo == 28 && Taller.record(.ocho, .facil)?.tiempo == 25, "un carro mejora lo suyo aunque no sea el mejor de la pista")
comprobar(!Taller.anotar(29, carroA, .ocho, .facil) && Taller.record(.ocho, .facil, de: carroA)?.tiempo == 28, "una vuelta más lenta no cambia nada")
comprobar(Taller.record(.ocho, .medio, de: carroA) == nil && Taller.record(.ocho, .facil, suman: true, de: carroA) == nil, "el tiempo de cada carro también va por nivel y por choques")
Taller.olvidarRecord(.ocho)
comprobar(Taller.record(.ocho, .facil) == nil && Carro.todos.allSatisfy { Taller.record(.ocho, .facil, de: $0) == nil }, "si la pista cambia, se olvidan los de todos los carros")
Taller.anotar(20, Carro.todos[0], .ovalo, .facil, choques: 2)
Taller.anotar(22, Carro.todos[1], .ovalo, .facil, suman: true, choques: 1)
comprobar(Taller.record(.ovalo, .facil)?.tiempo == 20 && Taller.record(.ovalo, .facil)?.choques == 2 && Taller.record(.ovalo, .facil, suman: true)?.tiempo == 22 && Taller.record(.ovalo, .facil, suman: true)?.choques == 1, "los tiempos con choques sumados van aparte")
prueba.set(18.0, forKey: "vuelta-ocho")
comprobar(Taller.record(.ocho, .facil)?.tiempo == 18 && Taller.record(.ocho, .facil)?.choques == nil, "un tiempo de antes sigue valiendo, sin inventarle choques")
Taller.olvidarRecord(.ovalo)
comprobar(Taller.record(.ovalo, .facil) == nil && Taller.record(.ovalo, .facil, suman: true) == nil, "al volver a dibujar se borran los dos")
comprobar(Set(PistaLista.todas.map(\.id)).count == PistaLista.todas.count, "cada pista lista tiene su propio nombre interno")
prueba.removePersistentDomain(forName: cajon)

exit(fallas == 0 ? 0 : 1)
