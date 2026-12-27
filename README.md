# DockDrifter (v2)

Un garaje en el Dock. Al tocarlo se abre la puerta, sale el carro y maneja por toda la pantalla. Para uso personal.

## Abrir
1. La primera vez: doble clic en `Compilar.command`. Prueba la lógica, arma `DockDrifter.app` en `~/Applications` y la abre.
2. Después: ábrela desde Spotlight, o déjala fija en el Dock (clic derecho en el icono > Opciones > Mantener en el Dock).

## Jugar
| Tecla | Hace |
|---|---|
| Flechas o WASD | manejar; girar con velocidad ya derrapa |
| Espacio (o Shift) | freno de mano: en Fácil derrapa más; en Medio y Pro suelta la cola |
| P | que maneje solo |
| R | reiniciar: carros al Dock y conos a su puesto |
| Parar en la P, Esc o clic en el garaje | guardar el carro y escoger otro, la pista o los jugadores |
| ⌘Q | salir |

Al abrir, el carro maneja solo hasta que tocas una tecla. No hay paredes: si sales por un lado de la pantalla, entras por el otro.

**Dos jugadores:** J1 flechas y Shift derecho; J2 WASD y Shift izquierdo.

**Tu pista:** Esc > "Dibuja la tuya". Se dibuja con el mouse y se cierra sola al soltar. En cualquier pista, o en el
escritorio libre, se ponen conos (salen volando), llantas y barreras (frenan) y turbos. Un clic sobre algo puesto lo gira.

**Niveles** (cada uno guarda sus propios tiempos):
- Fácil: gira y derrapa solo; nunca hace trompo.
- Medio: la cola se suelta con un toque de freno o el freno de mano en la curva, y se sostiene con gas.
- Pro: hay que frenar antes de la curva; la cola se suelta igual, pero se sostiene con gas y contravolante. Si te pasas, trompo.

**Contra el reloj:** en cualquier pista, el reloj arranca al cruzar la meta; cortar camino no cuenta. Se guarda tu mejor vuelta.
"Retar a un amigo…" comparte una imagen y un código con la pista, los objetos y el tiempo. Tu amigo copia el mensaje y toca
"Pegar reto". La pista se ajusta a cada pantalla, así que los tiempos solo son parejos entre pantallas de tamaño parecido.

Con ⌘Tab a otra app: si el carro maneja solo, sigue dando vueltas encima de tu trabajo; si lo manejabas tú, se pausa.

## Código
| Archivo | Qué tiene |
|---|---|
| `src/Juego.swift` | física, pistas, objetos y piloto automático, sin dibujo |
| `src/Tiempos.swift` | cronómetro y retos |
| `src/Dibujo.swift` | todo el arte, hecho con formas propias |
| `src/Escena.swift` | la ventana transparente y las capas |
| `src/Editor.swift`, `src/Menu.swift` | dibujar la pista y escoger |
| `pruebas/main.swift` | pruebas de la lógica |

## Falta
Control con la cabeza usando los AirPods (`CMHeadphoneMotionManager`): basta con llenar `Mando.giro` y pedir el permiso de movimiento.
