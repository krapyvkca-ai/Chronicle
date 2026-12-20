# Foundation benchmark

Linux x86_64, Qt 6.12.1 native host, Python 3.14, Git 2.56.1. The offscreen Qt Quick software renderer used a 1280 × 800 window. Run from the checkout with Qt Test installed.

```sh
./scripts/build-native.sh --test
PYTHONPATH=. python3 tests/benchmark.py
```

Each row uses a separate real Git worktree made by fast-import under tests/work. The workload is a linear history with empty trees, one author and short messages. This isolates graph and transport cost. It does not model large diffs or complex merges.

| Commits | Nodes | Open ms | Reopen ms | Layout ms | Peak MiB | Open gap ms | Pan gap ms | Swaps in 2 s |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 100 | 100 | 62 | 50 | 0.5 | 134.7 | 29 | 17 | 229 |
| 1000 | 1000 | 62 | 59 | 3.5 | 141.2 | 30 | 17 | 229 |
| 10000 | 4000 | 140 | 99 | 12.9 | 159.8 | 44 | 17 | 209 |
| 100000 | 4000 | 437 | 75 | 12.9 | 159.3 | 69 | 17 | 206 |

Open and reopen are single wall-clock samples from dispatch to the first 16 ms timer tick observing a completed response in QML. They exclude application startup and final animation. Layout is the median of five Python runs over the loaded window. Peak sums RSS of the host, worker and sampled Git children every 10 ms, so shared pages can be counted twice and short-lived peaks missed. Gaps are the largest observed intervals between 16 ms timer ticks during opening or panning. Swaps count Qt frameSwapped signals during ten alternating seeks, including animation. They are not physical display FPS. There was no live compositor or hardware benchmark.

The previous uncached reopen samples were 54, 72, 170 and 483 ms respectively. Reusing one immutable history window had the largest effect at 100,000 commits. No cross-session cache is written. Explicit refresh always rebuilds the graph. Small timing differences are within scheduling noise. The opening gap can exceed a frame while a large JSON response is parsed and assigned in QML.

## Nexus comparison on the same machine

Local measurements on 2026-12-20, using Git 2.56.1, Python 3.14.10, native Qt 6.12.1 and the same offscreen software benchmark above. Foundation is the clean handoff at 8c53f89. Nexus includes the new default settings, passive discovery and contact-aware history. The first open starts 400 ms into Welcome and navigation ends the intro.

| Version | Commits | Nodes | Open ms | Reopen ms | Layout ms | Peak MiB | Open gap ms | Pan gap ms | Swaps in 2 s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Foundation | 100 | 100 | 49 | 51 | 0.4 | 138.0 | 33 | 17 | 228 |
| Foundation | 1000 | 1000 | 61 | 56 | 2.9 | 144.5 | 29 | 17 | 229 |
| Foundation | 10000 | 4000 | 123 | 92 | 11.2 | 163.1 | 31 | 17 | 233 |
| Foundation | 100000 | 4000 | 359 | 56 | 11.1 | 163.7 | 54 | 17 | 226 |
| Nexus | 100 | 100 | 52 | 43 | 0.1 | 148.2 | 36 | 19 | 230 |
| Nexus | 1000 | 1000 | 68 | 48 | 0.8 | 154.8 | 36 | 17 | 230 |
| Nexus | 10000 | 4000 | 142 | 67 | 4.7 | 173.7 | 63 | 17 | 229 |
| Nexus | 100000 | 4000 | 322 | 95 | 3.3 | 175.0 | 34 | 17 | 229 |

A shallow projection of immutable graph fields reduced the layout median. Peak sampled RSS rose in all four cases. At 100,000 commits, initial open was 37 ms faster and reopen was 39 ms slower in these samples. Single opens and reopens vary with scheduling, especially at 16 ms sampling granularity. The 63 ms opening gap on 10,000 still warrants profiling UI-side parsing.

### Native window profile

Run `tests/profile.sh` after building the native test host. The same test harness was also compiled against a separate archive of Foundation. The profile times the GUI process only, starting after scene construction. It measures 3.5 seconds of Welcome, 3 seconds of idle and 120 page switches 80 ms apart after opening the same disposable project. RSS samples come from /proc/self/statm and include shared pages. CPU time sums host threads. Frame counts are Qt swaps, with no GPU utilization inference.

| Host | Welcome CPU ms / swaps | Idle CPU ms / swaps | RSS after 60 / 120 switches MiB | CPU ms first / second 60 |
| --- | ---: | ---: | ---: | ---: |
| Foundation software | 19.6 / 19 | 0.1 / 0 | 120.3 / 120.4 | 783.0 / 756.8 |
| Nexus software | 87.2 / 226 | 0.1 / 0 | 124.8 / 124.9 | 790.0 / 793.2 |
| Nexus Wayland OpenGL | 224.6 / 179 | 0.1 / 0 | 281.3 / 281.3 | 431.1 / 369.9 |

The longer intro costs more CPU during Welcome. No continuous frame swaps were observed at rest. These short samples cannot rule out long-term leaks. The live run (`tests/profile.sh --live`) used Intel Arc Graphics MTL, OpenGL 4.6, Mesa 26.3.2 and the threaded Qt scene graph. Mesa warned about experimental Xe KMD support. This is a single hardware configuration.
