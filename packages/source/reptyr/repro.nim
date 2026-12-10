## reptyr built from its upstream release source.
##
## reptyr attaches to a running process with ptrace and moves it onto the
## current terminal, which is how a job started in a plain ssh session ends
## up inside tmux or screen. It needs ptrace access to the target (the same
## user and, under Yama, `kernel.yama.ptrace_scope = 0` or CAP_SYS_PTRACE).
##
## Upstream publishes no release assets, only tags, and GitHub's tag
## archives cannot be pinned from Debian's record here: Debian's
## `reptyr_0.10.0.orig.tar.gz` is GitHub's legacy `tarball/reptyr-0.10.0`
## form (top directory `nelhage-reptyr-b36e7a4/`), whose URL has no archive
## extension to declare its decompressor by. The fetch therefore pins
## Debian's copy, as the libaio recipe does. Its SHA-256 is the one
## `reptyr_0.10.0-0.1.dsc` records; the bytes downloaded from Debian hash to
## it, it is the SHA-256 Arch Linux pins for
## `https://github.com/nelhage/reptyr/tarball/reptyr-0.10.0`, and it is
## byte-identical to `git archive --prefix=nelhage-reptyr-b36e7a4/
## reptyr-0.10.0 | gzip -n` of the upstream tag.
##
## The project ships a plain Makefile and no configure step; `uname -s`
## selects its Linux sources. `install` places `reptyr`, its English and
## French man pages and the bash completion, which goes to `BASHCOMPDIR`
## (asked of pkg-config's bash-completion module, else
## `/etc/bash_completion.d`). Debian builds with pkg-config and
## bash-completion present, so its completion lands in
## `/usr/share/bash-completion/completions`; the recipe passes that
## directory directly instead of depending on bash-completion. Nixpkgs
## (`pkgs/by-name/re/reptyr`) sets only the prefix. Neither runs the test
## suite in a sandbox: it has to ptrace a process that is not its child,
## which Nixpkgs never allows and Debian attempts only when Yama permits
## it and a TTY exists. This recipe does not run it either. Spack has no
## package for it.
##
## Build status: built in the cloud sandbox (V2) on 2026-12-10, with
## `repro build` and tools from PATH: `reptyr -v` reported version 0.10.0.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ReptyrVersion* = "0.10.0"
  ReptyrSourceRevision* = "reptyr-" & ReptyrVersion
  ReptyrSourceRepository* = "https://github.com/nelhage/reptyr"
  ReptyrSourceUrl* =
    "https://deb.debian.org/debian/pool/main/r/reptyr/reptyr_" &
      ReptyrVersion & ".orig.tar.gz"
  ReptyrSourceHash* =
    "140051ca273d806279598c087ebdbf426ca90af3ab80279082db3a25d1d5120b"
  ReptyrMakeVars* = [
    "PREFIX=/usr",
    "BASHCOMPDIR=/usr/share/bash-completion/completions",
  ]
  ReptyrNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "uname",
  ]

package reptyrSource:
  versions:
    "0.10.0":
      sourceRevision = ReptyrSourceRevision
      sourceUrl = ReptyrSourceUrl
      sourceRepository = ReptyrSourceRepository

  fetch:
    url: ReptyrSourceUrl
    sha256: ReptyrSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## `uname -s` selects the Makefile's Linux sources.
    "uname"

  config:
    discard

  executable reptyr:
    ## Moves a running process onto the current terminal.
    discard

  build:
    setCurrentOwningPackageOverride("reptyrSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @ReptyrMakeVars,
        skipConfigure = true)
      discard pkg.executable("reptyr")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
