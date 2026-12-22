#!/bin/sh
# Статическая проверка типов против API Roblox. Нужны rojo и luau-lsp в PATH, файл типов скачивается один раз.
set -e
cd "$(dirname "$0")/.."
D=${NI_CACHE:-.cache}; mkdir -p "$D"
[ -f "$D/types.d.luau" ] || curl -sfL https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau -o "$D/types.d.luau"
rojo sourcemap default.project.json -o "$D/sourcemap.json" >/dev/null
OUT=$(luau-lsp analyze --defs="$D/types.d.luau" --sourcemap="$D/sourcemap.json" --ignore "**/MeshData/**" src 2>&1 | grep -v "^\[" | grep "^src" || true)
if [ -n "$OUT" ]; then echo "$OUT"; exit 1; fi
echo "Типы: ошибок нет"
