## spigot -- spigot, Simon Tatham's command-line exact real calculator.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares the
## `spigot` command, which evaluates expressions over the real numbers exactly
## (pi, e, roots, logarithms, trigonometric and special functions) and prints
## as many digits as asked for, every one of them exact, in any base from 2 to
## 36, or as continued fractions and rational approximations.
##
## Upstream publishes source releases only, so this definition declares no
## archive realization. The source recipe `packages/source/spigot` builds it;
## without that, a profile naming it is realized from the host (PATH) or
## reported missing.

import repro_project_dsl

package spigot:
  executable spigot:
    discard
