## rofi -- the window switcher, application launcher and dmenu replacement.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no Linux x86_64 binaries, so this definition declares no archive
## realization, and there is no source recipe yet: a profile naming it is
## realized from the host (PATH) or reported missing. The Nix contribution
## catalog (reprobuild-nix-packages) can map the nixpkgs attribute `rofi` to
## this name.

import repro_project_dsl

package rofi:
  discard
