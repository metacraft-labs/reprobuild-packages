## git-quick-stats -- git-quick-stats, repository statistics (commits,
## contributors, changed lines, activity by hour and weekday) from the shell.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes one shell script and no binary archives, so this definition
## declares no archive realization: the from-source recipe
## `packages/source/git-quick-stats` installs it with upstream's Makefile, and
## otherwise a profile naming it is realized from the host (PATH) or reported
## missing. nixpkgs carries the same package as the attribute
## `git-quick-stats`.

import repro_project_dsl

package `git-quick-stats`:
  discard
