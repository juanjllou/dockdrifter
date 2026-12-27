# Prompt para Claude Code

Lo más fácil es pegar solo el enlace `https://github.com/juanjllou/dockdrifter` en Claude Code. Estos son los pasos que él sigue; si prefieres, copia todo lo que está dentro del recuadro y pégalo tú.

```
Quiero instalar DockDrifter en mi Mac: un juego gratis y de código abierto. Es un garaje en el Dock; al tocarlo sale un carrito que derrapa por toda la pantalla. El código está en https://github.com/juanjllou/dockdrifter

Hazlo paso a paso y explícame todo en palabras simples, porque no soy programador:

1. Revisa que tenga macOS 14 o más nuevo y las herramientas de Apple (xcode-select -p). Si faltan, corre xcode-select --install y espera a que yo termine de instalarlas.
2. Descarga el código de https://github.com/juanjllou/dockdrifter/releases/latest/download/dockdrifter.zip y descomprímelo en mi carpeta de usuario: queda en ~/DockDrifter. Si esa carpeta ya existe, pregúntame antes de tocarla.
3. Antes de compilar, lee el código y dime en pocas líneas qué hace, qué guarda y si manda algo a internet. Si ves algo raro, detente y dime.
4. Corre ./compilar.sh instalar. Primero corre las pruebas; si algo falla, no sigas: muéstrame el error. Al terminar abre el juego.
5. Explícame cómo dejarlo fijo en el Dock: clic derecho en el garaje › Opciones › Mantener en el Dock.
6. Dime las teclas: flechas o WASD para manejar, Espacio para el freno de mano, Esc para guardar el carro y escoger otro carro, otra pista u otro nivel.
7. Pregúntame si quiero un carro que no esté. Si digo que sí, agrégalo como dice CLAUDE.md, corre las pruebas y vuelve a instalar.

No uses sudo ni cambies ningún otro ajuste de mi Mac.
```
