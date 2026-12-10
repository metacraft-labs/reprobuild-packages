## nethack -- NetHack, the roguelike dungeon crawl for the Amulet of Yendor
## (nethack.org).
##
## Realizations:
##
## * Source: `packages/source/nethack` builds the 5.0.0 release with the tty
##   window port, against the catalog's ncurses and Lua 5.4.8. `nethack`
##   keeps each user's scores and saved games in
##   `${XDG_CONFIG_HOME:-~/.config}/nethack`.
##
## No release archive is pinned: upstream publishes no Linux binary.

import repro_project_dsl

package nethack:
  discard
