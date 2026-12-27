// Dibuja el juego en la pantalla. No decide nada: solo copia posiciones. En el juego la Y va hacia arriba y en el lienzo hacia abajo.
const COLORES = ['#2f8bff', '#ff4d4d', '#22b866', '#f0a500'], $ = i => document.getElementById(i)
const Arte = {}, pendientes = []
function traer(n) { const g = Arte[n] = new Image(); g.src = `arte/${n}.png`; pendientes.push(g.decode().catch(() => { throw new Error('Falta el dibujo ' + n) })); return g }
for (const n of ['llanta', 'luz', 'puesto', 'halo-turbo', 'halo-freno', 'humo', ...DD.TIPOS.map(t => 'objeto-' + t), ...DD.CARROS.flatMap(c => ['cuerpo-' + c.id, 'sombra-' + c.id]), ...Array.from({ length: 9 }, (_, i) => 'puerta-' + i)]) traer(n)
const arteLista = Promise.all(pendientes)

/** La calle, el muro y la meta. Recibe un lienzo en coordenadas de pantalla. */
function pintarPista(g, p) {
  if (p.libre) return
  const ancho = p.medioAncho * 2, borde = p.borde, muro = Math.max(3, borde * .55), afuera = ancho + borde * 2
  g.save()
  g.translate(0, p.alto)
  g.scale(1, -1)
  g.lineJoin = 'round'
  g.beginPath()
  p.centro.forEach((q, i) => i ? g.lineTo(q.x, q.y) : g.moveTo(q.x, q.y))
  g.closePath()
  for (const [grosor, tinta, guion] of [[afuera + muro * 3.6, '#0000004d'], [afuera + muro * 2, '#6b7480'], [afuera + muro * 1.5, '#dde2e8'], [afuera + muro * .9, '#98a1ad'], [afuera + muro * 2, '#2f353d', [muro * .5, muro * 5]],
    [afuera, '#f5f5f5'], [afuera, '#e0202a', [borde * 3, borde * 3]], [ancho, p.id === 'ovalo' ? '#b81519' : '#2b2d33'], [Math.max(1, borde * .35), '#ffffff8c', [ancho * .18, ancho * .22]]]) {
    g.lineWidth = grosor
    g.strokeStyle = tinta
    g.setLineDash(guion || [])
    g.stroke()
  }
  const a = p.centro[0], b = p.centro[1], c = ancho / 8
  g.translate(a.x, a.y)
  g.rotate(Math.atan2(b.y - a.y, b.x - a.x))
  for (let f = 0; f < 8; f++) for (let k = 0; k < 2; k++) { g.fillStyle = (f + k) % 2 ? '#111' : '#fff'; g.fillRect(k * c, -ancho / 2 + f * c, c, c) }
  g.restore()
}

