## `bats-core` from its upstream tagged source.
##
## Bats, the Bash Automated Testing System: `bats` runs `.bats` files, Bash
## scripts whose `@test` blocks are TAP test cases. It is shell source only;
## upstream's `install.sh <prefix> [base_libdir]` lays it out as `bin/bats`,
## `libexec/bats-core/*`, `<base_libdir>/bats-core/*.bash` and the two
## prebuilt man pages, and rewrites `BATS_BASE_LIBDIR` in `bin/bats` to the
## chosen base libdir. `bin/bats` finds the rest of the tree from its own
## resolved path, so the install is relocatable.
##
## ## How it is installed
##
## `bash ./install.sh $out/usr lib`, as Spack's `bats` package runs it
## (`bash("./install.sh", prefix)`) and Nixpkgs does (`./install.sh $out`):
## the install tree is `$out/usr`, and `lib` is upstream's default base
## libdir, spelled out. Nixpkgs then rewrites every command lookup to an
## absolute store path with resholve; this recipe keeps upstream's `PATH`
## lookups, as Spack and the distributions do, and declares what the scripts
## always run as runtime dependencies: Bash 3.2 or later (checked by `bats`
## itself), grep, find and the coreutils commands, each under the catalog's
## identity for it, as the catalog's `coreutils` identity declares no
## realization. A suite using bats-support and bats-assert ran with `PATH`
## holding only `bash`, `basename`, `cat`, `cut`, `dirname`, `env`, `grep`,
## `ln`, `mkdir`, `mktemp`, `nl`, `readlink`, `rm`, `sort`, `touch` and
## `uniq`; `nl` and `uniq` have no catalog identity yet and are found on
## `PATH`, and `find` runs when bats reads its saved run logs. The tools only
## some features run are found on `PATH` when used, as upstream documents: GNU
## parallel for `--jobs`, `flock` or `shlock` for its semaphores, `tput` for
## the terminal width, `hostname` for the JUnit formatter and `ps`/`pkill` for
## timeouts.
##
## `$out/bin/bats` is a launcher that runs `usr/bin/bats` of its own tree, as
## `packages/source/usr_tree_launcher.nim` describes, so the copy of it that
## the standard provider's custom-shell convention stages (a `repro build`
## through the recipe's own provider stages none) runs the install mirror's
## `usr/bin/bats`; it resolves its own path with `readlink`, a runtime
## dependency.
##
## Nixpkgs' only override argument, `doInstallCheck` (default on), gates the
## upstream test suite in `passthru.tests`, not the build, and Spack declares
## no variants, so this recipe declares no options.
##
## ## Where `bats` finds its libraries
##
## Upstream's `libexec/bats-core/bats` sets the default `BATS_LIB_PATH`, the
## search path of `bats_load_library`, to `/usr/lib/bats`: the install
## tree's own directory only when the tree is installed at `/`, and the
## host's anywhere else. This recipe replaces that one line, as Nixpkgs'
## `bats.withLibraries` sets the path with a wrapper: the default becomes
## `usr/lib/bats` of the tree `bats` runs from, which `libexec/bats-core/bats`
## finds from its own resolved path, and it exits with status 127 when that
## tree is not at an absolute path free of `:` and of control characters
## such as a newline. A `BATS_LIB_PATH` that is set
## still replaces the default, and `bats_load_library` still looks beside the
## test file first, as upstream does.
##
## The helper libraries `bats-support` and `bats-assert` install into
## `usr/lib/bats`, so a tree that holds them beside `bats`, such as a system
## root or one prefix they are installed into together, finds them with no
## configuration. A consumer whose libraries are in another tree sets
## `BATS_LIB_PATH` to that tree's `usr/lib/bats`.
##
## ## What the version and digest pin
##
## 1.14.0, the latest release (tag `v1.14.0`, commit
## `eb7f42f8d608ac693d7a4b67474f6714ea68cfc5`, 2026-07-21). Upstream publishes
## tags but no release archives and no checksums, so the fetch is GitHub's
## archive of the tag,
## `https://github.com/bats-core/bats-core/archive/refs/tags/v1.14.0.tar.gz`,
## with its one top-level directory stripped. The SHA-256 below was computed
## over that archive, downloaded twice on 2026-12-14 with the same digest both
## times. The tag and commit named here are documentation: what the recipe
## pins is the tag's archive by that digest, so an archive whose bytes change,
## for a moved tag or otherwise, fails the fetch.
##
## Built on Linux x86_64 on 2026-12-15 with `repro build
## --tool-provisioning=nix`, from a recipe directory with no `.repro`, so the
## build fetched the archive itself. Each run below had `env -i` and a `PATH`
## holding the declared run-time commands plus `nl` and `uniq`, which have no
## catalog identity yet. `bats --version` reported 1.14.0, and a `.bats` file
## ran from the install mirror's `usr/bin/bats` and from `$out/bin/bats`, each
## with `BATS_LIB_PATH` defaulting to the `usr/lib/bats` of the tree it ran
## from. In one prefix holding bats-core's tree and the two libraries as their
## recipes lay them out, a suite using both passed with no `BATS_LIB_PATH`
## set, and a failing `assert_output` printed its report and exited 1. Without
## `nl` and `uniq` the same suite ran no tests and exited 1 (`Executed 0
## instead of expected 3 tests`). An earlier build that day, before the
## run-time list was narrowed, also ran a copy of `$out/bin/bats` beside a
## copy of the mirror, and a link to it, the same way; from bats-core's own
## tree alone, `bats_load_library bats-support` failed.

