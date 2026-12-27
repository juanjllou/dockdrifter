// Lógica del juego: la misma de src/Juego.swift, línea por línea, con el eje Y hacia arriba. pruebas/igual.js la compara con corridas grabadas del Mac.
(function (raiz) {
const { min, max, abs, sin, cos, atan2, exp, sqrt, PI, hypot } = Math
const tope = (v, a, b) => min(max(v, a), b)
const dist = (a, b) => sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y))
const recto = a => atan2(sin(a), cos(a))
const Mando = m => ({ giro: 0, acelerar: false, frenar: false, frenoDeMano: false, ...m })
const NIVELES = [
  { nombre: 'Fácil', dice: 'Gira y derrapa solo. Nunca hace trompo.' },
  { nombre: 'Medio', dice: 'Toca el freno o el freno de mano en la curva para soltar la cola; con gas la sostienes.' },
  { nombre: 'Pro', dice: 'Frena antes de la curva, suelta la cola, dale gas y contravolantea. Si te pasas, trompo.' }]

const CARROS = [
  ['rayo', 'Horizonte R', 'Equilibrado', 470, 560, 7.5, 2.2],
  ['panda', 'Tofu Ocho-Seis', 'Liviano, puro derrape', 390, 480, 5.5, 1.6],
  ['turbo', 'Sopra Turbo', 'El más rápido en recta', 540, 660, 6.8, 2.0],
  ['muscle', 'Camarón V8', 'Fuerte y coleador', 560, 590, 5.0, 1.7],
  ['super', 'Toro Lambrusco', 'Pegado al piso', 520, 630, 9.5, 2.9],
  ['formula', 'Ferroni Uno', 'Rápido, pegado al piso', 560, 660, 9.5, 2.9],
  ['gt', 'Porchetta 9-Once', 'De pista, alerón gigante', 540, 640, 9.0, 2.6],
  ['cupe', 'Bávaro Cuatro', 'Fino y potente', 520, 620, 7.8, 2.1],
  ['potro', 'Mesteño GT', 'Puro motor', 560, 610, 5.6, 1.8],
  ['camioneta', 'Fuerte Centella', 'Callejera, cola liviana', 530, 580, 5.2, 1.7],
  ['copa', 'Relámpago Siete', 'De carreras, número 7', 550, 650, 7.2, 2.0],
  ['helados', 'El Heladero', 'Se va de cola', 450, 500, 5.0, 1.6],
].map(([id, nombre, estilo, potencia, maxima, agarre, agarreDerrape]) => ({ id, nombre, estilo, potencia, maxima, agarre, agarreDerrape }))
const carro = id => CARROS.find(c => c.id === id) || CARROS[0]

