## `shunit2` from its upstream tagged source.
##
## shUnit2, the xUnit-style unit test framework for Bourne-shell scripts. It
## is one file, `shunit2`, which a test script sources last (`. shunit2`)
## after defining its `test*` functions. Upstream has no build or install
## step; the file is installed on `PATH`, where `.` finds it.
##
## ## How it is installed
##
## As Nixpkgs installs it (`pkgs/by-name/sh/shunit2/package.nix`): the file
## alone, executable, at `usr/bin/shunit2`. `lib/`, `examples/` and the
## `*_test.sh` files are upstream's own tests and are not installed. Nixpkgs
## also rewrites every command lookup to an absolute store path with resholve,
## and with it the hard-coded `/usr/bin/od`; that `od` is only a fallback of
## `_shunit_mktempDir`, behind `mktemp` and guarded by `-x /usr/bin/od`, so
## this recipe keeps upstream's file unmodified and declares what it runs:
## a POSIX `sh`, coreutils (`mktemp`, `expr`, `cut`, `date`, `mkdir`, `rm`),
## grep, sed and find. `tput`, for colour detection, is found on `PATH` when
## present. Nixpkgs exposes no options and Spack has no package, so this
## recipe declares none.
##
## ## What the version and digest pin
##
## 2.1.8, the latest release (tag `v2.1.8`, commit
## `080159b303537888c5d41910b4d47a5002638e30`). Upstream publishes tags but no
## release archives and no checksums, so the fetch is the git-archive form: a
## shallow clone of the tag and `git archive --format=tar HEAD`. The SHA-256
## below was computed over that archive, made from a clone downloaded for this
## recipe; git 2.53.0 and git 2.43.0 write the same bytes, and the tag carries
## no `export-subst` or `export-ignore` attribute.
##
## Built in the cloud sandbox (V2) with `repro build --tool-provisioning=path`,
## from a fetch cache seeded with the archive above: this engine's
## custom-shell fetch downloads a `gitUrl:` source with curl rather than
## cloning it. The installed `shunit2` ran a two-test suite
## under sh and bash and failed a suite with a failing assertion.

import repro_project_dsl

const
  Shunit2Version* = "2.1.8"
  Shunit2Tag* = "v" & Shunit2Version
  Shunit2Repository* = "https://github.com/kward/shunit2"
  Shunit2GitUrl* = Shunit2Repository & ".git"
  Shunit2Commit* = "080159b303537888c5d41910b4d47a5002638e30"
    ## The commit the tag names. Recorded for review; the fetch pins the tag,
    ## and the digest below pins what the tag must still resolve to.
  Shunit2ArchiveSha256* =
    "ef79bf3342650f446b52576d49b99e1fc53cacb051057c703a5b53060d298dde"
  Shunit2NativeBuildDeps* = [
    "sh",
    "coreutils",
  ]
  Shunit2RuntimeDeps* = [
    "sh",
    "coreutils",
    "grep",
    "sed",
    "find",
  ]

package shunit2Source:
  versions:
    "2.1.8":
      sourceRevision = Shunit2Tag
      sourceUrl = Shunit2GitUrl
      sourceRepository = Shunit2Repository

  fetch:
    gitUrl: Shunit2GitUrl
    gitRevision: Shunit2Tag
    sha256: Shunit2ArchiveSha256
    # `git archive` writes no top-level directory, so nothing is stripped.
    extractStrip: 0

  nativeBuildDeps:
    "sh"
    ## mkdir, cp, chmod and ln.
    "coreutils"

  config:
    discard

  executable shunit2:
    build:
      shell "mkdir -p \"$out/usr/bin\" && cp shunit2 \"$out/usr/bin/shunit2\" && " &
        "chmod 0755 \"$out/usr/bin/shunit2\""
      # The custom-shell convention stages `$out/bin/<member>`; the install
      # tree itself is `$out/usr`.
      shell "mkdir -p \"$out/bin\" && ln -sf ../usr/bin/shunit2 \"$out/bin/shunit2\""

  runtimeDeps:
    "sh"
    "coreutils"
    "grep"
    "sed"
    "find"
