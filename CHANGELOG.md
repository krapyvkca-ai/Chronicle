# Changelog

## 0.3.0-prealpha — Nexus

**Connect your workflow.**

- Added [Agent Hub](docs/AGENT_HUB.md), confirmed Codex launches, Claude plan support, passive OpenCode discovery, activity indicators and optional local task summaries.
- Reworked [Welcome and motion](docs/MOTION.md) with inertial rotation, edge-to-center graph strokes, preview and reduced motion.
- Migrated Foundation preferences into [eight searchable settings categories](docs/SETTINGS.md). Added optional per-origin periodic fetch and diagnostic controls.
- Added contact and role filters, explicit Codex trailer recognition, cancellable older history search and support for regular both-added text conflicts.
- Tested both Qt launchers and profiled the native host on software and Wayland OpenGL. [Benchmarks](docs/PERFORMANCE.md) include higher memory costs and slower reopens in the largest sample.

See the [release notes](docs/RELEASE.md) and [known limits](docs/KNOWN_LIMITS.md).

## 0.2.0-prealpha — Foundation

### Added

- Workspace search, pins, groups, status and explicit clone, fetch, fast-forward pull and push.
- Upstream counts, safe branch deletion, rename, merge, tags and stash operations.
- Hunk and line staging, split diffs, syntax highlighting, diff search and rename detection.
- Merge Studio for supported three-stage conflicts and Time Machine for snapshots and exports.
- Mailmapped contributor statistics with explicit co-authorship, timeline filtering, comparison, search and a minimap.

### Changed

- History uses bounded windows and reuses one unchanged layout. Explicit refresh bypasses this cache.
- Git hooks and external diff programs are disabled. Some repository-local executable configuration is rejected.
- Added cancellation for fetch and selected read operations. New safeguards check stale patch data and protect unsaved resolution drafts.

See the [release notes](docs/FOUNDATION.md) for runtime and validation limits.

## 0.1.0-prealpha — Genesis

Initial Linux pre-alpha.

### Added

- Horizontal, interactive Git history with parent-aware lanes, curved edges, zoom, pan, fit and HEAD navigation.
- Commit metadata, reference labels, file statistics and unified patches with line numbers.
- Local repository opening and initialization, whole-file staging and unstaging, commits and branch management.
- Dark and light palettes, optional motion, interface scaling, saved window dimensions and recent repositories.
- Python and PySide6 launcher, optional system Qt host and a single-file build script for Linux.
- Isolated Git integration tests, graph tests and an offscreen Qt Quick interaction and screenshot suite.

### Known limitations

- Merge inspection compares against the first parent. Rename pairs are displayed separately.
- Remote operations, partial staging and interactive conflict resolution are outside this release.
- The Linux executable requires compatible Qt, Python and Git runtimes. PySide6 and live Wayland sessions remain to be validated.