const MONTANA = [[0, .5], [.05, .92], [.22, .98], [.34, .66], [.5, .48], [.65, .68], [.78, .98], [.95, .92], [1, .5], [.93, .06], [.7, 0], [.5, .05], [.3, 0], [.07, .06]]
const PISTAS = [
  { id: 'libre', nombre: 'Escritorio libre' }, { id: 'ovalo', nombre: 'Óvalo rojo' }, { id: 'ocho', nombre: 'El ocho' }, { id: 'montana', nombre: 'Montaña', angosta: true, guia: MONTANA },
  { id: 'triangulo', nombre: 'El Triángulo', guia: [[0, .22], [.035, .06], [.12, 0], [.5, 0], [.88, 0], [.965, .06], [1, .22], [.92, .45], [.67, .86], [.5, 1], [.33, .86], [.08, .45]] },
  { id: 'herradura', nombre: 'La Herradura', guia: [[0, .5], [0, .24], [.04, .07], [.13, 0], [.5, 0], [.87, 0], [.96, .07], [1, .24], [1, .5], [1, .78], [.97, .94], [.9, 1], [.83, .94], [.8, .78], [.76, .58], [.66, .46], [.5, .42], [.34, .46], [.24, .58], [.2, .78], [.17, .94], [.1, 1], [.03, .94], [0, .78]] },
  { id: 'bota', nombre: 'La Bota', guia: [[0, .5], [0, .22], [.03, .06], [.12, 0], [.5, 0], [.87, 0], [.97, .07], [1, .23], [.97, .39], [.87, .46], [.65, .46], [.5, .5], [.41, .62], [.36, .78], [.28, .94], [.17, 1], [.05, .94], [0, .76]] },
  { id: 'hueso', nombre: 'El Hueso', guia: [[0, .5], [.03, .9], [.17, 1], [.3, .86], [.42, .7], [.58, .7], [.7, .86], [.83, 1], [.97, .9], [1, .5], [.97, .1], [.83, 0], [.7, .14], [.58, .3], [.42, .3], [.3, .14], [.17, 0], [.03, .1]] },
  { id: 'cadena', nombre: 'La Cadena', angosta: true, guia: [[0, .5], [.03, .82], [.12, .97], [.22, .86], [.333, .5], [.42, .16], [.5, .05], [.58, .16], [.667, .5], [.78, .86], [.88, .97], [.97, .82], [1, .5], [.97, .18], [.88, .03], [.78, .14], [.667, .5], [.58, .84], [.5, .95], [.42, .84], [.333, .5], [.22, .14], [.12, .03], [.03, .18]] },
  { id: 'serpiente', nombre: 'La Serpiente', guia: [[0, .5], [0, .22], [.035, .06], [.14, 0], [.2, .021], [.26, .07], [.32, .119], [.38, .14], [.44, .119], [.5, .07], [.56, .021], [.62, 0], [.68, .021], [.74, .07], [.8, .119], [.86, .14], [.965, .06], [1, .22], [1, .5], [1, .78], [.965, .94], [.86, 1], [.8, .979], [.74, .93], [.68, .881], [.62, .86], [.56, .881], [.5, .93], [.44, .979], [.38, 1], [.32, .979], [.26, .93], [.2, .881], [.14, .86], [.035, .94], [0, .78]] },
  { id: 'premio', nombre: 'Gran Premio', angosta: true, guia: [[0, .5], [0, .22], [.03, .06], [.11, 0], [.5, 0], [.88, 0], [.96, .05], [1, .165], [.96, .28], [.88, .33], [.68, .33], [.5, .33], [.42, .38], [.38, .5], [.42, .62], [.5, .67], [.68, .67], [.88, .67], [.96, .72], [1, .835], [.96, .95], [.88, 1], [.5, 1], [.11, 1], [.03, .94], [0, .78]] },
]

/** Catmull-Rom cerrado: une los puntos guía con curvas. */
function suavizar(p, pasos = 14) {
  const n = p.length, r = []
  for (let i = 0; i < n; i++) {
    const a = p[(i + n - 1) % n], b = p[i], c = p[(i + 1) % n], d = p[(i + 2) % n]
    for (let k = 0; k < pasos; k++) {
      const t = k / pasos, t2 = t * t, t3 = t2 * t
      const eje = (a, b, c, d) => .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (3 * b - a - 3 * c + d) * t3)
      r.push({ x: eje(a.x, b.x, c.x, d.x), y: eje(a.y, b.y, c.y, d.y) })
    }
  }
  return r
}

