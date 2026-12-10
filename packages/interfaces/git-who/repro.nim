## git-who -- git-who, git blame by author for whole files and trees: who
## wrote the code under a path, by commits, lines or files touched.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This definition
## declares no archive realization yet: the from-source recipe
## `packages/source/git-who` builds it with the Go toolchain, and otherwise a
## profile naming it is realized from the host (PATH) or reported missing.
## Upstream also uploads prebuilt archives to its GitHub releases (Linux
## x86_64 as `gitwho_v1.3_linux_amd64.tar.gz`); none is pinned here because
## no checksum of those archives could be verified when this was written.
## nixpkgs carries the same package as the attribute `git-who`.

import repro_project_dsl

package `git-who`:
  discard
