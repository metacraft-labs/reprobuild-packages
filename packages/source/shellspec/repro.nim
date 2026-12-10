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
## At run time it needs a POSIX `sh` and coreutils (`date`, `ls`, `mkdir`,
## `od`, `rm`, `sleep`, `sort`). The release also attaches
## `shellspec-dist.tar.gz`, the same runtime files without the Makefile and
## the launcher; this recipe builds from the tag instead, like Nixpkgs.
##
## ## What the version and digest pin
##
## 0.28.1, the latest release (tag `0.28.1`, commit
## `90e48c950239f3b8a9fdfa3e869592872c77b981`, 2021-01-11). Upstream publishes
## no checksums, so the fetch is the git-archive form: a shallow clone of the
## tag and `git archive --format=tar HEAD`. The SHA-256 below was computed
## over that archive, made from a clone downloaded for this recipe; git 2.53.0
## and git 2.43.0 write the same bytes, and the tag's `.gitattributes` sets
## line endings and text detection only (`* text=auto eol=lf`,
## `helper/fixture/** -text`), no `export-subst` or `export-ignore`.
##
## Built in the cloud sandbox (V2) with `repro build --tool-provisioning=path`,
## from a fetch cache seeded with the archive above: this engine's
## custom-shell fetch downloads a `gitUrl:` source with curl rather than
## cloning it. The installed `shellspec --version` reported
## 0.28.1, and it ran a spec under sh and bash.

import repro_project_dsl

const
  ShellspecVersion* = "0.28.1"
  ShellspecTag* = ShellspecVersion
    ## Upstream's tags carry no `v` prefix.
  ShellspecRepository* = "https://github.com/shellspec/shellspec"
  ShellspecGitUrl* = ShellspecRepository & ".git"
  ShellspecCommit* = "90e48c950239f3b8a9fdfa3e869592872c77b981"
    ## The commit the tag names. Recorded for review; the fetch pins the tag,
    ## and the digest below pins what the tag must still resolve to.
  ShellspecArchiveSha256* =
    "b336dd9b39cda7afba0b9e240809e900dda8c62693b6dd237bca859e2cfa0ca4"
  ShellspecNativeBuildDeps* = [
    "sh",
    "make",
    "find",
    "coreutils",
  ]
  ShellspecRuntimeDeps* = [
    "sh",
    "coreutils",
  ]

package shellspecSource:
  versions:
    "0.28.1":
      sourceRevision = ShellspecTag
      sourceUrl = ShellspecGitUrl
      sourceRepository = ShellspecRepository

  fetch:
    gitUrl: ShellspecGitUrl
    gitRevision: ShellspecTag
    sha256: ShellspecArchiveSha256
    # `git archive` writes no top-level directory, so nothing is stripped.
    extractStrip: 0

  nativeBuildDeps:
    "sh"
    "make"
    ## The install target walks `lib` and `libexec` with `find -exec install`.
    "find"
    ## install, mkdir and ln.
    "coreutils"

  config:
    discard

  executable shellspec:
    build:
      shell "make install PREFIX=\"$out/usr\""
      # The custom-shell convention stages `$out/bin/<member>` by copying the
      # file this link names, which is upstream's stub alone. The stub runs
      # `${0%/*}/../lib/shellspec/shellspec`, so it works from the install
      # mirror, which carries the whole `$out/usr` tree.
      shell "mkdir -p \"$out/bin\" && ln -sf ../usr/bin/shellspec \"$out/bin/shellspec\""

  runtimeDeps:
    "sh"
    "coreutils"
