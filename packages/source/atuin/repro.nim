## `atuin` from source: searchable shell history in SQLite, with optional
## end-to-end encrypted sync between machines.
##
## ## What the version pins, and where the digests come from
##
## atuin 18.27.0, the newest release on crates.io. The source is the
## crates.io `.crate` of the `atuin` binary crate; its SHA-256 is the
## checksum crates.io publishes for it in the sparse index
## (`https://index.crates.io/at/ui/atuin`), and the bytes downloaded on
## 2026-12-10 matched it. `cargo-vendor.manifest` beside this file was
## generated with `tools/cargo_vendor_manifest.nim` from the `Cargo.lock`
## inside that `.crate`, whose checksums are the registry's. The workspace's
## other crates (`atuin-client`, `atuin-daemon`, …) are published to
## crates.io at the same version, so they are ordinary members of that
## closure.
##
## `rust-version = "1.95.0"`: the catalog's default Rust release (1.94) is
## too old, so the range below selects the newer one.
##
## ## Features, and the prior art they mirror
##
## No default features, then `ai`, `client`, `daemon`, `pty-proxy` and
## `sync`: the list nixpkgs (`pkgs/by-name/at/atuin`, at 18.26.0) builds,
## for its reason, which is that the defaults include `check-update`, a
## network version check a distribution build should not make. Two
## deviations:
##
## * nixpkgs also names `clipboard`, which is a feature of the git
##   workspace but not of the published `atuin` crate (cargo refuses it);
##   clipboard support is always on through `atuin-common`.
## * 18.27.0 adds `wrapped-gfx` (wgpu) and `octavo` (Luau, compiled as C++)
##   to the defaults. nixpkgs' list predates them and leaves them out, and
##   so does this one.
##
## `-d:atuinFeatures=<comma list>` replaces the list, the way an override of
## nixpkgs' `buildFeatures` would. Spack has no `atuin` package.
##
## ## What the build compiles besides Rust
##
## * The daemon's gRPC definitions: `atuin-daemon`'s build script compiles
##   its `.proto` files with `protox`, in Rust, and tells `tonic-prost-build`
##   to skip `protoc`. No protobuf compiler is needed, and none is declared.
## * `libsqlite3-sys` (bundled through sqlx), `zstd-sys` (bundled), `ring`
##   and the tree-sitter grammars compile C through the `cc` crate: `gcc`.
## * `openssl-sys`, through reqwest's `native-tls`, links OpenSSL. It comes
##   from the sibling `packages/source/openssl` recipe and is linked
##   statically (`OPENSSL_STATIC`), so the executable needs no `libssl` at
##   run time; `OPENSSL_NO_VENDOR` keeps `openssl-src` out.
##
## nixpkgs links its own `sqlite` and `zstd`; with the bundled copies the
## executable carries both libraries, the crates' default.
##
## The build scripts of `atuin` and `atuin-daemon` run `git rev-parse HEAD`
## and stamp the answer into `atuin --version`. The fetched `.crate` carries
## no `.git`, so with `git` on `PATH` the answer is the commit of whatever
## repository encloses the build: this catalog's own checkout, which would
## change the executable with every commit here (observed in a build with
## `git` on `PATH`: `atuin 18.27.0 (<this catalog's HEAD>)`). The recipe
## sets `GIT_DIR` to a path that does not exist, so the command fails and
## the scripts stamp their fallback, `NO_GIT`, which `--version` omits.
##
## Status: not built with `repro`. The path-mode build stops at the sibling
## openssl recipe, which `--tool-provisioning=path` cannot realize (its
## `zlib` is a library), and the cloud sandbox could not fetch the pinned
## nixpkgs for `--tool-provisioning=nix`. The same `cargo build --locked
## --offline` over this recipe's vendored closure and feature list, with a
## Nix-store OpenSSL 3.6.1 in place of the sibling recipe, compiled in 12.5
## minutes, and the executable answered `atuin --version`, `atuin init zsh`
## and `atuin init bash`.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  AtuinVersion* = "18.27.0"
  AtuinCrateUrl* =
    "https://static.crates.io/crates/atuin/atuin-" & AtuinVersion & ".crate"
  AtuinCrateSha256* =
    "47cf84b918a59c0564b15acd7ef047ff4527df89b00149e2cd13be40f360fe8d"
  AtuinFeatureList {.strdefine: "atuinFeatures".} =
    "ai,client,daemon,pty-proxy,sync"
  AtuinFeatures* =
    if AtuinFeatureList.len == 0: newSeq[string]()
    else: AtuinFeatureList.split(',')
  OpensslRecipe = "openssl"
    ## The sibling recipe `openssl-sys` links.

const AtuinNoGitDir* = "/nonexistent/atuin-build-has-no-git-repository"
  ## `GIT_DIR` for the build: a repository that does not exist, so the
  ## build scripts' `git rev-parse HEAD` fails whatever `git` is on PATH.

proc atuinEnv*(opensslPrefix: string): seq[(string, string)] =
  ## Where `openssl-sys` finds OpenSSL, linked statically, and never the
  ## vendored `openssl-src` build; and no git repository for the version
  ## stamp to read.
  @[("OPENSSL_NO_VENDOR", "1"),
    ("OPENSSL_DIR", opensslPrefix),
    ("OPENSSL_STATIC", "1"),
    ("GIT_DIR", AtuinNoGitDir)]

package atuinSource:
  versions:
    "18.27.0":
      sourceRevision = "v" & AtuinVersion
      sourceUrl = AtuinCrateUrl
      sourceRepository = "https://github.com/atuinsh/atuin.git"

  fetch:
    url: "https://static.crates.io/crates/atuin/atuin-18.27.0.crate"
    sha256: "47cf84b918a59c0564b15acd7ef047ff4527df89b00149e2cd13be40f360fe8d"
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.95"
    "rustc >=1.95"
    # The C of the bundled SQLite and zstd, `ring` and the tree-sitter
    # grammars, and the linker driver rustc runs.
    "gcc >=11"

  buildDeps:
    # What the executable links: OpenSSL, through `openssl-sys`.
    "openssl >=3.0"

  config:
    discard

  executable atuin:
    discard

  build:
    setCurrentOwningPackageOverride("atuinSource")
    try:
      let openssl = sourcePackageInstallPath(OpensslRecipe, "usr")
      let pkg = cargo_package(
        features = AtuinFeatures,
        noDefaultFeatures = true,
        extraEnv = atuinEnv(openssl))
      discard pkg.executable("atuin")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
