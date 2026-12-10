## `stylua` from source.
##
## StyLua, the opinionated Lua formatter, as the crate crates.io publishes
## for the release. It serves the Lua editors in this catalog (neovim, helix,
## zed) beside `lua-language-server`.
##
## ## What the version pins
##
## 2.6.0, the latest upstream release (2026-10-10), the same version the
## `packages/interfaces/stylua` release archive carries. The SHA-256 is the
## checksum crates.io publishes for `stylua-2.6.0.crate` in its index, and
## it matches the bytes downloaded from `static.crates.io` (2026-12-10).
##
## ## What the closure needs
##
## 145 crates, vendored from `cargo-vendor.manifest` beside this file
## (`tools/cargo_vendor_manifest.nim` over the `Cargo.lock` the crate
## ships). The closure is pure Rust: no `*-sys` crate and no `cc` build
## script. `gcc` is still declared because rustc links through `cc`.
##
## The crate carries a `.cargo/config.toml` that sets an aarch64 cross
## linker; Nixpkgs deletes it. Here it is never read: `cargo_package` runs
## cargo from the recipe root with the vendored configuration named
## explicitly, and cargo looks for configuration upward from its working
## directory, not from the manifest's.
##
## ## Options
##
## `-d:styluaFeatures=<comma list>` picks the Lua dialects on top of the
## crate's default features (`editorconfig`, `lsp`, `wasm-bindgen`). The
## default is Nixpkgs' `features` argument, `lua54,luajit,luau` (`lua54`
## implies `lua52` and `lua53`), so the formatter accepts every dialect the
## editors in this catalog edit. Spack has no StyLua package.
##
## ## Verification
##
## Not built with `repro` (no V2 run): the engine at this catalog's pin
## could not complete a build in the sandbox it was tried in. Built by hand
## instead (2026-12-10):
## a cargo `--release --locked` build of this crate with these
## features (rustc 1.97.0, 1m16s on 4 vCPU with 2 jobs) produced `stylua`
## reporting `stylua 2.6.0`, which formatted a Lua snippet.
## The contract test beside this file checks the pins, not a build.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  StyluaVersion* = "2.6.0"
  StyluaCrateUrl* =
    "https://static.crates.io/crates/stylua/stylua-" & StyluaVersion &
    ".crate"
  StyluaCrateSha256* =
    "266dd1a94f4f6743235c61d05836aac3e9ba034dadf9bf27b9f032f266f3b8eb"
  styluaFeatures* {.strdefine.} = "lua54,luajit,luau"

proc styluaFeatureList*(): seq[string] =
  ## The cargo features this build enables, from `-d:styluaFeatures`.
  for feature in styluaFeatures.split(','):
    let trimmed = feature.strip()
    if trimmed.len > 0:
      result.add(trimmed)

package styluaSource:
  versions:
    "2.6.0":
      sourceRevision = "v" & StyluaVersion
      sourceUrl = StyluaCrateUrl
      sourceRepository = "https://github.com/JohnnyMorganz/StyLua.git"

  fetch:
    url: StyluaCrateUrl
    sha256: StyluaCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # rustc links a native executable through `cc` from PATH (upstream's
    # default linker on linux-gnu), and an action's PATH holds only what
    # the recipe declares.
    "gcc >=11"

  config:
    discard

  executable stylua:
    discard

  build:
    setCurrentOwningPackageOverride("styluaSource")
    try:
      let pkg = cargo_package(features = styluaFeatureList())
      discard pkg.executable("stylua")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
