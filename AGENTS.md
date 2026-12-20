# Chronicle contribution guidelines

## Session start

Read [docs/development/HANDOFF.md](docs/development/HANDOFF.md) before making changes. Follow its reading order and check the current branch and working tree. Treat the roadmap as planning context and begin implementation only within the scope authorized by the maintainer.

## Commit attribution

For every commit that includes work by OpenAI Codex, keep the human contributor as the Git author and append the following trailer exactly once, separated from the message body by a blank line.

```text
Co-authored-by: Codex <267193182+codex@users.noreply.github.com>
```

Omit the trailer when Codex did not contribute. Never expose a personal email address or rewrite existing commits to add credit.

The trailer uses the [Codex GitHub account ID](https://api.github.com/users/codex) and [GitHub’s ID-based noreply format](https://docs.github.com/en/account-and-profile/reference/email-addresses-reference). Check the trailer with `git interpret-trailers --parse` before committing.
