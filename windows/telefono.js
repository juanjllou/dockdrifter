// Los teléfonos como cabina de carreras. Mientras está prendido, el juego sirve una página por jugador en la red de la casa.
// Sin la clave del código QR no se abre la página ni se maneja nada; no sale nada a internet. Es lo mismo de src/Telefono.swift.
const http = require('http'), os = require('os'), fs = require('fs'), path = require('path'), { randomBytes, randomInt } = require('crypto'), { WebSocketServer } = require('ws')
const MAXIMO = 4, QUIETO = { giro: 0, acelerar: false, frenar: false, frenoDeMano: false }

/** "giro,botones": giro de -1 (derecha) a 1 (izquierda); 1 gas, 2 freno, 4 freno de mano. Lo que no tenga esa forma se rechaza. */
function leerMando(s) {
  const m = s.length <= 12 && s.match(/^(-?\d?\.?\d+),([0-7])$/), g = m && Number(m[1]), b = m && Number(m[2])
  return m && Math.abs(g) <= 1 ? { giro: g, acelerar: !!(b & 1), frenar: !!(b & 2), frenoDeMano: !!(b & 4) } : null
}
/** Solo redes de casa u oficina: nunca una dirección abierta a internet. */
function privada(ip) {
  const n = ip.split('.').map(Number)
  return n.length === 4 && n.every(v => Number.isInteger(v) && v >= 0 && v < 256) && (n[0] === 10 || (n[0] === 172 && n[1] > 15 && n[1] < 32) || (n[0] === 192 && n[1] === 168))
}
/** La dirección en el Wi-Fi o el cable, no la de una máquina virtual o una VPN. */
function direccion(redes = os.networkInterfaces()) {
  const hay = Object.entries(redes).flatMap(([n, l]) => (l || []).filter(a => a.family === 'IPv4' && !a.internal && privada(a.address)).map(a => ({ n, ip: a.address })))
  const nota = r => (/virtual|vethernet|vmware|vbox|wsl|docker|hyper|vpn|tailscale|bridge|^utun|^vmenet/i.test(r.n) ? 10 : 0) + (/wi-?fi|wlan|inal|^en0/i.test(r.n) ? 0 : 1)
  return hay.sort((a, b) => nota(a) - nota(b))[0]?.ip ?? null
}

class Telefono {
  /** `archivo`: donde se guardan las claves y el puerto, para que el icono del teléfono sirva la próxima vez. */
  constructor({ archivo, alCambiar, alMando, donde = direccion }) {
    Object.assign(this, { archivo, alCambiar, alMando, donde, activos: 1, fichas: [], servidor: null, enlaces: [], ip: null })
    let g = {}
    try { g = JSON.parse(fs.readFileSync(archivo, 'utf8')) } catch { }
    const bien = Array.isArray(g.claves) && g.claves.length === MAXIMO && g.claves.every(c => /^[0-9a-f]{32}$/.test(c))
    this.puestos = Array.from({ length: MAXIMO }, (_, i) => ({ clave: bien ? g.claves[i] : randomBytes(16).toString('hex'), mano: null }))
    this.puerto = Number.isInteger(g.puerto) && g.puerto >= 20000 && g.puerto < 30000 ? g.puerto : randomInt(20000, 30000)
    this.guardar()
  }
  guardar() { fs.writeFileSync(this.archivo, JSON.stringify({ claves: this.puestos.map(p => p.clave), puerto: this.puerto }), { mode: 0o600 }) }
  puesto(clave) { const i = this.puestos.slice(0, this.activos).findIndex(p => p.clave === clave); return i < 0 ? null : i }

  prender() {
    this.apagar()
    this.abrir(this.puerto, 0)
    // Si cambia la red, la dirección vieja ya no sirve. Un corte corto que vuelve igual no toca nada.
    let sin = 0
    this.ojo = setInterval(() => {
      const ip = this.donde()
      if (ip === this.ip) { sin = 0; return }
      if (ip || ++sin > 2) { sin = 0; this.cerrar(); this.abrir(this.puerto, 0) }
    }, 2500)
  }
  apagar() { clearInterval(this.ojo); this.cerrar() }
  cerrar() {
    for (const p of this.puestos) { p.mano?.terminate(); p.mano = null }
    this.sockets?.close()
    this.servidor?.close()
    this.servidor?.closeAllConnections()
    this.servidor = null
    this.enlaces = []
  }
  abrir(puerto, intento) {
    this.ip = this.donde()
    if (!this.ip) { this.avisar('Conecta este computador al Wi-Fi. Los códigos aparecen solos.'); return }
    const s = this.servidor = http.createServer((q, r) => this.responder(q, r))
    s.requestTimeout = 5000
    s.maxConnections = 40
    const ws = this.sockets = new WebSocketServer({ noServer: true, maxPayload: 64, handleProtocols: p => [...p].find(c => this.puesto(c) !== null) ?? false })
    s.on('upgrade', (q, socket, cabeza) => {
      if (this.puesto(q.headers['sec-websocket-protocol'] ?? '') === null) { socket.destroy(); return }
      ws.handleUpgrade(q, socket, cabeza, c => this.entrar(c))
    })
    s.on('error', e => {
      if (s !== this.servidor) return
      this.servidor = null
      if (e.code === 'EADDRINUSE' && intento < 4) setTimeout(() => { if (!this.servidor) this.abrir(intento < 3 ? puerto : 0, intento + 1) }, 400)
      else this.avisar('No se pudo abrir el control. Escoge Teclado y luego Teléfono otra vez.')
    })
    s.listen(puerto, this.ip, () => { this.armar(); this.avisar() })
  }
  armar() { const n = this.servidor?.address()?.port; this.enlaces = n ? this.puestos.slice(0, this.activos).map(p => `http://${this.ip}:${n}/${p.clave}`) : [] }

