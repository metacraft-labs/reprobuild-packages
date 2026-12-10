## `atuin` from source: shell history in a SQLite database, searchable and
## optionally synced, end-to-end encrypted, between machines.
##
## `atuin init bash|zsh|fish|nu` prints the shell integration that records
## each command and binds the search UI; it is compiled into the
## executable.
##
## ## What the version pins
##
## 18.27.0, the newest release on crates.io (2026-12-09) and the newest
## upstream tag. The source is the crates.io `.crate` of the `atuin` binary
## crate. Its SHA-256 is the `checksum` crates.io publishes for the
## version; the bytes downloaded for this recipe matched it. The crate
## carries upstream's `Cargo.lock`; the other `atuin-*` crates of the
## workspace are ordinary crates.io dependencies in it.
##
## The crate declares `rust-version = "1.95.0"`, as do the other `atuin-*`
## crates, so this recipe asks for `rustc`/`cargo` 1.95 or newer: the
## catalog's 1.97 release, not its 1.94. (18.15.2 is the newest release
## that 1.94 would build.)
##
## ## Features: Nixpkgs' set
##
## Upstream's default features are `client`, `sync`, `check-update`,
## `daemon`, `ai`, `pty-proxy`, `octavo` and `wrapped-gfx`. Nixpkgs builds
## with `buildNoDefaultFeatures` and `client`, `sync`, `daemon`, `ai`,
## `pty-proxy` (and `clipboard`, which only resolves in its workspace
## build: the `atuin` crate has no such feature, and clipboard support is
## always on in `atuin-common`). This recipe builds Nixpkgs' set by
## default, and exposes each feature as a configurable:
##
## | configurable  | default | cargo feature  |
## |---------------|---------|----------------|
## | `client`      | on      | `client`       |
## | `sync`        | on      | `sync`         |
## | `daemon`      | on      | `daemon`       |
## | `ai`          | on      | `ai`           |
## | `ptyProxy`    | on      | `pty-proxy`    |
## | `checkUpdate` | off     | `check-update` |
## | `octavo`      | off     | `octavo`       |
## | `wrappedGfx`  | off     | `wrapped-gfx`  |
##
## `check-update` asks GitHub for a newer release at run time, which a
## distribution that updates atuin itself does not want; Nixpkgs drops it
## too. `octavo` compiles the Luau VM (C++17, linking `libstdc++`) and
## `wrapped-gfx` the wgpu renderer; neither is in Nixpkgs' set. Upstream's
## `self-update`, `ai-harness` (which needs pnpm and files outside the
## crate) and `profiling-traced` are not offered. Spack has no atuin
## package.
##
## ## The daemon's protobuf code is generated without `protoc`
##
## `atuin-daemon` (and `atuin-octavo`) compile their `.proto` files in
## their build scripts with `protox`, a protobuf compiler written in Rust,
## and tell `tonic-prost-build` to skip `protoc`. The `.proto` files ship
## in the crates. So no `protobuf` package is declared, matching Nixpkgs,
## which has none either.
##
## ## Native code
##
## With the default configurables the C in the closure is the bundled
## SQLite (`libsqlite3-sys`, through sqlx), zstd (`zstd-sys`), `ring` and
## the tree-sitter grammars, all compiled by the `cc` crate with `gcc`.
## TLS is `native-tls`, so `openssl-sys` links OpenSSL. It comes from the
## catalog's `openssl` recipe, as in `packages/source/vaultwarden` and
## `packages/source/llm-api-proxy`, rather than from upstream's
## `vendored-tls` feature (`openssl-src`, a second OpenSSL build driven by
## a build script). Those two link it statically only when cross-compiling
## and use the shared library natively; this recipe links it statically
## (`OPENSSL_STATIC`) on the native build too, the first to do so, so the
## executable loads no `libssl` from the install prefix of the machine that
## built it. The `openssl` recipe installs `libssl.a` and `libcrypto.a`
## beside its shared objects. Nixpkgs links its shared `openssl`.
##
## The build scripts of `atuin` and `atuin-daemon` stamp the output of
## `git rev-parse HEAD` into `atuin --version`. The crate has no `.git`, so
## the `git` that answers is the one of whatever checkout encloses the
## build directory: a path-mode build of this recipe printed this
## catalog's own commit. The build sets `GIT_DIR` to a path that does not
## exist, so `git` fails and the stamp is upstream's `NO_GIT` (and plain
## `18.27.0` for the daemon) wherever it is built.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of the
## upstream `Cargo.lock` (873, all from crates.io, none from git), generated
## with `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. The build is
## `--locked --offline`.
##
## Built in the cloud sandbox (V2), 2026-12-10, as committed: `repro build
## packages/source/atuin --tool-provisioning=path` with `rustc` 1.99.1 and
## the default configurables, after `packages/source/openssl` was built
## with `--tool-provisioning-for zlib=from-source --tool-provisioning-for
## zig=tarball` (the path profile has no realization of the `zlib` library
## otherwise). The executable links neither `libssl` nor `libcrypto`
## dynamically, prints `atuin 18.27.0 (NO_GIT)`, and `atuin init zsh`
## prints the zsh integration.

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
    ## crates.io's published checksum for atuin 18.27.0.
  OpensslRecipe = "openssl"
    ## The sibling recipe `openssl-sys` links.
  AtuinFeatureKeys* = [
    ("package.atuinSource.client", "client"),
    ("package.atuinSource.sync", "sync"),
    ("package.atuinSource.daemon", "daemon"),
    ("package.atuinSource.ai", "ai"),
    ("package.atuinSource.ptyProxy", "pty-proxy"),
    ("package.atuinSource.checkUpdate", "check-update"),
    ("package.atuinSource.octavo", "octavo"),
    ("package.atuinSource.wrappedGfx", "wrapped-gfx"),
  ]
    ## Each configurable's key and the cargo feature it selects.

