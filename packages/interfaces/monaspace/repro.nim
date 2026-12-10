## monaspace -- Monaspace, GitHub Next's superfamily of five metric-compatible
## monospaced fonts (Neon, Argon, Xenon, Radon and Krypton).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe `packages/source/monaspace` realizes it from upstream's release
## archive and installs the fonts under `share/fonts`; nixpkgs packages the
## same release as the attribute `monaspace`. The Nerd Fonts build is a
## separate package (`nerd-fonts-monaspace`).

import repro_project_dsl

package monaspace:
  discard
