// El manejo en Windows tiene que dar lo mismo que en el Mac: repite las corridas grabadas y compara cada carro.
const test = require('node:test'), assert = require('node:assert'), D = require('../juego.js'), datos = require('./mac.json')
for (const c of datos.filter(c => c.filas)) test(`igual al Mac: ${c.pista}, ${D.NIVELES[c.nivel].nombre}, ${c.carros.length} carro(s)`, () => {
  const p = new D.Pista(c.pista, 1536, 864, 48)
  const j = new D.Juego({ carros: c.carros.map(D.carro), pista: p, objetos: c.objetos.map(o => D.Objeto(...o)), salida: { x: 768, y: 30 }, nivel: c.nivel, castigo: c.nivel === 1 ? 1 : 0 })
  let peor = 0
  for (let k = 0; k < 1200; k++) {
    const t = k / 60
    j.autos.forEach((a, i) => {
      a.piloto = t < 3 || i === 1
      const g = Math.sin(t * .9 + i) + .5 * Math.sin(t * 2.3), v = D.tope(g, -1, 1) * 100
      a.mando = D.Mando({ giro: (v < 0 ? -Math.round(-v) : Math.round(v)) / 100, acelerar: k % 100 < 80, frenar: k % 100 > 90, frenoDeMano: k % 170 > 150 })
    })
    j.avanzar(1 / 60)
    if (k % 40 === 39) c.filas[(k - 39) / 40].forEach((f, i) => {
      const a = j.autos[i], mio = [a.x, a.y, a.vx, a.vy, a.rumbo, a.crono.choques, a.crono.ultima ?? -1, a.humo.length, a.trompo ? 1 : 0]
      f.forEach((v, n) => { peor = Math.max(peor, Math.abs(v - mio[n])); assert.ok(Math.abs(v - mio[n]) < .01, `cuadro ${k}, carro ${i}, dato ${n}: Mac ${v}, Windows ${mio[n]}`) })
    })
  }
})
test('un reto hecho en el Mac se abre en Windows', () => {
  const r = D.leerReto(datos.at(-1).reto)
  assert.deepStrictEqual([r.tiempo, r.carro, r.nivel, r.choques, r.suman, r.objetos.length, r.objetos[0].tipo], [12.34, 'gt', 2, 2, true, 1, 'barrera'])
  assert.ok(r.centro.length > 100)
})
test('un reto de ida y vuelta queda igual, y lo dañado se rechaza', () => {
  const p = new D.Pista('bota', 1536, 864, 48), centro = p.centro.map(q => ({ x: q.x / 1536, y: q.y / 864 }))
  const s = D.escribirReto({ centro, angosta: false, tiempo: 9.876, carro: 'copa', nivel: 1, choques: 3, suman: true }), r = D.leerReto('hola ' + s + ' chao')
  assert.deepStrictEqual([r.tiempo, r.carro, r.nivel, r.choques, r.suman], [9.87, 'copa', 1, 3, true])
  for (const malo of ['', 'DR2.', s.replace('DR2', 'DR1'), s.slice(0, 80), 'DR2.' + btoa(JSON.stringify({ p: Array(30).fill(9999), a: false, o: [], t: 1000, c: 'x' })), 'DR2.' + 'A'.repeat(70000), null]) assert.strictEqual(D.leerReto(malo), null)
})
test('los tiempos se leen bien', () => {
  assert.deepStrictEqual([9.87, 59.999, 60, 83.456].map(D.texto), ['9,87', '59,99', '1:00,00', '1:23,45'])
})
