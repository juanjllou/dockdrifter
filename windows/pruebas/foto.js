// Abre el juego de verdad, lo maneja con el teclado y con un teléfono de mentira, y guarda fotos en fotos/. Se corre con `npm run foto`.
const { app } = require('electron'), fs = require('fs'), os = require('os'), path = require('path'), { execFile, execFileSync } = require('child_process'), WebSocket = require('ws')
const fotos = path.join(__dirname, '..', 'fotos'), duerme = ms => new Promise(r => setTimeout(r, ms))
fs.mkdirSync(fotos, { recursive: true })
app.setPath('userData', fs.mkdtempSync(path.join(os.tmpdir(), 'dd-foto-')))
const { ventana, telefono } = require('../main.js'), errores = [], reporte = []
const listo = setTimeout(() => { console.log('FALLA: se demoró demasiado', reporte); app.exit(1) }, 100000)
const bien = (que, si) => { reporte.push((si ? 'ok ' : 'FALLA ') + que); console.log(reporte.at(-1)) }
/** La pantalla entera, con el escritorio debajo: solo así se ve si la ventana es transparente. */
function escritorio(n) {
  if (process.platform !== 'win32') return
  execFileSync('powershell', ['-NoProfile', '-Command', `Add-Type -AssemblyName System.Windows.Forms,System.Drawing; $b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $i=New-Object System.Drawing.Bitmap $b.Width,$b.Height; [System.Drawing.Graphics]::FromImage($i).CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size); $i.Save('${path.join(fotos, n + '.png')}')`])
}
app.whenReady().then(async () => {
  while (!ventana()) await duerme(50)
  const w = ventana(), js = c => w.webContents.executeJavaScript(c), foto = async n => fs.writeFileSync(path.join(fotos, n + '.png'), (await w.webContents.capturePage()).toPNG())
  w.webContents.on('console-message', e => { if (e.level === 'error' || e.level === 'warning') errores.push(e.message) })
  const tecla = (keyCode, abajo) => w.webContents.sendInputEvent({ type: abajo ? 'keyDown' : 'keyUp', keyCode })
  const fluidez = async cuando => {
    const n = await js(`new Promise(r => { let n = 0; const t = performance.now(), f = () => { n++; performance.now() - t < 1500 ? requestAnimationFrame(f) : r(n / 1.5) }; f() })`)
    bien(`fluidez ${cuando}: ${Math.round(n)} cuadros por segundo`, n > 10)
  }
  await duerme(2500)
  // Aquí se comprueba el juego, no quién tiene el foco en la máquina de pruebas.
  w.focus()
  bien('el menú se ve con 12 carros y 11 pistas', await js(`!$('menu').hidden && $('carros').children.length === 12 && $('pistas').children.length === 11`))
  bien('Arrancar queda a la vista', await js(`(r => r.bottom <= innerHeight && r.top > 0)($('arrancar').getBoundingClientRect())`))
  await foto('1-menu'); escritorio('1-menu-escritorio')

  await js(`$('arrancar').click()`)
  await duerme(3000)
  await js(`enFoco = true; seguir()`)
  bien('el carro sale solo del garaje', await js(`!!escena && !escena.adentro && escena.juego.autos[0].tiempo > .5`))
  const x0 = await js(`[escena.juego.autos[0].x, escena.juego.autos[0].y]`)
  tecla('Up', true); await duerme(900); tecla('Left', true); tecla('Space', true); await duerme(700)
  const a = await js(`(a => ({ x: a.x, y: a.y, piloto: a.piloto, v: a.velocidad, humo: a.humo.length, trazos: escena.trazos.length }))(escena.juego.autos[0])`)
  bien('con el teclado maneja la persona: ' + JSON.stringify(a), !a.piloto && a.v > 100 && Math.hypot(a.x - x0[0], a.y - x0[1]) > 30)
  bien('derrapa, echa humo y deja marca', a.humo > 0 && a.trazos > 0)
  await foto('2-libre'); escritorio('2-libre-escritorio')
  for (const k of ['Up', 'Left', 'Space']) tecla(k, false)
  await fluidez('manejando')
  tecla('Escape', true); tecla('Escape', false); await duerme(1600)
  bien('Esc parquea y vuelve al menú', await js(`!escena && !$('menu').hidden`))

  // Lo que hace un clic en el garaje de la barra de tareas mientras se maneja.
  await js(`$('arrancar').click()`)
  await duerme(2600)
  await js(`enFoco = true; seguir()`)
  if (process.platform === 'win32') {
    // Un clic de verdad, con el mouse de Windows, en el icono de la barra de tareas.
    const pasos = [], n0 = Date.now()
    for (const e of ['blur', 'focus', 'minimize']) w.on(e, () => pasos.push(e + ' ' + (Date.now() - n0)))
    const clic = () => execFile('powershell', ['-NoProfile', '-Command', `Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes; Add-Type -Namespace U -Name M -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y); [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint x,uint y,uint d,int e);'
      $r=[System.Windows.Automation.AutomationElement]::RootElement; $b=$r.FindFirst('Children',(New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ClassNameProperty,'Shell_TrayWnd')))
      $i=$b.FindAll('Descendants',[System.Windows.Automation.Condition]::TrueCondition) | ?{ $_.Current.Name -match 'DockDrifter|Electron' -and $_.Current.ControlType.ProgrammaticName -match 'Button' } | select -First 1
      $q=$i.Current.BoundingRectangle; $x=[int]($q.X+$q.Width/2); $y=[int]($q.Y+$q.Height/2); "$($i.Current.Name) $x $y"; [U.M]::SetCursorPos($x,$y); sleep -m 300; [U.M]::mouse_event(2,0,0,0,0); sleep -m 80; [U.M]::mouse_event(4,0,0,0,0)`], (e, o, x) => pasos.push('clic ' + String(o).trim().replace(/\s+/g, ' ') + (x ? ' ' + String(x).slice(0, 200) : '')))
    clic()
    for (let i = 0; i < 120 && !pasos.some(p => p.startsWith('clic')); i++) await duerme(100)
    await duerme(1800)
    bien('clic en el garaje: el carro se guarda y sale el menú. ' + pasos.join(', '), !w.isMinimized() && await js(`!escena && !$('menu').hidden`))
    escritorio('2b-clic-garaje')
    await fluidez('después de tocar el garaje')
    w.minimize(); await duerme(600)
    const abajo = w.isMinimized()
    w.restore(); await duerme(900)
    bien('en el menú se deja minimizar y vuelve', abajo && !w.isMinimized() && w.isVisible())
    await fluidez('después de minimizada')
  }
  await js(`if (escena) verMenu()`)
  w.blur(); await js(`$('arrancar').click()`); await duerme(2600)
  await js(`enFoco = true; seguir()`)
  w.webContents.send('foco', false); await duerme(300)
  const t1 = await js(`escena.juego.autos[0].tiempo`); await duerme(500)
  bien('si trabajas en otra cosa, el que maneja solo sigue', await js(`escena.juego.autos[0].tiempo`) > t1)
  await js(`escena.juego.autos[0].piloto = false`); w.webContents.send('foco', false); await duerme(200)
  const t2 = await js(`escena.juego.autos[0].tiempo`); await duerme(400)
  bien('y si lo manejabas tú, se pausa', await js(`escena.juego.autos[0].tiempo`) === t2)
  await js(`enFoco = true; verMenu()`)

  await js(`cambiar({ pista: 'premio', nivel: 0 }); $('arrancar').click()`)
  await duerme(2600)
  await js(`enFoco = true; seguir()`)
  tecla('Up', true)
  await js(`(async () => { for (let i = 0; i < 4000 && escena.juego.autos[0].crono.ultima === null; i++) { const a = escena.juego.autos[0]; a.piloto = false; a.mando = DD.Mando({ acelerar: true }); escena.juego.avanzar(1 / 60) } })()`)
  await duerme(500)
  await foto('3-pista'); escritorio('3-pista-escritorio')
  tecla('Up', false)
  bien('una vuelta en fácil queda guardada: ' + await js(`$('tablero').textContent`), await js(`record('premio')?.tiempo > 5`))
  // Cada carro guarda lo suyo, y un tiempo de antes no se pierde cuando otro carro lo supera.
  bien('cada carro guarda su tiempo', await js(`(() => {
    localStorage.setItem('vuelta-ocho-0-n', JSON.stringify({ tiempo: 30, carro: 'rayo', choques: 1 }))
    const antes = recordDe('ocho', 'rayo').tiempo === 30 && !recordDe('ocho', 'gt')
    const otro = anotar('ocho', { tiempo: 25, carro: 'gt', choques: 0 }) && record('ocho').carro === 'gt' && recordDe('ocho', 'rayo').tiempo === 30
    const mejora = anotar('ocho', { tiempo: 28, carro: 'rayo', choques: 0 }) && recordDe('ocho', 'rayo').tiempo === 28 && record('ocho').tiempo === 25
    return antes && otro && mejora && !anotar('ocho', { tiempo: 29, carro: 'rayo', choques: 0 }) && recordDe('ocho', 'rayo').tiempo === 28
  })()`))
  await js(`verMenu()`)
  bien('el botón de compartir dice el tiempo: ' + await js(`$('retar').textContent`), await js(`!$('retar').disabled && $('retar').textContent.startsWith('Compartir mi tiempo: ' + DD.texto(record('premio').tiempo))`))
  bien('y queda a la vista', await js(`(r => r.bottom <= innerHeight && r.top > 0)($('retar').getBoundingClientRect())`))
  await foto('3b-tiempos')
  await js(`cambiar({ carros: ['gt', ...s.carros.slice(1)] })`)
  bien('un carro sin tiempo en esa pista no tiene qué compartir', await js(`$('retar').disabled && $('retar').textContent === 'Compartir mi tiempo'`))
  await js(`cambiar({ carros: ['rayo', ...s.carros.slice(1)] })`)
  await js(`$('retar').click()`)
  await duerme(300)
  await js(`$('pegar').click()`)
  await duerme(400)
  bien('retar y pegar el reto: ' + await js(`$('aviso').textContent`), await js(`s.pista === 'reto' && $('pistas').children.length === 12`))

  telefono().donde = () => '127.0.0.1'
  await js(`cambiar({ jugadores: 4, pista: 'bota' })`)
  await duerme(1500)
  bien('cuatro códigos QR', await js(`$('codigos').querySelectorAll('figure img').length === 4`))
  await foto('4-telefonos')
  const u = new URL(telefono().enlaces[2]), c = new WebSocket(`ws://${u.host}/`, u.pathname.slice(1))
  let dice = 0
  c.on('open', () => c.send(u.pathname.slice(1)))
  c.on('message', d => { if ('v' in JSON.parse(d)) dice++ })
  await js(`$('arrancar').click()`)
  await duerme(2600)
  await js(`enFoco = true; seguir()`)
  const m = setInterval(() => c.readyState === 1 && c.send('0.10,1'), 60)
  await duerme(1500)
  bien('el teléfono del jugador 3 maneja su carro y nada más', await js(`JSON.stringify(escena.juego.autos.map(a => a.piloto)) === '[true,true,false,true]'`))
  bien('el tablero llega al teléfono', dice > 3)
  await foto('5-cuatro')
  clearInterval(m); c.terminate()
  bien('sin errores en la página ' + errores.join(' | '), !errores.length)
  clearTimeout(listo)
  app.exit(reporte.some(r => r.startsWith('FALLA')) ? 1 : 0)
}).catch(e => { console.log('FALLA', e); app.exit(1) })