class Escena {
  constructor(juego, puesto, rumbo) {
    Object.assign(this, { juego, adentro: true, trazos: [], abiertos: juego.autos.map(() => null), reloj: 0, meter: null })
    const p = juego.pista, e = this.nitidez = Math.min(window.devicePixelRatio || 1, 2)
    for (const id of ['piso', 'lienzo']) { $(id).width = Math.round(p.ancho * e); $(id).height = Math.round(p.alto * e) }
    this.g = $('lienzo').getContext('2d')
    const g = $('piso').getContext('2d')
    g.setTransform(e, 0, 0, e, 0, 0)
    g.clearRect(0, 0, p.ancho, p.alto)
    g.globalAlpha = .9
    // La pista se pinta aparte para que la transparencia sea pareja.
    if (!p.libre) { const c = new OffscreenCanvas($('piso').width, $('piso').height), h = c.getContext('2d'); h.scale(e, e); pintarPista(h, p); g.drawImage(c, 0, 0, p.ancho, p.alto) }
    else { g.globalAlpha = 1; g.translate(puesto.x, p.alto - puesto.y); g.rotate(-(rumbo - Math.PI / 2)); g.drawImage(Arte.puesto, -38, -56, 76, 112) }
    this.pintar(0)
  }
  /** Dibuja centrado en un punto del juego, girado. */
  poner(img, x, y, rumbo, ancho, alto, tam = 1, dx = 0, dy = 0) {
    const g = this.g, c = Math.cos(rumbo) * tam, s = Math.sin(rumbo) * tam, e = this.nitidez
    g.setTransform(e * c, -e * s, e * s, e * c, e * (x + dx * Math.cos(rumbo) * tam - dy * Math.sin(rumbo) * tam), e * (this.juego.pista.alto - y - dx * Math.sin(rumbo) * tam - dy * Math.cos(rumbo) * tam))
    g.drawImage(img, -ancho / 2, -alto / 2, ancho, alto)
  }
  pintar(dt) {
    const g = this.g, j = this.juego, H = j.pista.alto, talla = j.pista.talla, e = this.nitidez
    this.reloj += dt
    g.setTransform(e, 0, 0, e, 0, 0)
    g.clearRect(0, 0, j.pista.ancho, H)
    this.marcar(g, H, 7 * talla)
    for (const o of j.objetos) this.poner(Arte['objeto-' + o.tipo], o.x, o.y, o.rumbo, (o.tipo === 'barrera' ? 110 : 80) * talla, 80 * talla)
    const autos = this.adentro ? [] : j.autos.map(a => {
      if (!this.meter) return a
      const t = this.meter.t, s = t * t * (3 - 2 * t)
      return { ...a, carro: a.carro, talla: a.talla, mandoActual: a.mandoActual, x: a.x + (this.meter.x - a.x) * s, y: a.y + (this.meter.y - a.y) * s, escala: a.escala + (.25 * a.talla - a.escala) * s, conTurbo: false }
    })
    for (const a of autos) this.poner(Arte['sombra-' + a.carro.id], a.x + 6 * a.talla, a.y - 8 * a.talla, a.rumbo, 164, 108, a.escala)
    for (const a of j.autos) for (const h of a.humo) { const t = h.edad / DD.HUMO; g.globalAlpha = .42 * (1 - t); this.poner(Arte.humo, h.x, h.y, 0, 64, 64, (.35 + 1.25 * t) * talla) }
    g.globalAlpha = 1
    for (const a of autos) {
      const en = (img, w, h, dx = 0, dy = 0, giro = 0) => {
        const x = a.x + (dx * Math.cos(a.rumbo) - dy * Math.sin(a.rumbo)) * a.escala, y = a.y + (dx * Math.sin(a.rumbo) + dy * Math.cos(a.rumbo)) * a.escala
        this.poner(img, x, y, a.rumbo + giro, w, h, a.escala)
      }
      en(Arte.luz, 150, 90, 122)
      if (a.conTurbo) en(Arte['halo-turbo'], 70, 34, -66)
      for (const s of [-1, 1]) { en(Arte.llanta, 20, 10, -30, s * 19.5); en(Arte.llanta, 20, 10, 29, s * 19.5, a.mandoActual.giro * .45) }
      en(Arte['cuerpo-' + a.carro.id], 124, 68)
      if (a.mandoActual.frenar || a.mandoActual.frenoDeMano) { g.globalAlpha = .9; en(Arte['halo-freno'], 44, 66, -50); g.globalAlpha = 1 }
    }
    if (autos.length > 1 && !this.meter) {
      g.setTransform(e, 0, 0, e, 0, 0)
      g.font = '800 15px "Segoe UI", system-ui, sans-serif'
      g.textAlign = 'center'
      autos.forEach((a, i) => {
        const y = H - (a.y + 8 + 44 * a.talla)
        g.fillStyle = COLORES[i]; g.beginPath(); g.arc(a.x, y, 11, 0, 7); g.fill()
        g.fillStyle = '#fff'; g.fillText(i + 1, a.x, y + 5.5)
      })
    }
  }
  /** Marcas de llantas: duran seis segundos y se desvanecen en cuatro. */
  marcar(g, H, ancho) {
    this.juego.autos.forEach((a, i) => {
      let t = this.abiertos[i]
      if (t && (!a.ruedas || t.izq.length > 90 || DD.dist(a.ruedas[0], t.izq.at(-1)) > 120)) { t.fin = this.reloj; t = this.abiertos[i] = null }
      if (!a.ruedas) return
      if (!t) this.trazos.push(t = this.abiertos[i] = { izq: [], der: [], fin: null })
      t.izq.push(a.ruedas[0]); t.der.push(a.ruedas[1])
    })
    this.trazos = this.trazos.filter(t => t.fin === null || this.reloj - t.fin < 10)
    g.lineWidth = ancho
    g.lineCap = g.lineJoin = 'round'
    g.strokeStyle = '#08080a'
    for (const t of this.trazos) {
      g.globalAlpha = .5 * (t.fin === null ? 1 : Math.min(1, (10 - this.reloj + t.fin) / 4))
      g.beginPath()
      for (const l of [t.izq, t.der]) l.forEach((q, k) => k ? g.lineTo(q.x, H - q.y) : g.moveTo(q.x, H - q.y))
      g.stroke()
    }
    g.globalAlpha = 1
  }
  reiniciar() { this.juego = this.juego.deNuevo(); this.trazos = []; this.abiertos.fill(null) }
}
