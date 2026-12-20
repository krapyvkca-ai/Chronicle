# Current state

## Nexus candidate

This checkout contains **0.3.0-prealpha · Nexus** on `feature/nexus`, branched from the clean handoff 8c53f89. The older Foundation release source is c8beeec. No merge, push, tag or publication is part of this work. The physical checkout was under `~/Проекты/Chronicle/Chronicle` with `~/Chronicle` as a symlink. Recheck with `pwd -P` and Git on each machine.

- [Release notes](../RELEASE.md) cover the new features. [Foundation](../FOUNDATION.md) records the prior release.
- [Agent Hub](../AGENT_HUB.md) tracks explicitly launched processes. Locally Codex CLI 0.179.0 and OpenCode were detected. Claude Code was absent. The Codex JSON and Claude result decoders were tested with isolated fixtures. No live authenticated model calls were made.
- [Settings](../SETTINGS.md) covers the desktop migration and opt-in remote access. [Motion](../MOTION.md) covers the finite startup clock and transitions.
- [Known limits](../KNOWN_LIMITS.md) include concurrent writers, disabled Git hooks, supported conflict types, lack of external agent monitoring and renderer coverage.

## Checks

Python 3.14.10, Git 2.56.1, Qt 6.12.1. 50 backend tests passed. Native offscreen tests exercised 43 steps, separate intro state and pixel checks and two preference launches. PySide6 Essentials 6.12.1 ran the concurrent CLI fixture scenario. The optional wheel installation in this checkout is confined to ignored build/pyside-check. The default system interpreter and .venv did not provide the bindings.

A native Wayland profile used Intel Arc Graphics MTL, OpenGL 4.6 and Mesa 26.3.2. Mesa warned about experimental Xe support. The idle interval had no swaps. See [measured results](../PERFORMANCE.md) for methodology, increased memory use and mixed open and reopen timings.

## Local commands

```sh
./run.sh
./run.sh .
python3 -m unittest discover -s tests -q
./tests/capture.sh
PYTHONPATH=. python3 tests/pyside_ui.py               # with PySide6 installed
PYTHONPATH=.:build/pyside-check python3 tests/pyside_ui.py
./tests/profile.sh                                  # after capture.sh
./tests/profile.sh --live                           # opens a Wayland test window
./tests/record-intro.sh                             # requires ffmpeg with libx264
PYTHONPATH=. python3 tests/benchmark.py
./scripts/build-native.sh
python3 scripts/bundle.py                           # local development ELF
python3 scripts/package-release.py                  # clean HEAD only, dist/Nexus
```

Use isolated repositories. Native tests require Qt Test and write to build and tests/work. The release script builds in a temporary extraction of git archive, checks the tar commit ID, embeds REVISION in the Python ZIP, compares the Python sources and checks SHA256SUMS. The generated release notes identify the exact local source commit. The ELF still requires compatible system Qt, Python and Git. See [README](../../README.md).