/** La línea del centro, cerrada, más un ancho. Sin línea = todo el escritorio. `trazo`: puntos de 0 a 1, para el reto de un amigo. */
class Pista {
  constructor(id, ancho, alto, piso = 0, techo = 0, trazo = null, angosta = false) {
    const lista = PISTAS.find(p => p.id === id) || {}
    Object.assign(this, { id, ancho, alto, angosta: angosta || !!lista.angosta })
    const util = alto - piso - techo, lado = min(ancho, util), medio = lado * (this.angosta ? .075 : .095), orilla = medio + lado * .03
    const rx = ancho / 2 - orilla, ry = util / 2 - orilla, cx = ancho / 2, cy = piso + util / 2
    this.medioAncho = medio
    if (trazo) this.centro = trazo.map(q => ({ x: q.x * ancho, y: q.y * alto }))
    else if (lista.guia) this.centro = suavizar(lista.guia.map(q => ({ x: orilla + q[0] * 2 * rx, y: piso + orilla + q[1] * 2 * ry })))
    else if (id === 'ovalo') {
      const f = v => (v < 0 ? -1 : 1) * Math.pow(abs(v), .62)
      this.centro = Array.from({ length: 160 }, (_, i) => { const t = i / 160 * 2 * PI; return { x: cx + rx * f(cos(t)), y: cy + ry * f(sin(t)) } })
    } else if (id === 'ocho') this.centro = Array.from({ length: 200 }, (_, i) => { const t = i / 200 * 2 * PI; return { x: cx + rx * cos(t), y: cy + ry * sin(2 * t) } })
    else this.centro = []
  }
  get borde() { return max(2, this.medioAncho * .18) }
  get libre() { return !this.centro.length }
  get talla() { return this.libre ? 1 : .6 }
  sentido(i) { const c = this.centro, n = c.length, a = c[(i + n - 1) % n], b = c[(i + 1) % n]; return atan2(b.y - a.y, b.x - a.x) }
  seguir(i, metros) {
    const c = this.centro, n = c.length, paso = metros < 0 ? n - 1 : 1
    let k = i, falta = abs(metros)
    for (let v = 0; v < n && falta > 0; v++) { const s = (k + paso) % n; falta -= dist(c[k], c[s]); k = s }
    return k
  }
  cercano(p, cerca = null) {
    const c = this.centro, n = c.length, m = cerca === null ? n : min(25, n)
    let punto = p, distancia = Infinity, indice = 0
    for (let v = 0; v < m; v++) {
      const i = cerca === null ? v : (cerca + n - 12 + v) % n, a = c[i], b = c[(i + 1) % n], dx = b.x - a.x, dy = b.y - a.y, largo = dx * dx + dy * dy
      const t = largo === 0 ? 0 : tope(((p.x - a.x) * dx + (p.y - a.y) * dy) / largo, 0, 1), q = { x: a.x + dx * t, y: a.y + dy * t }, d = dist(p, q)
      if (d < distancia) { punto = q; distancia = d; indice = i }
    }
    return { punto, distancia, indice }
  }
  /** El sitio con menos calle debajo para poner un letrero de ese tamaño. */
  claro(w, h) {
    let mejor = { x: this.ancho / 2, y: this.alto / 2 }, cuanto = -Infinity
    for (let fila = 0; fila <= 10; fila++) for (let col = 0; col <= 12; col++) {
      const p = { x: w / 2 + 20 + (this.ancho - w - 40) * col / 12, y: h / 2 + 110 + (this.alto - h - 170) * fila / 10 }
      let libre = Infinity
      for (const u of [-.5, -.25, 0, .25, .5]) for (const v of [-.5, 0, .5]) libre = min(libre, this.cercano({ x: p.x + w * u, y: p.y + h * v }).distancia)
      libre = min(libre, this.medioAncho + this.borde * 2 + 30) - dist(p, { x: this.ancho / 2, y: this.alto / 2 }) * .001
      if (libre > cuanto) { mejor = p; cuanto = libre }
    }
    return mejor
  }
}

/** Mide vueltas completas. La vuelta empieza y termina en la meta, y cortar camino no cuenta. */
class Cronometro {
  constructor(castigo = 0) { Object.assign(this, { lugar: null, avance: 0, inicio: null, ultima: null, mejor: null, castigo, choques: 0, ultimosChoques: 0 }) }
  chocar() { if (this.inicio !== null) this.choques++ }
  corrido(t) { return this.inicio === null ? null : t - this.inicio + this.castigo * this.choques }
  soltar() { this.lugar = null; this.inicio = null; this.avance = 0; this.choques = 0 }
  seguir(p, tiempo, pista) {
    const c = pista.centro, n = c.length, limite = pista.medioAncho * 1.3
    if (n <= 40) return
    if (this.lugar !== null) {
      const i = this.lugar
      let k = (i - 12 + n) % n
      for (let v = -11; v <= 12; v++) { const j = (i + v + n) % n; if (dist(c[j], p) < dist(c[k], p)) k = j }
      if (dist(c[k], p) < limite) {
        let d = k - i
        if (d > (n / 2 | 0)) d -= n; else if (d < -(n / 2 | 0)) d += n
        this.avance += d
        this.lugar = k
        if (abs(this.avance) >= n && this.inicio !== null) {
          const t = tiempo - this.inicio + this.castigo * this.choques
          this.ultimosChoques = this.choques; this.choques = 0
          this.ultima = t
          this.mejor = min(this.mejor ?? t, t)
          this.inicio = tiempo
          this.avance = 0
        }
        return
      }
    }
    const k = masCerca(c, p)
    if (k < 3 && dist(c[k], p) < limite) { this.lugar = k; this.avance = 0; this.inicio = tiempo; this.choques = 0 }
  }
}
const centesimas = s => Math.floor(s * 100 + 1e-6)
const dos = n => String(n).padStart(2, '0')
function texto(s) { const c = centesimas(s); return c >= 6000 ? `${c / 6000 | 0}:${dos((c / 100 | 0) % 60)},${dos(c % 100)}` : `${c / 100 | 0},${dos(c % 100)}` }
const contados = n => n === 0 ? 'sin choques' : n === 1 ? '1 choque' : n + ' choques'
function masCerca(c, p, donde = null) {
  let k = donde ? donde[0] : 0
  if (donde) { for (const j of donde) if (dist(c[j], p) < dist(c[k], p)) k = j } else for (let j = 1; j < c.length; j++) if (dist(c[j], p) < dist(c[k], p)) k = j
  return k
}

