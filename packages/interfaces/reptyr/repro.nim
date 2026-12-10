## reptyr -- moves a running process onto the current terminal.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. reptyr
## (https://github.com/nelhage/reptyr) attaches to the process with ptrace
## and gives it the new terminal, so a job started outside tmux or screen
## can be moved into one.
##
## `packages/source/reptyr` builds it from source. Upstream publishes no
## binaries, so this definition declares no archive realization.

import repro_project_dsl

package reptyr:
  executable reptyr:
    discard
