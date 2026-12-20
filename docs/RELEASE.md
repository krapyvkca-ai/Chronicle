# Chronicle 0.3.0-prealpha · Nexus

**Connect your workflow.**

Nexus connects the horizontal Git timeline to local coding agents. Start with a trusted worktree, open Agent Hub with Ctrl+J and link a repository. Review the CLI, directory and access mode before confirming each launch. Return to Changes to inspect the worktree yourself.

## Highlights

- Run up to four managed tasks. Codex uses ephemeral JSON mode with a read-only sandbox by default. Workspace writes require a separate selection. Claude Code uses print and plan mode. OpenCode has discovery and path configuration only.
- See task duration, bounded activity, responses, completion alerts and successful file changes reported by Codex. The global indicator opens Agent Hub. The last 20 summaries can be kept locally by opting in.
- Follow explicit Codex co-author trailers separately from session results. Filter History by contact and role. Search older windows, or resolve a supported conflict where two branches added the same file.
- Watch the original Chronicle mark rotate counterclockwise and the graph converge from both edges. Press Escape to skip. Settings includes preview, speed, Reduced Motion and a master switch.
- Search eight preference categories, adjust the theme and density, configure Git and choose whether to allow periodic fetch for one specific origin. Foundation paths, pins, groups and appearance preferences migrate locally.

## Linux x86_64

Place the executable, source archive and SHA256SUMS together.

```sh
sha256sum --check SHA256SUMS
chmod +x Chronicle-0.3.0-prealpha-linux-x86_64
./Chronicle-0.3.0-prealpha-linux-x86_64
```

The ELF embeds application code, QML and SVG assets. It needs compatible Qt 6.12 runtime libraries and plugins, glibc, libstdc++, Python 3.10+ and Git. Do not strip the executable. To run from source, extract the tarball and use `./run.sh`. Optional CLIs need separate installation and authentication.

## Before testing

Use disposable or backed-up repositories. Chronicle disables Git hooks, including policy hooks. Use the project's approved tools when hooks are required. Interactive Git terminal prompts are unavailable. Merge Studio handles matching regular UTF-8 LF files up to 1 MB per version. External edits can race checks. Avoid simultaneous writers.

The agent CLI may contact its provider, incur charges or use configured tools and hooks. Idle only reports local availability. Chronicle does not attach to unrelated sessions. Noninteractive approval waits and session-linked commits are unavailable. A trailer does not authenticate the author. Review `docs/AGENT_HUB.md` in the source archive for details.

## Validation

50 Python tests, 43 native Qt interaction steps, additional intro and persistence checks, a PySide6 scenario and a Wayland OpenGL smoke run on Intel Arc MTL. Mesa warned about experimental Xe support. Agent lifecycle tests used local fixture processes. No authenticated model requests or live hosting-provider operations were tested. See docs/PERFORMANCE.md in the archive for the measured costs, including higher memory use and a slower 100,000-commit reopen in this run.
