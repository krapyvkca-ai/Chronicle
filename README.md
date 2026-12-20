<p align="center"><img src="assets/chronicle.svg" width="88" height="88" alt="Chronicle logo"></p>

<h1 align="center">Chronicle</h1>
<p align="center"><strong>Connect your workflow.</strong></p>
<p align="center">
  <img src="https://img.shields.io/badge/version-0.3.0%20Nexus-6848c2?style=flat-square" alt="Source version 0.3.0 Nexus">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-137956?style=flat-square" alt="MIT license"></a>
  <img src="https://img.shields.io/badge/platform-Linux-252733?style=flat-square" alt="Linux">
  <img src="https://img.shields.io/badge/stage-Pre--Alpha-6848c2?style=flat-square" alt="Pre-Alpha">
</p>
<p align="center"><a href="https://github.com/krapyvkca-ai/Chronicle/releases"><img src="docs/media/download.svg" alt="Download latest release"></a></p>

**Chronicle is an open-source Git client for Linux.** Follow forks and merges on a left-to-right timeline, inspect and stage changes, and run supported local coding agents in the same workspace.

## Nexus Intro

<p align="center"><a href="docs/screenshots/nexus/welcome.png"><img src="docs/media/nexus-intro.gif" width="768" alt="Chronicle’s logo rotates counterclockwise. Git graph lines converge from both edges before the Welcome controls appear."></a></p>

Press **Esc** to skip. Open **Settings → Motion** to replay the intro, shorten it with Reduced Motion, or turn it off. [Motion system](docs/MOTION.md)

## The workspace

| Agent Hub | Horizontal Git graph |
| --- | --- |
| [![Agent Hub showing detected local agents and a linked repository](docs/screenshots/nexus/agents.png)](docs/screenshots/nexus/agents.png) | [![Horizontal graph with branches, merges and a selected commit](docs/screenshots/nexus/indicator.png)](docs/screenshots/nexus/indicator.png) |
| **Merge Studio** | **Settings 2.0** |
| [![Conflict editor with base, local and incoming versions](docs/screenshots/nexus/merge.png)](docs/screenshots/nexus/merge.png) | [![Searchable settings with a category sidebar](docs/screenshots/nexus/settings.png)](docs/screenshots/nexus/settings.png) |

- **Workspace and Git operations.** Open, initialize or clone worktrees, pin projects and organize them in groups. Manage branches, tags, remotes and stashes. Pull uses fast-forward only.
- **History and Contributors.** Browse parent links and compare commits. Search the loaded history or scan older windows. Filter by author or co-author with mailmap-aware credits. An agent trailer records declared credit and leaves identity unverified.
- **Changes and Merge Studio.** Review unified or split diffs. Stage files, hunks or supported lines. Review base, local and incoming versions for supported text conflicts, then edit and stage a resolution.
- **Time Machine.** Browse past trees, compare files with the current worktree and export a file or a ZIP snapshot.
- **Settings 2.0.** Search across eight categories. Set a theme, accent, text size or density. Preview motion settings and opt into periodic fetch for a specific repository and origin.

## Agent Hub

Open Agent Hub with **Ctrl+J**, link a trusted worktree and review the executable, directory and access mode before launching a task. Chronicle can track up to four managed tasks with activity, responses and duration.

| Agent | Supported integration | Validation |
| --- | --- | --- |
| OpenAI Codex | Detect or configure the CLI. Launch confirmed tasks in ephemeral JSON mode with read-only access by default. Workspace writes require opting in. Shows successful file changes reported by Codex. | CLI detected locally. Task lifecycle and JSON parsing tested with fixtures. |
| Claude Code | Detect or configure the CLI. Launch in Plan mode and read the JSON result. | Result handling tested with fixtures. Live CLI validation is pending. |
| OpenCode | Detect the CLI and configure its path. | CLI detected locally. Launch and task tracking are unavailable. |

The CLI can contact its provider and incur charges. Authenticated model calls were outside Nexus testing. Agent Hub tracks its own child processes. External sessions, interactive approval status and links from a session to its commits are unavailable. [Agent Hub guide](docs/AGENT_HUB.md)

## Official Trailers

| Chronicle 0.3.0 — Nexus \| Connect Your Workflow | Chronicle 0.2.0 — Foundation \| A Different Perspective on Git |
| --- | --- |
| [![Nexus official trailer cover](docs/media/nexus-trailer.png)](docs/RELEASE.md) | [![Foundation official trailer cover](docs/media/foundation-trailer.png)](docs/FOUNDATION.md) |

The covers currently open their release notes. YouTube links will be added when the owner publishes the videos.

## Install and run

### Linux x86_64 executable

Download the executable and the rest of the files named in its checksum manifest from [GitHub Releases](https://github.com/krapyvkca-ai/Chronicle/releases). Save them together, then verify and launch Nexus:

```sh
sha256sum -c SHA256SUMS
chmod +x Chronicle-0.3.0-prealpha-linux-x86_64
./Chronicle-0.3.0-prealpha-linux-x86_64
```

### From source

Clone the repository or extract the source archive. Run these commands from the source directory:

```sh
./run.sh
./run.sh /path/to/repository
```

The launcher uses PySide6 when available and can build the native Qt host with system development tools. Run `./scripts/setup.sh` to install the Python dependencies into the project’s virtual environment.

### System requirements

| Component | Requirements |
| --- | --- |
| Operating system | Linux with a graphical session. Qt platform plugins support Wayland and X11. |
| Runtime | Python 3.10 or newer and a recent Git CLI. Configure a Git identity before committing. |
| Prebuilt executable | Linux x86_64, compatible Qt 6.12 libraries and plugins for Qt Quick, Controls, Dialogs and SVG, glibc 2.34 or newer, and libstdc++. |
| Python launcher | PySide6 Essentials 6.10 or newer in the 6.x series, with compatible platform libraries. |
| Optional local build | C++17 compiler, pkg-config and Qt 6.10+ development tools. |
| Agent Hub | Separate supported CLI installations and their own authentication. |

Chronicle is pre-alpha. Use a disposable or backed-up worktree. Chronicle’s Git commands disable hooks, including policy hooks. Interactive Git terminal prompts are unavailable. [Controls](docs/CONTROLS.md) · [Known limits](docs/KNOWN_LIMITS.md) · [Validation and benchmarks](docs/PERFORMANCE.md)

## Roadmap

- Validate authenticated agent sessions and desktop notifications.
- Profile larger, merge-heavy repositories and test more Wayland driver configurations.
- Extend conflict support, keyboard accessibility and portable Linux packaging.

[Development roadmap](docs/development/ROADMAP.md) · [Handoff](docs/development/HANDOFF.md)

## Contributors & Credits

| Contributor | Role |
| --- | --- |
| **Κράπυβα** ([@krapyvkca-ai](https://github.com/krapyvkca-ai)) | Founder, Project Lead & Lead Designer |
| [**OpenAI Codex**](https://github.com/codex) | AI Developer & Software Engineering |

Chronicle was built with AI-assisted implementation, testing and visual review. Contributions and reproducible bug reports are welcome. Redact sensitive repository content and paths before sharing reports.

[MIT License](LICENSE) · [Contribution guidelines](AGENTS.md) · [Changelog](CHANGELOG.md)
