## jed -- John E. Davis's programmer's editor, written around S-Lang, with
## Emacs, EDT, WordStar, Brief and CUA emulations and drop-down menus on any
## terminal.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It is realized
## from source by `packages/source/jed`, which builds the terminal editor.
## Upstream publishes source releases only
## (https://www.jedsoft.org/releases/jed/), so no release-archive arm is
## declared. nixpkgs packages it as `jed`.

import repro_project_dsl

package jed:
  discard
