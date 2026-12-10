## SDL_GameControllerDB, the community database of game controller mappings
## for SDL, pinned at one upstream commit.
##
## The database is a single file, `gamecontrollerdb.txt`, in SDL's mapping
## format. Upstream publishes no releases, tarballs or checksums, so
## distributions pin a commit; this recipe pins the commit nixpkgs pins and
## takes the file whole (`dataFile`) from that commit's raw URL, whose bytes
## cannot move under the pin. The version is the commit's date. The SHA-256
## is of the bytes downloaded from that URL for this recipe. Status: built
## in the cloud sandbox (V2).
##
## The build only installs the file, as `usr/share/gamecontrollerdb.txt`,
## the path nixpkgs uses. SDL reads no default location: a game loads the
## file with `SDL_GameControllerAddMappingsFromFile` (SDL2) or
## `SDL_AddGamepadMappingsFromFile` (SDL3), or SDL loads it from the path in
## `SDL_GAMECONTROLLERCONFIG_FILE`. The data is under the zlib licence; a
## single-file fetch carries no `LICENSE`, so none is installed, where
## nixpkgs installs one under `share/licenses`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SdlGamecontrollerdbVersion* = "2026-12-03"
  SdlGamecontrollerdbCommit* = "7593c5fe37f730b9a0dba7f60e1cb2d22ee6e4de"
  SdlGamecontrollerdbSourceRepository* =
    "https://github.com/mdqinc/SDL_GameControllerDB"
  SdlGamecontrollerdbSourceUrl* =
    "https://raw.githubusercontent.com/mdqinc/SDL_GameControllerDB/" &
      SdlGamecontrollerdbCommit & "/gamecontrollerdb.txt"
  SdlGamecontrollerdbSourceHash* =
    "5156e1b381397ae7d06644d28967668fa9efa17fa3764a0d78d9761a6006c61d"
  ## Where the database lands under the install root.
  SdlGamecontrollerdbInstallPath* = "usr/share/gamecontrollerdb.txt"
  ## The fetch leaves the file at `src/source`. This writes the Makefile
  ## that installs it: `all` has nothing to build.
  SdlGamecontrollerdbMakefile* =
    "printf '%b\\n' 'all:' '' 'install:' " &
      "'\\tmkdir -p $(DESTDIR)/usr/share' " &
      "'\\tcp source $(DESTDIR)/" & SdlGamecontrollerdbInstallPath & "' " &
      "> src/Makefile"

package sdlGamecontrollerdbSource:
  versions:
    "2026-12-03":
      sourceRevision = SdlGamecontrollerdbCommit
      sourceUrl = SdlGamecontrollerdbSourceUrl
      sourceRepository = SdlGamecontrollerdbSourceRepository

  fetch:
    url: SdlGamecontrollerdbSourceUrl
    sha256: SdlGamecontrollerdbSourceHash
    dataFile: true

  nativeBuildDeps:
    ## Runs the two-line install rule; nothing is compiled.
    "make"

  buildDeps:
    discard

  config:
    discard

  files gamecontrollerdb:
    ## `usr/share/gamecontrollerdb.txt`.
    discard

  build:
    setCurrentOwningPackageOverride("sdlGamecontrollerdbSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @[],
        skipConfigure = true,
        srcPatches = @[SdlGamecontrollerdbMakefile])
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
