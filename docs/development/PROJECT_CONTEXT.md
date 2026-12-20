# Project context

Chronicle is an MIT-licensed Linux desktop Git client. Its defining view is a horizontal commit graph that reads from left to right. The product aims to make history, changes and repository state easy to inspect in a single workspace. Preserve accurate DAG relationships, explicit confirmation for risky Git operations and a responsive interface on large histories.

## Releases

- **0.1.0 Genesis Pre-Alpha**, initial commit `cc26cc1`. Established the horizontal graph, history and diff inspection, local staging and commits, branch switching, light and dark themes, and two launchers.
- **0.2.0 Foundation Pre-Alpha**, release source commit `c8beeec`. Expanded the Git engine and workspace, added selective staging, Merge Studio, Time Machine and Contributors, and measured bounded history performance. See [Foundation notes](../FOUNDATION.md).
- **0.3.0 Nexus Pre-Alpha** is a local candidate with [agent sessions](../AGENT_HUB.md), [shared motion](../MOTION.md), [searchable settings](../SETTINGS.md) and role-aware history. See [release notes](../RELEASE.md).

## Stack and authorship

Python 3 coordinates Git CLI operations. Qt Quick/QML renders the shared UI. PySide6 and a C++17 Qt launcher provide separate entry points to the same application. Tests use Python unittest, disposable Git repositories and a native Qt Test scenario.

Κράπυβα (krapyvkca-ai) is Founder, Project Lead & Lead Designer. OpenAI Codex contributes engineering. Use English for UI copy, code, public project documentation and commit subjects. Keep the owner's Git identity and follow the exact Codex attribution rule in [AGENTS.md](../../AGENTS.md). Work locally and obtain explicit authorization before pushing or publishing.

[Public repository](https://github.com/krapyvkca-ai/Chronicle) · [MIT license](../../LICENSE) · [Changelog](../../CHANGELOG.md)
