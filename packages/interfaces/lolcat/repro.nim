## lolcat -- lolcat, which colours its input in a rainbow gradient.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This definition
## declares no provisioning of its own: the source recipe
## `packages/source/lolcat` builds jaseg's C implementation from upstream's
## release. Upstream publishes no Linux binaries, so there is no archive
## realization. Nixpkgs' `lolcat` attribute is the Ruby gem, a different
## implementation of the same command.

import repro_project_dsl

package lolcat:
  discard
