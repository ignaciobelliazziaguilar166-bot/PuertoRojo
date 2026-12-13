#!/usr/bin/env bash
# Lanza PUERTO ROJO con Godot 4.4+.
# Uso: ./jugar.sh
#      GODOT_BIN=/ruta/a/godot ./jugar.sh
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GODOT="${GODOT_BIN:-}"

if [ -z "$GODOT" ]; then
	if [ -x "$DIR/Godot_v4.4.1-stable_linux.x86_64" ]; then
		GODOT="$DIR/Godot_v4.4.1-stable_linux.x86_64"
	elif command -v godot4 >/dev/null 2>&1; then
		GODOT="godot4"
	elif command -v godot >/dev/null 2>&1; then
		GODOT="godot"
	else
		echo "No se encontro Godot 4.4 o superior."
		echo "Descargalo en: https://godotengine.org/download"
		echo "O define la ruta: GODOT_BIN=/ruta/a/godot ./jugar.sh"
		exit 1
	fi
fi

exec "$GODOT" --path "$DIR" "$@"
