## git-interactive-rebase-tool -- a terminal editor for git's
## interactive-rebase todo list
## (https://github.com/MitMaro/git-interactive-rebase-tool). The command is
## `interactive-rebase-tool`, which git runs as its sequence editor.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## ## Realizations
##
## `packages/source/git-interactive-rebase-tool` builds it from the
## crates.io release.
##
## Linux x86_64: upstream's bare executable for 2.4.1, attached to the
## GitHub release `2.4.1` as `git-interactive-rebase-tool-2.4.1-arch_amd64`
## (the `-alpine_amd64` asset is byte-identical), so the slice is
## `archiveType = "raw"` and realize names the download
## `interactive-rebase-tool`. Upstream publishes no checksum file: the
## SHA-256 below was computed over the executable downloaded from the
## release on 2026-12-10, and two independent downloads of each asset gave
## the same value. Upstream builds no musl executable. This one is linked
## against glibc (it needs 2.34 or newer) and loads the host's `libz.so.1`,
## where the source recipe compiles zlib in; its libgit2 is the bundled
## 1.7.2 either way. Upstream's other Linux x86_64 builds are the same
## executable in `.deb` and `.rpm` packages.

import repro_project_dsl

const
  GitInteractiveRebaseToolVersion = "2.4.1"

package `git-interactive-rebase-tool`:
  provisioning:
    tarball url = "https://github.com/MitMaro/git-interactive-rebase-tool/releases/download/" &
        GitInteractiveRebaseToolVersion & "/git-interactive-rebase-tool-" &
        GitInteractiveRebaseToolVersion & "-arch_amd64",
      sha256 = "eddb81bea150e8c6e5ebd781dc121d4e7c69c88a271ac5fa7df8dec6ee64c349",
      archiveType = "raw",
      executablePath = "interactive-rebase-tool",
      packageId = "git-interactive-rebase-tool@" &
        GitInteractiveRebaseToolVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:git-interactive-rebase-tool@" &
        GitInteractiveRebaseToolVersion &
        ":linux-x86_64:sha256:eddb81bea150e8c6e5ebd781dc121d4e7c69c88a271ac5fa7df8dec6ee64c349",
      version = GitInteractiveRebaseToolVersion

  executable `interactive-rebase-tool`:
    discard
