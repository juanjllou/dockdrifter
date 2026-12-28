// El menú, el teclado y el paso de cada cuadro.
const leer = (k, si) => { try { return JSON.parse(localStorage.getItem(k)) ?? si } catch { return si } }, guardar = (k, v) => localStorage.setItem(k, JSON.stringify(v))
const s = { carros: ['rayo', 'muscle', 'gt', 'camioneta'], jugadores: 1, nivel: 0, suman: false, pista: 'libre', telefono: false, quien: 0, ...leer('seleccion', {}) }
let pantalla = null, escena = null, corre = false, ultimo = 0, cuenta = 0, enFoco = true, parqueando = false, tanda = 0
let tablero = { anotadas: [], vistos: [], fiesta: 0, golpe: 0 }, codigos = { enlaces: [], conectados: [], estado: '' }
const teclas = new Set(), mandosDeTelefono = []

// ---- Pistas, tiempos y retos
const elReto = () => { const c = leer('reto', null); return c ? DD.leerReto(c) : null }
let reto = elReto()
const nivelDe = id => id === 'reto' ? reto.nivel : s.nivel, sumanEn = id => id === 'reto' ? reto.suman : s.suman
const clave = id => `vuelta-${id}-${nivelDe(id)}-${sumanEn(id) ? 's' : 'n'}`, record = id => leer(clave(id), null)
// Cada carro guarda su mejor tiempo. Los de antes solo guardaban el mejor de la pista: ese cuenta para el carro que lo hizo.
const claveDe = (id, carro) => `${clave(id)}@${carro}`, recordDe = (id, carro) => leer(claveDe(id, carro), null) ?? (r => r?.carro === carro ? r : null)(record(id))
/** Se comparte lo del carro escogido: el mismo tiempo que sale debajo de él. */
const paraCompartir = id => id === 'libre' ? null : recordDe(id, s.carros[s.quien])
/** true si es la mejor vuelta hasta ahora de ese carro. */
function anotar(id, r) {
  const mio = recordDe(id, r.carro), mejor = record(id)
  if (mio && mio.tiempo <= r.tiempo) return false
  if (mejor && !leer(claveDe(id, mejor.carro), null)) guardar(claveDe(id, mejor.carro), mejor)      // para no perderlo si otro lo supera
  guardar(claveDe(id, r.carro), r)
  if (!mejor || r.tiempo < mejor.tiempo) guardar(clave(id), r)
  return true
}
function pistaDe(id, W = pantalla.ancho, H = pantalla.alto, piso = pantalla.abajo, techo = pantalla.arriba) { return id === 'reto' ? new DD.Pista('reto', W, H, piso, techo, reto.centro, reto.angosta) : new DD.Pista(id, W, H, piso, techo) }
const listaDePistas = () => [...DD.PISTAS, ...(reto ? [{ id: 'reto', nombre: 'Reto de tu amigo' }] : [])]
if (!listaDePistas().some(p => p.id === s.pista)) s.pista = 'libre'

// ---- Menú
function segmentos(id, opciones, valor, alEscoger, apagado = false) {
  $(id).replaceChildren(...opciones.map(([v, t]) => { const b = document.createElement('button'); b.textContent = t; b.className = v === valor ? 'si' : ''; b.ariaPressed = v === valor; b.disabled = apagado; b.onclick = () => alEscoger(v); return b }))
}
function carta(si, alEscoger, ...dentro) { const b = document.createElement('button'); b.className = 'carta' + (si ? ' si' : ''); b.ariaPressed = si; b.append(...dentro); b.onclick = alEscoger; return b }
const con = (etiqueta, texto) => { const e = document.createElement(etiqueta); e.textContent = texto; return e }
function cambiar(d) {
  const antes = s.telefono
  Object.assign(s, d)
  s.quien = Math.min(s.quien, s.jugadores - 1)
  if (s.jugadores > 2) s.telefono = true          // en el teclado solo caben dos
  guardar('seleccion', s)
  if (s.telefono !== antes) { codigos = { enlaces: [], conectados: [], estado: '' }; win.manda('control', s.telefono) }
  $('aviso').textContent = ''
  avisarFichas()
  pintarMenu()
}
const avisarFichas = () => win.manda('fichas', s.carros.slice(0, s.jugadores).map((id, i) => ({ id, nombre: DD.carro(id).nombre, color: COLORES[i] })))

