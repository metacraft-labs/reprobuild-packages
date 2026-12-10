## `kalker` from source.
##
## kalker is a scientific calculator with math syntax, user-defined
## variables and functions, derivatives, integrals and complex numbers
## (https://github.com/PaddiM8/kalker). The crate `kalker` is the
## command-line program and `kalk` the library it drives; the package this
## recipe realizes is `kalker` (`packages/interfaces/kalker`), and the one
## command it installs is `kalker`.
##
## ## What the version pins
##
## 2.2.3, the latest release (2026-07-10, tag `v2.2.3`, with `kalk` 3.2.3)
## and the version the interface's release executable pins. The SHA-256 of
## the crate is the one crates.io publishes in its index (`cksum`) for
## `kalker` 2.2.3; the crate downloaded from static.crates.io hashes to it.
##
## ## GMP, MPFR and MPC from the catalog
##
## `kalk` does its arithmetic with `rug`, whose `gmp-mpfr-sys` crate by
## default compiles its own copies of GMP, MPFR and MPC from sources it
## bundles. The recipe turns on kalker's `use-system-libs` feature, which
## reaches `gmp-mpfr-sys/use-system-libs`, so the executable links the
## catalog's `gmp`, `mpfr` and `mpc` libraries instead: one reviewed build of
## each library for the whole system, rather than a private copy compiled
## by a crate's build script. Nixpkgs builds kalker the same way, with
## `CARGO_FEATURE_USE_SYSTEM_LIBS=1` and `gmp`, `mpfr` and `libmpc` as
## inputs; the cargo feature is upstream's spelling of the same switch.
## Spack has no package for kalker.
##
## In that mode the build script of `gmp-mpfr-sys` compiles three small
## probe programs with `gcc` against `-lgmp`, `-lmpfr` and `-lmpc`, with no
## include or library directory of its own, and runs them to read each
## library's version. `CPATH` and `LIBRARY_PATH` point the compiler at the
## sibling recipes' install trees, and `LD_LIBRARY_PATH` lets the probes
## load the libraries they link. The executable records no path of the
## build tree. rustc links with `--as-needed`, and kalker calls into MPFR
## only, so the executable names `libmpfr.so.6`, which loads
## `libgmp.so.10` in turn; the installed system resolves both from
## `/usr/lib`, where the sibling recipes install them. `libmpc.so.3` is
## linked by the build script's probe and dropped from the executable.
## Hence `gmp`, `mpfr` and `mpc` are build dependencies, and `gmp` and
## `mpfr` alone runtime dependencies.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of the
## `Cargo.lock` the crate ships (69), generated with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. The build is
## `--locked --offline`. `gmp-mpfr-sys` is the only crate in the closure
## that compiles C. `wasm-bindgen-shared`, which `kalk` depends on for its
## browser build, runs `git rev-parse HEAD` in its build script to stamp a
## version for WebAssembly output; `git` is not a declared tool, so the
## stamp is absent in a hermetic build and the native executable does not
## use it either way.
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build
## --tool-provisioning=path` with the engine of reprobuild 053c9e1, cargo and
## rustc 1.97 and gcc 15.2 installs `kalker` in 76 s, with `gmp`, `mpfr` and
## `mpc` realized by their from-source arms through
## `REPRO_TOOL_PROVISIONING_OVERRIDES` (path mode has no realization for a
## library). With the three install trees on `LD_LIBRARY_PATH`, `kalker
## --help` names version 2.2.3, `kalker '2+3'` prints `= 5`, and `ldd`
## resolves `libmpfr.so.6` and `libgmp.so.10` from the sibling trees.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  KalkerVersion* = "2.2.3"
  KalkerCrateUrl* =
    "https://static.crates.io/crates/kalker/kalker-" & KalkerVersion & ".crate"
  KalkerCrateSha256* =
    "b61611a29ed9fe8f1889439d531d39bbb10d96b82756c89e77d4808fd541cd91"
  KalkerSourceRepository* = "https://github.com/PaddiM8/kalker.git"
  KalkerFeatures* = ["use-system-libs"]
  KalkerLibraryRecipes* = ["gmp", "mpfr", "mpc"]

proc kalkerLibraryEnv*(): seq[(string, string)] =
  ## Where the probes and the link find the catalog's libraries.
  var includes, libs: seq[string]
  for recipe in KalkerLibraryRecipes:
    includes.add(sourcePackageInstallPath(recipe, "usr", "include"))
    libs.add(sourcePackageInstallPath(recipe, "usr", "lib"))
  @[
    ("CPATH", includes.join(":")),
    ("LIBRARY_PATH", libs.join(":")),
    ("LD_LIBRARY_PATH", libs.join(":")),
  ]

package kalkerSource:
  versions:
    "2.2.3":
      sourceRevision = "v" & KalkerVersion
      sourceUrl = KalkerCrateUrl
      sourceRepository = KalkerSourceRepository

  fetch:
    url: KalkerCrateUrl
    sha256: KalkerCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain.
    "cargo >=1.92"
    "rustc >=1.92"
    # `gmp-mpfr-sys` compiles its probes with gcc, and rustc links through
    # the same driver.
    "gcc >=11"

  buildDeps:
    "gmp"
    "mpfr"
    "mpc"

  config:
    discard

  executable kalker:
    discard

  build:
    setCurrentOwningPackageOverride("kalkerSource")
    try:
      let pkg = cargo_package(
        features = @KalkerFeatures,
        extraEnv = kalkerLibraryEnv())
      discard pkg.executable("kalker")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # The executable names libmpfr.so.6, which loads libgmp.so.10; MPC is
    # linked only by the build script's probe.
    "gmp"
    "mpfr"