// Lo que hay sobre la pantalla. Los conos vuelan; llantas y barreras frenan; el turbo empuja.
const TIPOS = ['cono', 'llantas', 'barrera', 'turbo'], RADIO = { cono: 11, llantas: 27, barrera: 9, turbo: 34 }, LARGO = 42
const Objeto = (tipo, x, y, rumbo = 0) => ({ tipo, x, y, rumbo, vx: 0, vy: 0, vueltas: 0, tumbado: false })
function puntoDe(o, p, talla) {
  if (o.tipo !== 'barrera') return { x: o.x, y: o.y }
  const t = tope((p.x - o.x) * cos(o.rumbo) + (p.y - o.y) * sin(o.rumbo), -LARGO * talla, LARGO * talla)
  return { x: o.x + cos(o.rumbo) * t, y: o.y + sin(o.rumbo) * t }
}

const HUMO = .9, SALIDA = .8, RADIO_CARRO = 27, ANGULO = .85
class Auto {
  constructor(carro, salida, rumbo, nivel = 0, talla = 1, castigo = 0, parrilla = null) {
    Object.assign(this, { carro, nivel, talla, parrilla, desde: salida, desdeRumbo: rumbo, x: salida.x, y: salida.y, rumbo, vx: cos(rumbo) * 230, vy: sin(rumbo) * 230,
      mando: Mando(), mandoActual: Mando(), piloto: true, tiempo: 0, ruedas: null, humo: [], apoyo: 1, lugar: null, crono: new Cronometro(castigo), golpeado: -9,
      cola: false, trompo: false, vira: 0, volante: 0, esperaHumo: 0, quieto: 0, reversa: 0, turboHasta: -1 })
  }
  get velocidad() { return sqrt(this.vx * this.vx + this.vy * this.vy) }
  get saliendo() { return this.tiempo < SALIDA }
  get conTurbo() { return this.tiempo < this.turboHasta }
  get escala() { const t = min(this.tiempo / SALIDA, 1); return (.3 + .7 * t * t * (3 - 2 * t)) * this.talla }

  paso(dt, pista) {
    this.tiempo += dt
    const p = this.parrilla
    if (p && this.saliendo) {
      const t = this.tiempo / SALIDA, s = t * t * (3 - 2 * t)
      this.x = this.desde.x + (p.x - this.desde.x) * s
      this.y = this.desde.y + (p.y - this.desde.y) * s
      this.rumbo = this.desdeRumbo + recto(p.rumbo - this.desdeRumbo) * s
      this.vx = cos(p.rumbo) * 160
      this.vy = sin(p.rumbo) * 160
      this.mandoActual = Mando({ acelerar: true })
      return
    }
    const m = this.mandoActual = this.saliendo ? Mando({ acelerar: true }) : this.piloto ? this.pilotear(dt, pista) : this.mando
    const giro = this.guiar(tope(m.giro, -1, 1), pista)
    this.apoyo = this.conRiel(pista) && !m.frenoDeMano ? 2.2 : 1
    const conAyuda = this.nivel === 0 || this.piloto || this.saliendo
    if (conAyuda) { this.cola = false; this.trompo = false; this.vira = 0; this.volante = 0; this.manejarFacil(m, giro, dt) } else this.manejarSerio(m, giro, dt)
    this.x += this.vx * dt * this.talla
    this.y += this.vy * dt * this.talla
    const fuera = 55
    if (this.x < -fuera) this.x = pista.ancho + fuera; else if (this.x > pista.ancho + fuera) this.x = -fuera
    if (this.y < -fuera) this.y = pista.alto + fuera; else if (this.y > pista.alto + fuera) this.y = -fuera
    if (this.piloto || this.saliendo) this.crono.soltar(); else this.crono.seguir(this, this.tiempo, pista)
    const lado = abs(-this.vx * sin(this.rumbo) + this.vy * cos(this.rumbo))
    this.dejarRastro(dt, lado > 70 && this.velocidad > 110 && (conAyuda || this.cola || this.trompo))
  }