function pintarMenu() {
  const varios = s.jugadores > 1
  segmentos('jugadores', [1, 2, 3, 4].map(n => [n, n]), s.jugadores, n => cambiar({ jugadores: n }))
  segmentos('quien', varios ? Array.from({ length: s.jugadores }, (_, i) => [i, 'Carro del ' + (i + 1)]) : [], s.quien, i => cambiar({ quien: i }))
  $('carros').replaceChildren(...DD.CARROS.map(c => {
    const g = new Image(); g.src = `arte/retrato-${c.id}.png`; g.alt = ''
    const b = carta(s.carros[s.quien] === c.id, () => cambiar({ carros: s.carros.map((v, i) => i === s.quien ? c.id : v) }), g, con('b', c.nombre), con('small', c.estilo))
    if (s.pista !== 'libre') { const r = recordDe(s.pista, c.id); b.append(con('small', r ? 'mejor ' + DD.texto(r.tiempo) : 'sin tiempo')) }
    const de = varios ? s.carros.slice(0, s.jugadores).map((v, i) => v === c.id ? i + 1 : 0).filter(Boolean) : []
    if (de.length) { const m = con('i', 'J' + de.join(' J')); m.style.setProperty('--c', COLORES[de[0] - 1]); b.append(m) }
    return b
  }))
  const esReto = s.pista === 'reto', libre = s.pista === 'libre'
  segmentos('nivel', DD.NIVELES.map((n, i) => [i, n.nombre]), nivelDe(s.pista), nivel => cambiar({ nivel }), esReto)
  $('niveldice').textContent = esReto ? 'El nivel lo pone el reto de tu amigo.' : DD.NIVELES[s.nivel].dice
  segmentos('control', [[false, 'Teclado'], [true, 'Teléfono']], s.telefono, telefono => cambiar({ telefono }), s.jugadores > 2)
  $('controldice').textContent = s.jugadores > 2 ? 'Con 3 o 4, cada uno con su teléfono. J1 y J2 también pueden usar el teclado.' : s.telefono ? 'El teclado también sigue sirviendo.' : 'Teclado, o tu teléfono como cabina de carreras.'
  pintarCodigos()
  segmentos('suman', [[false, 'solo se cuentan'], [true, 'suman 1 s']], sumanEn(s.pista), suman => cambiar({ suman }), esReto || libre)
  $('pistas').replaceChildren(...listaDePistas().map(({ id, nombre }) => {
    const c = document.createElement('canvas'), g = c.getContext('2d')
    c.width = 320; c.height = 180
    g.scale(320 / pantalla.ancho, 180 / pantalla.alto)
    if (id === 'libre') { g.fillStyle = '#2b5fb0'; g.beginPath(); g.roundRect(pantalla.ancho * .08, pantalla.alto * .08, pantalla.ancho * .84, pantalla.alto * .84, 40); g.fill(); g.drawImage(Arte['cuerpo-' + s.carros[0]], pantalla.ancho * .31, pantalla.alto * .32, pantalla.ancho * .38, pantalla.ancho * .38 * 68 / 124) } else pintarPista(g, pistaDe(id))
    const r = id === 'libre' ? null : record(id)
    return carta(s.pista === id, () => cambiar({ pista: id }), c, con('b', nombre), con('small', id === 'libre' ? 'Sin reloj' : r ? `mejor ${DD.texto(r.tiempo)} · ${DD.contados(r.choques)}` : id === 'reto' ? 'bájale a ' + DD.texto(reto.tiempo) : 'sin tiempo'))
  }))
  const mio = paraCompartir(s.pista)
  $('retar').disabled = !mio
  $('retar').textContent = 'Compartir mi tiempo' + (mio ? `: ${DD.texto(mio.tiempo)}` : '')
  $('retar').title = mio ? 'Copia tu tiempo y la pista, para que un amigo intente ganarte' : 'Primero completa una vuelta con este carro en una pista'
  $('teclas').textContent = varios ? 'J1: flechas y Enter para derrapar · J2: WASD y Q para derrapar' : 'Flechas o WASD: manejar · Espacio: freno de mano'
}
function pintarCodigos() {
  $('codigos').hidden = !s.telefono
  if (!s.telefono) return
  const d = document.createElement('div'), b = con('button', 'Cambiar los códigos')
  b.onclick = () => win.manda('renovar')
  b.title = 'Quien tenga un código viejo ya no podrá entrar'
  d.append(con('b', codigos.estado), con('small', 'El teléfono y el computador van en el mismo Wi-Fi. La primera vez Windows pregunta si deja pasar a DockDrifter: toca Permitir. Si el Wi-Fi de la oficina no deja, usa la zona Wi-Fi de tu teléfono.'), b)
  $('codigos').replaceChildren(...codigos.enlaces.map((e, i) => {
    const f = document.createElement('figure'), g = new Image(), t = con('figcaption', (s.jugadores > 1 ? `Jugador ${i + 1} ` : '') + (codigos.conectados[i] ? '✓ conectado' : 'escanéame'))
    g.src = e; g.alt = 'Código QR del jugador ' + (i + 1); t.className = codigos.conectados[i] ? 'si' : ''
    f.append(g, t)
    return f
  }), d)
}
$('salir').onclick = () => win.manda('salir')
$('arrancar').onclick = () => jugar()
$('retar').onclick = () => {
  const id = s.pista, r = paraCompartir(id), p = pistaDe(id)
  const c = DD.escribirReto({ centro: p.centro.map(q => ({ x: q.x / p.ancho, y: q.y / p.alto })), angosta: p.angosta, objetos: id === 'reto' ? reto.objetos : [], tiempo: r.tiempo, carro: r.carro, nivel: nivelDe(id), choques: r.choques, suman: sumanEn(id) })
  win.manda('copiar', `Hice ${DD.texto(r.tiempo)} s con ${DD.carro(r.carro).nombre} en DockDrifter, pista «${listaDePistas().find(q => q.id === id).nombre}», nivel ${DD.NIVELES[nivelDe(id)].nombre}, ${DD.contados(r.choques)}. ¿Me ganas? Copia este mensaje y toca «Pegar reto»:\n${c}`)
  $('aviso').textContent = 'Tu tiempo quedó copiado. Pégalo en el chat de tu amigo.'
}
$('pegar').onclick = async () => {
  const t = await win.pide('pegar'), r = DD.leerReto(t)
  if (!r) { $('aviso').textContent = 'No hay un reto copiado. Copia el mensaje completo de tu amigo.'; return }
  for (const k of Object.keys(localStorage)) if (k.startsWith('vuelta-reto-')) localStorage.removeItem(k)
  guardar('reto', t.match(/DR2\.[A-Za-z0-9_-]+/)[0])
  reto = r
  cambiar({ pista: 'reto' })
  $('aviso').textContent = `¡Reto listo! Tienes que bajar de ${DD.texto(r.tiempo)} s en ${DD.NIVELES[r.nivel].nombre}.` + (r.suman ? ' Cada choque suma 1 s.' : '')
}
// Alrededor del menú los clics llegan al escritorio.
let encima = null
addEventListener('mousemove', e => { const v = !!e.target.closest?.('#menu'); if (v !== encima) win.manda('raton', encima = v) })

