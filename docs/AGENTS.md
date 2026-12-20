# Agent Hub

Adapters in `chronicle/agents.py` declare the CLI name, discovery, argument builder and event decoder. Discovery checks executability only. Idle means available locally, with no managed process. It says nothing about authentication. Never inspect credential files, scan other processes or attach to unrelated sessions. Manual overrides require an absolute executable path. A disabled or missing adapter has no executable.

Codex is the first launch target. The local CLI exposes [JSON Lines](https://developers.openai.com/codex/noninteractive/) and [file change items](https://github.com/openai/codex/blob/main/sdk/typescript/src/items.ts). [Claude Code](https://code.claude.com/docs/en/headless) documents print mode. OpenCode offers `run --format json` locally. Keep discovery independent of launch support and verify the specific event protocol before adding another decoder.
