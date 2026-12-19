#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
moc="$(pkg-config --variable=libexecdir Qt6Core)/moc"
"$moc" scripts/qt_host.cpp -o build/qt_host.moc
extra=""
testlib=""
output=build/chronicle
if [ "${1:-}" = --test ]; then
    extra="-DCHRONICLE_TEST -Itests"
    testlib="Qt6Test"
    output=build/ui-test
fi
c++ -std=c++17 -O2 -fPIC -Ibuild $extra scripts/qt_host.cpp -o "$output" \
    $(pkg-config --cflags --libs Qt6Quick Qt6QuickControls2 $testlib)
