## sdl-gamecontrollerdb -- SDL_GameControllerDB, the community database of
## game controller mappings that SDL2 and SDL3 read.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It is data,
## not a program: one `gamecontrollerdb.txt` that a game loads with
## `SDL_GameControllerAddMappingsFromFile` (SDL2) or
## `SDL_AddGamepadMappingsFromFile` (SDL3), or names in
## `SDL_GAMECONTROLLERCONFIG_FILE`. Upstream publishes no releases, so a
## realization pins one commit. The source recipe is
## `packages/source/sdl-gamecontrollerdb`; nixpkgs packages the same data
## as `sdl_gamecontrollerdb`. No archive arm: there is no binary to pin.

import repro_project_dsl

package `sdl-gamecontrollerdb`:
  discard
