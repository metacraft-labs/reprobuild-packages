## inter-font -- the Inter typeface (static and variable families).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The fonts are
## platform-independent data, so this interface declares no per-platform
## archive realization; `packages/source/inter-font` installs them from the
## upstream release. The nixpkgs attribute is `inter`.

import repro_project_dsl

package `inter-font`:
  discard
