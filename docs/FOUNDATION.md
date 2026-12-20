# Chronicle 0.2.0 — Foundation Pre-Alpha

Foundation adds a project workspace, remote synchronization, selective staging, conflict editing and historical snapshots to Chronicle's horizontal timeline.

## Highlights

- Search and group local projects, pin favorites and inspect upstream divergence without scanning the home directory.
- Clone into an empty folder, add a remote, fetch, pull by fast-forward and push the current branch with confirmation.
- Manage lightweight tags, rename branches, delete merged branches and work with stashes.
- Review unified or split diffs, search changes and stage individual lines or hunks on supported text files.
- Inspect three Git index stages in Merge Studio. Edit and stage a result, then explicitly finish or abort an active merge.
- Browse snapshots without checkout, export a blob or ZIP, compare commits and inspect local author activity.

## Release files

Download the Linux executable, source archive and SHA256SUMS into the same directory. Run these commands there to verify both files against the manifest and launch the application.

```sh
sha256sum --check SHA256SUMS
chmod +x Chronicle-0.2.0-prealpha-linux-x86_64
./Chronicle-0.2.0-prealpha-linux-x86_64
```

For a local build, extract Chronicle-0.2.0-prealpha-source.tar.gz and follow the README in its top-level directory.

## Before trying it

Use a disposable checkout for initial evaluation and back up uncommitted work. Chronicle disables Git hooks. Projects relying on mandatory hooks, custom Git programs, interactive authentication or specialized merge workflows should use their established tooling. Existing recent paths are read by Workspace.

The x86_64 executable embeds the interface and Python code. It requires compatible Linux and Qt libraries, QML modules, platform plugins, Python 3 and Git. See [installation](../README.md#install-and-run) and [runtime details](../README.md#single-file-linux-build).

## Validation and remaining work

The Python integration suite covers disposable worktrees and local bare remotes. Qt Test exercises the native launcher with software rendering. SSH denial and cancellation use a local stand-in transport. Real hosting providers, graphical credential prompts, live Wayland and the PySide6 entry point remain unverified in the build environment. [Performance measurements](PERFORMANCE.md) cover synthetic linear histories up to 100,000 commits.

Next validation should cover signed workflows, complex multi-branch repositories, cross-distribution packaging, keyboard accessibility and conflicts beyond the supported UTF-8 subset. Publish artifacts only after owner review.
