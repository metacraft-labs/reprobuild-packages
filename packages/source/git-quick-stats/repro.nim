## git-quick-stats from source: upstream's `make install` of its one bash
## script and its man page.
##
## Version 2.11.0 (tag `2.11.0`, commit 0f9481a5). Upstream publishes no
## checksum and no archive other than GitHub's tag archive. The SHA-256
## below is of that archive, rebuilt here from the tag with `git archive
## --prefix=git-quick-stats-2.11.0/ 2.11.0 | gzip -n` (2026-12-10); Homebrew
## pins the same digest for the URL, and the tar inside Debian's
## `git-quick-stats_2.11.0.orig.tar.xz` (2.11.0-1, recompressed with xz) is
## byte for byte the rebuilt one. No mirror carries the `.tar.gz` itself, and
## the GitHub archive URL did not answer from the sandbox that wrote this
## recipe.
##
## Build status: built in the cloud sandbox (V2). The archive above was
## placed in the fetch cache first, so that build checked its digest but
## did not download it.
##
## ## The install
##
## Nothing is compiled; a bare `make` only prints usage. `make install`
## copies `git-quick-stats` to `bin/` and its man page to `share/man/man1`.
## The Makefile picks its shell with `SHELL := $(shell which bash)`, so the
## recipe passes the shell on the command line instead and needs no
## `which`: make still evaluates that line, but without `which` it only
## prints a warning there. The install runs on a scratch copy of the source
## inside `$out`, like the git-extras recipe's, and the build checks the
## installed script parses (`bash -n`): the script has no version option,
## and even `--help` needs a git work tree and a terminal, because it calls
## `tput` before parsing arguments.
##
## ## Running it
##
## The script checks at start that awk, basename, cat, column, echo, git,
## grep, head, printf, seq, sort, tput, tr and uniq are on `PATH`, plus GNU
## `date` (or `gdate`), and exits if one is missing. Only bash and git are
## declared: the rest are base tools of any desktop host, and the catalog's
## util-linux recipe does not build `column` yet. nixpkgs instead wraps the
## script with coreutils, gawk, git, gnugrep, ncurses and util-linux
## appended to `PATH`.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/gi/git-quick-stats/package.nix` (2.11.0,
## `installFlags = PREFIX=$out`, the `PATH` wrapper above, no patches, no
## override arguments). Spack does not package it.

import repro_project_dsl

const
  GitQuickStatsVersion* = "2.11.0"
  GitQuickStatsSourceUrl* =
    "https://github.com/git-quick-stats/git-quick-stats/archive/refs/tags/" &
      GitQuickStatsVersion & ".tar.gz"
  GitQuickStatsSourceHash* =
    "7f522e604849a1c645d1379bca8e69d14382df3f1a29cb4a7cf1421c514f5562"
  GitQuickStatsSourceRepository* =
    "https://github.com/git-quick-stats/git-quick-stats"
  GitQuickStatsScratch* = "$out/.git-quick-stats-build"
    ## The copy upstream's install runs in; removed when the install is done.
  GitQuickStatsNativeBuildDeps* = [
    "sh",
    "make",
    "bash",
    "mkdir",
    "cp",
    "rm",
  ]
  GitQuickStatsRuntimeDeps* = [
    "bash",
    "git",
  ]

package gitQuickStatsSource:
  versions:
    "2.11.0":
      sourceRevision = GitQuickStatsVersion
      sourceUrl = GitQuickStatsSourceUrl
      sourceRepository = GitQuickStatsSourceRepository

  fetch:
    url: GitQuickStatsSourceUrl
    sha256: GitQuickStatsSourceHash
    # The archive wraps its tree in one `git-quick-stats-2.11.0` directory.
    extractStrip: 1

  nativeBuildDeps:
    ## The from-source-custom driver: the `build:` block below is the build.
    "sh"
    ## `make install` runs `install` and a recursive `$(MAKE) man`.
    "make"
    ## The Makefile's recipes run under bash, and the build checks the
    ## installed script with `bash -n`.
    "bash"
    "mkdir"
    "cp"
    "rm"

  executable `git-quick-stats`:
    build:
      shell "rm -rf " & GitQuickStatsScratch & " $out/bin $out/share && " &
        "mkdir -p " & GitQuickStatsScratch
      shell "cp -a $extracted/. " & GitQuickStatsScratch & "/src/"
      shell "cd " & GitQuickStatsScratch & "/src && " &
        "make SHELL=\"$(command -v bash)\" install PREFIX=$out"
      shell "rm -rf " & GitQuickStatsScratch
      shell "bash -n $out/bin/git-quick-stats && " &
        "test -f $out/share/man/man1/git-quick-stats.1"

  runtimeDeps:
    ## The script starts with `#!/usr/bin/env bash` and reads the
    ## repository through git.
    "bash"
    "git"
