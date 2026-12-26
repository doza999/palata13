#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
mkdir -p .build dist .tools

if [[ -x .tools/package/zig ]]; then
    ZIG="$ROOT/.tools/package/zig"
elif command -v zig >/dev/null 2>&1; then
    ZIG="$(command -v zig)"
else
    echo "Загружаю компилятор Zig для сборки Windows..."
    cd .tools
    npm pack @oven/zig-linux-x64@0.12.0-dev.1286 --silent >/dev/null
    tar -xzf oven-zig-linux-x64-0.12.0-dev.1286.tgz
    cd "$ROOT"
    ZIG="$ROOT/.tools/package/zig"
fi

# Иконка уже включена в репозиторий; генератор можно запустить отдельно.
if [[ ! -f assets/doza-agent.ico ]]; then
    python3 tools/make_icon.py
fi

rm -rf .build/obj
mkdir -p .build/obj
"$ZIG" rc -c 65001 src/resource.rc .build/doza-resource.res
for source in main logic actions speech weather; do
    "$ZIG" cc -std=c11 -O2 -w -DUNICODE -D_UNICODE -DCOBJMACROS \
        -target x86_64-windows-gnu -c "src/$source.c" -o ".build/obj/$source.o"
done

"$ZIG" build-exe .build/obj/main.o .build/obj/logic.o .build/obj/actions.o .build/obj/speech.o .build/obj/weather.o \
    .build/doza-resource.res -target x86_64-windows-gnu --subsystem windows \
    -fstrip -femit-bin=dist/DozaAgent.exe \
    -lkernel32 -luser32 -lgdi32 -lole32 -loleaut32 -luuid -lshell32 \
    -lcomctl32 -lwinmm -ldwmapi -lmsimg32 -lwinhttp

python3 - <<'PY'
from pathlib import Path
import struct

path = Path('dist/DozaAgent.exe')
data = path.read_bytes()
if data[:2] != b'MZ':
    raise SystemExit('Ошибка: файл не является PE-картиной')
pe = struct.unpack_from('<I', data, 0x3c)[0]
if data[pe:pe+4] != b'PE\0\0':
    raise SystemExit('Ошибка: повреждён PE-заголовок')
machine = struct.unpack_from('<H', data, pe + 4)[0]
optional = pe + 24
magic = struct.unpack_from('<H', data, optional)[0]
subsystem = struct.unpack_from('<H', data, optional + 68)[0]
if machine != 0x8664 or magic != 0x20b or subsystem != 2:
    raise SystemExit(f'Ошибка: ожидался Windows x64 GUI, получено machine={machine:#x}, subsystem={subsystem}')
for text in ('DozaAgent', 'Алина', '@TheAmnesty'):
    if text.encode('utf-16le') not in data:
        raise SystemExit(f'Ошибка: в ресурсе не найдена строка {text}')
print(f'OK: {path} · {len(data)} байт · Windows x64 GUI · иконка и русские строки присутствуют')
PY

ls -lh dist/DozaAgent.exe
