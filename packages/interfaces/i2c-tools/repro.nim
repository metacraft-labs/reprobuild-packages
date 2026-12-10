## i2c-tools -- i2c-tools, the I2C and SMBus bus tools for Linux.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no prebuilt binaries, so this definition declares no archive
## realization: a profile naming it is realized from the host (PATH) or
## reported missing. `packages/source/i2c-tools` builds it from source. Nixpkgs
## names it `i2c-tools`.

import repro_project_dsl

package `i2c-tools`:
  discard
