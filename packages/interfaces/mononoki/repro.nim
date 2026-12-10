## mononoki -- mononoki, a monospaced font for programming and code review.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe `packages/source/mononoki` realizes it from upstream's release
## archive and installs the fonts under `share/fonts`; nixpkgs packages the
## same release as the attribute `mononoki`. The Nerd Fonts project's patched
## build is a separate package (`nerd-fonts-mononoki`).

import repro_project_dsl

package mononoki:
  discard
