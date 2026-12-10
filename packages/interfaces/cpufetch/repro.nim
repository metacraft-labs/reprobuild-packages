## cpufetch -- cpufetch, the CPU architecture summary tool.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This module
## declares no archive realization yet: upstream attaches prebuilt
## executables to its GitHub releases, but none is pinned here. The source
## recipe `packages/source/cpufetch` builds it. The nixpkgs attribute of the
## same program is `cpufetch`.

import repro_project_dsl

package cpufetch:
  discard
