## fantasque-sans-mono -- Fantasque Sans Mono, a handwriting-flavoured
## monospaced programming font.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe `packages/source/fantasque-sans-mono` realizes it from upstream's
## release archive and installs the fonts under `share/fonts`; nixpkgs
## packages the same release as the attribute `fantasque-sans-mono`. The Nerd
## Fonts project's patched build is a separate package
## (`nerd-fonts-fantasque-sans-mono`).

import repro_project_dsl

package `fantasque-sans-mono`:
  discard
