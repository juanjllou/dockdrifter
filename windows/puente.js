// Lo único que la página puede pedirle a Windows.
const { contextBridge, ipcRenderer: r } = require('electron')
const manda = ['copiar', 'modo', 'raton', 'icono', 'fichas', 'control', 'renovar', 'contar', 'salir'], pide = ['pantalla', 'pegar'], oye = ['pantalla', 'foco', 'parquear', 'telefono', 'mando']
contextBridge.exposeInMainWorld('win', {
  manda: (c, ...d) => { if (manda.includes(c)) r.send(c, ...d) },
  pide: c => pide.includes(c) ? r.invoke(c) : Promise.reject(new Error(c)),
  oye: (c, f) => { if (oye.includes(c)) r.on(c, (_, d) => f(d)) },
})