// ---- Del garaje a la pantalla
/** De dónde sale el carro y hacia dónde mira, según el lado de la barra de tareas. */
function salida() {
  const p = pantalla, r = p.raton
  if (p.izquierda > 5) return [{ x: 25, y: r ? p.alto - r.y : p.alto / 2 }, 0]
  if (p.derecha > 5) return [{ x: p.ancho - 25, y: r ? p.alto - r.y : p.alto / 2 }, Math.PI]
  if (p.arriba > 5) return [{ x: r?.x ?? p.ancho / 2, y: p.alto - 30 }, -Math.PI / 2]
  return [{ x: r?.x ?? p.ancho / 2, y: 30 }, Math.PI / 2]
}
function puesto() {
  const p = pantalla, [q, rumbo] = salida(), x = DD.tope(q.x, 60, p.ancho - 60), y = DD.tope(q.y, 80, p.alto - 80)
  return p.izquierda > 5 ? { x: p.izquierda + 62, y } : p.derecha > 5 ? { x: p.ancho - p.derecha - 62, y } : rumbo < 0 ? { x, y: p.alto - p.arriba - 62 } : { x, y: p.abajo + 62 }
}
/** El garaje se asoma sobre la barra de tareas. `a`: 1 abre, 0 cierra. */
function puerta(a, segundos, fin) {
  const g = $('garaje'), q = puesto(), t = tanda, inicio = performance.now()
  g.style.left = q.x - 56 + 'px'
  g.style.top = pantalla.alto - q.y - 62 + 'px'
  g.style.opacity = 1
  g.hidden = false
  const paso = () => {
    if (t !== tanda) return
    const x = Math.min((performance.now() - inicio) / 1000 / segundos, 1), v = Math.round((a ? x : 1 - x) * 8)
    if (g.dataset.v !== String(v)) { g.dataset.v = v; g.src = Arte['puerta-' + v].src }
    if (x < 1) requestAnimationFrame(paso); else fin()
  }
  paso()
}
const icono = abierto => win.manda('icono', s.carros[0], abierto)

