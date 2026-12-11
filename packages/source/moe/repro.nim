## `moe` from source -- moe, the vim-like terminal text editor written in
## Nim (fox0430/moe), built with the catalog's Nim fork. Not GNU moe, the
## unrelated editor Nixpkgs' `moe` attribute builds.
##
## ## What the version pins
##
## 0.4.0, tag `v0.4.0` (commit `77f29d25`, 2026-02-13), the latest stable
## release. Upstream publishes no checksum for a source archive, so the
## source is a `git archive --format=tar` of that commit, fetched with git
## (`../nimble_vendor.nim`). Its SHA-256 below was taken from bytes
## downloaded with git (git 2.43.0); the commit's tree is `MoeTreeId`.
## Not built.
##
## ## The dependency closure
##
## Upstream commits a `nimble.lock`, and `nimble-vendor.manifest` beside
## this file pins its revisions for the eight packages the compile imports
## (chronos, jsony, ncurses, parsetoml, regex, results, stew, unicodedb).
## The lock's other three, bearssl, httputils and unittest2, are imported
## only by chronos' TLS and HTTP modules and by test helpers, none of which
## moe imports; with `--noNimblePath` a missing one would fail the compile
## rather than be found elsewhere.
##
## ## Build options
##
## Neither Nixpkgs nor Spack packages this editor, so there are no options
## to mirror: Nixpkgs' `pkgs/by-name/mo/moe/package.nix` at `ccbbe7c0`
## (master on 2026-12-10) builds GNU moe 1.16, and spack-packages at
## `6421b5b7` has no moe in `repos/spack_repo/builtin/packages`. The build
## is what upstream's `nimble build -d:release` runs:
## `-d:release` plus `src/moe.nim.cfg` (`-d:strip -d:lto --mm:orc
## --threads:off`), which the compiler reads beside the main module.
## `moe --version` prints the version it reads from `moe.nimble` at compile
## time, and a `Git hash:` line from `git rev-parse HEAD` run at compile time
## in the source tree. That tree is a `git archive`, but it is unpacked
## inside the catalog's own checkout, so the compile exports
## `GIT_DIR=/dev/null`: the line stays empty instead of naming whatever
## repository the build happens to sit in.
##
## ## ncurses
##
## moe loads the wide-character ncurses at startup (`libncursesw.so.6`,
## through nim-ncurses' `dynlib` pragma and its own `loadLib` for the
## extended-color functions), so nothing is linked at build time and the
## catalog's `ncurses` (6.5, `--enable-widec`) is a run-time dependency.
## Even `moe --version` needs it.

import repro_project_dsl

import ../nimble_vendor

const
  MoeVersion* = "0.4.0"
  MoeSource* = NimbleSource(name: "moe",
    url: "https://github.com/fox0430/moe", version: "v" & MoeVersion,
    commit: "77f29d251d5b5f38af85b3d386fbf4a7674ff890",
    sha256: "f62b7d7ebabadc0dd684fbbf845714566e382c831dd1f5a640eb9c95edc5d6cf",
    srcDir: "src")
  MoeTreeId* = "2d136bdb885977dc826cd64ec1a8fad2ad7a0c5d"
    ## `git rev-parse v0.4.0^{tree}`: what the archive digest is checked
    ## against first if a git upgrade ever changes the archive's bytes.
  MoeApplication* = NimApplication(packageName: "moeSource", name: "moe",
    source: MoeSource, mainModule: "src/moe.nim",
    nimArgs: @["-d:release"],
    binaries: @[("moe", "moe")],
    compileEnv: @[("GIT_DIR", "/dev/null")])

package moeSource:
  versions:
    "0.4.0":
      sourceRevision = MoeSource.commit
      sourceUrl = MoeSource.url
      sourceRepository = MoeSource.url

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

  executable moe:
    discard

  build:
    setCurrentOwningPackageOverride("moeSource")
    try:
      emitNimApplication(MoeApplication)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## Loaded at startup: `libncursesw.so.6`.
    "ncurses"
