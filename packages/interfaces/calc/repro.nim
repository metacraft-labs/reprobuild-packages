## calc -- calc, Landon Curt Noll's C-style arbitrary-precision calculator.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares the
## `calc` command, an interactive and scriptable calculator for exact rational
## and complex numbers of arbitrary size and precision with a C-like language,
## and `libcalc`, the library that embeds the same engine in other programs.
##
## Upstream publishes source releases (and RPM packages) only, so this
## definition declares no archive realization. The source recipe
## `packages/source/calc` builds it; without that, a profile naming it is
## realized from the host (PATH) or reported missing.

import repro_project_dsl

package calc:
  executable calc:
    discard

  library libCalc:
    discard
