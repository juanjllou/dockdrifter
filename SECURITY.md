# Seguridad

DockDrifter no se conecta a internet y no guarda nada tuyo: solo tus tiempos, tu pista, tus favoritos y lo último que escogiste, en las preferencias de la app.

**Control del teléfono.** Está apagado hasta que alguien escoge "Teléfono". Prendido, atiende solo en la dirección privada del Mac, con una clave de 128 bits nueva cada vez, que va en el código QR. Sin ella no se abre la página ni se aceptan órdenes, y una orden solo puede ser giro, gas, freno o freno de mano. La conexión es HTTP y WebSocket sin cifrar: quien pueda espiar esa misma red podría copiar la clave y mover el carro, nada más. Se apaga al volver a "Teclado" o al cerrar el juego.

**AirPods.** Usa el permiso de movimiento de macOS solo para girar el carro. El dato no se guarda ni sale del Mac.

Los retos son texto: el juego revisa cada código antes de abrirlo y rechaza lo que no sea una pista. Instálalo solo desde este repositorio y revisa los cambios de las copias hechas por terceros antes de compilar.

Si encuentras una falla de seguridad, no abras un issue público: repórtala en privado desde la pestaña **Security** del repositorio, botón **Report a vulnerability**.

Es un proyecto gratuito, sin plazos de respuesta garantizados.