import repro_project_dsl

import ../usr_tree_launcher

const
  BatsCoreVersion* = "1.14.0"
  BatsCoreTag* = "v" & BatsCoreVersion
  BatsCoreRepository* = "https://github.com/bats-core/bats-core"
  BatsCoreArchiveUrl* =
    BatsCoreRepository & "/archive/refs/tags/" & BatsCoreTag & ".tar.gz"
    ## GitHub's archive of the tag, holding one top-level directory.
  BatsCoreCommit* = "eb7f42f8d608ac693d7a4b67474f6714ea68cfc5"
    ## The commit the tag names, recorded as documentation only: the fetch
    ## names the tag, and the SHA-256 below is what is pinned.
  BatsCoreArchiveSha256* =
    "bb537b70b15b732f6d8827dd6578e3d8ce166636ce1f18ea9a074184fcce9177"
  BatsCoreBaseLibdir* = "lib"
    ## `install.sh`'s second argument, upstream's default.
  BatsCoreUpstreamLibPathLine* =
    "export BATS_LIB_PATH=${BATS_LIB_PATH-/usr/lib/bats}"
    ## The line of `libexec/bats-core/bats` that sets the default library
    ## search path, an absolute path outside the install tree.
  BatsCoreLibPathLine* =
    "case $BATS_LIBEXEC in *:*|*[[:cntrl:]]*) exit 127 ;; " &
    "/?*/libexec/bats-core) ;; " &
    "*) exit 127 ;; esac; export BATS_LIB_PATH=" &
    "${BATS_LIB_PATH-${BATS_LIBEXEC%/libexec/bats-core}/lib/bats}"
    ## What replaces it: `usr/lib/bats` of the tree this `bats` runs from.
    ## `BATS_LIBEXEC` is the directory `libexec/bats-core/bats` resolved
    ## itself to, through any symbolic links; a tree that is not at an
    ## absolute path of its own, free of `:` and of control characters such
    ## as a newline, exits with status 127.
  BatsCoreLibexec = "$out/usr/libexec/bats-core/bats"
    ## The installed `libexec/bats-core/bats`.
  BatsCoreLibPathCommand* =
    "awk -v old='" & BatsCoreUpstreamLibPathLine & "' -v new='" &
    BatsCoreLibPathLine & "' " &
    "'$0 == old { print new; n++; next } { print } " &
    "END { exit n != 1 }' \"" & BatsCoreLibexec & "\" > \"" &
    BatsCoreLibexec & ".patched\" && chmod 0755 \"" & BatsCoreLibexec &
    ".patched\" && mv -f \"" & BatsCoreLibexec & ".patched\" \"" &
    BatsCoreLibexec & "\" || exit 1"
    ## The library-path step: replaces upstream's line by
    ## `BatsCoreLibPathLine`, and fails, leaving the file as it was, unless
    ## the line occurs exactly once. Neither line holds a single quote or a
    ## backslash. It ends with `|| exit 1`: the engine runs a step as
    ## `set -e; <step>; touch <stamp>`, where a failure before the last
    ## command of an `&&` list would not stop it.

package batsCoreSource:
  versions:
    "1.14.0":
      sourceRevision = BatsCoreTag
      sourceUrl = BatsCoreArchiveUrl
      sourceRepository = BatsCoreRepository

  fetch:
    url: BatsCoreArchiveUrl
    sha256: BatsCoreArchiveSha256
    # The archive's one top-level directory.
    extractStrip: 1

  nativeBuildDeps:
    ## `install.sh` is a Bash script, and runs coreutils' `install`.
    "bash"
    "install-file"
    ## The launcher step runs mkdir, rm and chmod.
    "mkdir"
    "rm"
    "chmod"
    ## The library-path step replaces one line with `awk`, then runs chmod
    ## and mv.
    "mv"
    "awk"

  config:
    discard

  executable bats:
    build:
      shell "bash ./install.sh \"$out/usr\" " & BatsCoreBaseLibdir
      # The default library path: the one upstream line, replaced by a line
      # that names the tree's own `usr/lib/bats`; the action fails unless
      # the upstream line occurs exactly once.
      shell BatsCoreLibPathCommand
      # `$out/bin/bats`, which the custom-shell convention stages as one
      # file: a launcher that runs `usr/bin/bats` of its own tree, or of the
      # install mirror beside its staged copy (`usr_tree_launcher`).
      shell writeUsrTreeLauncher("bats")

  runtimeDeps:
    "bash >=3.2"
    ## The coreutils commands the scripts run, one by one: the catalog's
    ## `coreutils` identity declares no realization. `nl` and `uniq` have no
    ## identity yet and are found on `PATH`.
    "basename"
    "cat"
    "cut"
    "dirname"
    "env"
    "find"
    "grep"
    "ln"
    "mkdir"
    "mktemp"
    ## `bats` and the `$out/bin/bats` launcher resolve their own paths.
    "readlink"
    "rm"
    "sort"
    "touch"
