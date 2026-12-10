## progress -- shows the progress of running cp, mv, dd, tar and similar
## commands.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. progress
## (https://github.com/Xfennec/progress), formerly cv, the "Coreutils
## Viewer", reads the open files of running copy and archive commands
## through `/proc` and reports how far each one has got.
##
## `packages/source/progress` builds it from source. Upstream publishes no
## binaries, so this definition declares no archive realization.

import repro_project_dsl

package progress:
  executable progress:
    discard