async function jugar() {
  const t = ++tanda
  pantalla = await win.pide('pantalla')
  await arteLista
  if (t !== tanda) return
  const p = pistaDe(s.pista), [desde, rumbo] = salida(), con1 = s.telefono
  const juego = new DD.Juego({ carros: s.carros.slice(0, s.jugadores).map(DD.carro), pista: p, objetos: s.pista === 'reto' ? reto.objetos.map(o => ({ ...o, x: o.x * p.ancho, y: o.y * p.alto })) : [], salida: desde, rumbo, nivel: nivelDe(s.pista), castigo: sumanEn(s.pista) ? 1 : 0 })
  $('menu').hidden = true
  $('juego').hidden = false
  $('juego').className = ''
  escena = new Escena(juego, puesto(), rumbo)
  parqueando = corre = false
  teclas.clear()
  tablero = { anotadas: [], vistos: [], fiesta: 0, golpe: 0 }
  $('tablero').hidden = p.libre
  if (!p.libre) { const c = p.claro(s.jugadores > 1 ? 370 : 480, 27 * Math.max(s.jugadores, 2) + 10); $('tablero').style.left = c.x + 'px'; $('tablero').style.top = p.alto - c.y + 'px'; $('tablero').textContent = '' }
  const manejo = con1 ? (s.jugadores > 1 ? 'Cada uno con su teléfono · J1: flechas · J2: WASD' : 'Maneja con tu teléfono') : s.jugadores > 1 ? 'J1: flechas + Enter · J2: WASD + Q' : 'Flechas o WASD: manejar · Espacio: freno de mano'
  $('ayuda').textContent = `${manejo}   ·   P: que maneje solo   ·   R: reiniciar   ·   ${p.libre ? 'Parquea en la P (o Esc)' : 'Esc'}: volver al menú`
  $('ayuda').hidden = true; void $('ayuda').offsetWidth; $('ayuda').hidden = false       // la animación empieza de nuevo
  win.manda('modo', 'juego')
  icono(true)
  puerta(1, .7, () => {
    escena.adentro = false
    setTimeout(() => { if (t === tanda) $('garaje').style.opacity = 0 }, 700)
    setTimeout(() => { if (t === tanda && !parqueando) $('garaje').hidden = true }, 1300)
    if (enFoco) seguir()
  })
}
function seguir() { if (!escena || escena.adentro || parqueando || corre) return; corre = true; ultimo = 0; requestAnimationFrame(cuadro) }
function verMenu() {
  tanda++
  corre = parqueando = false
  escena = null
  win.manda('contar', Array(s.jugadores).fill({ v: 0, d: 0, t: '' }))
  $('juego').hidden = true
  $('menu').hidden = false
  encima = null
  win.manda('modo', 'menu')
  icono(false)
  pintarMenu()
}
/** El carro entra al garaje, se cierra la puerta y se escoge otro. */
function parquear() {
  if (!escena || parqueando) return
  if (escena.adentro) { verMenu(); return }
  parqueando = true
  corre = false
  const t = tanda, e = escena, q = puesto(), inicio = performance.now()
  $('garaje').src = Arte['puerta-8'].src
  $('garaje').dataset.v = 8
  puerta(1, .01, () => { })
  const paso = () => {
    if (t !== tanda) return
    e.meter = { x: q.x, y: q.y, t: Math.min((performance.now() - inicio) / 500, 1) }
    e.pintar(1 / 60)
    if (e.meter.t < 1) requestAnimationFrame(paso)
    else { e.adentro = true; e.pintar(0); puerta(0, .3, verMenu) }
  }
  paso()
}

