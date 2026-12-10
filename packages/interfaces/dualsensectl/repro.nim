## dualsensectl -- a command-line tool for the PlayStation 5 DualSense
## controller: battery, lightbar and player LEDs, microphone, triggers and
## power-off.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe is `packages/source/dualsensectl`; nixpkgs packages the same tool
## as `dualsensectl`. No archive arm: upstream publishes source tags only.

import repro_project_dsl

package dualsensectl:
  discard
