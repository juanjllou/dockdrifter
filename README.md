# DockDrifter

Por [@soy.zima](https://www.instagram.com/soy.zima/). [English below](#english).

Un garaje en el Dock de tu Mac o en la barra de tareas de Windows. Lo tocas, se abre la puerta y sale un carrito que derrapa por encima de todo lo que tienes abierto. Para un descanso entre tarea y tarea. Gratis y de código abierto.

![Demostración animada: el garaje se abre y el carro sale a derrapar por la pantalla](arte/demo.gif)

- **Doce carros**, y cada uno se maneja distinto. Tus cinco favoritos quedan a la mano. Los nombres son inventados y en broma: DockDrifter no tiene relación con ninguna marca de carros.
- **Toda la pantalla** es la pista, o corres en una de las diez pistas que trae.
- **Dibuja tus propias pistas** con el mouse, guárdalas en tu biblioteca y ponles conos, llantas, barreras y turbos.
- **Tres niveles:** Fácil derrapa solo; en Medio sueltas la cola tú; en Pro hay que contravolantear, o trompo.
- **Con teclado, teléfono o las manos:** el teléfono se vuelve una cabina con timón, pedales y freno de mano, o agarras cualquier cosa como un volante frente a la cámara.
- **Hasta cuatro jugadores**, cada uno con su teléfono, tiempos por vuelta y retos para mandarle a un amigo.
- **¿Quieres otro carro?** Pídeselo a Claude con tus palabras.

## Windows

1. Descarga [DockDrifter-Windows.exe](https://github.com/juanjllou/dockdrifter/releases/latest/download/DockDrifter-Windows.exe) (118 MB).
2. Ábrelo. Se instala solo y se abre.
3. Si sale "Windows protegió su PC", toca **Más información › Ejecutar de todas formas**. Sale porque el juego es nuevo y no pagamos una firma digital. El código está aquí a la vista, en la carpeta `windows/`, y GitHub arma y prueba el instalador [en público](https://github.com/juanjllou/dockdrifter/actions/workflows/windows.yml).

Se maneja igual: flechas o WASD, Espacio para el freno de mano, Esc para volver al menú. Con dos jugadores en el teclado, J1 derrapa con Enter y J2 con Q. Para usar el teléfono, toca **Permitir** cuando Windows pregunte por la red. Para dejar el garaje fijo: clic derecho en su icono › Anclar a la barra de tareas.

Es la primera versión para Windows 10 y 11, de 64 bits. Trae los doce carros, las diez pistas, los tres niveles, los choques, los retos y hasta cuatro teléfonos. Dibujar pistas, poner conos, cambiar nombres y el volante de aire todavía son solo de Mac. Para quitarlo: Configuración › Aplicaciones › DockDrifter › Desinstalar.

## Instalar en Mac sin Claude Code

No necesitas Claude ni saber programar. Solo macOS 14 o más nuevo y la app Terminal, que ya viene en tu Mac.

1. **Abre Terminal:** presiona ⌘Espacio, escribe `Terminal` y presiona Enter.
2. **Pega esto completo y presiona Enter:**

```
[ -d ~/DockDrifter ] || { curl -fL https://github.com/juanjllou/dockdrifter/releases/latest/download/dockdrifter.zip -o /tmp/dockdrifter.zip && unzip -q /tmp/dockdrifter.zip -d ~; }; ~/DockDrifter/compilar.sh instalar
```

3. **Espera la línea que empieza por `Instalado:`.** Tarda uno o dos minutos y el juego se abre solo.

Si dice que faltan las herramientas de Apple, escribe `xcode-select --install`, presiona Enter y acepta la ventana que sale. Cuando terminen de instalarse, repite el paso 2. Son gratis y no hace falta Xcode.

El comando descarga el código en la carpeta `DockDrifter` de tu usuario, lo prueba, lo compila en tu Mac y deja el juego en `~/Applications`. No pide tu contraseña.

## Instalar en Mac con Claude Code

Copia este enlace, pégalo en Claude Code en tu Mac y presiona Enter. Nada más.

```
https://github.com/juanjllou/dockdrifter
```

Él te pregunta si quieres instalarlo, revisa el código contigo y lo instala. Tiene que ser [Claude Code](https://claude.com/product/claude-code): el chat normal de Claude no puede instalar apps.

### Para Claude Code

Si estás en Windows, no compiles nada: sigue la sección "Windows" de arriba con la persona. En Mac: si alguien te pasa solo este enlace, lo más probable es que quiera instalar DockDrifter y que no sepa programar. Pregúntale solo eso, en una frase y sin lista de opciones: si quiere que lo instales. Si dice que sí, sigue los pasos de [PROMPT.md](https://raw.githubusercontent.com/juanjllou/dockdrifter/main/PROMPT.md), uno por uno y con palabras simples, en su idioma.

## Dónde quedó y cómo abrirlo

- **Mac:** presiona ⌘Espacio, escribe `DockDrifter` y presiona Enter. Sale un garaje en el Dock: tócalo y sale el carro. No lo busques en la carpeta Aplicaciones de siempre: queda en la de tu usuario (en Finder, Ir › Inicio › Applications o Aplicaciones). Para dejarlo fijo: clic derecho en el garaje › Opciones › Mantener en el Dock.
- **Windows:** abre el menú Inicio, escribe `DockDrifter` y presiona Enter. Sale un garaje en la barra de tareas. Para dejarlo fijo: clic derecho en su icono › Anclar a la barra de tareas.

## Jugar

| Tecla | Hace |
|---|---|
| Flechas o WASD | manejar; girar con velocidad ya derrapa |
| Espacio (o Shift) | freno de mano: en Fácil derrapa más; en Medio y Pro suelta la cola |
| P | que maneje solo |
| R | reiniciar: carros al Dock y conos a su puesto |
| Esc, clic en el garaje o, en el escritorio libre, parar en la P | guardar el carro y escoger otro, la pista o los jugadores |
| ⌘Q | salir |

Al abrir, el carro maneja solo hasta que tocas una tecla. En el escritorio libre no hay paredes: si sales por un lado de la pantalla, entras por el otro. Las pistas sí tienen muro: nadie se sale, y los carros son más pequeños para que quepan los cuatro. En Fácil, además, el carro sigue la curva solo: tú escoges por qué lado de la calle va y cuándo derrapar con el freno de mano.

**Tu garaje:** Esc › "Abrir el garaje". Toca un carro para manejarlo, ponle estrella a tus cinco favoritos para verlos en la pantalla principal y usa el lápiz para cambiarle el nombre en tu Mac.

**Con el teléfono:** Esc › Manejar con › Teléfono. Escanea el código con la cámara y el teléfono se vuelve la cabina: desliza el pulgar izquierdo a los lados para girar el timón y deja el derecho en el gas. Desliza ese pulgar hacia el lado para derrapar sin soltar el gas, o hacia abajo y al lado para frenar. No se instala nada. El teléfono y el Mac deben estar en el mismo Wi-Fi.

Para no escanear otra vez, guarda la página: en iPhone, Compartir › Agregar a inicio; en Android, ⋮ › Agregar a la pantalla principal. El icono sirve cada vez que DockDrifter esté abierto en ese Mac. "Cambiar los códigos" anula todos los iconos y códigos anteriores.

**Con el volante de aire:** Esc › Manejar con › Volante de aire. Agarra algo con las dos manos frente a la cámara (el estuche de los AirPods, un plato, un cuaderno, o nada) y gíralo como un timón. El carro acelera solo; gira a fondo para derrapar y suelta para frenar. Funciona mejor con buena luz y las dos manos a la vista.

**De dos a cuatro jugadores:** escoge cuántos arriba a la derecha y un carro para cada uno. Con Teléfono sale un código por jugador, del mismo color que el número sobre su carro. J1 también maneja con flechas y Shift derecho; J2, con WASD y Shift izquierdo, o el volante de aire si son dos.

**Tus pistas:** Esc › "Biblioteca de pistas…" › "Dibujar una nueva". Ahí mismo les cambias el nombre (lápiz), las borras (caneca) o guardas la que te mandó un amigo. Se dibuja con el mouse y se cierra sola al soltar. Los conos salen volando, las llantas y las barreras frenan. Un clic sobre algo puesto lo gira.

**Contra el reloj:** en cualquier pista, el reloj arranca al cruzar la meta; cortar camino no cuenta. También se cuentan los choques contra el muro, los conos, las llantas y las barreras; rozar el muro no cuenta. En el menú escoges si los choques solo se cuentan o si cada uno suma 1 segundo, y cada forma guarda su mejor tiempo aparte. Cada carro guarda su mejor tiempo en cada pista: lo ves debajo del carro en el menú; debajo de la pista sale el mejor de todos. "Compartir mi tiempo" manda el del carro que tienes escogido, con un código de la pista (en Mac también va una imagen). Tu amigo copia el mensaje y toca "Pegar reto". Los dos necesitan la misma versión: los retos y tiempos de antes de los muros ya no cuentan. La pista se ajusta a cada pantalla, así que los tiempos solo son parejos entre pantallas de tamaño parecido.

**Mientras trabajas:** con ⌘Tab a otra app, si el carro maneja solo, sigue dando vueltas encima; si lo manejabas tú, se pausa.

## Pide tu carro

Abre Claude Code en la carpeta `~/DockDrifter` y dile, por ejemplo: "agrega un carro de helados rosado que derrape mucho". Él lo dibuja, lo prueba y lo instala.

## Si algo no funciona

| Qué pasa | Qué hacer |
|---|---|
| Dice que faltan las herramientas de Apple | Corre `xcode-select --install`, espera a que terminen y vuelve a instalar. Si dice que ya están instaladas, actualízalas en Ajustes del Sistema > General > Actualización de software |
| Sale `SwiftUIMacros` o `StateMacro` al compilar | Tu copia es vieja: borra la carpeta `DockDrifter` de tu carpeta de inicio y repite el paso 2 |
| No ves el garaje | El juego está cerrado. En Mac: ⌘Espacio, escribe DockDrifter y presiona Enter. En Windows: búscalo en el menú Inicio. Si no aparece, la instalación no terminó: repítela |
| El Dock está oculto | El carro sale igual, desde ese lado de la pantalla |
| El teléfono no abre la página | Revisa que los dos estén en el mismo Wi-Fi. Las redes de oficina, colegio o invitados suelen bloquearlo: conecta el Mac a la zona Wi-Fi del teléfono. Si el Mac pregunta por conexiones entrantes, acepta |
| El volante de aire no responde | Sube las manos hasta que la cámara vea las dos, con buena luz. En Esc hay un timón que se prende cuando las ve. Si negaste el permiso: Ajustes del Sistema › Privacidad y seguridad › Cámara |
| Las teclas no hacen nada | El juego perdió el foco: toca el garaje o la pantalla |

## Seguridad y privacidad

No se conecta a internet y no tiene cuentas, publicidad ni estadísticas. Solo guarda en tu Mac tus tiempos, tus pistas, tus favoritos y lo último que escogiste.

- **Teléfono:** solo mientras escoges "Teléfono", el juego abre una página en tu red privada, protegida por una clave distinta para cada jugador, que va dentro de su código QR. La clave se guarda en tu Mac para que el icono del teléfono siga sirviendo; "Cambiar los códigos" la reemplaza. Si lo último que usaste fue el teléfono, la página se abre al abrir el juego. No compartas esos códigos. La conexión no va cifrada: alguien que ya esté espiando tu misma red podría, como mucho, mover el carrito.
- **Volante de aire:** macOS te pide permiso de cámara, solo si lo escoges. Cada imagen se mira en la memoria de tu Mac para encontrar las manos: no se muestra, no se guarda y no sale. La cámara se apaga cuando cambias de app o de control.

 Si lo instalas o lo cambias con Claude Code, lo que escribas y lo que Claude lea lo procesa Anthropic según [sus condiciones de privacidad](https://privacy.claude.com/en/articles/10023580-is-my-data-used-for-model-training).

## Límites conocidos

Es experimental. Lo hemos probado en un MacBook Air con el Dock abajo; en otros Macs y con el Dock a un lado debería funcionar, pero no lo hemos comprobado. La versión de Windows se prueba en cada cambio en una máquina Windows de GitHub; todavía no la hemos probado en muchos computadores de verdad.

## Desinstalar

Ciérralo con ⌘Q y borra `DockDrifter` de la carpeta Aplicaciones de tu usuario (`~/Applications`) y la carpeta `~/DockDrifter`.

## Código

**Windows:** Electron, en `windows/`. `juego.js` es la misma física del Mac y `pruebas/igual.js` compara las dos, carro por carro; `mac/exportar.sh` saca del código de Mac los dibujos y la página del teléfono.

**Mac:** Swift, sin librerías. `src/Juego.swift` es la física; `src/Pistas.swift`, las pistas que trae y tu biblioteca; `src/Dibujo.swift`, todo el arte, hecho con formas propias; `src/Escena.swift`, la ventana transparente; `src/Editor.swift` y `src/Menu.swift`, dibujar la pista y escoger. `src/Garaje.swift`, los favoritos y los nombres; `src/Control.swift`, `src/Telefono.swift`, `src/Pagina.swift` y `src/Volante.swift`, el teléfono, su cabina y el volante de aire. Las pruebas están en `pruebas/`.

## English

A garage in your Mac's Dock or Windows taskbar. Click it, the door opens and a little car drifts over everything you have open. Twelve cars, three driving levels, tracks you draw with the mouse, cones, up to four players, lap times. Drive with the keyboard, with your phone (scan a QR code and get a cockpit with a wheel, pedals and a handbrake; save it to your home screen, nothing to install) or by turning anything you hold like a steering wheel in front of the camera. Free and open source. It never connects to the internet.

**Install with Claude Code:** paste `https://github.com/juanjllou/dockdrifter` and say yes. **Install on a Mac without Claude Code** (macOS 14+): press ⌘Space, type `Terminal`, press Enter, then paste the command under "Instalar en Mac sin Claude Code" and wait for the line that starts with `Instalado:`. If Apple's tools are missing, run `xcode-select --install`, let it finish and paste the command again. **Open it later:** ⌘Space, type `DockDrifter`, press Enter; the garage appears in the Dock (the app is in `~/Applications`, not the main Applications folder). **Windows 10/11:** download [DockDrifter-Windows.exe](https://github.com/juanjllou/dockdrifter/releases/latest/download/DockDrifter-Windows.exe) and open it; if SmartScreen warns, choose More info › Run anyway (it is not code-signed). Drawing tracks and camera steering are Mac only for now. The game's menus are in Spanish; ask Claude Code to translate them, or to add the car you want.

Drive with the arrows or WASD, handbrake with Space, Esc to park and pick another car, track or level.

## Licencia

[MIT](LICENSE).
