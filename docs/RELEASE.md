# Genesis release checks

1. Run the Python suite and the offscreen UI test from a clean checkout.
2. Review the four screenshots against the PNGs in the build directory.
3. Run the PySide6 entry point in a graphical session and check the native folder picker, scaling, theme persistence and window size after reopening.
4. Test opening, staging, unstaging, committing and switching branches in a disposable worktree on Wayland.
5. Build the optional Linux executable and verify its runtime dependencies on the intended target. Include the MIT license and state which runtimes the build uses.
6. Inspect the tracked files and the source archive, including screenshot content, for secrets, personal paths and environment files. Exclude virtual environments, caches, generated builds and test worktrees.

The first public release is a pre-alpha. Publish only after reviewing the remaining platform checks.
