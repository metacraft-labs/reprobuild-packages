## stgit -- Stacked Git, which manages a stack of patches on top of a git
## branch (https://github.com/stacked-git/stgit). The command is `stg`.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## ## Realizations
##
## `packages/source/stgit` builds it from the crates.io release.
##
## No release-archive arm: upstream's Linux x86_64 build is published only
## inside `.deb` and `.rpm` packages on its GitHub releases, with no checksum
## file, and a release arm cannot unpack either format (the archive types it
## realizes are tar, zip, 7z, conda, msi and bare executables).

import repro_project_dsl

package stgit:
  executable stg:
    discard