// ---- Manejo
const hay = (...c) => c.some(k => teclas.has(k)) ? 1 : 0
const mando = (iz, de, ar, ab, mano) => ({ giro: iz - de, acelerar: !!ar, frenar: !!ab, frenoDeMano: !!mano })
const junto = (a, b) => { const frenar = a.frenar || b.frenar; return { giro: DD.tope(a.giro + b.giro, -1, 1), acelerar: (a.acelerar || b.acelerar) && !frenar, frenar, frenoDeMano: a.frenoDeMano || b.frenoDeMano } }
function mandos() {
  const flechas = mando(hay('ArrowLeft'), hay('ArrowRight'), hay('ArrowUp'), hay('ArrowDown'), hay('Enter', 'NumpadEnter', 'ShiftRight')), wasd = mando(hay('KeyA'), hay('KeyD'), hay('KeyW'), hay('KeyS'), hay('KeyQ', 'ShiftLeft'))
  const tel = i => { const m = s.telefono && mandosDeTelefono[i]; return m && performance.now() - m.cuando < 400 ? m.m : null }
  if (s.jugadores > 1) return Array.from({ length: s.jugadores }, (_, i) => { const m = [flechas, wasd][i] ?? DD.Mando(), o = tel(i); return o ? junto(m, o) : m })
  const m = { giro: DD.tope(flechas.giro + wasd.giro, -1, 1), acelerar: flechas.acelerar || wasd.acelerar, frenar: flechas.frenar || wasd.frenar, frenoDeMano: !!hay('Space', 'ShiftLeft', 'ShiftRight') }, o = tel(0)
  return [o ? junto(m, o) : m]
}
addEventListener('keydown', e => {
  if (!escena) { if (e.code === 'Enter' && !e.repeat && e.target === document.body) jugar(); return }
  e.preventDefault()
  if (e.repeat) return
  teclas.add(e.code)
  if (e.code === 'Escape') parquear()
  if (e.code === 'KeyR' && !parqueando) escena.reiniciar()
  if (e.code === 'KeyP') { const si = !escena.juego.autos.every(a => a.piloto); for (const a of escena.juego.autos) a.piloto = si }
})
addEventListener('keyup', e => teclas.delete(e.code))

