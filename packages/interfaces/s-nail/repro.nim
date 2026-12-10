## s-nail -- the maintained BSD Mail and POSIX `mailx` mail user agent
## (sdaoden.eu/code.html).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source tarballs only, so this definition declares no prebuilt
## realization: `packages/source/s-nail` builds it from source. nixpkgs does
## not carry it.

import repro_project_dsl

package `s-nail`:
  discard
