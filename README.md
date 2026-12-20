<p align="center"><img src="assets/chronicle.svg" width="88" alt="Chronicle logo"></p>

# Chronicle

**0.3.0-prealpha · Nexus** &nbsp; | &nbsp; Linux · Qt Quick · MIT

*Every commit tells a story. Chronicle brings it to life.*

Chronicle is a Linux desktop Git client with a horizontal timeline. Follow a branch from left to right, compare two points in its history and stage just the lines you want in the next commit.

[Nexus release notes](docs/RELEASE.md) · [Architecture](docs/ARCHITECTURE.md) · [Benchmarks](docs/PERFORMANCE.md)

![A fork and merge on the horizontal timeline, with the selected commit and its diff below](docs/screenshots/history.png)

## Nexus · Connect your workflow.

[Agent Hub](docs/AGENT_HUB.md) brings explicitly launched CLI tasks into the Git workspace. Link a trusted repository, name a task and review the launch. Codex defaults to read-only. The CLI may send data to its provider or incur charges. Chronicle tracks only its own launches. It never auto-approves operations. Claude Code uses plan mode and awaits live validation. OpenCode supports detection only.

| [Agent Hub](docs/screenshots/nexus/agents.png) | [Motion](docs/MOTION.md) | [Settings 2.0](docs/SETTINGS.md) |
| --- | --- | --- |
| ![Detected CLIs and linked project](docs/screenshots/nexus/agents.png) | ![Motion preferences](docs/screenshots/nexus/motion.png) | ![Light appearance preview](docs/screenshots/nexus/light.png) |

## What you can do

- **Workspace** · Open, initialize or clone a repository. Pin favorites, group projects and search names and paths. See the active branch, changed files, last commit and upstream divergence.
- **History** · Follow parent links, forks and merges. Pan the minimap, filter by branch, search commit messages, names, dates or hashes and inspect tags and detached HEAD. Use **Older** to continue searching earlier batches. Select a base, click **Compare** and select another node to view the difference.
- **Changes** · Review staged, unstaged and untracked files. Search unified and side-by-side diffs with line numbers and basic syntax highlighting. Stage files, hunks or individual lines, then review the message and commit the index.
- **Branches** · Create, switch, rename, merge or delete merged branches. Add lightweight tags and remotes, fetch, pull by fast-forward or push the current branch. Stash changes including untracked files, apply a stash or pop it.
- **Merge Studio** · Compare Base, Local and Incoming. Choose a side per conflict block or edit the result by hand. Save and stage each resolution before finishing the merge.
- **Time Machine** · Open the clock in History to browse the selected tree without switching branches. Compare a file with the worktree, export a file or save a ZIP snapshot.
- **Contributors** · Explore local, mailmap-aware activity by month and filter the timeline by contributor. Filter by author or co-author. Codex badges require an explicit matching trailer. Identity remains unverified.
- **Settings** · Search eight categories, preview the intro and choose a system, dark or light theme, custom accents, scale, text, density and reduced motion. Chronicle remembers window geometry and Workspace entries locally.

| Workspace | Changes | Side by side |
| --- | --- | --- |
| [![Workspace](docs/screenshots/workspace.png)](docs/screenshots/workspace.png) | [![Changes](docs/screenshots/changes.png)](docs/screenshots/changes.png) | [![Split diff](docs/screenshots/split.png)](docs/screenshots/split.png) |

| Merge Studio | Time Machine | Contributors |
| --- | --- | --- |
| [![Merge Studio](docs/screenshots/merge.png)](docs/screenshots/merge.png) | [![Historical file](docs/screenshots/snapshot.png)](docs/screenshots/snapshot.png) | [![Contributors](docs/screenshots/nexus/contributors.png)](docs/screenshots/nexus/contributors.png) |

The [welcome screen](docs/screenshots/nexus/welcome.png), [settings](docs/screenshots/nexus/settings.png) and screenshots above were captured in Qt Quick with [disposable Git repositories](tests/fixture.py). Chronicle ships without project data.

## Requirements