  manejarFacil(m, giro, dt) {
    const antes = this.vx * cos(this.rumbo) + this.vy * sin(this.rumbo)
    this.rumbo += giro * (m.frenoDeMano ? 3 : 2.6) * tope(antes / 150, -1, 1) * dt
    if (this.velocidad > 90 && antes > 0) {
      const camino = atan2(this.vy, this.vx), abierto = recto(this.rumbo - camino)
      if (abs(abierto) > ANGULO) this.rumbo = camino + (abierto < 0 ? -1 : 1) * ANGULO
    }
    const fx = cos(this.rumbo), fy = sin(this.rumbo), c = this.carro
    let adelante = this.vx * fx + this.vy * fy, lado = -this.vx * fy + this.vy * fx
    if (m.acelerar) adelante += c.potencia * dt
    if (m.frenar) adelante -= 700 * dt
    adelante *= exp(-(m.frenoDeMano ? .8 : m.acelerar ? .55 : 1.2) * dt)
    const forzando = m.frenoDeMano || (abs(giro) > .5 && adelante > c.maxima * .38), ladoAntes = lado
    lado *= exp(-(forzando ? c.agarreDerrape : c.agarre) * this.apoyo * dt)
    if (adelante > 0) adelante = sqrt(adelante * adelante + .8 * (ladoAntes * ladoAntes - lado * lado))
    this.cerrar(adelante, lado, fx, fy, dt)
  }
  cerrar(adelante, lado, fx, fy, dt) {
    const t = this.carro.maxima * (this.tiempo < this.turboHasta ? 1.6 : 1)
    adelante = adelante > t ? t + (adelante - t) * exp(-3 * dt) : max(adelante, -170)
    this.vx = adelante * fx - lado * fy
    this.vy = adelante * fy + lado * fx
  }

  manejarSerio(m, giro, dt) {
    const pro = this.nivel === 2, c = this.carro, antes = this.vx * cos(this.rumbo) + this.vy * sin(this.rumbo)
    let abierto = 0
    if (this.velocidad > 60) abierto = recto(this.rumbo - atan2(this.vy, this.vx))
    const v = this.velocidad
    if (v > 130 && antes > 0 && (m.frenoDeMano || (m.frenar && abs(giro) > .4 && antes > c.maxima * .3))) this.cola = true
    else if (this.cola && !this.trompo && (v < 90 || (abs(abierto) < .12 && (pro || abs(giro) < .5 || !m.acelerar)))) this.cola = false
    this.volante += tope(giro - this.volante, -9 * dt, 9 * dt)
    const rueda = tope(antes / 150, -1, 1), limite = min(1, (pro ? 340 : 420) / max(abs(antes), 1))
    if (!this.cola) this.vira += (this.volante * 2.6 * rueda * limite - this.vira) * min(12 * dt, 1)
    else if (!pro) this.vira = this.volante * 2.7
    else if (this.trompo) this.vira *= exp(-.7 * dt)
    else {
      const empuje = m.frenoDeMano ? 11 : m.acelerar ? 14 : 2
      this.vira += (3 * (this.volante * 2.6 * rueda - this.vira) + empuje * sin(abierto)) * dt
    }
    this.rumbo += this.vira * dt
    abierto += this.vira * dt
    if (!pro && this.cola && v > 90 && abs(abierto) > 1) this.rumbo -= abierto - (abierto < 0 ? -1 : 1)
    if (pro && this.cola && !this.trompo && abs(abierto) > 1.15 && v > 90) { this.trompo = true; this.vira = (abierto < 0 ? -1 : 1) * max(abs(this.vira), 5.5) }

    const fx = cos(this.rumbo), fy = sin(this.rumbo), libre = !this.trompo
    let adelante = this.vx * fx + this.vy * fy, lado = -this.vx * fy + this.vy * fx
    if (m.acelerar && libre) adelante += c.potencia * dt
    if (m.frenar && libre) adelante -= (this.cola ? 260 : 760) * dt
    adelante *= exp(-(m.frenoDeMano ? .9 : m.acelerar ? .55 : 1.2) * dt)
    const ladoAntes = lado
    lado *= exp(-(this.trompo ? 1.7 : this.cola ? c.agarreDerrape : c.agarre * 2.5) * dt)
    if (adelante > 0 && libre) adelante = sqrt(adelante * adelante + (this.cola ? (pro ? .45 : .6) : .8) * (ladoAntes * ladoAntes - lado * lado))
    if (!libre) {
      adelante *= exp(-1.7 * dt)
      if (this.velocidad < 80) { this.trompo = false; this.cola = false; this.vira = 0 }
      this.vx = adelante * fx - lado * fy
      this.vy = adelante * fy + lado * fx
    } else this.cerrar(adelante, lado, fx, fy, dt)
  }

