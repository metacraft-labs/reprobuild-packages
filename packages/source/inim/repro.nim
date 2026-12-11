## `inim` from source -- INim, the interactive Nim shell (inim-repl/INim),
## built with the catalog's Nim fork.
##
## ## What the version pins
##
## 1.0.0, tag `v1.0.0` (commit `e3de600e`, 2024-06-28), the latest stable
## release; the two commits on `master` since then touch only the README.
## Upstream publishes no checksum for a source archive, so the source is a
## `git archive --format=tar` of that commit, fetched with git
## (`../nimble_vendor.nim`). Its SHA-256 below was taken from bytes
## downloaded with git (git 2.43.0); the commit's tree is `InimTreeId`.
## Built in the cloud sandbox (V2): a path-mode `repro build`, after which
## `inim --version` printed `1.0.0` and piping `echo 1+2` into `inim`
## printed `3`.
##
## ## The dependency closure
##
## `nimble-vendor.manifest` beside this file pins the two packages
## `inim.nimble` requires, neither of which requires another: noise v0.1.10,
## the newest tag satisfying `noise >= 0.1.4`, and cligen 1.9.5, the
## revision Nixpkgs builds nph with (`pkgs/by-name/np/nph/lock.json` at
## `ccbbe7c0`, the only Nixpkgs lock file that names cligen), rather than
## the 1.12.0 tag a fresh `nimble install` would pick (published nine days
## before this pin, with no build of INim against it anywhere).
##
## ## Build options
##
## Neither Nixpkgs (no `inim` in `pkgs/by-name` or
## `pkgs/top-level/all-packages.nix` at `ccbbe7c0`, master on 2026-12-10)
## nor Spack (`repos/spack_repo/builtin/packages` of spack-packages at
## `6421b5b7`) packages INim, so there are no options to mirror. The build
## is `-d:release` with `-d:NimblePkgVersion=1.0.0`, the
## version the welcome banner prints. Upstream never sets cligen's
## `clCfg.version`, so `inim --version` would print "Unknown version"; one
## line patched into a copy of the tree (`InimVersionPatch`) sets it to the
## same define, and the build refuses a tree the patch does not apply to.
## Not built with `-d:nimPreviewSlimSystem`, which removes the `csize` noise
## still uses.
##
## INim links libc and libm only. It is a front end to a compiler: every
## input is written to a temporary module and run with `nim compile --run`,
## so a working `nim` and C compiler are its run-time dependencies, and
## `inim --help` is the check that needs neither. Its `--withTools` mode
## `include`s `inimpkg/commands.nim` by a path relative to the working
## directory, which this recipe does not install. INim creates
## `~/.config/inim` when it starts but not `~/.config` itself, so under a
## home without that directory it stops before the first prompt.

import repro_project_dsl

import ../nimble_vendor

const
  InimVersion* = "1.0.0"
  InimSource* = NimbleSource(name: "inim",
    url: "https://github.com/inim-repl/INim", version: "v" & InimVersion,
    commit: "e3de600e0e96587aaf71d5695a7daec3f7796ecf",
    sha256: "cc87b256c4c4bb00f14eaea0d15bdd1590fd41830718bcae1ed19af32e28aee6",
    srcDir: ".")
  InimTreeId* = "33204795d393bcad8c3d1a8962b8ceb06eafd6d9"
    ## `git rev-parse v1.0.0^{tree}`: what the archive digest is checked
    ## against first if a git upgrade ever changes the archive's bytes.
  InimVersionPatch* =
    "sed -i 's/^  dispatch(main, /  clCfg.version = NimblePkgVersion\\n" &
    "  dispatch(main, /' inim.nim; " &
    "grep -q '^  clCfg.version = NimblePkgVersion$' inim.nim"
    ## Gives cligen's `--version` the version the banner prints.
  InimApplication* = NimApplication(packageName: "inimSource", name: "inim",
    source: InimSource, mainModule: "inim.nim",
    nimArgs: @["-d:release", "-d:NimblePkgVersion=" & InimVersion],
    binaries: @[("inim", "inim")],
    patchScript: InimVersionPatch,
    patchTools: @["sed", "grep"])

package inimSource:
  versions:
    "1.0.0":
      sourceRevision = InimSource.commit
      sourceUrl = InimSource.url
      sourceRepository = InimSource.url

  nativeBuildDeps:
    ## The catalog's Nim fork compiles it, natively or for a target.
    "nim >=2.3"
    "gcc >=11"
    ## zig is the C toolchain of a cross build (`cross_zig`).
    "zig >=0.13 <0.14"
    "cp"
    "mkdir"
    "rm"
    ## What the version patch runs.
    "sed"
    "grep"
    ## What each pinned git fetch runs (`../nimble_vendor.nim`).
    "git"
    "sha256sum"
    "tar"
    "mv"

  config:
    discard

  executable inim:
    discard

  build:
    setCurrentOwningPackageOverride("inimSource")
    try:
      emitNimApplication(InimApplication)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## Every input is compiled and run: INim drives `nim compile --run`,
    ## which drives the C compiler.
    "nim"
    "gcc >=11"
