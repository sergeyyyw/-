#!/bin/sh
# Все проверки: типы, сервер, клиент (с мешами и без них). Нужны rojo, lune и luau-lsp в PATH.
cd "$(dirname "$0")/.."
tools/check.sh || exit 1
lune run tests/server.luau > /tmp/ni_s.log 2>&1 & A=$!
lune run tests/client.luau > /tmp/ni_c.log 2>&1 & B=$!
lune run tests/client.luau nomesh > /tmp/ni_n.log 2>&1 & C=$!
R=0
wait $A || R=1; wait $B || R=1; wait $C || R=1
grep -h -E "✗|ОШИБКА|проверок" /tmp/ni_s.log /tmp/ni_c.log /tmp/ni_n.log
exit $R
