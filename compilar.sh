#!/bin/bash
# Compila DockDrifter en este Mac. Solo necesita las herramientas de Apple: xcode-select --install
#   ./compilar.sh pruebas    corre las pruebas de la lógica
#   ./compilar.sh instalar   prueba, compila, instala en ~/Applications y abre el juego
# No usa sudo ni internet.
set -euo pipefail
cd "$(dirname "$0")"
MODO="${1:-instalar}"
case "$MODO" in pruebas|instalar) ;; *) echo "Uso: ./compilar.sh [pruebas|instalar]"; exit 2 ;; esac
# A veces el Mac tiene las herramientas pero apunta a un Xcode que ya no está. Se usan solo aquí, sin cambiar el ajuste del Mac.
clt="${HERRAMIENTAS:-/Library/Developer/CommandLineTools}"
if ! xcrun --find swiftc >/dev/null 2>&1 && [ -x "$clt/usr/bin/swiftc" ]; then export DEVELOPER_DIR="$clt"; fi
motivo="$(xcrun --find swiftc 2>&1 >/dev/null)" || {
  echo "Faltan las herramientas de Apple. Corre: xcode-select --install"
  echo "Si dice que ya están instaladas, actualízalas en Ajustes del Sistema > General > Actualización de software."
  echo "Detalle: $motivo"
  exit 1
}

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

probar() {
  xcrun swiftc -O src/Juego.swift src/Pistas.swift src/Tiempos.swift src/Control.swift src/Garaje.swift pruebas/main.swift -o "$tmp/pruebas"
  "$tmp/pruebas"
}
if [ "$MODO" = pruebas ]; then probar; exit; fi

# Las pruebas y la app se compilan al tiempo; si una prueba falla, no se instala nada.
echo "Probando la lógica y compilando…"
app="$tmp/DockDrifter.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$tmp/Garaje.iconset"
probar > "$tmp/pruebas.txt" 2>&1 & pid=$!
xcrun swiftc -O src/*.swift -o "$app/Contents/MacOS/DockDrifter"
wait "$pid" || { cat "$tmp/pruebas.txt"; echo "Una prueba falló: no se instaló nada."; exit 1; }
echo "Pruebas bien: $(grep -c '^ok' "$tmp/pruebas.txt")"

# Se arma y se firma fuera del proyecto: en Documentos, iCloud agrega etiquetas que codesign rechaza.
cp Info.plist "$app/Contents/Info.plist"
"$app/Contents/MacOS/DockDrifter" --revisar-menu > "$tmp/menu.txt" 2>&1 || {
    cat "$tmp/menu.txt"
    if grep -q FALLA "$tmp/menu.txt"; then echo "El menú no se ve completo: no se instaló nada."
    else echo "La revisión del menú no terminó: no se instaló nada. Lo más común es no tener la sesión de Mac abierta; si lo está, mira el mensaje de arriba."; fi
    exit 1
}
"$app/Contents/MacOS/DockDrifter" --icono "$tmp/Garaje.iconset"
iconutil -c icns "$tmp/Garaje.iconset" -o "$app/Contents/Resources/Garaje.icns"
xattr -cr "$app"
codesign --force --sign - "$app" 2>/dev/null
codesign --verify --strict "$app"

carpeta="${DESTINO:-$HOME/Applications}"
destino="$carpeta/DockDrifter.app"
mkdir -p "$carpeta"
pkill -f "^$destino/Contents/MacOS/DockDrifter" 2>/dev/null || true      # solo la copia que se va a reemplazar
rm -rf "$destino"
ditto --noextattr "$app" "$destino"
echo "Instalado: $destino"
[ -n "${SIN_ABRIR:-}" ] || open "$destino"
