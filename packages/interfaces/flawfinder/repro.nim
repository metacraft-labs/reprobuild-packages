## flawfinder -- the C/C++ source scanner that reports calls with a history
## of security weaknesses (`strcpy`, `gets`, `system`, ...), ranked by risk.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no prebuilt archive (flawfinder is one Python module), so this
## definition declares no archive realization; the package is built from
## source by `packages/source/flawfinder`.

import repro_project_dsl

package flawfinder:
  discard
