# Seguridad

DockDrifter no se conecta a internet y no guarda nada tuyo: solo tus tiempos, tu pista, tus favoritos y lo último que escogiste, en las preferencias de la app.

**Control del teléfono.** Está apagado hasta que alguien escoge "Teléfono"; esa elección se recuerda, así que la próxima vez se prende al abrir el juego. Prendido, atiende solo en la dirección privada del Mac, con una clave de 128 bits por jugador, que va en su código QR. Las claves y el puerto se guardan en las preferencias de la app para que sirva el icono de la pantalla de inicio; "Cambiar los códigos" las reemplaza y saca a todos. Sin ella no se abre la página ni se aceptan órdenes, y una orden solo puede ser giro, gas, freno o freno de mano. La conexión es HTTP y WebSocket sin cifrar: quien pueda espiar esa misma red, o hacerse pasar en ella por el nombre de tu Mac, podría copiar la clave y mover ese carro hasta que cambies los códigos, nada más. El teléfono recibe el nombre de su carro, su velocidad y sus tiempos. Se apaga al volver a "Teclado" o al cerrar el juego.

**Volante de aire.** Usa la cámara solo si alguien lo escoge y solo mientras el juego está al frente. Las imágenes se analizan en la memoria del Mac con las herramientas de Apple para ubicar manos y muñecas; no se muestran, no se guardan y no salen del Mac. No reconoce personas.

Los retos son texto: el juego revisa cada código antes de abrirlo y rechaza lo que no sea una pista. Instálalo solo desde este repositorio y revisa los cambios de las copias hechas por terceros antes de compilar.

Si encuentras una falla de seguridad, no abras un issue público: repórtala en privado desde la pestaña **Security** del repositorio, botón **Report a vulnerability**.

Es un proyecto gratuito, sin plazos de respuesta garantizados.
