<p align="center"><img src="assets/chronicle.svg" width="88" alt="Chronicle logo"></p>

# Chronicle

**0.1.0-prealpha · Genesis** &nbsp; | &nbsp; Linux · Qt Quick · MIT

*Every commit tells a story. Chronicle brings it to life.*

Chronicle is a desktop client for local Git worktrees. Follow a project from left to right, pick a commit on the graph, and read its patch without leaving the timeline.

![A fork and merge on the horizontal timeline, with the selected commit and its diff below](docs/screenshots/history.png)

## What you can do

- Open a working tree or initialize a repository in an existing directory.
- Explore connected and unrelated histories. Follow first parents, forks, merges, local branches, remote-tracking refs, tags and detached HEAD.
- Select a commit to inspect its author, timestamp, full object ID, message, parents and per-file statistics. Drag the dividers to resize the graph and inspector.
- Compare the index with HEAD and the working tree with the index. Stage or unstage entire files and commit the staged snapshot.
- Create local branches at HEAD and switch with confirmation. Git can refuse a switch if it would overwrite local edits.
- Choose a light or dark theme, turn motion off, adjust interface scale and reopen recent repositories.

| Welcome | Changes | Settings |
| --- | --- | --- |
| [![Welcome](docs/screenshots/welcome.png)](docs/screenshots/welcome.png) | [![Changes](docs/screenshots/changes.png)](docs/screenshots/changes.png) | [![Settings](docs/screenshots/settings.png)](docs/screenshots/settings.png) |

The screenshots show Qt Quick rendering a disposable Git repository created by [the UI test](tests/fixture.py). Chronicle starts without any bundled project data.

## Requirements

- Linux with a graphical session. Qt supports Wayland and X11 through its platform plugins.
- Python 3.10 or newer, with venv and pip for the isolated install.
- Git CLI 2.31 or newer on PATH. Configure your usual Git author identity before committing.
- PySide6 Essentials 6.10 or newer in the 6.x series for the Python entry point. The wheel and Qt platform plugins need compatible system libraries.
- The default window is 1280 × 800. The compact layout starts below 1020 logical pixels.

## Install and run

From the checkout, install the Python dependencies into the project's own virtual environment.

```sh
./scripts/setup.sh
./run.sh
```

Open a worktree directly by passing a directory. For example, to explore Chronicle itself, run the following from this checkout.

```sh
./run.sh .
```

The Python entry point can also be started with `.venv/bin/python main.py`. To explicitly select Wayland in a Wayland session, use `QT_QPA_PLATFORM=wayland ./run.sh`.

### System Qt option

On machines with Qt development packages and no Python bindings, `./run.sh` can build a small Qt host locally. This requires a C++17 compiler, pkg-config, Qt 6.10+ Core, Quick, QML, Quick Controls 2, Quick Dialogs, SVG support and a compatible platform plugin. Both hosts load the same interface and use the same Python Git backend. The native host sends requests to a Python child process.

The launcher checks the virtual environment, system PySide6 and local native host in that order. If none is available, it attempts a native build when the tools are installed, then falls back to the virtual environment installer. No system packages are installed.

### Single-file Linux build

With the system Qt build tools, including moc and rcc, run the following from the checkout.

```sh
python3 scripts/bundle.py
./dist/Chronicle-0.1.0-prealpha-linux-$(uname -m)
```

The executable embeds the QML, icons and Python source. It dynamically uses compatible system Qt libraries and QML plugins, Python 3, Git and the target system's C library. Build on the target system if its runtime differs from the build machine. The executable can be moved outside the checkout. Do not strip it after packaging, as this can remove the embedded Python archive.

## Controls

| Action | Input |
| --- | --- |
| Open repository | Ctrl+O |
| Refresh repository | Ctrl+R |
| Open settings | Ctrl+, |
| Pan timeline | Wheel, horizontal touchpad scroll or drag |
| Move across lanes | Shift+wheel or drag vertically |
| Zoom around the pointer | Ctrl+wheel |
| Reset zoom | Click the zoom percentage |
| Fit loaded history | Click the four-corner icon |
| Jump to the checked-out commit | Click HEAD |
| Inspect a branch tip | Click the branch in the sidebar |
| Stage or unstage | Click + or − beside a file in Changes |

## Safety and pre-alpha limits

Use repositories you trust and keep backups. Git can run repository hooks and configured filters during ordinary local operations. A failed hook or a missing author identity can prevent a commit. Chronicle displays Git's error and leaves the draft available.

- This release targets local worktrees. It has no fetch, push, force operations, destructive reset or history rewriting commands. Bare repositories and interactive credential or signing prompts are unsupported.
- The graph starts with 4,000 commits and additionally pins HEAD if needed. **Load earlier** extends the window by 4,000. Links outside the window are omitted until their parents load. Git date order respects ancestry even when clocks disagree. Very dense graphs hide labels at low zoom.
- Merge patches use the first parent. Renames appear as a deletion and an addition. Stage both sides to record a complete rename. Staging is file-wide. There is no conflict editor or hunk selection.
- Working tree totals use Git's tracked-file statistics. An untracked file gets a preview when selected. Binary changes have no line counts. Text previews show at most 12,000 rows from the first 2 MB and limit individual lines to 4,096 characters. Untracked previews are limited to 8 MB. Git can still use significant memory when producing large patches.
- Git runs serially in the background with a 120-second timeout per command. Refresh after external edits. Avoid simultaneous writes from other clients. The index and HEAD checks cannot exclude every concurrent change.
- Qt stores preferences and up to eight recent paths locally. Clear recent paths in Settings. Interface scale is capped when needed to keep the minimum layout usable.
- The Genesis validation environment supported the system Qt host with software rendering. PySide6 startup and interaction with a live Wayland compositor still need verification.

## Development

```sh
python3 -m unittest discover -s tests -v
./tests/capture.sh
```

The first command runs the Git and graph suite using only Python and Git. The optional second command needs the native build tools and Qt Test. It runs the QML application offscreen, exercises repository actions and writes PNGs to `build/`. Disposable repositories and isolated UI settings live under `tests/work/`.

The Python modules in `chronicle/` split Git execution, graph layout, patch parsing and session state. `main.py` connects PySide6 to a serial worker. The Qt Quick scene lives in `qml/`. One viewport-sized Canvas renders the graph, and ListView recycles file and diff delegates.

## Roadmap

- Verify PySide6 and native Wayland on more Linux distributions.
- Add history search, keyboard navigation and incremental graph updates.
- Explore hunk staging and clearer conflict previews.
- Evaluate portable Linux packaging with bundled runtimes.

## Authors & Contributors

| Contributor | Role |
| --- | --- |
| **Κράπυβα** ([@krapyvkca-ai](https://github.com/krapyvkca-ai)) | Founder, Project Lead & Lead Designer |
| [**OpenAI Codex**](https://github.com/codex) | AI Developer & Software Engineering |

Chronicle was built with AI-assisted development, including implementation, automated testing and visual review. Contributions and reproducible bug reports are welcome. Please redact sensitive paths and repository content from reports.

## License

Released under the [MIT License](LICENSE).