  turbo() {
    if (this.tiempo <= this.turboHasta - .6) return
    this.turboHasta = this.tiempo + 1.1
    this.vx += cos(this.rumbo) * 320
    this.vy += sin(this.rumbo) * 320
  }
  /** Sigue el tramo más próximo; en un cruce (el ocho) solo mira cerca de donde iba. */
  ubicar(pista) {
    const c = pista.centro, n = c.length
    let k = this.lugar === null ? masCerca(c, this) : masCerca(c, this, Array.from({ length: 25 }, (_, v) => (this.lugar + n - 12 + v) % n))
    if (dist(c[k], this) > pista.medioAncho * 1.3) k = masCerca(c, this)
    return this.lugar = k
  }
  conRiel(pista) { return this.nivel === 0 && !this.piloto && !this.saliendo && !pista.libre }
  /** Fácil: el carro sigue la pista solo y quien maneja lo lleva hacia un lado o el otro de la calle. */
  guiar(giro, pista) {
    if (!this.conRiel(pista) || this.velocidad <= 40) return giro
    const i = this.ubicar(pista), v = atan2(this.vy, this.vx)
    if (cos(v - pista.sentido(i)) <= 0) return giro
    const k = pista.seguir(i, 45 + this.velocidad * .2), s = pista.sentido(k), lado = giro * .45 * pista.medioAncho
    const falta = atan2(pista.centro[k].y + cos(s) * lado - this.y, pista.centro[k].x - sin(s) * lado - this.x) - v
    return tope(giro * .2 + tope(recto(falta) * 1.8, -1, 1), -1, 1)
  }
  tumbar() { if (!this.piloto && !this.saliendo) this.crono.chocar() }
  /** Un golpe seco cuenta como choque; ir rozando el muro, no. */
  golpe(fuerza) {
    if (fuerza <= 90 || this.piloto || this.saliendo) return
    if (this.tiempo - this.golpeado > .5) this.crono.chocar()
    this.golpeado = this.tiempo
  }
  /** El muro de la orilla: nadie se sale de la pista. */
  contener(pista) {
    const facil = this.nivel === 0, { punto: q, distancia: d, indice: i } = pista.cercano(this, facil ? this.ubicar(pista) : null)
    const limite = pista.medioAncho + pista.borde * .5 - RADIO_CARRO * this.talla
    if (d <= limite) return
    this.rebotar((q.x - this.x) / d, (q.y - this.y) / d, d - limite, facil || this.piloto ? 1.1 : 1.35)
    const s = pista.sentido(i), hacia = cos(this.rumbo - s) > -.25 ? s : s + PI, t = facil || this.piloto ? .06 : .025
    if (this.mandoActual.acelerar) this.rumbo += tope(recto(hacia - this.rumbo), -t, t)
  }
  /** Apunta un poco más adelante en la pista. Si se atasca contra algo, echa reversa. */
  pilotear(dt, pista) {
    this.quieto = this.velocidad < 40 && this.reversa <= 0 ? this.quieto + dt : 0
    if (this.quieto > .5) this.reversa = .8
    if (this.reversa > 0) { this.reversa -= dt; return Mando({ giro: .9, frenar: true }) }
    const metas = pista.libre ? [[.80, .78], [.90, .45], [.72, .22], [.50, .50], [.28, .78], [.10, .50], [.28, .22], [.50, .52]].map(q => ({ x: q[0] * pista.ancho, y: q[1] * pista.alto })) : pista.centro
    const cerca = pista.libre ? min(pista.ancho, pista.alto) * .17 : pista.medioAncho * 1.25, n = metas.length
    let i = pista.libre ? this.lugar ?? 0 : this.ubicar(pista)
    for (let v = 0; v < n; v++) if (dist(metas[i % n], this) < cerca) i = (i + 1) % n
    if (pista.libre) this.lugar = i
    const m = metas[i], v = this.velocidad
    const falta = recto(atan2(m.y - this.y, m.x - this.x) - (v < 60 ? this.rumbo : atan2(this.vy, this.vx)))
    let ideal = 470
    if (!pista.libre) {
      const a = metas[(i + n - 3) % n], b = metas[(i + 5) % n], c = metas[(i + 13) % n], curva = atan2(c.y - b.y, c.x - b.x) - atan2(b.y - a.y, b.x - a.x)
      ideal = (450 - 190 * min(abs(recto(curva)), 1.1)) * sqrt(min(this.carro.agarreDerrape / 2.2, 1))
    }
    const rapido = v > 240
    return Mando({ giro: tope(falta * 2.6, -1, 1), acelerar: !(abs(falta) > .7 && rapido) && v < ideal, frenar: rapido && (abs(falta) > 1.2 || v > ideal + 50), frenoDeMano: abs(falta) > (pista.libre ? .55 : .8) && rapido })
  }
  dejarRastro(dt, derrapa) {
    for (const h of this.humo) h.edad += dt
    this.humo = this.humo.filter(h => h.edad <= HUMO)
    if (!derrapa) { this.ruedas = null; this.esperaHumo = 0; return }
    const fx = cos(this.rumbo), fy = sin(this.rumbo), rueda = l => ({ x: this.x + (-fx * 29 - fy * 17 * l) * this.talla, y: this.y + (-fy * 29 + fx * 17 * l) * this.talla })
    this.ruedas = [rueda(-1), rueda(1)]
    this.esperaHumo -= dt
    if (this.esperaHumo <= 0) { this.esperaHumo = 1 / 40; for (const r of this.ruedas) this.humo.push({ x: r.x, y: r.y, edad: 0 }) }
  }
  rebotar(nx, ny, sobra, rebote = 1.35) {
    this.x += nx * sobra
    this.y += ny * sobra
    const contra = this.vx * nx + this.vy * ny
    if (contra < 0) { this.golpe(-contra); this.vx -= nx * contra * rebote; this.vy -= ny * contra * rebote }
  }
}

