## `ttop` from source -- ttop, the terminal system monitor that keeps a
## history of its samples (inv2004/ttop), built with the catalog's Nim fork.
##
## ## What the version pins
##
## 1.6.2, tag `v1.6.2` (commit `1c3eb959`, 2026-08-17), the latest stable
## release. Upstream publishes no checksum for a source archive, so the
## source is a `git archive --format=tar` of that commit, fetched with git
## (`../nimble_vendor.nim`). Its SHA-256 below was taken from bytes
## downloaded with git (git 2.43.0); the commit's tree is `TtopTreeId`, and
## the archive's NAR hash equals the `fetchFromGitHub` hash of Nixpkgs'
## `ttop`, so both build the same tree. Built in the cloud sandbox (V2): a
## path-mode `repro build`, after which `ttop --version` printed `1.6.2`.
##
## ## The dependency closure
##
## `nimble-vendor.manifest` beside this file pins the five packages
## `ttop.nimble` requires; none of them requires another. They are the
## revisions Nixpkgs' `lock.json` for ttop 1.6.2 builds with (illwill
## v0.4.1, zippy 0.10.16, parsetoml v0.7.1, asciigraph and the
## `non_quoted_key` branch of inv2004's jsony, which ttop needs for its
## integer-keyed tables), rather than the newest tags a fresh `nimble
## install` would pick today: that set is the one a published build is
## known to work with.
##
## ## Build options
##
## The prior art is Nixpkgs' `pkgs/by-name/tt/ttop/package.nix` and
## `lock.json` at `ccbbe7c0` (master on 2026-12-10). Spack has no ttop
## (`repos/spack_repo/builtin/packages` of spack-packages at `6421b5b7`).
## As Nixpkgs builds it: `-d:release` and `-d:NimblePkgVersion=1.6.2`, the
## version `ttop --version` prints (without the define the binary prints
## "Unknown"). Nixpkgs exposes no build option to mirror. Not taken:
## upstream's own `static` task (musl-gcc, `-flto`, `-static`), a choice of
## its release binaries, and the Nixpkgs-wide zippy override that compiles
## the whole program for SSE4.1/PCLMUL -- zippy selects its SIMD paths by
## `cpuid` at run time.
##
## ttop links libc only: illwill drives the terminal with ANSI sequences
## (no ncurses), temperatures come from `/sys/class/hwmon` (no libsensors),
## and `--on`/`--off` run `systemctl` or `crontab` rather than linking
## libsystemd.

import repro_project_dsl

import ../nimble_vendor

const
  TtopVersion* = "1.6.2"
  TtopSource* = NimbleSource(name: "ttop",
    url: "https://github.com/inv2004/ttop", version: "v" & TtopVersion,
    commit: "1c3eb959fca075b4b2e1b2ec3b36c0d56e0cef12",
    sha256: "fa441aec335ef4cb27b3e95fe83dff9e561df657f12c8783385d37ce1bcda419",
    srcDir: "src")
  TtopTreeId* = "801b8c45029f6345fb3d8b68608c7ca24c395589"
    ## `git rev-parse v1.6.2^{tree}`: what the archive digest is checked
    ## against first if a git upgrade ever changes the archive's bytes.
  TtopApplication* = NimApplication(packageName: "ttopSource", name: "ttop",
    source: TtopSource, mainModule: "src/ttop.nim",
    nimArgs: @["-d:release", "-d:NimblePkgVersion=" & TtopVersion],
    binaries: @[("ttop", "ttop")])

package ttopSource:
  versions:
    "1.6.2":
      sourceRevision = TtopSource.commit
      sourceUrl = TtopSource.url
      sourceRepository = TtopSource.url

  nativeBuildDeps:
    ## The catalog's Nim fork compiles it, natively or for a target.
    "nim >=2.3"
    "gcc >=11"
    ## zig is the C toolchain of a cross build (`cross_zig`).
    "zig >=0.13 <0.14"
    "cp"
    "mkdir"
    "rm"
    ## What each pinned git fetch runs (`../nimble_vendor.nim`).
    "git"
    "sha256sum"
    "tar"
    "mv"

  config:
    discard

  executable ttop:
    discard

  build:
    setCurrentOwningPackageOverride("ttopSource")
    try:
      emitNimApplication(TtopApplication)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
