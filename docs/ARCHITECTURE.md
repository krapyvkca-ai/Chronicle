# Nexus architecture

## Request flow

Both launchers load the same Qt Quick scene. Store.qml submits a JSON operation with a typed value. One in-flight operation owns the repository session. Responses contain display data, an error or a warning with refreshed state. Git runs outside the GUI thread. Large responses still take time to parse and assign in QML.

- main.py uses PySide6, a Qt signal and a single-worker Python executor.
- scripts/qt_host.cpp uses a Python child process and newline-delimited JSON over QProcess. The Linux build reads Qt resources from the executable and starts Python with the appended ZIP application.
- chronicle/worker.py shares dispatch across hosts. A cancel message sets an event outside the task queue. Fetch, Workspace status and contributor analysis observe it. Index writes, worktree writes and publication have no cancel button.
- chronicle/controller.py changes a provisional session and publishes it after success. When Git starts a conflicted merge, the refreshed index and worktree are returned with a warning. External writers can race checks. Refresh after errors.

## Agents and settings

The shared worker separates hub control from serialized Git operations. One control executor owns the managed run list. Reader threads consume bounded lines, expose only recognized fields and keep a bounded session snapshot. Hub.qml requests updates only while a managed process runs. A hub response never releases the Git busy flag. Process shutdown closes the queue and terminates managed process groups. See [Agent Hub](AGENT_HUB.md).

Config.qml supplies preference defaults and migration, Store.qml attaches Git settings to requests and T.qml holds [motion tokens](MOTION.md). The Git executable is scoped to the worker context. [Settings](SETTINGS.md) describes persistence and scope.

## Git boundary

process.py runs argument vectors with timeouts, isolated process groups, no terminal prompts and explicit configuration overrides. The system SSH implementation and user credential helpers are inherited. Never pass passwords or tokens in URLs. Accepted remote addresses are saved in Git configuration. QSettings stores preferences, window dimensions, recent paths, pins and groups.

Hooks and fsmonitor are disabled. Repository-local executable filter, driver, transport and helper configuration can cause Chronicle to refuse a repository. Diff previews disable external diff and text conversion. This reduces implicit execution but does not sandbox Git, globally installed tools or user configuration. Use trusted projects.

git.py keeps byte paths from NUL-delimited records. UI rows refer back to stored identities. Selected patches are re-read before partial application. diff.py builds a single hunk from the original bytes, turns omitted source lines into context and drops omitted target lines. Git checks and applies it to the index. The same procedure reverses staging. No file is reconstructed from highlighted text.

operations.py validates remote endpoints and fetch mappings. Push targets the current branch by full ref name. Pull fetches from the configured upstream remote and requests a fast-forward. Optional auto-fetch reuses the manual fetch checks after per-origin consent. Workspace inspects only saved directories.

## History and analysis

Git provides parent IDs in date order. Chronicle reverses the window so parents precede children. The first-parent chain of HEAD is pinned where available. Remaining chains reserve fork-to-merge intervals and reuse free lanes. Only parent IDs present in the window produce edges. Filtering can disconnect a graph.

graph.py indexes spans in 64-column bins with a separate list for long edges. The main Canvas culls offscreen columns. Another canvas draws the minimap. ListView instantiates visible file and patch rows. The default initial page contains 4,000 commits with a possible pinned HEAD. The next page expands to 8,000, then the window slides by 4,000. A recent layout can be reused after staging or reopening when repository, refs, HEAD, offsets, filters and selected metadata stamps match. Explicit refresh bypasses the cache. See [measurements](PERFORMANCE.md).

authors.py aggregates reachable commits in batches of 2,000 on demand. Git resolves primary names with mailmap and canonicalizes explicit trailers through check-mailmap. A contact receives one full credit per commit. Totals across people can exceed project totals. Merge commits count as activity without a line delta. Role filtering uses contact IDs. Older search walks bounded batches without replacing the visible graph on a miss.

## Editing and export

merge.py reads stages 2 and 3 plus stage 1 when present and the conflict-marked regular file. Before writing it rechecks index records, content, mode and markers. It writes a sibling temporary file, replaces the working file and stages it. A staging failure can leave the edited file unstaged. Use an external editor for unsupported cases.

snapshot.py traverses trees on demand. It reads files by object ID and compares against the worktree with a no-index diff. Exports require a new destination outside the active worktree. ZIP export uses Git archive semantics including export-ignore. There is no checkout-based restore action.