/** Todo lo que pasa en la pantalla: de uno a cuatro carros, la pista y los objetos. */
class Juego {
  constructor({ carros, pista, objetos = [], salida, rumbo = PI / 2, nivel = 0, castigo = 0 }) {
    this.datos = { carros, pista, objetos: objetos.map(o => ({ ...o })), salida, rumbo, nivel, castigo }
    Object.assign(this, { pista, nivel, castigo, objetos: objetos.map(o => ({ ...o })) })
    if (!pista.libre) {
      const c = pista.centro, i0 = masCerca(c, salida)
      this.autos = carros.map((q, i) => {
        const k = pista.seguir(i0, -(i / 2 | 0) * 75), s = pista.sentido(k), lado = carros.length === 1 ? 0 : (i % 2 === 0 ? 1 : -1) * pista.medioAncho * .45
        return new Auto(q, salida, rumbo, nivel, pista.talla, castigo, { x: c[k].x - sin(s) * lado, y: c[k].y + cos(s) * lado, rumbo: s })
      })
      return
    }
    const mitad = (carros.length - 1) * 40 + 30, cabe = (v, largo, cuanto) => cuanto < .5 || largo < mitad * 2 ? v : tope(v, mitad, largo - mitad)
    const x = cabe(salida.x, pista.ancho, abs(sin(rumbo))), y = cabe(salida.y, pista.alto, abs(cos(rumbo)))
    this.autos = carros.map((q, i) => { const d = (i - (carros.length - 1) / 2) * 80; return new Auto(q, { x: x + sin(rumbo) * d, y: y - cos(rumbo) * d }, rumbo, nivel) })
  }
  parqueado(p) { return this.pista.libre && (this.autos.length > 2 ? this.autos.slice(0, 1) : this.autos).some(a => !a.piloto && a.tiempo > 3 && a.velocidad < 130 && dist(a, p) < 52) }
  deNuevo() { const j = new Juego(this.datos); j.autos.forEach((a, i) => a.piloto = this.autos[i].piloto); return j }
  avanzar(dt) { const n = max(1, Math.ceil(dt * 120)); for (let v = 0; v < n; v++) this.paso(dt / n) }
  paso(dt) {
    const A = this.autos
    for (const a of A) { a.paso(dt, this.pista); if (!a.saliendo) { this.tocarObjetos(a); if (!this.pista.libre) a.contener(this.pista) } }
    for (let i = 0; i < A.length; i++) for (let k = i + 1; k < A.length; k++) if (!A[i].saliendo && !A[k].saliendo) this.chocar(A[i], A[k])
    for (const o of this.objetos) if (o.vx || o.vy) {
      o.x += o.vx * dt; o.y += o.vy * dt; o.rumbo += o.vueltas * dt
      const roce = exp(-2.4 * dt)
      o.vx *= roce; o.vy *= roce; o.vueltas *= roce
      if (abs(o.vx) + abs(o.vy) < 4) o.vx = o.vy = o.vueltas = 0
    }
  }
  tocarObjetos(a) {
    const talla = this.pista.talla
    for (const o of this.objetos) {
      const c = puntoDe(o, a, talla), d = max(dist(a, c), .001), junto = (RADIO[o.tipo] + RADIO_CARRO) * talla
      if (d >= junto) continue
      const nx = (a.x - c.x) / d, ny = (a.y - c.y) / d
      if (o.tipo === 'turbo') a.turbo()
      else if (o.tipo === 'cono') {
        if (a.velocidad <= 30) continue
        if (!o.tumbado) a.tumbar()
        o.vx = (a.vx * 1.1 - nx * 90) * talla
        o.vy = (a.vy * 1.1 - ny * 90) * talla
        o.vueltas = nx * a.vy - ny * a.vx > 0 ? 14 : -14
        o.tumbado = true
      } else a.rebotar(nx, ny, junto - d)
    }
  }
  chocar(a, b) {
    const d = max(dist(a, b), .001), junto = RADIO_CARRO * 2 * this.pista.talla
    if (d >= junto) return
    const nx = (a.x - b.x) / d, ny = (a.y - b.y) / d, acercan = (a.vx - b.vx) * nx + (a.vy - b.vy) * ny
    for (const [q, s] of [[a, 1], [b, -1]]) {
      q.x += nx * s * (junto - d) / 2
      q.y += ny * s * (junto - d) / 2
      if (acercan < 0) { q.vx -= nx * s * acercan * .75; q.vy -= ny * s * acercan * .75 }
    }
  }
}

