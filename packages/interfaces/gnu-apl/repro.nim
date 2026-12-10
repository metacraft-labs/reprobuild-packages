## gnu-apl -- GNU APL, the interpreter for the APL programming language.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares the
## `apl` command, an interpreter that implements ISO 13751 ("Programming
## Language APL, Extended") with an interactive session and script execution.
##
## Upstream publishes source releases, and RPM and Debian packages, but no
## Linux x86_64 archive, so this definition declares no archive realization.
## The source recipe `packages/source/gnu-apl` builds it; without that, a
## profile naming it is realized from the host (PATH) or reported missing.

import repro_project_dsl

package `gnu-apl`:
  executable apl:
    discard
