## `bats-assert` from its upstream tagged source.
##
## The assertion library for Bats: `assert_success`, `assert_failure`,
## `assert_output`, `assert_line`, `assert_equal`, `assert_regex` and the
## `refute_*` counterparts. Shell source only, `load.bash` and `src/*.bash`,
## loaded with `bats_load_library bats-assert` after `bats-support`, whose
## output and failure functions it calls.
##
## ## Where it installs
##
## Under `usr/lib/bats/bats-assert/`, beside `bats-support`, for the reasons
## that recipe gives: it is the layout of bats-core's own Docker image, and
## the catalog's `bats` searches `usr/lib/bats` of its own tree when
## `BATS_LIB_PATH` is not set. A consumer whose `bats` is in another tree
## sets `BATS_LIB_PATH` to this tree's `usr/lib/bats`. Nixpkgs
## (`pkgs/by-name/ba/bats/libraries.nix`) installs the same `load.bash` and
## `src/` under `share/bats/`. Nixpkgs exposes no options for it and Spack has
## no package for it, so this recipe declares none.
##
## ## Runtime dependencies
##
## None declared, as in Nixpkgs, which leaves the selection to
## `bats.withLibraries`. Upstream's `package.json` names `bats` (`0.4 || ^1`)
## and `bats-support` (`^0.3`) as peer dependencies: packages the consumer
## installs beside this one, which `BatsAssertPeerPackages` records in this
## catalog's names. Declared as runtime dependencies they would be resolved
## as commands on `PATH`, and neither package publishes a command by its
## own name: `bats-core`'s command is `bats`, and `bats-support` has none.
##
## ## What the version and digest pin
##
## 2.2.4, the latest release (tag `v2.2.4`, commit
## `f1e9280eaae8f86cbe278a687e6ba755bc802c1a`). Upstream publishes tags but no
## release archives and no checksums, so the fetch is GitHub's archive of the
## tag,
## `https://github.com/bats-core/bats-assert/archive/refs/tags/v2.2.4.tar.gz`,
## with its one top-level directory stripped. The SHA-256 below was computed
## over that archive, downloaded twice on 2026-12-14 with the same digest both
## times. The tag and commit named here are documentation: what the recipe
## pins is the tag's archive by that digest, so an archive whose bytes change,
## for a moved tag or otherwise, fails the fetch.
##
## Built on Linux x86_64 on 2026-12-15 with `repro build
## --tool-provisioning=nix`, from a recipe directory with no `.repro`, so the
## build fetched the archive itself. The `bats` of one prefix holding it,
## bats-core and bats-support loaded it with `bats_load_library bats-assert`
## under `env -i`, with no `BATS_LIB_PATH` set; its assertions passed a suite,
## and a failing `assert_output` printed its report.

import repro_project_dsl

const
  BatsAssertVersion* = "2.2.4"
  BatsAssertTag* = "v" & BatsAssertVersion
  BatsAssertRepository* = "https://github.com/bats-core/bats-assert"
  BatsAssertArchiveUrl* =
    BatsAssertRepository & "/archive/refs/tags/" & BatsAssertTag & ".tar.gz"
    ## GitHub's archive of the tag, holding one top-level directory.
  BatsAssertCommit* = "f1e9280eaae8f86cbe278a687e6ba755bc802c1a"
    ## The commit the tag names, recorded as documentation only: the fetch
    ## names the tag, and the SHA-256 below is what is pinned.
  BatsAssertArchiveSha256* =
    "e305df20c4c36cba4570e10f1cd824efb1ae71d88b5ef474550781ebee04192f"
  BatsAssertInstallDir* = "usr/lib/bats/bats-assert"
  BatsAssertNativeBuildDeps* = [
    "sh",
    "mkdir",
    "cp",
    "ln",
  ]
  BatsAssertPeerPackages* = [
    "bats-core >=1 <2",
    "bats-support >=0.3 <0.4",
  ]
    ## Upstream's peer dependencies, which a consumer selects beside this
    ## package; not runtime dependencies (see above).

package batsAssertSource:
  versions:
    "2.2.4":
      sourceRevision = BatsAssertTag
      sourceUrl = BatsAssertArchiveUrl
      sourceRepository = BatsAssertRepository

  fetch:
    url: BatsAssertArchiveUrl
    sha256: BatsAssertArchiveSha256
    # The archive's one top-level directory.
    extractStrip: 1

  nativeBuildDeps:
    "sh"
    "mkdir"
    "cp"
    "ln"

  config:
    discard

  files batsAssertLibrary:
    ## `load.bash` and `src/*.bash` under `usr/lib/bats/bats-assert/`.
    build:
      shell "mkdir -p \"$out/" & BatsAssertInstallDir &
        "\" && cp -R load.bash src \"$out/" & BatsAssertInstallDir &
        "/\" || exit 1"
      # The standard provider's custom-shell convention stages one regular
      # file per member from `$out/share/<member>`; the install tree itself
      # is `$out/usr`. That staged `load.bash`, alone, is not a usable
      # library (it sources `src/` beside it), and nothing uses it: `bats`
      # loads the library from an install tree. A build through the recipe's
      # own provider stages nothing.
      shell "mkdir -p \"$out/share\" && ln -sf \"../" & BatsAssertInstallDir &
        "/load.bash\" \"$out/share/batsAssertLibrary\" || exit 1"

  runtimeDeps:
    discard