- Linux with a graphical session. Qt supports Wayland and X11 through its platform plugins.
- Python 3.10 or newer, with venv and pip for the isolated install.
- A recent Git CLI on PATH. Nexus was tested with Git 2.56.1. Configure your usual Git author identity before committing.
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
./dist/Chronicle-0.3.0-prealpha-linux-$(uname -m)
```

The executable embeds the QML, icons and Python source. The x86_64 build was compiled with Qt 6.12.1. The ELF references Qt_6.12 and GLIBC_2.34 symbols. Use a compatible Linux runtime with libstdc++, libgcc, glibc, Qt 6.12 Core, Gui, OpenGL, Network, QML, Quick, Quick Controls 2, Quick Layouts, Qt Quick Dialogs, SVG support, platform plugins, Python 3.10+ and Git. This host works without PySide6. Build on the target system if its runtime differs from the build machine. The executable can be moved outside the checkout. Do not strip it after packaging, as this can remove the embedded Python archive.

## Controls

| Action | Input |
| --- | --- |
| Agent Hub | Ctrl+J |
| Skip intro | Escape |
| Open repository | Ctrl+O |
| Refresh repository | Ctrl+R |
| Workspace | Ctrl+K |
| Overview, History, Changes | Ctrl+1, Ctrl+2, Ctrl+3 |
| Find in loaded history | Ctrl+L in History, then Enter |
| Find in diff | Ctrl+F |
| Open settings | Ctrl+, |
| Pan timeline | Wheel, horizontal touchpad scroll or drag |
| Move across lanes | Shift+wheel or drag vertically |
| Zoom around the pointer | Ctrl+wheel |
| Reset zoom | Click the zoom percentage |
| Fit loaded history | Click the four-corner icon |
| Jump to the checked-out commit | Click HEAD |
| Browse the selected tree | Click the clock in History |
| Stage or unstage | Click + or − beside a file, hunk or line in the unified Changes view |

## Safety and pre-alpha limits

Use trusted repositories and keep backups. **Chronicle disables Git hooks**, including commit and push hooks. If your project requires them, use its approved workflow. Chronicle disables external diff and text conversion and rejects some repository-specific executable settings. Git and system configuration remain trusted. Avoid concurrent writers and refresh after external edits.

### Repository operations

- Workspace reads only saved or explicitly chosen locations. One worktree is active at a time. No home-directory scan runs. Periodic fetch is off until enabled for a specific worktree and origin.
- Use HTTPS without embedded credentials, SSH or an absolute local path. Configure your Git credential helper or SSH agent first. Terminal prompts are disabled. Clone requires an existing empty folder. Add a remote under **Branches → Remotes**.
- Pull requires an upstream and a clean worktree. Push asks for confirmation, targets the same branch name and sets its upstream. Multiple destinations and custom fetch mappings have restrictions. Chronicle offers no force push, destructive reset, clean or history rewriting.
- The activity bar identifies the running task. Fetch, Workspace inspection and contributor analysis support cancellation. Refresh to check state after an interruption. Finish non-merge operations such as rebases with Git outside Chronicle.
- Merge Studio supports regular UTF-8 files with LF endings, standard markers, matching modes and up to 1 MB per version, including both-added conflicts. Use an external tool for binary, add/delete or unsupported conflicts. Save replaces the working file after confirmation. Aborting a merge may discard resolution edits.

### Viewing and editing limits

- By default the timeline opens with 4,000 commits and pins HEAD if needed. Load earlier to expand to 8,000, then move the window by 4,000. Comparison and filtering use the loaded window. Older search can move to an earlier window. Hidden parents have no drawn edge. Merge diffs default to the first parent. Ctrl+R bypasses the last-window cache.
- Contributor analysis processes reachable history on demand. Each distinct credited contact receives full credit. Merge commits add activity without a line delta. Role filters use mailmapped contact IDs.
- Partial staging requires a complete text modification with unchanged mode and supported line endings. Use file controls for other changes. Git detects recorded renames. Before staging, a move can appear as a deletion and an untracked file.
- Tracked-file totals exclude untracked previews. Binary files have no line counts. Diff previews are capped at 2 MB, 12,000 rows and 4,096 characters per line. Untracked previews accept files up to 8 MB. Large patches still consume Git resources and temporary disk space.
- Time Machine previews and compares regular files up to 1 MB. Exports require a new name outside the active repository. ZIP contents follow Git archive rules. In-place restoration is unavailable.

See [known limits](docs/KNOWN_LIMITS.md), including the distinction between Git restrictions and external CLI permissions.

## Development

```sh
python3 -m unittest discover -s tests -v
./tests/capture.sh
```

The first command runs the Git and graph suite using only Python and Git. The optional second command needs the native build tools and Qt Test. It runs the QML application offscreen, exercises repository actions and writes PNGs to `build/`. Disposable repositories and isolated UI settings live under `tests/work/`.

For the optional Python-host scenario run `PYTHONPATH=. python3 tests/pyside_ui.py` with PySide6 installed. See [the handoff](docs/development/HANDOFF.md) for packaging and profiling.

The Python modules in `chronicle/` split Git execution, graph layout, patch parsing and session state. `main.py` connects PySide6 to a serial worker. The Qt Quick scene lives in `qml/`. One viewport-sized Canvas renders the graph, and ListView recycles file and diff delegates.

## Roadmap

- Validate authenticated CLI sessions and desktop notifications with user consent. Exercise more Wayland drivers and distributions.
- Profile large merge-heavy histories and UI response parsing.
- Expand conflict support, keyboard accessibility and Git policy integration.
- Evaluate Linux packages with bundled runtimes.

## Authors & Contributors

| Contributor | Role |
| --- | --- |
| **Κράπυβα** ([@krapyvkca-ai](https://github.com/krapyvkca-ai)) | Founder, Project Lead & Lead Designer |
| [**OpenAI Codex**](https://github.com/codex) | AI Developer & Software Engineering |

Chronicle was built with AI-assisted development, including implementation, automated testing and visual review. Contributions and reproducible bug reports are welcome. Please redact sensitive paths and repository content from reports.

## License

Released under the [MIT License](LICENSE).
