#!/bin/sh
# Sample Qt Quick at controlled 60 Hz timestamps. No physical FPS claim.
set -eu
cd "$(dirname "$0")/.."
export HOME="$(mktemp -d)"
export XDG_CONFIG_HOME="$HOME" XDG_CACHE_HOME="$HOME/cache" XDG_DATA_HOME="$HOME/data"
export QT_FORCE_STDERR_LOGGING=1 QT_QUICK_BACKEND=software QT_QPA_PLATFORM=offscreen
timeout 40 build/ui-test "" --intro --record
ffmpeg -loglevel error -y -framerate 60 -i 'build/frames/%03d.png' -frames:v 192 \
    -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart build/Nexus-Intro.mp4
