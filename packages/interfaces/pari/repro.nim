## pari -- PARI/GP, the computer algebra system for number theory.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## `gp`, the interactive calculator and scripting language (factorisation,
## algebraic number theory, elliptic curves, modular forms, polynomials,
## power series, exact and multiprecision arithmetic), and `libpari`, the C
## library `gp` is built on and that other programs link.
##
## Upstream publishes source releases, plus Windows and macOS installers, but
## no Linux x86_64 archive, so this definition declares no archive
## realization. The source recipe `packages/source/pari` builds it; without
## that, a profile naming it is realized from the host (PATH) or reported
## missing.

import repro_project_dsl

package pari:
  executable gp:
    discard

  library libPari:
    discard
