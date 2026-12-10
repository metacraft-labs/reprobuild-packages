## `jless` from source.
##
## jless is a command-line JSON (and YAML) viewer
## (PaulJuliusMartinez/jless). This recipe realizes the `jless` interface
## (`packages/interfaces/jless`) by building the same release that
## interface's archive provides.
##
## ## What the version pins
##
## 0.9.0, upstream's newest release, fetched as the crate crates.io
## publishes (it declares `rust-version = "1.67"`). The SHA-256 is the
## checksum the crates.io registry index records for `jless 0.9.0`; the
## downloaded crate matched it.
##
## ## The clipboard, and libxcb
##
## jless copies values to the clipboard through the `clipboard` crate,
## which on Linux talks X11 through `x11-clipboard` and `xcb` 0.8. That is
## an unconditional dependency: 0.9.0 has no cargo features, so there is no
## clipboard-free build to offer as a variant. `xcb`'s build script runs
## `python3` to generate its bindings from the XCB protocol descriptions it
## bundles, and the crate links `libxcb`, which comes from the catalog's
## `libxcb` and is needed again at run time.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of the
## crate's `Cargo.lock` (81), generated with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. The build is
## `--locked --offline`.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/jl/jless/package.nix` sets no features and adds,
## on Linux only, `python3` to the native inputs and `libxcb` to the build
## inputs: the same two dependencies declared here. Spack has no jless
## package.
##
## Verification: not built with `repro`. A path-mode build
## (`--tool-provisioning=path`) cannot provide `libxcb`, a library rather
## than a tool on PATH, so it stops at tool resolution; the build needs Nix
## or source provisioning of `libxcb`. As supporting evidence only, not V2: a
## plain `cargo build --locked --release` of the same crate, with rustc and
## cargo 1.99, gcc, python3 and libxcb 1.17 from nixpkgs, built on
## 2026-12-10, and its `--version` answered `jless 0.9.0`. That executable
## links `libxcb.so.1` and the `render`, `shape` and `xfixes` extension
## libraries, all of which the libxcb package ships.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  JlessVersion* = "0.9.0"
  JlessCrateUrl* =
    "https://static.crates.io/crates/jless/jless-" & JlessVersion & ".crate"
  JlessCrateSha256* =
    "6ee24e8cc65adad371013469216912d881f382ab30ffc5b6b355984b014332d6"

package jlessSource:
  versions:
    "0.9.0":
      sourceRevision = "v" & JlessVersion
      sourceUrl = JlessCrateUrl
      sourceRepository = "https://github.com/PaulJuliusMartinez/jless.git"

  fetch:
    url: JlessCrateUrl
    sha256: JlessCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # rustc links the executable through `cc`, and the `cc` crate is in the
    # build graph.
    "gcc >=11"
    # `xcb`'s build script generates its bindings with Python.
    "python3 >=3.8"

  buildDeps:
    # The X11 clipboard: `xcb` links `-lxcb`.
    "libxcb"

  config:
    discard

  executable jless:
    discard

  build:
    setCurrentOwningPackageOverride("jlessSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("jless")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libxcb"
