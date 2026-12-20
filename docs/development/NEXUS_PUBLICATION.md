# Nexus publication plan

## Public repository

The read-only GitHub API audit showed a public repository with `main` as its sole branch at `c8beeec`, Issues and Wiki enabled, Discussions disabled, and no Topics or homepage. The branch listing reported `main` as unprotected. Genesis `v0.1.0-prealpha` and Foundation `v0.2.0-prealpha` were published pre-releases. The Nexus tag and release were absent. Recheck branch rules and permissions with the owner before making changes.

**Proposed description**

> Open-source Git client for Linux with a horizontal commit graph, local coding-agent sessions, and built-in diff and merge tools.

**Proposed GitHub Topics**

`git`, `git-client`, `git-visualization`, `linux`, `qt-quick`, `qml`, `python`, `developer-tools`, `coding-agents`

Upload [Nexus Social Preview](../media/nexus-social.png) in the repository’s Social preview setting after approval. The 1280×640 PNG fits GitHub’s under-1 MB recommendation. [GitHub Social Preview documentation](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/customizing-your-repositorys-social-media-preview)

## Presentation

The README download button opens the Releases index, which includes pre-releases. Both trailer covers open release information until YouTube URLs are available. After the owner publishes each video, replace the matching image link destination in the Official Trailers table with its verified watch URL and retain the cover image. The full-resolution trailers remain in Chronicle-Trailer. The in-repository demo is a looping GIF captured from Nexus.

## Pre-release review

- **Title** — Chronicle 0.3.0 — Nexus Pre-Alpha
- **Tag** — `v0.3.0-prealpha`
- **Build and tag target** — `4583022d94e0db4fc0468a609581a5b085cb8b0c`
- **Status** — Draft for review, then pre-release
- **Body** — [Release notes](../RELEASE.md)
- **Attachments** — `Chronicle-0.3.0-prealpha-linux-x86_64`, `Chronicle-0.3.0-prealpha-source.tar.gz`, `SHA256SUMS`, `Nexus-Intro.mp4` staged under `dist/Nexus-GitHub/`

The annotated tag points to the exact build revision. The presentation commit follows it on `main`. Tagged source and GitHub’s automatic source links therefore correspond to the packaged commit. The release checksum manifest covers the executable, source archive and intro video.

## After maintainer approval

1. Verify the local tree is clean and fetch `origin`. Verify the remote branch and tag list and inspect the two existing releases. Ensure the remote `main` is an ancestor of local `main`, local `main` is an ancestor of `feature/nexus`, and the build revision precedes the presentation tip. If a branch diverged or a tag appeared, pause to review.
2. Fast-forward local `main` to `feature/nexus`. Verify its tip and confirm that application files match the build revision. Run the release manifest check again.
3. Create annotated tag `v0.3.0-prealpha` at the build revision. Push only `main` and the new tag, atomically if the remote supports it. Respect branch restrictions. For a PR workflow, preserve the exact build commit so the tag remains reachable from `main`.
4. Create a GitHub draft using the existing tag and the reviewed title, body and attachments. With GitHub CLI, use `gh release create` with `--verify-tag --draft --prerelease --latest=false` and the four staged file paths. Review the draft, confirm the asset list and download the staged assets for checksum verification.
5. Publish the reviewed pre-release after confirmation. Confirm its title, tag, pre-release status, asset links and checksums. Apply the description, Topics and Social Preview only with explicit approval for repository settings.
