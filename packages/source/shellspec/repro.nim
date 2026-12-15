## `shellspec` from its upstream tagged source.
##
## ShellSpec, the BDD unit testing framework for POSIX shells: `Describe` and
## `It` specs under `spec/`, run by `shellspec` against sh, bash, dash, ksh,
## zsh or busybox ash. It is shell source only, with no compile step.
##
## ## How it is installed
##
## With upstream's Makefile, as Nixpkgs does
## (`pkgs/by-name/sh/shellspec/package.nix`, `makeFlags = [ "PREFIX=$out" ]`
## and the default `make install`): `make install PREFIX=$out/usr`. The
## target installs `stub/shellspec` as `bin/shellspec`, a two-line launcher
## that runs `../lib/shellspec/shellspec` relative to itself, and copies
## `shellspec`, `lib/` and `libexec/` under `lib/shellspec/`. `PREFIX` is the
## Makefile's one knob, and `LIBDIR` must stay `$(PREFIX)/lib` for the
## launcher's relative path to hold, so this recipe exposes no option; Spack
## has no package. Nixpkgs' `passthru.tests` run upstream's spec suite under
## several shells; its main build runs none, and neither does this recipe.
##
## Upstream's stub is run by its real path: run through a symbolic link from
## another directory, it looks for `../lib/shellspec` beside the link.
## `$out/bin/shellspec` is therefore a launcher that resolves its own path and
## runs `usr/bin/shellspec` of its own tree by that tree's real path, as
## `packages/source/usr_tree_launcher.nim` describes; the copy of it that the
## standard provider's custom-shell convention stages (a `repro build` through
## the recipe's own provider stages none) runs the install mirror's
## `usr/bin/shellspec` the same way.
##
## At run time it needs a POSIX `sh`; `bash`, both for `--shell bash` and for
## a default run wherever `/bin/sh` is bash, as upstream's `shellspec-time.sh`
## runs `time -p` under bash's POSIX mode, where `time` is not the keyword and
## is looked up on `PATH` (exit 127 with neither `bash` nor `time` there); and
## `cat`, `chmod`, `date`, `env`, `find`, `ls`, `mkdir`, `mv`, `od`, `rm`,
## `sleep` and `sort`, declared one by one as the catalog's `coreutils`
## identity declares no realization, and, for the launcher, `readlink`. With
## `PATH` holding exactly those commands, a spec file passed under `--shell
## sh` and `--shell bash` and with `--jobs 2`, and so did a spec that
## redefines a function in an example and one that uses `Mock` for a command.
## The release also attaches `shellspec-dist.tar.gz`, the same runtime files
## without the Makefile and the launcher; this recipe builds from the tag
## instead, like Nixpkgs.
##
## ## What the version and digest pin
##
## 0.28.1, the latest release (tag `0.28.1`, commit
## `90e48c950239f3b8a9fdfa3e869592872c77b981`, 2021-01-11). Upstream publishes
## no checksums, so the fetch is GitHub's archive of the tag,
## `https://github.com/shellspec/shellspec/archive/refs/tags/0.28.1.tar.gz`,
## with its one top-level directory stripped. The SHA-256 below was computed
## over that archive, downloaded twice on 2026-12-14 with the same digest both
## times. The tag and commit named here are documentation: what the recipe
## pins is the tag's archive by that digest, so an archive whose bytes change,
## for a moved tag or otherwise, fails the fetch.
##
## Built on Linux x86_64 on 2026-12-15 with `repro build
## --tool-provisioning=nix`, from a recipe directory with no `.repro`, so the
## build fetched the archive itself. Under `env -i`, with `HOME` set and a
## `PATH` holding exactly the declared run-time commands, `shellspec
## --version` reported 0.28.1, and a spec directory with a plain example, a
## function redefined in an example and a `Mock` of a command passed under
## `--shell sh`, under `--shell bash` and with `--jobs 2`, run from the
## install mirror's `usr/bin/shellspec`, from `$out/bin/shellspec` and through
## a link to it; a failing spec exited 101.

import repro_project_dsl

import ../usr_tree_launcher

const
  ShellspecVersion* = "0.28.1"
  ShellspecTag* = ShellspecVersion
    ## Upstream's tags carry no `v` prefix.
  ShellspecRepository* = "https://github.com/shellspec/shellspec"
  ShellspecArchiveUrl* =
    ShellspecRepository & "/archive/refs/tags/" & ShellspecTag & ".tar.gz"
    ## GitHub's archive of the tag, holding one top-level directory.
  ShellspecCommit* = "90e48c950239f3b8a9fdfa3e869592872c77b981"
    ## The commit the tag names, recorded as documentation only: the fetch
    ## names the tag, and the SHA-256 below is what is pinned.
  ShellspecArchiveSha256* =
    "400d835466429a5fe6c77a62775a9173729d61dd43e05dfa893e8cf6cb511783"
  ShellspecNativeBuildDeps* = [
    "sh",
    "make",
    "find",
    "install-file",
    "mkdir",
    "rm",
    "chmod",
  ]
  ShellspecRuntimeDeps* = [
    "sh",
    "bash",
    "cat",
    "chmod",
    "date",
    "env",
    "find",
    "ls",
    "mkdir",
    "mv",
    "od",
    "readlink",
    "rm",
    "sleep",
    "sort",
  ]

package shellspecSource:
  versions:
    "0.28.1":
      sourceRevision = ShellspecTag
      sourceUrl = ShellspecArchiveUrl
      sourceRepository = ShellspecRepository

  fetch:
    url: ShellspecArchiveUrl
    sha256: ShellspecArchiveSha256
    # The archive's one top-level directory.
    extractStrip: 1

  nativeBuildDeps:
    "sh"
    "make"
    ## The install target walks `lib` and `libexec` with `find -exec install`.
    "find"
    "install-file"
    ## The launcher step runs mkdir, rm and chmod.
    "mkdir"
    "rm"
    "chmod"

  config:
    discard

  executable shellspec:
    build:
      shell "make install PREFIX=\"$out/usr\""
      # `$out/bin/shellspec`, which the custom-shell convention stages as
      # one file: a launcher that runs `usr/bin/shellspec` of its own tree,
      # or of the install mirror beside its staged copy, by its real path,
      # which upstream's stub needs (`usr_tree_launcher`).
      shell writeUsrTreeLauncher("shellspec")

  runtimeDeps:
    ## What a spec run executes, each coreutils command under the catalog's
    ## identity for it, as the catalog's `coreutils` identity declares no
    ## realization. `bash` runs the specs of `--shell bash`, and a default
    ## run's timing wherever `/bin/sh` is bash; the launcher runs `readlink`.
    "sh"
    "bash"
    "cat"
    "chmod"
    "date"
    "env"
    "find"
    "ls"
    "mkdir"
    "mv"
    "od"
    "readlink"
    "rm"
    "sleep"
    "sort"