function cuadro(t) {
  if (!corre || !escena) return
  const dt = ultimo ? Math.min((t - ultimo) / 1000, 1 / 20) : 1 / 60, j = escena.juego
  ultimo = t
  mandos().forEach((m, i) => { const a = j.autos[i]; if (m.giro || m.acelerar || m.frenar || m.frenoDeMano) a.piloto = false; a.mando = m })
  j.avanzar(dt)
  escena.pintar(dt)
  cronometrar(dt)
  if (enFoco && j.parqueado(puesto())) parquear()
  requestAnimationFrame(cuadro)
}
function cronometrar(dt) {
  const j = escena.juego, id = j.pista.id, T = tablero
  cuenta += dt
  T.fiesta -= dt; T.golpe -= dt
  if (j.autos.some((a, i) => a.crono.choques > (T.vistos[i] ?? 0))) T.golpe = .5
  T.vistos = j.autos.map(a => a.crono.choques)
  j.autos.forEach((a, i) => {
    const v = a.crono.ultima
    if (v === null || v === T.anotadas[i]) return
    T.anotadas[i] = v
    if (anotar(id, { tiempo: v, carro: a.carro.id, choques: a.crono.ultimosChoques })) T.fiesta = 4
  })
  if (cuenta < .1) return
  cuenta = 0
  const corrido = a => a.crono.corrido(a.tiempo)
  if (s.telefono) win.manda('contar', j.autos.map(a => ({ v: Math.round(a.velocidad), d: a.ruedas ? 1 : 0, t: corrido(a) === null ? '' : DD.texto(corrido(a)) + (a.crono.choques ? '  ✕' + a.crono.choques : '') })))
  if (j.pista.libre) return
  const varios = j.autos.length > 1, r = record(id)
  $('tablero').className = T.golpe > 0 ? 'golpe' : T.fiesta > 0 ? 'fiesta' : ''
  $('tablero').textContent = j.autos.map((a, i) => {
    let t = varios ? `J${i + 1}  ` : ''
    const c = a.crono, n = c.choques
    if (a.piloto) return t + (varios ? 'Maneja solo hasta que aceleres' : 'Toca una tecla para correr contra el reloj')
    if (a.trompo) return t + '¡Trompo!'
    t += corrido(a) === null ? 'Cruza la meta para empezar' : DD.texto(corrido(a))
    if (c.ultima !== null) t += '   última ' + DD.texto(c.ultima)
    if (varios) return t + (c.inicio === null ? '' : '   ✕' + n)
    const mio = recordDe(id, a.carro.id)
    if (mio) t += '   mejor ' + DD.texto(mio.tiempo)
    if (r && r.tiempo < (mio?.tiempo ?? Infinity)) t += '   récord ' + DD.texto(r.tiempo)      // lo tiene otro carro
    if (id === 'reto') t += '   reto ' + DD.texto(reto.tiempo)
    if (c.inicio !== null) t += '\n' + (n ? DD.contados(n) + (j.castigo ? `: +${j.castigo * n} s` : '') : 'Sin choques') + (c.ultima !== null ? '   ·   la última, ' + DD.contados(c.ultimosChoques) : '')
    return t
  }).join('\n')
}

// ---- Windows
win.oye('telefono', d => { codigos = d; if (!escena) pintarCodigos() })
win.oye('mando', ([i, m]) => mandosDeTelefono[i] = { m, cuando: performance.now() })
win.oye('parquear', parquear)
win.oye('pantalla', p => { pantalla = p; if (escena) verMenu(); else pintarMenu() })
/** Si maneja solo, sigue dando vueltas mientras trabajas; si lo manejabas tú, se pausa. */
win.oye('foco', si => {
  enFoco = si
  teclas.clear()
  if (!escena) return
  const solo = escena.juego.autos.every(a => a.piloto)
  $('juego').className = si ? '' : solo ? 'adorno' : 'adorno pausa'
  if (si) { win.manda('modo', 'juego'); seguir() } else if (!solo) corre = false
})
;(async () => {
  pantalla = await win.pide('pantalla')
  await arteLista
  avisarFichas()
  if (s.telefono) win.manda('control', true)
  verMenu()
})()
