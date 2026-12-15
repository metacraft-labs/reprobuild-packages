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
## `_shunit_mktempDir`, behind `mktemp` and guarded by `-x /usr/bin/od`. This
## recipe keeps upstream's `PATH` lookups and declares what a suite runs: a
## POSIX `sh`, grep, sed and the coreutils commands, each under the catalog's
## identity for it, as the catalog's `coreutils` identity declares no
## realization.
##
## The install step makes three line edits to upstream's file and fails unless
## each applies exactly once. `egrep` becomes `grep -E`, and the `| xargs`
## that joins the test names becomes `| cat`, as the names are only word-split
## after; neither `egrep` nor `xargs` has a catalog identity, and without
## `xargs` upstream's file ran no tests and exited 0. After `SHUNIT_CMD_EXPR`
## is set, a line stops the script (`shunit2:FATAL`, status 2) when `expr` is
## not on `PATH`: every count is an `expr`, and with `egrep` and `xargs`
## present but no `expr`, upstream's file printed OK and exited 2. `expr` is
## the one command a suite needs that has no catalog identity yet, and is
## found on `PATH`; `tput`, for colour detection, is used when present. The
## check looks for `expr` itself rather than `SHUNIT_CMD_EXPR`, as upstream's
## counts run `expr` by name. With `PATH` holding the declared commands plus
## `expr`, which has no catalog identity yet, a three-test suite ran 3 tests
## and a suite with a failing test exited 1; with `expr` removed, the suite
## stopped with status 2.
##
## Nixpkgs exposes no options and Spack has no package, so this recipe
## declares none.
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
##
## Built on Linux x86_64 on 2026-12-15 with `repro build
## --tool-provisioning=nix`, from a recipe directory with no `.repro`, so the
## build fetched the archive itself. The installed file holds the three edits.
## Under `env -i`, with `PATH` holding the declared run-time commands plus
## `expr`, which has no catalog identity yet, a three-test suite ran 3 tests
## and a suite with a failing assertion exited 1; with `PATH` holding the
## declared commands alone, both stopped with `shunit2:FATAL` and status 2.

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
  Shunit2EgrepLine* =
    "  egrep \"${_shunit_regex_}\" \"${_shunit_script_}\" "
    ## How upstream's line listing the test functions starts; it goes on
    ## with a `\` continuation.
  Shunit2GrepLine* =
    "  grep -E \"${_shunit_regex_}\" \"${_shunit_script_}\" "
  Shunit2XargsLine* = "  |xargs"
    ## Joins the test names on one line; they are only word-split after.
  Shunit2CatLine* = "  |cat"
  Shunit2ExprLine* = "SHUNIT_CMD_EXPR=${SHUNIT_CMD_EXPR:-${__SHUNIT_CMD_EXPR}}"
  Shunit2ExprCheckLine* = Shunit2ExprLine &
    "; command -v expr >/dev/null 2>&1 || " &
    "_shunit_fatal \"expr is required and was not found on PATH\""
    ## `_shunit_fatal` prints the message and exits with status 2.
  Shunit2InstallCommand* =
    "mkdir -p \"$out/usr/bin\" && awk -v e_old='" & Shunit2EgrepLine &
    "' -v e_new='" & Shunit2GrepLine & "' -v x_old='" & Shunit2XargsLine &
    "' -v x_new='" & Shunit2CatLine & "' -v c_old='" & Shunit2ExprLine &
    "' -v c_new='" & Shunit2ExprCheckLine & "' " &
    "'index($0, e_old) == 1 { print e_new substr($0, length(e_old) + 1); " &
    "e++; next } $0 == x_old { print x_new; x++; next } " &
    "$0 == c_old { print c_new; c++; next } { print } " &
    "END { exit !(e == 1 && x == 1 && c == 1) }' shunit2 > " &
    "\"$out/usr/bin/shunit2\" && chmod 0755 \"$out/usr/bin/shunit2\" " &
    "|| exit 1"
    ## Installs upstream's file with the three line edits, and fails unless
    ## each applies exactly once. Like every multi-command step here, it
    ## ends with `|| exit 1`, as the engine's `set -e` wrapper does not stop
    ## at a failure before the last command of an `&&` list.
  Shunit2NativeBuildDeps* = [
    "sh",
    "mkdir",
    "awk",
    "chmod",
    "ln",
  ]
  Shunit2RuntimeDeps* = [
    "sh",
    "cat",
    "chmod",
    "cut",
    "grep",
    "mkdir",
    "mktemp",
    "rm",
    "sed",
    "uname",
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
    "mkdir"
    ## The install step rewrites three lines with awk.
    "awk"
    "chmod"
    "ln"

  config:
    discard

  executable shunit2:
    build:
      shell Shunit2InstallCommand
      # The custom-shell convention stages `$out/bin/<member>`; the install
      # tree itself is `$out/usr`.
      shell "mkdir -p \"$out/bin\" && " &
        "ln -sf ../usr/bin/shunit2 \"$out/bin/shunit2\" || exit 1"

  runtimeDeps:
    ## What a suite runs, each coreutils command under the catalog's
    ## identity for it; `expr` has no identity yet and is found on `PATH`.
    "sh"
    "cat"
    "chmod"
    "cut"
    "grep"
    "mkdir"
    "mktemp"
    "rm"
    "sed"
    "uname"
