#!/bin/sh
# Doble clic: prueba la lógica, arma DockDrifter.app en ~/Applications y la abre. No usa sudo.
set -e
cd "$(dirname "$0")"

if ! xcrun --find swiftc >/dev/null 2>&1; then
    echo "Falta el compilador de Swift. Instálalo con:  xcode-select --install"
    exit 1
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

echo "Probando la lógica…"
xcrun swiftc -O src/Juego.swift src/Tiempos.swift pruebas/main.swift -o "$tmp/pruebas"
"$tmp/pruebas"

echo "Compilando la app…"
# Se arma y firma fuera de Documentos: ahí macOS agrega atributos (iCloud/Finder) que codesign rechaza.
app="$tmp/DockDrifter.app"
mkdir -p "$app/Contents/MacOS"
xcrun swiftc -O src/*.swift -o "$app/Contents/MacOS/DockDrifter"
cp Info.plist "$app/Contents/Info.plist"
mkdir -p "$app/Contents/Resources" "$tmp/Garaje.iconset"
"$app/Contents/MacOS/DockDrifter" --icono "$tmp/Garaje.iconset"
iconutil -c icns "$tmp/Garaje.iconset" -o "$app/Contents/Resources/Garaje.icns"
xattr -cr "$app"
codesign --force --sign - "$app"
codesign --verify --strict "$app"

destino="$HOME/Applications/DockDrifter.app"
mkdir -p "$HOME/Applications"
pkill -x DockDrifter 2>/dev/null || true
rm -rf "$destino"
ditto --noextattr "$app" "$destino"

echo "Listo: $destino"
open "$destino"
