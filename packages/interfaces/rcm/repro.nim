## rcm -- thoughtbot's dotfile management suite
## (https://github.com/thoughtbot/rcm).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It publishes
## four commands: `rcup` links the files of dotfiles directories into
## `$HOME`, `rcdn` removes those links, `lsrc` lists what `rcup` would link
## and `mkrc` moves a file into a dotfiles directory and links it back.
##
## ## Realizations
##
## `packages/source/rcm` builds 1.3.6 from upstream's release tarball.
## Upstream publishes source tarballs only (the commands are shell
## scripts), so no `tarball` arm is declared.

import repro_project_dsl

package rcm:
  executable lsrc:
    discard
  executable mkrc:
    discard
  executable rcdn:
    discard
  executable rcup:
    discard
