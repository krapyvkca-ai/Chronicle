#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export QT_FORCE_STDERR_LOGGING=1 QT_QUICK_BACKEND=software QT_QPA_PLATFORM=offscreen
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export HOME="$PWD/tests/work/settings" XDG_CONFIG_HOME="$PWD/tests/work/settings/config"
export XDG_CACHE_HOME="$HOME/cache" XDG_DATA_HOME="$HOME/data"
mkdir -p "$HOME"
export XDG_CONFIG_HOME="$(mktemp -d "$HOME/shot.XXXXXX")"
scripts/build-native.sh --test
timeout 15 build/ui-test "" --intro
(export XDG_CONFIG_HOME="$(mktemp -d "$HOME/migrate.XXXXXX")"
 timeout 8 build/ui-test "" --migrate
 timeout 8 build/ui-test "" --persist)
timeout 55 build/ui-test "" "$(python3 tests/fixture.py)" "$(python3 tests/large.py)" "$(python3 tests/fixture.py --conflict)"
