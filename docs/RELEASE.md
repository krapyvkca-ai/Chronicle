# Chronicle 0.3.0 — Nexus Pre-Alpha

**Connect your workflow.**

Nexus brings local coding agents into Chronicle’s Linux Git workspace. Follow a task from its linked repository to the timeline, then review the worktree in Changes.

## Agent Hub

Link a trusted repository and confirm the executable, directory and access mode for each task. Codex runs in ephemeral JSON mode with a read-only sandbox by default. Workspace writes require an explicit choice. Chronicle can follow up to four tasks, show their activity and output, and open Changes from a task. The activity indicator provides a shortcut to Agent Hub. Saving recent task summaries is optional.

Claude Code has a Plan-mode launch adapter whose JSON result handling was tested with fixtures. OpenCode supports local discovery and path configuration. Live provider authentication and authenticated model calls were outside the test scope.

## Nexus Intro

The original Chronicle mark starts with its green dot at the top. It rotates counterclockwise, settles, and is joined by Git graph lines drawn inward from both edges. Press **Esc** to skip or replay the intro in **Settings → Motion**. The release includes a 3.2-second capture of the QML scene.

## Motion System

Short transitions connect pages, panels, menus and graph interactions. Adjust speed, use Reduced Motion, or disable motion in Settings.

## Settings 2.0

Search eight categories and adjust theme, accent, scale, text and density. Foundation preferences migrate locally. Periodic fetch starts disabled and requires consent for a specific worktree and origin.

## Repository Intelligence

Filter History by author or co-author using mailmap-aware contacts, search earlier history windows, and find commits with an explicit Codex co-author trailer. A trailer records declared credit and leaves identity unverified. Merge Studio can resolve supported text conflicts where both branches added the same file.

## Performance

In the software-rendered test with a linear history of 100,000 commits, opening took 322 ms, compared with 359 ms in Foundation. Reopening took 95 ms, compared with 56 ms. Sampled peak RSS rose from 163.7 to 175.0 MiB. The native Wayland profile on Intel Arc recorded zero frame swaps over three seconds at rest. See the benchmark methodology in `docs/PERFORMANCE.md` in the source archive.

## Testing

The candidate passed 50 Python tests, 43 native Qt steps, separate startup and settings migration checks, and a PySide6 scenario with concurrent local test CLIs. The native launcher also ran on Wayland with Intel Arc MTL and OpenGL 4.6. Mesa reported experimental Xe support. Git transport tests used local remotes and test transports.

## Known limitations

- Chronicle tracks sessions it launches. Interactive approval status and attribution of commits to a session are unavailable.
- Agent and Git CLIs have separate permissions. An agent may contact its provider and incur charges. Chronicle’s Git operations disable hooks, including policy hooks. Interactive terminal authentication prompts are unavailable.
- Merge Studio supports regular UTF-8 files with LF endings, matching modes and supported conflict markers. Each version is limited to 1 MB.
- Benchmarks cover synthetic linear histories and one live graphics setup. Use disposable or backed-up worktrees for pre-alpha testing.

## Download and verify

Save the Linux x86_64 executable, source archive, intro video and `SHA256SUMS` together.

```sh
sha256sum -c SHA256SUMS
chmod +x Chronicle-0.3.0-prealpha-linux-x86_64
./Chronicle-0.3.0-prealpha-linux-x86_64
```

The executable embeds Python and Qt Quick resources and needs compatible system Qt 6.12 libraries and plugins, glibc, libstdc++, Python 3.10+ and Git. Keep the executable intact. Source users can extract the archive and run `./run.sh`.

Build and source revision: `4583022d94e0db4fc0468a609581a5b085cb8b0c`.
