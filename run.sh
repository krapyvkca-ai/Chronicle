#!/bin/sh
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
venv="$root/.venv"
if [ -x "$venv/bin/python" ] && "$venv/bin/python" -c 'import PySide6' 2>/dev/null; then
    exec "$venv/bin/python" "$root/main.py" "$@"
fi
if python3 -c 'import PySide6' 2>/dev/null; then
    exec python3 "$root/main.py" "$@"
fi
if [ -x "$root/build/chronicle" ] && [ "$root/build/chronicle" -nt "$root/scripts/qt_host.cpp" ]; then
    exec "$root/build/chronicle" "$@"
fi
if command -v c++ >/dev/null && pkg-config --exists Qt6Quick Qt6QuickControls2; then
    if "$root/scripts/build-native.sh"; then
        exec "$root/build/chronicle" "$@"
    fi
fi
"$root/scripts/setup.sh"
exec "$venv/bin/python" "$root/main.py" "$@"
