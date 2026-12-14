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
## that recipe gives: it is the layout of bats-core's own Docker image and the
## default `BATS_LIB_PATH` of `bats`. Nixpkgs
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
## release archives and no checksums, so the fetch is the git-archive form: a
## shallow clone of the tag and `git archive --format=tar HEAD`. The SHA-256
## below was computed over that archive, made from a clone downloaded for this
## recipe; git 2.53.0 and git 2.43.0 write the same bytes, and the tag carries
## no `export-subst` or `export-ignore` attribute.
##
## Built in the cloud sandbox (V2) with `repro build --tool-provisioning=path`,
## from a fetch cache seeded with the archive above: this engine's
## custom-shell fetch downloads a `gitUrl:` source with curl rather than
## cloning it. A `.bats` file then loaded it with
## `bats_load_library bats-assert`, and a failing assertion printed its report.

import repro_project_dsl

const
  BatsAssertVersion* = "2.2.4"
  BatsAssertTag* = "v" & BatsAssertVersion
  BatsAssertRepository* = "https://github.com/bats-core/bats-assert"
  BatsAssertGitUrl* = BatsAssertRepository & ".git"
  BatsAssertCommit* = "f1e9280eaae8f86cbe278a687e6ba755bc802c1a"
    ## The commit the tag names. Recorded for review; the fetch pins the tag,
    ## and the digest below pins what the tag must still resolve to.
  BatsAssertArchiveSha256* =
    "84b17dfab8a775590fa220c533952c57a1bca8f91df7b59ae94b1dec1e6e8343"
  BatsAssertInstallDir* = "usr/lib/bats/bats-assert"
  BatsAssertNativeBuildDeps* = [
    "sh",
    "coreutils",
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
      sourceUrl = BatsAssertGitUrl
      sourceRepository = BatsAssertRepository

  fetch:
    gitUrl: BatsAssertGitUrl
    gitRevision: BatsAssertTag
    sha256: BatsAssertArchiveSha256
    # `git archive` writes no top-level directory, so nothing is stripped.
    extractStrip: 0

  nativeBuildDeps:
    "sh"
    ## mkdir, cp and ln.
    "coreutils"

  config:
    discard

  files batsAssertLibrary:
    ## `load.bash` and `src/*.bash` under `usr/lib/bats/bats-assert/`.
    build:
      shell "mkdir -p \"$out/" & BatsAssertInstallDir &
        "\" && cp -R load.bash src \"$out/" & BatsAssertInstallDir & "/\""
      # The custom-shell convention stages one regular file per member from
      # `$out/share/<member>`; the install tree itself is `$out/usr`.
      shell "mkdir -p \"$out/share\" && ln -sf \"../" & BatsAssertInstallDir &
        "/load.bash\" \"$out/share/batsAssertLibrary\""

  runtimeDeps:
    discard
