#!/bin/bash
# Solo en Mac. Después de cambiar un carro, el manejo o la página del teléfono en src/, corre esto y luego `npm test`.
set -euo pipefail
W="$(cd "$(dirname "$0")/.." && pwd)"; T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT; mkdir -p "$W/arte"
S="$W/../src"
xcrun swiftc -O -parse-as-library "$S"/{Juego,Pistas,Tiempos,Control,Garaje,Dibujo,Telefono,Pagina}.swift "$W/mac/exportar.swift" -o "$T/exportar"
"$T/exportar" "$W"
echo "Listo: $(ls "$W/arte" | wc -l | tr -d ' ') dibujos"