proc atuinConfiguredFeatures*(): seq[string] =
  ## The cargo features this build asks for, in `AtuinFeatureKeys` order,
  ## read through the key-only reader so a misspelt key fails instead of
  ## answering with a default.
  for (key, feature) in AtuinFeatureKeys:
    if readConfigurable[bool](key):
      result.add(feature)

const AtuinNoGitDir* = "/var/empty/repro-no-git"
  ## A `GIT_DIR` that does not exist, so the build scripts' `git rev-parse
  ## HEAD` fails instead of reading an enclosing checkout.

proc atuinEnv*(opensslPrefix: string): seq[(string, string)] =
  ## Points `openssl-sys` at the catalog's OpenSSL and links it statically,
  ## so the executable loads no `libssl` from the install prefix of the
  ## machine that built it, and keeps the version stamp off any enclosing
  ## git checkout.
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
    url: AtuinCrateUrl
    sha256: AtuinCrateSha256
    # A `.crate` wraps its tree in one `atuin-18.27.0/` directory.
    extractStrip: 1

  nativeBuildDeps:
    # The crates declare `rust-version = "1.95.0"`.
    "cargo >=1.95"
    "rustc >=1.95"
    # The `cc` crate compiles SQLite, zstd, ring and the tree-sitter
    # grammars, and rustc links the executable through `cc` (decision 35).
    "gcc >=11"

  buildDeps:
    # What `openssl-sys` links (native-tls).
    "openssl >=3.0"

  config:
    ## The history client: recording, search, import (cargo `client`).
    client: bool = true
    ## Synchronisation with an atuin server (cargo `sync`).
    sync: bool = true
    ## The background daemon and its gRPC interface (cargo `daemon`).
    daemon: bool = true
    ## The natural-language command assistant (cargo `ai`).
    ai: bool = true
    ## The PTY proxy behind atuin's inline UI (cargo `pty-proxy`).
    ptyProxy: bool = true
    ## The run-time check for a newer release on GitHub (cargo
    ## `check-update`). Off, as in Nixpkgs.
    checkUpdate: bool = false
    ## The Luau scripting runtime (cargo `octavo`; C++17). Off, as in
    ## Nixpkgs.
    octavo: bool = false
    ## The GPU-rendered "wrapped" summary (cargo `wrapped-gfx`). Off, as in
    ## Nixpkgs.
    wrappedGfx: bool = false

  executable atuin:
    discard

  build:
    setCurrentOwningPackageOverride("atuinSource")
    try:
      let openssl = sourcePackageInstallPath(OpensslRecipe, "usr")
      let pkg = cargo_package(
        noDefaultFeatures = true,
        features = atuinConfiguredFeatures(),
        extraEnv = atuinEnv(openssl))
      discard pkg.executable("atuin")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
