# Changelog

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
