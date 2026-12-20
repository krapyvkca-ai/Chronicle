# Start here

The Chronicle release baseline is Foundation 0.2.0 Pre-Alpha. Nexus 0.3.0 is the next planned update. Use `git rev-parse --show-toplevel`, `git status -sb` and `git log -1 --oneline` to confirm the checkout before editing.

Read in this order.

1. [CURRENT_STATE.md](CURRENT_STATE.md) for the checkout, known limits and checks.
2. [PROJECT_CONTEXT.md](PROJECT_CONTEXT.md) for product goals, history and authorship.
3. [ARCHITECTURE.md](ARCHITECTURE.md) before changing the GUI or Git backend.
4. [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) before changing the interface.
5. [ROADMAP.md](ROADMAP.md) before deciding Nexus scope.

Follow [AGENTS.md](../../AGENTS.md) for commit attribution. Preserve the shared QML UI, both launchers and the horizontal DAG. Keep Git off the GUI thread and use disposable test repositories. Preserve local changes and avoid exposing paths, credentials or session data. Treat roadmap items as proposals until the owner authorizes work. Keep changes local unless separately authorized to publish.

From the repository root, run `./run.sh` to launch, `python3 -m unittest discover -s tests -q` for the backend suite and `./tests/capture.sh` for the native Qt scenario. See CURRENT_STATE for dependencies and packaging.
