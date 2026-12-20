# Roadmap

Genesis and Foundation are complete release baselines. See [project context](PROJECT_CONTEXT.md) and [changelog](../../CHANGELOG.md) for their scope. The following items are proposed for Nexus or later. They are not implemented release features.

## Nexus 0.3.0 Pre-Alpha

- **Stabilization.** Reproduce Foundation behavior with both launchers and a live Wayland session. Prioritize worktree and index safety, large histories with real merges, credential integration and unsupported conflict states.
- **Agent Hub.** Define what repository context users can share, how agent actions and their results are displayed, and what permissions would apply before selecting a provider or starting implementation. Keep external data access and repository writes explicit. Provider choices and integration requirements are open.
- **Expanded motion.** Document transitions and easing for navigation, graph selection and inspector state. Retain reduced-motion behavior and measure repaint costs.
- **Settings 2.0.** Improve discoverability of appearance, accessibility and Workspace preferences. Plan migration for saved Foundation settings and keep settings usable in both launchers.

Consider separate milestones for cross-window history search, additional conflict types, portability of Linux packages and accessibility. Use measured regressions and user feedback to choose scope. Confirm the Nexus acceptance criteria with the maintainer before implementation.
