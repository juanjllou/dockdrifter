// La ventana: transparente, sin marco y del tamaño de la pantalla. El juego y el menú viven adentro (interfaz.js).
const { app, BrowserWindow, Menu, clipboard, ipcMain, nativeImage, screen } = require('electron'), path = require('path'), QR = require('qrcode'), { Telefono } = require('./telefono.js'), { CARROS } = require('./juego.js')
let w = null, telefono = null, modo = 'menu', ignora = null, raton = null
const di = (canal, d) => { if (w && !w.isDestroyed()) w.webContents.send(canal, d) }

/** true: los clics llegan a lo que haya debajo. */
function atravesar(si) { if (si !== ignora) { ignora = si; w.setIgnoreMouseEvents(si, { forward: true }) } }
function pantalla() {
  const { bounds: b, workArea: a } = screen.getPrimaryDisplay()
  return { ancho: b.width, alto: b.height, izquierda: a.x - b.x, arriba: a.y - b.y, derecha: b.x + b.width - a.x - a.width, abajo: b.y + b.height - a.y - a.height, raton }
}
/** Si el juego se abrió desde la barra de tareas, el carro sale de donde se hizo clic. */
function enBarra() {
  const { bounds: b, workArea: a } = screen.getPrimaryDisplay(), p = screen.getCursorScreenPoint(), en = r => p.x >= r.x && p.x < r.x + r.width && p.y >= r.y && p.y < r.y + r.height
  return en(b) && !en(a) ? { x: p.x - b.x, y: p.y - b.y } : null
}
function recordarRaton() { raton = enBarra() ?? raton }

function crear() {
  Menu.setApplicationMenu(null)
  recordarRaton()
  w = new BrowserWindow({ ...screen.getPrimaryDisplay().bounds, title: 'DockDrifter', icon: path.join(__dirname, 'arte', 'app.png'), show: false, frame: false, transparent: true, hasShadow: false, resizable: false, minimizable: false, maximizable: false, fullscreenable: false,
    webPreferences: { preload: path.join(__dirname, 'puente.js'), contextIsolation: true, sandbox: true, nodeIntegration: false, backgroundThrottling: false } })
  w.webContents.setWindowOpenHandler(() => ({ action: 'deny' }))
  w.webContents.on('will-navigate', e => e.preventDefault())
  w.loadFile(path.join(__dirname, 'index.html'))
  w.once('ready-to-show', () => { w.show(); w.focus() })
  // Un clic en el garaje de la barra de tareas mientras se maneja: la ventana pierde el foco y lo recupera ahí mismo. El carro se guarda.
  // La ventana no se deja minimizar: al volver de minimizada, Windows la dibuja a tres cuadros por segundo.
  let perdido = 0
  w.on('focus', () => {
    recordarRaton()
    const garaje = modo === 'juego' && Date.now() - perdido < 700 && enBarra()
    di('foco', true)
    if (garaje) di('parquear')
  })
  w.on('blur', () => { perdido = Date.now(); di('foco', false); if (modo === 'juego') atravesar(true) })
  w.on('minimize', () => setTimeout(() => { if (w) { w.restore(); w.hide(); w.show(); w.focus() } }, 50))      // Windows + D y parecidos
  w.on('closed', () => { w = null; app.quit() })
  screen.on('display-metrics-changed', () => { if (w) { w.setBounds(screen.getPrimaryDisplay().bounds); di('pantalla', pantalla()) } })
  // Encima de la barra de tareas los clics pasan de largo: así se puede tocar el garaje mientras se juega.
  setInterval(() => {
    if (!w || modo !== 'juego' || !w.isFocused()) return
    const a = screen.getPrimaryDisplay().workArea, p = screen.getCursorScreenPoint()
    atravesar(p.x < a.x || p.y < a.y || p.x >= a.x + a.width || p.y >= a.y + a.height)
  }, 60)

  telefono = new Telefono({ archivo: path.join(app.getPath('userData'), 'telefono.json'), alMando: (i, m) => di('mando', [i, m]),
    alCambiar: async d => di('telefono', { ...d, enlaces: await Promise.all(d.enlaces.map(e => QR.toDataURL(e, { margin: 1, scale: 6 }))) }) })
}

ipcMain.handle('pantalla', pantalla)
ipcMain.handle('pegar', async () => (await clipboard.readText()).slice(0, 60000))     // en Electron nuevo llega como promesa
ipcMain.on('copiar', (_, t) => clipboard.writeText(String(t).slice(0, 60000)))
ipcMain.on('modo', (_, m) => {
  modo = m
  if (m === 'juego') { w.setAlwaysOnTop(true, 'screen-saver'); atravesar(false) } else { w.setAlwaysOnTop(false); atravesar(true) }
})
ipcMain.on('raton', (_, encima) => { if (modo === 'menu') atravesar(!encima) })
ipcMain.on('icono', (_, id, abierto) => { if (CARROS.some(c => c.id === id)) w.setIcon(nativeImage.createFromPath(path.join(__dirname, 'arte', `${abierto ? 'abierto' : 'cerrado'}-${id}.png`))) })
ipcMain.on('fichas', (_, f) => telefono.jugadores(f.slice(0, 4).map(q => ({ id: CARROS.some(c => c.id === q.id) ? q.id : 'rayo', nombre: String(q.nombre), color: String(q.color) }))))
ipcMain.on('control', (_, si) => si ? telefono.prender() : telefono.apagar())
ipcMain.on('renovar', () => telefono.renovar())
ipcMain.on('contar', (_, l) => telefono.contar(l))
ipcMain.on('salir', () => app.quit())

app.setAppUserModelId('io.github.juanjllou.dockdrifter')
if (!app.requestSingleInstanceLock()) app.quit()
else {
  app.on('second-instance', () => { if (w) { if (w.isMinimized()) w.restore(); w.focus() } })
  app.on('will-quit', () => telefono?.apagar())
  app.whenReady().then(crear)
}
module.exports = { ventana: () => w, telefono: () => telefono }
