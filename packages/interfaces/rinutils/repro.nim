## rinutils -- Shlomi Fish's header-only C utility library (string, bit and
## memory helpers), shared by fortune-mod and his other C projects.
##
## The canonical identity of the package, so that recipes and provisioning
## contributions name it the same way everywhere. It is header-only: it has
## no command and no compiled library, so it declares no artifact. Upstream
## publishes source releases only, so this definition declares no archive
## realization; `packages/source/rinutils` installs the headers, the
## pkg-config file and the CMake package configuration from the upstream
## release.

import repro_project_dsl

package rinutils:
  discard
