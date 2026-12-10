## victor-mono -- Victor Mono, a monospaced programming font with cursive
## italics and ligatures.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe `packages/source/victor-mono` realizes it from upstream's release
## archive and installs the fonts under `share/fonts`; nixpkgs packages the
## same release as the attribute `victor-mono`. The Nerd Fonts project's
## patched build is a separate package (`nerd-fonts-victor-mono`).

import repro_project_dsl

package `victor-mono`:
  discard
