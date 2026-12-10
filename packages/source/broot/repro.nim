## `broot` from source: a tree view of directories to navigate and act on.
##
## broot shows a directory as a trimmed tree, filters it as the user
## types, and runs verbs on the selection. Its `br` shell function (printed
## by `broot --print-shell-function bash|zsh|fish`, compiled into the
## executable) lets the shell `cd` into the directory broot was left in.
##
## ## What the version pins
##
## 1.62.0, the newest release on crates.io (2026-11-01) and the newest
## upstream tag. (Upstream tagged 1.61.0 but never published it to
## crates.io.) The source is the crates.io `.crate`. Its SHA-256 is the
## `checksum` crates.io publishes for the version; the bytes downloaded for
## this recipe matched it. The crate carries upstream's `Cargo.lock`.
##
## The crate declares `rust-version = "1.85"` (edition 2024). The highest
## `rust-version` in the closure is 1.90, from crates only the `sixel`
## feature reaches; the catalog's 1.94 toolchain builds both.
##
## ## The closure compiles no C on Linux
##
## Since 1.60 broot reads git status through `gix` (default features off)
## rather than `git2`/`libgit2`, and inflates with the pure-Rust
## `zlib-rs`; there is no `libgit2-sys`, `libz-sys`, `openssl-sys` or
## `onig_sys` in the lock. The `cc` crate is in it only for targets this
## recipe does not build (Haiku) and for an image codec chain broot never
## enables. The executable is still linked through `cc` (decision 35), so
## `gcc` is declared. Nixpkgs still lists `libgit2`, `pkg-config` and
## `RUSTONIG_SYSTEM_LIBONIG` for broot; those are left over from releases
## that used them, and are not mirrored here.
##
## `build.rs` writes shell completion scripts for `broot` and `br` into
## cargo's `OUT_DIR`; it writes nothing into the source tree.
##
## ## Configuration
##
## * `clipboard` (default on): cargo feature `clipboard`, the copy and
##   paste verbs. It is Nixpkgs' `withClipboard ? true`, with the same
##   default. It talks to X11 in Rust (`x11rb`), so it links no `libxcb`.
## * `sixel` (default off): cargo feature `sixel`, image preview on sixel
##   terminals. Upstream's own release builds enable it; Nixpkgs does not
##   offer it. Off by default to match Nixpkgs.
##
## Spack has no broot package. Nixpkgs also installs the `br` function,
## the completions and the man page, and wraps the executable with
## `BR_INSTALL=no`; this recipe installs the executable only.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of the
## upstream `Cargo.lock` (497, all from crates.io, none from git), generated
## with `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. The build is
## `--locked --offline`.
##
## Built in the cloud sandbox (V2), 2026-12-10, with the default
## configurables: `repro build packages/source/broot
## --tool-provisioning=path` with rustc/cargo 1.99.1 and gcc 16.2.0 from
## nixpkgs on `PATH`; the executable answers `broot 1.62.0`, prints its
## `br` function, and links no `libxcb`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  BrootVersion* = "1.62.0"
  BrootCrateUrl* =
    "https://static.crates.io/crates/broot/broot-" & BrootVersion & ".crate"
  BrootCrateSha256* =
    "48de10bb88c65ff7292e3a8c76aa5e3cf8f7125cbf0481809213b5863152171d"
    ## crates.io's published checksum for broot 1.62.0.
  BrootClipboardKey* = "package.brootSource.clipboard"
  BrootSixelKey* = "package.brootSource.sixel"

func brootFeatures*(clipboard, sixel: bool): seq[string] =
  ## The cargo features for the configurables.
  if clipboard:
    result.add("clipboard")
  if sixel:
    result.add("sixel")

proc brootConfiguredFeatures*(): seq[string] =
  ## The features this build asks for, read through the key-only reader so
  ## a misspelt key fails instead of answering with a default.
  brootFeatures(readConfigurable[bool](BrootClipboardKey),
                readConfigurable[bool](BrootSixelKey))

package brootSource:
  versions:
    "1.62.0":
      sourceRevision = "v" & BrootVersion
      sourceUrl = BrootCrateUrl
      sourceRepository = "https://github.com/Canop/broot.git"

  fetch:
    url: BrootCrateUrl
    sha256: BrootCrateSha256
    # A `.crate` wraps its tree in one `broot-1.62.0/` directory.
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # rustc links the executable through `cc` from PATH (decision 35).
    "gcc >=11"

  config:
    ## The copy and paste verbs (cargo feature `clipboard`).
    clipboard: bool = true
    ## Image preview on sixel terminals (cargo feature `sixel`).
    sixel: bool = false

  executable broot:
    discard

  build:
    setCurrentOwningPackageOverride("brootSource")
    try:
      let pkg = cargo_package(features = brootConfiguredFeatures())
      discard pkg.executable("broot")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
