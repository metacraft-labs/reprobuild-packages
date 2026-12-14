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
## release archives and no checksums, so the fetch is GitHub's archive of the
## tag, `https://github.com/kward/shunit2/archive/refs/tags/v2.1.8.tar.gz`,
## with its one top-level directory stripped. The SHA-256 below was computed
## over that archive, downloaded twice on 2026-12-14 with the same digest both
## times. The tag and commit named here are documentation: what the recipe
## pins is the tag's archive by that digest, so an archive whose bytes change,
## for a moved tag or otherwise, fails the fetch.

import repro_project_dsl

const
  Shunit2Version* = "2.1.8"
  Shunit2Tag* = "v" & Shunit2Version
  Shunit2Repository* = "https://github.com/kward/shunit2"
  Shunit2ArchiveUrl* =
    Shunit2Repository & "/archive/refs/tags/" & Shunit2Tag & ".tar.gz"
    ## GitHub's archive of the tag, holding one top-level directory.
  Shunit2Commit* = "080159b303537888c5d41910b4d47a5002638e30"
    ## The commit the tag names, recorded as documentation only: the fetch
    ## names the tag, and the SHA-256 below is what is pinned.
  Shunit2ArchiveSha256* =
    "b2fed28ba7282e4878640395284e43f08a029a6c27632df73267c8043c71b60c"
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
      sourceUrl = Shunit2ArchiveUrl
      sourceRepository = Shunit2Repository

  fetch:
    url: Shunit2ArchiveUrl
    sha256: Shunit2ArchiveSha256
    # The archive's one top-level directory.
    extractStrip: 1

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
