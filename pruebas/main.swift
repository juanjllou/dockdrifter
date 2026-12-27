import Foundation

var fallas = 0
func comprobar(_ ok: Bool, _ que: String) {
    print(ok ? "ok    " : "FALLA ", que)
    if !ok { fallas += 1 }
}

func correr(_ j: inout Juego, _ segundos: Double, _ mando: Mando) -> Bool {
    var derrapo = false
    j.mando = mando
    for _ in 0..<Int(segundos * 60) {
        j.avanzar(1.0 / 60)
        derrapo = derrapo || j.derrapando
    }
    return derrapo
}

var j = Juego()
_ = correr(&j, 1, Mando())
comprobar(j.velocidad == 0, "sin teclas el carro no se mueve")

let derrapeRecto = correr(&j, 1, Mando(acelerar: true))
comprobar(j.x > 50 && j.velocidad > 100, "acelerar lo mueve hacia adelante")
comprobar(!derrapeRecto && j.marcas.isEmpty, "en recta no derrapa")

let derrapeCurva = correr(&j, 0.8, Mando(giro: 1, acelerar: true, frenoDeMano: true))
comprobar(derrapeCurva && !j.marcas.isEmpty, "girar con freno de mano derrapa y deja marcas")

_ = correr(&j, 6, Mando())
comprobar(j.humo.isEmpty, "el humo se desvanece")

var adentro = true
var k = Juego()
for i in 0..<1800 {
    k.mando = Mando(giro: (i / 200) % 2 == 0 ? 1 : -0.3, acelerar: true)
    k.avanzar(1.0 / 60)
    let s = k.pista.separacion(x: k.x, y: k.y)
    adentro = adentro && abs(s.fuera) <= k.pista.medioAncho
}
comprobar(adentro, "30 s a fondo y nunca se sale de la pista")
comprobar(k.marcas.count <= 500, "las marcas tienen tope")

k.reiniciar()
comprobar(k.velocidad == 0 && k.marcas.isEmpty, "R reinicia")

exit(fallas == 0 ? 0 : 1)
