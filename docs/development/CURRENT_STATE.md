# Current state

## Foundation baseline

The published version reported by the maintainer is **0.2.0 Foundation Pre-Alpha**. The workspace version constants and release documentation confirm the 0.2.0-prealpha source baseline. Publication was not rechecked in preparing this handoff.

The active branch at handoff is `main`. Before the documentation commit, `main`, the local tracking ref `origin/main` and `feature/foundation` all pointed at `c8beeec96e3e749840f66562b9f353811585857b`. Use Git to find the current HEAD after the handoff commit. The reorganized checkout is under `~/Проекты/Chronicle/Chronicle`. Use the detected Git root if the checkout moves again.

## Verified capabilities and limits

- Workspace opens, initializes and clones repositories, tracks recent and pinned projects, groups entries and displays status and upstream divergence.
- Branches supports switches, safe deletion of merged branches, rename, merge, lightweight tags, stash and remotes. Fetch is cancellable. Pull is fast-forward only and requires a clean worktree and upstream. Push targets the current branch name after confirmation.
- History displays the horizontal DAG and minimap, ref labels, branch filters, parent navigation and commit comparison. Search covers the loaded window. Merge diffs default to the first parent. Filters and window boundaries can hide parents.
- Changes shows staged, unstaged and untracked files, with unified and split diff, line numbers, search and basic highlighting. Partial staging requires a supported complete text patch. Binary and truncated previews have limited detail.
- Merge Studio handles regular three-stage UTF-8 LF files up to 1 MB per version, with supported conflict markers and matching modes. Other conflicts require external tools. Time Machine browses historical data and exports files or ZIP archives to new destinations outside the repository. It has no in-place restore.
- Contributors uses mailmap and explicit trailers, with local statistics and timeline filtering by display name. Distinct contacts can share a display name.
- Git hooks are disabled, including policy hooks. Interactive terminal authentication is unavailable. Live hosting-provider authentication and hardware-backed rendering were outside the Foundation validation.

## Checks and environment

The handoff checks passed 39 Python tests and the 36-step native Qt scenario. The latter runs offscreen with software rendering and writes captures to `build/`. The tests use disposable repositories under `tests/work/`. The current environment reports CachyOS, a Wayland session, Python 3.14.10, Git 2.56.1 and Qt 6.12.1. System Python could not import PySide6. A Wayland session variable does not verify live GUI operation.

| Commits | Open ms | Reopen ms | Layout ms | Peak MiB |
| ---: | ---: | ---: | ---: | ---: |
| 100 | 62 | 50 | 0.5 | 134.7 |
| 1,000 | 62 | 59 | 3.5 | 141.2 |
| 10,000 | 140 | 99 | 12.9 | 159.8 |
| 100,000 | 437 | 75 | 12.9 | 159.3 |

These are prior Foundation measurements with native offscreen rendering and synthetic linear histories. The two largest cases initially loaded 4,000 nodes. See [methodology and caveats](../PERFORMANCE.md).

## Local commands

```sh
./run.sh
./run.sh .                                 # Open this checkout in Chronicle
python3 -m unittest discover -s tests -q
./tests/capture.sh                          # Qt Test and offscreen captures
./scripts/build-native.sh                   # build/chronicle
./scripts/build-native.sh --test
PYTHONPATH=. python3 tests/benchmark.py
python3 scripts/bundle.py                   # dist/Chronicle-0.2.0-prealpha-linux-<arch>
```

PySide6 uses `./scripts/setup.sh` and `.venv/bin/python main.py`. After moving a checkout, recreate the project environment if it has stale interpreter paths. The native host uses system Qt and a Python subprocess. A native build requires C++17, pkg-config and Qt development tools. The distributable ELF embeds application resources and still needs compatible Qt runtime libraries and plugins, Python and Git. Use [README](../../README.md) for dependency details.
