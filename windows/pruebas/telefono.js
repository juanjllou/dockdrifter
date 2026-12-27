const test = require('node:test'), assert = require('node:assert'), os = require('os'), fs = require('fs'), path = require('path'), WebSocket = require('ws'), { Telefono, leerMando, privada, direccion } = require('../telefono.js')
const espera = (f, n = 100) => new Promise((si, no) => { const v = setInterval(() => { if (f()) { clearInterval(v); si() } else if (!--n) { clearInterval(v); no(new Error('no llegó: ' + f)) } }, 20) })
const fichas = n => ['rayo', 'gt', 'copa', 'panda'].slice(0, n).map((id, i) => ({ id, nombre: 'Carro ' + i, color: '#2f8bff' }))

test('lo que manda el teléfono se revisa', () => {
  assert.deepStrictEqual(leerMando('-0.50,5'), { giro: -.5, acelerar: true, frenar: false, frenoDeMano: true })
  for (const malo of ['', '2,1', '0.5', '0.5,8', '0.5,12', 'NaN,1', '1e9,1', ' 0,1', '0,1,1', '0.123456789012,1']) assert.strictEqual(leerMando(malo), null, malo)
})
test('solo redes privadas, y el Wi-Fi antes que una máquina virtual', () => {
  assert.ok(['10.0.0.4', '172.16.0.1', '172.31.9.9', '192.168.1.40'].every(privada))
  assert.ok(!['8.8.8.8', '172.32.0.1', '192.169.1.1', '127.0.0.1', '1.2.3', 'x'].some(privada))
  const v = a => [{ family: 'IPv4', internal: false, address: a }]
  assert.strictEqual(direccion({ 'vEthernet (WSL)': v('172.20.0.1'), 'Wi-Fi': v('192.168.1.7'), Ethernet: v('192.168.56.1') }), '192.168.1.7')
  assert.strictEqual(direccion({ Ethernet: v('8.8.8.8') }), null)
})
test('página, control, segundo teléfono y códigos nuevos', async () => {
  const d = fs.mkdtempSync(path.join(os.tmpdir(), 'dd-')), archivo = path.join(d, 't.json'), mandos = []
  let ve = {}
  const t = new Telefono({ archivo, donde: () => '127.0.0.1', alCambiar: e => ve = e, alMando: (i, m) => mandos.push([i, m]) })
  t.jugadores(fichas(2))
  t.prender()
  await espera(() => ve.enlaces?.length === 2)
  const [uno, dos] = ve.enlaces, base = new URL(dos)
  const html = await (await fetch(dos)).text()
  assert.ok(html.includes('DockDrifter') && html.includes(base.pathname.slice(1)) && !html.includes('{{'))
  for (const [a, tipo] of [['icono.png', 'image/png'], ['carro.png', 'image/png'], ['aqui', 'text/plain; charset=utf-8'], ['app.json', 'application/manifest+json']]) {
    const r = await fetch(dos + '/' + a)
    assert.deepStrictEqual([r.status, r.headers.get('content-type')], [200, tipo])
  }
  for (const malo of ['/', '/' + '0'.repeat(32), base.pathname + '/../main.js', base.pathname + '/main.js', base.pathname + '/x/y']) assert.strictEqual((await fetch(base.origin + malo)).status, 404, malo)
  assert.strictEqual((await fetch(dos, { method: 'POST' })).status, 404)

  const clave = base.pathname.slice(1), abre = c => { const w = new WebSocket(`ws://${base.host}/`, c); w.dice = []; w.on('message', m => w.dice.push(JSON.parse(m))); w.on('open', () => w.send(c)); w.on('error', () => w.mal = true); return w }
  const a = abre(clave)
  await espera(() => a.dice.length)
  assert.deepStrictEqual(a.dice[0], { j: 2, de: 2, nombre: 'Carro 1', color: '#2f8bff' })
  assert.deepStrictEqual(ve.conectados, [false, true])
  a.send('0.25,1'); a.send('basura')
  await espera(() => mandos.length)
  assert.deepStrictEqual(mandos, [[1, { giro: .25, acelerar: true, frenar: false, frenoDeMano: false }]])
  t.contar([{ v: 1 }, { v: 300, d: 1, t: '3,20' }])
  await espera(() => a.dice.some(m => m.v === 300))
  const b = abre(clave)
  await espera(() => b.dice.length && a.dice.some(m => m.fuera))
  const intruso = abre('f'.repeat(32))
  await espera(() => intruso.mal)

  // Al volver a abrir el juego, el mismo código sirve; "Cambiar los códigos" lo anula.
  t.apagar()
  const t2 = new Telefono({ archivo, donde: () => '127.0.0.1', alCambiar: e => ve = e, alMando() { } })
  t2.jugadores(fichas(1)); ve = {}; t2.prender()
  await espera(() => ve.enlaces?.length === 1)
  assert.strictEqual(ve.enlaces[0], uno)
  assert.strictEqual((await fetch(dos)).status, 404, 'con un jugador el código del segundo no entra')
  ve = {}; t2.renovar()
  await espera(() => ve.enlaces?.length === 1)
  assert.notStrictEqual(ve.enlaces[0], uno)
  assert.strictEqual((await fetch(uno)).status, 404)
  t2.apagar()
  fs.rmSync(d, { recursive: true })
})
test('sin red avisa y no se cae', () => {
  const d = fs.mkdtempSync(path.join(os.tmpdir(), 'dd-'))
  let ve
  const t = new Telefono({ archivo: path.join(d, 't.json'), donde: () => null, alCambiar: e => ve = e, alMando() { } })
  t.jugadores(fichas(1)); t.prender()
  assert.match(ve.estado, /Wi-Fi/)
  t.apagar()
  fs.rmSync(d, { recursive: true })
})
