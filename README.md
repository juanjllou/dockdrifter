# DockRacer (v1)

Juego de carreras que corre en el Dock: un cupé azul derrapando en una pista roja. Para uso personal.

## Abrir
1. La primera vez: doble clic en `Compilar.command`. Prueba la lógica, arma `DockRacer.app` en `~/Applications` y la abre.
2. Después: abre `DockRacer` desde Aplicaciones de tu usuario o Spotlight.

## Jugar
| Tecla | Hace |
|---|---|
| ↑ / W | acelerar |
| ↓ / S | frenar y reversa |
| ← → / A D | girar |
| Espacio | freno de mano (derrape) |
| R | reiniciar |
| ⌘Q o cerrar la ventana | salir |

El icono del Dock muestra el carro de cerca. La ventana encima del Dock muestra toda la pista y es la
que recibe el teclado: si haces clic en otra app, el juego se pausa; clic en el icono y sigue.

## v2 (no incluida)
Control con la cabeza usando los AirPods (`CMHeadphoneMotionManager`): basta con que llene `Mando.giro`
(admite valores entre -1 y 1) y pedir permiso de movimiento en `Info.plist`.
