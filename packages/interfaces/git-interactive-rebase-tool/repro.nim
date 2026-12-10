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
## No release-archive arm: upstream's Linux x86_64 builds are glibc `.deb`
## and `.rpm` packages and bare executables on its GitHub releases, with no
## checksum file, and none has been pinned by a digest computed over
## downloaded bytes.

import repro_project_dsl

package `git-interactive-rebase-tool`:
  executable `interactive-rebase-tool`:
    discard
