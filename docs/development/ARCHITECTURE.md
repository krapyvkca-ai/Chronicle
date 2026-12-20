# Architecture

## Entry points and state

- `run.sh` prefers PySide6 in the local virtual environment, then system PySide6, then an existing native host. It attempts a native build before falling back to the Python dependency installer.
- `main.py` exposes a Qt bridge to QML and processes requests through a single-worker executor. `scripts/qt_host.cpp` loads the same UI and exchanges newline-delimited JSON with a Python subprocess through QProcess. The packaged ELF embeds QML, SVGs and a Python ZIP application.
- `qml/Main.qml` owns window geometry, routing, shortcuts, dialogs and persistent Qt Settings. `qml/themes/Store.qml` holds session display state, navigation, repository requests and responses. `qml/themes/T.qml` supplies theme and motion tokens. `qml/pages/` contains feature views and `qml/components/` reusable controls.
- `chronicle/worker.py` shares dispatch and cancellation across hosts. `controller.py` owns the serial repository session and publishes refreshed state after successful operations. CPU-heavy JSON parsing and assignment can still cause GUI frame gaps.
- Qt Settings stores window dimensions, theme, scale, animation preference, recent repositories, pins and groups. Preserve existing settings keys or migrate them when changing the schema.

## Backend map

| Module | Responsibility |
| --- | --- |
| `process.py` | Git subprocess arguments, timeouts, process groups, configuration restrictions and cancellation |
| `git.py`, `models.py` | Repository queries, refs, history, index and worktree state, byte paths and display models |
| `operations.py` | Remotes, synchronization, branch actions, stash, tags, operation detection and Workspace status |
| `diff.py` | Diff rows and checked hunk or line patches against the index |
| `merge.py` | Three conflict stages, worktree state validation, file replacement and staging |
| `snapshot.py` | Historical trees, blobs, worktree comparison and export |
| `authors.py` | Mailmap, explicit co-author trailers and batched local statistics |
| `graph.py` | Commit lane layout and indexing edges for viewport rendering |

History reverses Git's date-ordered traversal to draw parents before children within the loaded window. The layout prioritizes the HEAD first-parent chain and reuses lanes. Edges correspond to Git parent IDs. `Timeline.qml` culls offscreen columns and draws a minimap. By default the initial window has 4,000 commits, with HEAD pinned when needed. It grows to 8,000 and then slides by 4,000. One in-memory layout can be reused when repository identity, HEAD, refs, history window, filters and relevant metadata match. Explicit refresh bypasses the cache.

Git receives argument vectors. NUL-delimited path records preserve byte paths through staging and comparison. Hooks, external diff and text conversion are disabled, and some local configuration is rejected. System credential helpers and SSH remain available. Preflight checks protect against stale HEAD, index and patch data but cannot exclude concurrent external writes. Merge Studio can leave a saved result unstaged if staging fails.

## Nexus integration

The worker routes hub messages separately from Git requests. Hub owns a serialized control executor and bounded process readers. Session copies never own subprocesses. Both hosts shut down the hub on exit. The QML Hub singleton polls only during active runs. UI notifications use generic system messages. See [agent contracts](../AGENT_HUB.md).

Config.qml owns preference validation, defaults and migration. Main.qml persists the options alongside legacy keys. Git operations pass the selected executable, cache and history options to the serialized session. Automatic fetch uses the manual operation after explicit per-origin consent. T.qml holds [motion](../MOTION.md) and palette tokens. History uses contact and role filters, with explicit agent trailers separate from session activity. Older searches stage the next window only after a match.

## Extension guidance

Keep Git I/O and expensive work behind the shared Python dispatch. Extend requests and result fields in both launchers through the existing bridge and keep UI-only changes in QML. Use QML controls and theme tokens before introducing new layers. Profile QML and transport costs before expanding the history cache. Test repository changes on disposable worktrees, including errors and retained edits. Keep cancellation for operations with defined recovery behavior.

[Implementation details](../ARCHITECTURE.md) · [Validation commands](CURRENT_STATE.md) · [Visual system](DESIGN_SYSTEM.md)
