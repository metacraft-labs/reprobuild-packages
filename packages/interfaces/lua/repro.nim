## lua -- the Lua scripting language: interpreter, bytecode compiler and
## embeddable C library (lua.org).
##
## Realizations:
##
## * Source: `packages/source/lua` builds the 5.4.8 release, the one
##   NetHack 5.0.0 embeds. NetHack is not in the catalog yet, and nothing
##   else uses `lua`.
##
## No release archive is pinned: lua.org publishes source tarballs only,
## no Linux binary.

import repro_project_dsl

package lua:
  discard
