## cascadia-code -- Cascadia Code and Cascadia Mono, Microsoft's monospaced
## programming fonts.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe `packages/source/cascadia-code` realizes it from upstream's release
## archive and installs the fonts under `share/fonts`; nixpkgs packages the
## same release as the attribute `cascadia-code`. The Nerd Fonts project's
## patched builds are separate packages (`nerd-fonts-caskaydia-cove` and
## `nerd-fonts-caskaydia-mono`).

import repro_project_dsl

package `cascadia-code`:
  discard
