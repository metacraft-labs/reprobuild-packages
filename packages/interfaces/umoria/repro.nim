## umoria -- Umoria, "The Dungeons of Moria", the classic 1980s dungeon
## crawl (dungeons-of-moria/umoria).
##
## Realizations:
##
## * Source: `packages/source/umoria` builds the 5.7.15 release against the
##   catalog's ncurses. `umoria` keeps its score file and saved game in
##   `~/.umoria`.
##
## No release archive is pinned: upstream publishes Windows and macOS builds
## only.

import repro_project_dsl

package umoria:
  discard