  /** `fichas`: el carro de cada jugador, {id, nombre, color}. */
  jugadores(fichas) {
    this.fichas = fichas
    this.activos = Math.min(Math.max(fichas.length, 1), MAXIMO)
    this.puestos.forEach((p, i) => { if (i >= this.activos) { p.mano?.terminate(); p.mano = null } })
    fichas.forEach((_, i) => this.presentar(i))
    if (this.servidor) { this.armar(); this.avisar() }
  }
  /** Quien tenía un código guardado deja de poder entrar. */
  renovar() {
    for (const p of this.puestos) { p.mano?.terminate(); p.mano = null; p.clave = randomBytes(16).toString('hex') }
    this.guardar()
    if (this.servidor) { this.cerrar(); this.abrir(this.puerto, 0) }
  }
  avisar(estado) {
    const c = this.puestos.slice(0, this.activos).map(p => !!p.mano), n = c.filter(Boolean).length
    estado ??= this.activos === 1 ? (n ? 'Teléfono conectado. Toca Arrancar y maneja.' : 'Escanea el código con la cámara de tu teléfono.')
      : n === this.activos ? '¡Todos conectados! Toca Arrancar.' : `Cada jugador escanea su código. Conectados: ${n} de ${this.activos}.`
    this.alCambiar({ enlaces: this.enlaces, conectados: c, estado })
  }

  /** Lo primero que dice el teléfono es su clave, y ella dice qué carro maneja. El último que entra se queda con el carro. */
  entrar(c) {
    let i = null
    const espera = setTimeout(() => c.terminate(), 5000)
    c.on('error', () => c.terminate())
    c.on('message', d => {
      const s = d.toString()
      if (i === null) {
        clearTimeout(espera)
        i = this.puesto(s)
        if (i === null) { c.terminate(); return }
        const antes = this.puestos[i].mano
        this.puestos[i].mano = c
        if (antes) { antes.send('{"fuera":1}'); setTimeout(() => antes.terminate(), 500) }
        this.presentar(i)
        this.avisar()
        return
      }
      const m = leerMando(s)
      if (m && this.puestos[i].mano === c) this.alMando(i, m)
    })
    c.on('close', () => { clearTimeout(espera); if (i !== null && this.puestos[i].mano === c) { this.puestos[i].mano = null; this.alMando(i, QUIETO); this.avisar() } })
  }
  enviar(i, d) { const c = this.puestos[i]?.mano; if (c?.readyState === 1 && c.bufferedAmount < 2000) c.send(JSON.stringify(d)) }
  presentar(i) { const f = this.fichas[i]; if (f) this.enviar(i, { j: i + 1, de: this.activos, nombre: f.nombre, color: f.color }) }
  /** El tablero de cada teléfono: velocidad, si derrapa y los tiempos. */
  contar(lista) { lista.forEach((d, i) => this.enviar(i, d)) }

  responder(q, r) {
    const p = (q.url || '').split('?')[0].slice(1).split('/'), i = q.method === 'GET' && p.length < 3 ? this.puesto(p[0]) : null, f = this.fichas[i]
    const dar = (tipo, cuerpo, codigo = 200) => {
      r.writeHead(codigo, { 'Content-Type': tipo, 'Cache-Control': 'no-store', 'Referrer-Policy': 'no-referrer', 'X-Content-Type-Options': 'nosniff', Connection: 'close',
        'Content-Security-Policy': "default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; img-src 'self'; manifest-src 'self'; connect-src 'self' ws:; frame-ancestors 'none'" })
      r.end(cuerpo)
    }
    const nada = () => dar('text/plain; charset=utf-8', 'No está aquí. Escanea otra vez el código del juego.', 404), arte = n => fs.readFileSync(path.join(__dirname, 'arte', n))
    if (i === null || !f) return nada()
    switch (p[1] ?? '') {
      case '': {
        const datos = { PUERTO: this.servidor.address().port, CLAVE: p[0], FIJO: '', COLOR: f.color, JUGADOR: i + 1 }
        return dar('text/html; charset=utf-8', fs.readFileSync(path.join(__dirname, 'pagina.html'), 'utf8').replace(/\{\{(\w+)\}\}/g, (_, k) => datos[k]))
      }
      case 'icono.png': return dar('image/png', arte(`icono-${f.id}.png`))
      case 'carro.png': return dar('image/png', arte(`retrato-${f.id}.png`))
      case 'aqui': return dar('text/plain; charset=utf-8', 'si')
      case 'app.json': return dar('application/manifest+json', JSON.stringify({ name: 'DockDrifter', short_name: this.activos > 1 ? `Drifter J${i + 1}` : 'DockDrifter', start_url: '/' + p[0], scope: '/' + p[0],
        display: 'fullscreen', orientation: 'landscape', background_color: '#0b0c10', theme_color: '#0b0c10', icons: [{ src: `/${p[0]}/icono.png`, sizes: '180x180', type: 'image/png' }] }))
      default: return nada()
    }
  }
}
module.exports = { Telefono, leerMando, privada, direccion }
