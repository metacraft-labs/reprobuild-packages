## dutree -- a command-line disk-usage analyser that prints a coloured tree
## of a directory with each entry's size and share of its parent
## (nachoparker/dutree).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/dutree`
## builds it, and the nixpkgs attribute of the same name is `dutree`.
## Upstream publishes no binaries for 0.2.18, its latest release (the last
## uploaded executable is 0.2.15's), so no binary archive is pinned. The
## program builds on Linux, macOS and FreeBSD only.

import repro_project_dsl

package dutree:
  discard
