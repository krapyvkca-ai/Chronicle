# Foundation benchmark

Linux x86_64, Qt 6.12.1 native host, Python 3.14, Git 2.56.1. The offscreen Qt Quick software renderer used a 1280 × 800 window. Run from the checkout with Qt Test installed.

```sh
./scripts/build-native.sh --test
PYTHONPATH=. python3 tests/benchmark.py
```

Each row uses a separate real Git worktree made by fast-import under tests/work. The workload is a linear history with empty trees, one author and short messages. This isolates graph and transport cost. It does not model large diffs or complex merges.

| Commits | Nodes | Open ms | Reopen ms | Layout ms | Peak MiB | Open gap ms | Pan gap ms | Swaps in 2 s |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 100 | 100 | 43 | 53 | 0.4 | 134.5 | 27 | 17 | 225 |
| 1000 | 1000 | 89 | 43 | 3.3 | 141.1 | 41 | 17 | 225 |
| 10000 | 4000 | 196 | 71 | 12.1 | 159.0 | 84 | 17 | 199 |
| 100000 | 4000 | 489 | 111 | 18.6 | 160.3 | 42 | 17 | 195 |

Open and reopen are single wall-clock samples from dispatch to the first 16 ms timer tick observing a completed response in QML. They exclude application startup and final animation. Layout is the median of five Python runs over the loaded window. Peak sums RSS of the host, worker and sampled Git children every 10 ms, so shared pages can be counted twice and short-lived peaks missed. Gaps are the largest observed intervals between 16 ms timer ticks during opening or panning. Swaps count Qt frameSwapped signals during ten alternating seeks, including animation. They are not physical display FPS. There was no live compositor or hardware benchmark.

The previous uncached reopen samples were 54, 72, 170 and 483 ms respectively. Reusing one immutable history window had the largest effect at 100,000 commits. No cross-session cache is written. Explicit refresh always rebuilds the graph. Small timing differences are within scheduling noise. The opening gap can exceed a frame while a large JSON response is parsed and assigned in QML.
