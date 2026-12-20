# Agent Hub

Adapters in `chronicle/agents.py` declare the CLI name, discovery, argument builder and event decoder. Discovery checks executability only. Idle means available locally, with no managed process. It says nothing about authentication. Never inspect credential files, scan other processes or attach to unrelated sessions. Manual overrides require an absolute executable path. A disabled or missing adapter has no executable.

Codex is the first launch target. The local CLI exposes [JSON Lines](https://developers.openai.com/codex/noninteractive/) and [file change items](https://github.com/openai/codex/blob/main/sdk/typescript/src/items.ts). [Claude Code](https://code.claude.com/docs/en/headless) documents print mode. OpenCode offers `run --format json` locally. Keep discovery independent of launch support and verify the specific event protocol before adding another decoder.

The shared worker uses a separate control queue and one reader per process (four simultaneous launches). A confirmed command runs in the exact selected worktree with a prompt on stdin. Codex uses ephemeral JSON mode, read-only by default, with optional explicit workspace-write. Claude uses print JSON with plan mode, pending live validation. OpenCode remains discovery-only. No trust, auto-approve or sandbox bypass flags are passed. Provider authentication, hooks, permissions, network use, costs and provider-side retention remain under the CLI's own policies.

Only successful Codex file change events within the worktree count as reported changes. Shell output and command text are discarded. A successful exit without a recognized result is Unknown. Failed covers nonzero exits and manual stops. These noninteractive streams provide no reliable Waiting for approval signal or session-to-commit link. The UI must keep those data unavailable. Termination targets the process group. Independently detached services may outlive the window.

Open Agent Hub with Ctrl+J. Choose a saved worktree, Link, enter a label and a prompt, then review the executable, directory and access before confirming. Linking only stores a path. Unlinking removes that association for future launches. The top bar follows running sessions first. Changes opens the current contents of the selected worktree, including unrelated edits. Responses are plain text (up to 16,384 characters), with the last 80 events and up to 100 reported files per session. No raw stderr, reasoning or CLI transcript is stored.

## Repository credit

Browse Codex co-author trailers opens a History filter for this repository, independently of any task. Only an explicit Git trailer matching the project's Codex name and GitHub noreply address qualifies. Neither the contact nor the session is authenticated by that text. A missing marker leaves origin unknown. Contributors uses mailmapped contact IDs for role-specific filtering, with full credit per distinct contact. Line totals include all roles and exclude merge deltas.
