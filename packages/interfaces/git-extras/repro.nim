## git-extras -- git-extras, a collection of more than sixty git utilities
## (`git summary`, `git effort`, `git changelog`, `git undo`, ...), each a
## `git-<name>` script that git runs as a subcommand.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes shell scripts and no binary archives, so this definition declares
## no archive realization: the from-source recipe `packages/source/git-extras`
## installs the scripts with upstream's Makefile, and otherwise a profile
## naming it is realized from the host (PATH) or reported missing. nixpkgs
## carries the same package as the attribute `git-extras`.

import repro_project_dsl

package `git-extras`:
  discard
