# DockDrifter: instrucciones para Claude Code

Quien abre esta carpeta casi siempre es una persona que no programa. Habla en su idioma, con palabras simples, y explica cada paso antes de hacerlo.

- **Instalar:** sigue los pasos de `PROMPT.md`.
- **En Windows:** no se compila nada. Sigue la sección "Windows" de `README.md`.
- **Algo falla:** usa la tabla "Si algo no funciona" de `README.md`.
- **Cambiar algo:** haz el cambio más pequeño posible, corre `./compilar.sh pruebas` y luego `./compilar.sh instalar`.
- No uses `sudo` ni cambies ajustes del Mac. No agregues internet, permisos ni librerías. El control del teléfono solo atiende la red privada y siempre con la clave del QR de cada jugador: no lo debilites. La página (`src/Pagina.swift`) va completa en un texto, sin archivos de afuera. La cámara solo se prende al escoger el volante de aire, y ninguna imagen se guarda, se muestra ni se envía.

## Agregar un carro
Es lo que más piden. Son dos sitios, con el mismo `id`:
1. `src/Juego.swift`, `Carro.todos`: nombre, estilo en tres o cuatro palabras y cómo se maneja. Rangos probados: `potencia` 390–560, `maxima` 480–660, `agarre` 5–9.5, `agarreDerrape` 1.6–2.9 (más bajo = se va más de cola). Quédate dentro.
2. `src/Dibujo.swift`, `trajes`: cómo se ve. `cuerpo` es la mitad de la silueta vista desde arriba, de la cola (x = -49) a la nariz (x = 50), con media anchura entre 5 y 25. El carro mira hacia +x y debe caber en 104 x 50.

Si el carro necesita algo que `Traje` no tiene (un letrero, una carga, una figura encima), agrega un campo opcional a `Traje` y dibújalo en `carroceria`, sin cambiar los demás carros. El garaje del Dock lo dibuja `frente`, con los mismos colores.

Después corre `./compilar.sh pruebas`: revisan que cada carro derrape, no se frene y termine las pistas. Para ver cómo quedó sin abrir el juego: `~/Applications/DockDrifter.app/Contents/MacOS/DockDrifter --retratos CARPETA` guarda un PNG de cada carro. Míralo antes de decir que está listo.

La versión de Windows (`windows/`) tiene su propia lista en `windows/juego.js`, `CARROS`. Después de cambiar un carro o el manejo, repite el cambio ahí, corre `windows/mac/exportar.sh` y luego `npm test` dentro de `windows/`: falla si las dos versiones no manejan igual.

Usa nombres y formas propias: describe el carro ("deportivo azul de los noventa"), sin marcas, modelos ni logos reales, sobre todo si la persona va a compartir su copia. Los nombres de los carros que ya vienen son parodias inventadas; cada quien puede ponerle otro nombre en su Mac con el lápiz.
