#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export QT_FORCE_STDERR_LOGGING=1 GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export HOME="$(mktemp -d)"
export XDG_CONFIG_HOME="$HOME" XDG_CACHE_HOME="$HOME/cache" XDG_DATA_HOME="$HOME/data"
if [ "${1:-}" = "--live" ]; then
    export QT_QPA_PLATFORM=wayland QSG_INFO=1
else
    export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
fi
timeout 35 build/ui-test "" --profile "$(python3 tests/fixture.py)"
