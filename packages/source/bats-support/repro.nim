## `bats-support` from its upstream tagged source.
##
## The supporting library of the Bats helper libraries: failure output
## (`batslib_err`, `batslib_print_kv_*`, `batslib_decorate`), `fail`, and the
## language helpers `bats-assert` calls. It is shell source only: `load.bash`
## and `src/*.bash`, loaded into a test with `bats_load_library bats-support`.
##
## ## Where it installs
##
## Under `usr/lib/bats/bats-support/`: `load.bash` and `src/`. That is the
## layout bats-core's own Docker image installs its libraries in
## (`docker/install_libs.sh`). The catalog's `bats` searches `usr/lib/bats`
## of the tree it runs from when `BATS_LIB_PATH` is not set (see
## `packages/source/bats-core`), so a tree that holds this library beside
## `bats`, such as a system root or one prefix both are installed into,
## finds it with no configuration. A consumer whose `bats` is in another
## tree sets `BATS_LIB_PATH` to this tree's `usr/lib/bats`. Nixpkgs
## (`pkgs/by-name/ba/bats/libraries.nix`) installs the same two entries under
## `share/bats/` and points `BATS_LIB_PATH` there with the wrapper
## `bats.withLibraries` builds. Nixpkgs exposes no options for this library
## and Spack has no package for it, so this recipe declares none.
##
## ## What the version and digest pin
##
## 0.3.0, the latest release (tag `v0.3.0`, commit
## `24a72e14349690bcbf7c151b9d2d1cdd32d36eb1`). Upstream publishes tags but no
## release archives and no checksums, so the fetch is GitHub's archive of the
## tag,
## `https://github.com/bats-core/bats-support/archive/refs/tags/v0.3.0.tar.gz`,
## with its one top-level directory stripped. The SHA-256 below was computed
## over that archive, downloaded twice on 2026-12-14 with the same digest both
## times. The tag and commit named here are documentation: what the recipe
## pins is the tag's archive by that digest, so an archive whose bytes change,
## for a moved tag or otherwise, fails the fetch.
##
## Built on Linux x86_64 on 2026-12-15 with `repro build
## --tool-provisioning=nix`, from a recipe directory with no `.repro`, so the
## build fetched the archive itself. The `bats` of one prefix holding it,
## bats-core and bats-assert loaded it with `bats_load_library bats-support`
## under `env -i`, with no `BATS_LIB_PATH` set.

import repro_project_dsl

const
  BatsSupportVersion* = "0.3.0"
  BatsSupportTag* = "v" & BatsSupportVersion
  BatsSupportRepository* = "https://github.com/bats-core/bats-support"
  BatsSupportArchiveUrl* =
    BatsSupportRepository & "/archive/refs/tags/" & BatsSupportTag & ".tar.gz"
    ## GitHub's archive of the tag, holding one top-level directory.
  BatsSupportCommit* = "24a72e14349690bcbf7c151b9d2d1cdd32d36eb1"
    ## The commit the tag names, recorded as documentation only: the fetch
    ## names the tag, and the SHA-256 below is what is pinned.
  BatsSupportArchiveSha256* =
    "7815237aafeb42ddcc1b8c698fc5808026d33317d8701d5ec2396e9634e2918f"
  BatsSupportInstallDir* = "usr/lib/bats/bats-support"
    ## Relative to the install root: `bats_load_library bats-support` finds
    ## `<BATS_LIB_PATH entry>/bats-support/load.bash`.
  BatsSupportNativeBuildDeps* = [
    "sh",
    "mkdir",
    "cp",
    "ln",
  ]

package batsSupportSource:
  versions:
    "0.3.0":
      sourceRevision = BatsSupportTag
      sourceUrl = BatsSupportArchiveUrl
      sourceRepository = BatsSupportRepository

  fetch:
    url: BatsSupportArchiveUrl
    sha256: BatsSupportArchiveSha256
    # The archive's one top-level directory.
    extractStrip: 1

  nativeBuildDeps:
    "sh"
    "mkdir"
    "cp"
    "ln"

  config:
    discard

  files batsSupportLibrary:
    ## `load.bash` and `src/*.bash` under `usr/lib/bats/bats-support/`.
    build:
      shell "mkdir -p \"$out/" & BatsSupportInstallDir &
        "\" && cp -R load.bash src \"$out/" & BatsSupportInstallDir &
        "/\" || exit 1"
      # The standard provider's custom-shell convention stages one regular
      # file per member from `$out/share/<member>`; the install tree itself
      # is `$out/usr`. That staged `load.bash`, alone, is not a usable
      # library (it sources `src/` beside it), and nothing uses it: `bats`
      # loads the library from an install tree. A build through the recipe's
      # own provider stages nothing.
      shell "mkdir -p \"$out/share\" && ln -sf \"../" & BatsSupportInstallDir &
        "/load.bash\" \"$out/share/batsSupportLibrary\" || exit 1"

  runtimeDeps:
    discard
