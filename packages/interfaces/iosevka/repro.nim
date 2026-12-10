## iosevka -- Iosevka, a versatile monospaced typeface for code, in its
## default, Term and Fixed spacings.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe `packages/source/iosevka` realizes it from upstream's prebuilt
## release fonts (the TrueType collections) and installs them under
## `share/fonts`; nixpkgs packages the same prebuilt release as `iosevka-bin`
## and builds the fonts themselves as `iosevka`. The Nerd Fonts project's
## patched builds are separate packages (`nerd-fonts-iosevka`,
## `nerd-fonts-iosevka-term` and `nerd-fonts-iosevka-term-slab`).

import repro_project_dsl

package iosevka:
  discard
