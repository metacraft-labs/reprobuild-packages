## intltool -- intltool, the translation helpers GTK-era build systems run
## (`intltoolize`, `intltool-update`, `intltool-merge`, `intltool-extract`).
##
## The canonical identity of the package, so that profiles, recipes and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source releases only, so this definition declares no archive
## realization: the package is built from `packages/source/intltool`, or
## realized from the host (PATH) or reported missing.

import repro_project_dsl

package intltool:
  discard
