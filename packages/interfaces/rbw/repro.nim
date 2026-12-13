## rbw -- rbw, the unofficial Bitwarden command-line client (`rbw`) and the
## agent that keeps its vault unlocked between commands (`rbw-agent`).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. `rbw` starts
## `rbw-agent` from `PATH` (or `$RBW_AGENT`) and refuses an agent of another
## version, so the two commands come from one build.
##
## The realization is the source recipe `packages/source/rbw`
## (`rbwSource`), which builds 1.15.0, the latest release of
## https://github.com/doy/rbw, from its crates.io archive against a
## refreshed lockfile (see that recipe's header for the crates it moves and
## the advisories they fix). No archive realization is declared: upstream's
## prebuilt Linux binaries embed the crates of the release's original
## lockfile and cannot take that refresh.

import repro_project_dsl

package rbw:
  versions:
    "1.15.0":
      sourceRepository = "https://github.com/doy/rbw"

  executable rbw:
    ## The client (`rbw --version`).
    discard

  executable `rbw-agent`:
    ## The background agent the client starts and talks to.
    discard
