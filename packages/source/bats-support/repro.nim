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
## (`docker/install_libs.sh`), and `/usr/lib/bats` is the default
## `BATS_LIB_PATH` of bats-core's `bats`, so an installed system finds the
## library with no configuration. A consumer using the install tree in place
## sets `BATS_LIB_PATH` to its `usr/lib/bats`. Nixpkgs
## (`pkgs/by-name/ba/bats/libraries.nix`) installs the same two entries under
## `share/bats/` and points `BATS_LIB_PATH` there with the wrapper
## `bats.withLibraries` builds; the default search path makes that wrapper
## unnecessary here. Nixpkgs exposes no options for this library and Spack
## has no package for it, so this recipe declares none.
##
## ## What the version and digest pin
##
## 0.3.0, the latest release (tag `v0.3.0`, commit
## `24a72e14349690bcbf7c151b9d2d1cdd32d36eb1`). Upstream publishes tags but no
## release archives and no checksums, so the fetch is the git-archive form: a
## shallow clone of the tag and `git archive --format=tar HEAD`. The SHA-256
## below was computed over that archive, made from a clone downloaded for this
## recipe; git 2.53.0 and git 2.43.0 write the same bytes, and the tag carries
## no `export-subst` or `export-ignore` attribute that could vary them.
##
## Built in the cloud sandbox (V2) with `repro build --tool-provisioning=path`,
## from a fetch cache seeded with the archive above: this engine's
## custom-shell fetch downloads a `gitUrl:` source with curl rather than
## cloning it. A `.bats` file then loaded it with
## `bats_load_library bats-support`.

import repro_project_dsl

const
  BatsSupportVersion* = "0.3.0"
  BatsSupportTag* = "v" & BatsSupportVersion
  BatsSupportRepository* = "https://github.com/bats-core/bats-support"
  BatsSupportGitUrl* = BatsSupportRepository & ".git"
  BatsSupportCommit* = "24a72e14349690bcbf7c151b9d2d1cdd32d36eb1"
    ## The commit the tag names. Recorded for review; the fetch pins the tag,
    ## and the digest below pins what the tag must still resolve to.
  BatsSupportArchiveSha256* =
    "a2a5c0f6ef6407ba620025181e557b5cc26af21f992004f907dda1259ae3e8aa"
  BatsSupportInstallDir* = "usr/lib/bats/bats-support"
    ## Relative to the install root: `bats_load_library bats-support` finds
    ## `<BATS_LIB_PATH entry>/bats-support/load.bash`.
  BatsSupportNativeBuildDeps* = [
    "sh",
    "coreutils",
  ]

package batsSupportSource:
  versions:
    "0.3.0":
      sourceRevision = BatsSupportTag
      sourceUrl = BatsSupportGitUrl
      sourceRepository = BatsSupportRepository

  fetch:
    gitUrl: BatsSupportGitUrl
    gitRevision: BatsSupportTag
    sha256: BatsSupportArchiveSha256
    # `git archive` writes no top-level directory, so nothing is stripped.
    extractStrip: 0

  nativeBuildDeps:
    "sh"
    ## mkdir, cp and ln.
    "coreutils"

  config:
    discard

  files batsSupportLibrary:
    ## `load.bash` and `src/*.bash` under `usr/lib/bats/bats-support/`.
    build:
      shell "mkdir -p \"$out/" & BatsSupportInstallDir &
        "\" && cp -R load.bash src \"$out/" & BatsSupportInstallDir & "/\""
      # The custom-shell convention stages one regular file per member from
      # `$out/share/<member>`; the install tree itself is `$out/usr`.
      shell "mkdir -p \"$out/share\" && ln -sf \"../" & BatsSupportInstallDir &
        "/load.bash\" \"$out/share/batsSupportLibrary\""

  runtimeDeps:
    discard
