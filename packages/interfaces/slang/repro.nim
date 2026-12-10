## slang -- S-Lang, John E. Davis's interpreter and terminal-screen library
## (`libslang.so.2`, `slang.h`, `slang.pc`) and its shell, `slsh`: what the
## jed editor and the most pager are written against.
##
## The canonical identity of the package, so that profiles, data files,
## provisioning contributions and the recipes that build against it name it
## the same way everywhere. It is realized from source by
## `packages/source/slang`. Upstream publishes source releases only
## (https://www.jedsoft.org/releases/slang/), so no release-archive arm is
## declared. nixpkgs packages the same library as `slang`.

import repro_project_dsl

package slang:
  discard