// ---- Retos: la pista, sus objetos y el tiempo en un texto corto. El mismo código sirve entre Mac y Windows.
const MARCA = 'DR2.'
const b64 = { de: s => btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=/g, ''), a: s => atob(s.replace(/-/g, '+').replace(/_/g, '/')) }
/** centro y objetos de 0 a 1. */
function escribirReto({ centro, angosta, objetos = [], tiempo, carro, nivel, choques = 0, suman = false }) {
  const cada = max(1, centro.length / 70 | 0), p = []
  for (let i = 0; i < centro.length; i += cada) p.push(Math.round(centro[i].x * 2000), Math.round(centro[i].y * 2000))
  const o = objetos.map(q => [TIPOS.indexOf(q.tipo), Math.trunc(q.x * 2000), Math.trunc(q.y * 2000), Math.trunc(q.rumbo * 100)])
  return MARCA + b64.de(JSON.stringify({ p, a: angosta, o, t: centesimas(tiempo), c: carro, n: nivel, x: choques, s: suman }))
}
const ent = (v, a, b) => Number.isInteger(v) && v >= a && v <= b
/** Viene de afuera: todo se revisa y lo raro se rechaza con null. */
function leerReto(mensaje) {
  if (typeof mensaje !== 'string' || mensaje.length > 60000) return null
  const r = mensaje.match(/DR2\.([A-Za-z0-9_-]{40,20000})/)
  let g
  try { g = JSON.parse(b64.a(r[1])) } catch { return null }
  if (!g || !Array.isArray(g.p) || g.p.length % 2 || !ent(g.p.length, 24, 400) || !g.p.every(v => ent(v, 0, 2000)) || typeof g.a !== 'boolean' || !Array.isArray(g.o) || g.o.length > 200 ||
    !g.o.every(o => Array.isArray(o) && o.length === 4 && ent(o[0], 0, 3) && ent(o[1], 0, 2000) && ent(o[2], 0, 2000) && ent(o[3], -99999, 99999)) ||
    !ent(g.t, 100, 360000) || !ent(g.n ?? 0, 0, 2) || !ent(g.x ?? 0, 0, 999)) return null
  const puntos = []
  for (let i = 0; i < g.p.length; i += 2) puntos.push({ x: g.p[i] / 2000, y: g.p[i + 1] / 2000 })
  return { centro: suavizar(puntos, max(1, (160 / puntos.length | 0) + 1)), angosta: g.a, objetos: g.o.map(o => Objeto(TIPOS[o[0]], o[1] / 2000, o[2] / 2000, o[3] / 100)),
    tiempo: g.t / 100, carro: carro(g.c).id, nivel: g.n ?? 0, choques: g.x ?? 0, suman: g.s === true }
}

const todo = { Mando, NIVELES, CARROS, carro, PISTAS, Pista, Cronometro, Objeto, TIPOS, Auto, Juego, texto, contados, escribirReto, leerReto, HUMO, dist, tope }
if (typeof module !== 'undefined') module.exports = todo; else raiz.DD = todo
})(this)
