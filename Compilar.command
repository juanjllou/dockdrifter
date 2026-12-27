#!/bin/sh
# Doble clic: lo mismo que ./compilar.sh instalar
exec "$(dirname "$0")/compilar.sh" instalar
