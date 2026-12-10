## brogue-ce -- Brogue: Community Edition, a single-player roguelike
## dungeon crawl (BrogueCE/BrogueCE).
##
## Realizations:
##
## * Source: `packages/source/brogue-ce` builds the 1.16 release with the
##   terminal (ncurses) front end. `brogue-ce` keeps its saves, recordings
##   and high scores under `${XDG_DATA_HOME:-~/.local/share}/Brogue`.
##
## No release archive is pinned: upstream's 1.16 release publishes no Linux
## binary, and its earlier Linux builds are SDL-only.

import repro_project_dsl

package `brogue-ce`:
  discard
