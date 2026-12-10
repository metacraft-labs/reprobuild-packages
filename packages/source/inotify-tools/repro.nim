## inotify-tools built from its upstream release tarball.
##
## `inotifywait` waits for (or streams) filesystem events and `inotifywatch`
## counts them; shell scripts everywhere drive the first. Since the 4.26
## series upstream is written in Rust: a Cargo workspace of the
## `inotifytools` library crate and the `inotify-tools` crate that holds the
## two tools. The upstream Makefile wraps `cargo build` and adds the
## installed C headers, man pages, the C-ABI `libinotifytools.so` and the
## `fsnotifywait` / `fsnotifywatch` aliases (the same binaries, which select
## fanotify when invoked under those names).
##
## This recipe builds the tools the way Nixpkgs does
## (`pkgs/by-name/in/inotify-tools`, `rustPlatform.buildRustPackage`): with
## cargo alone, through `cargo_package`, from the vendored closure in
## `cargo-vendor.manifest` (one crate, `libc` 0.2.183, generated from the
## release's `Cargo.lock` by `tools/cargo_vendor_manifest.nim`). It installs
## `inotifywait` and `inotifywatch`; it does not run the Makefile, so the C
## library, its headers, the man pages and the aliases are not part of this
## realization (`inotifywait --fanotify` is what `fsnotifywait` runs). Spack
## has no package for it.
##
## Upstream releases every commit on master that passes its CI as
## `<series>.<commit count>`; 4.26.291 is the newest. The fetch pins the
## release's source tarball (`make dist`: the tag's tree with the full
## version stamped into `VERSION`). Its SHA-256 is upstream's own, from the
## `checksums.txt` published with the release, and matches the bytes
## downloaded from the release (2026-12-10).
##
## `src/build.rs` runs `sh ../packaging/version.sh` (which reads `VERSION`
## with `dirname` and `tr`) to stamp the version `--help` prints; without
## them on the action's PATH it would fall back to `4.26.291.0`.
##
## Build status: built in the cloud sandbox (V2) on 2026-12-10, with
## `repro build` and tools from PATH: `inotifywait --help` printed
## `inotifywait 4.26.291`, and a watch on a scratch directory reported the
## file created in it.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  InotifyToolsVersion* = "4.26.291"
  InotifyToolsSourceRepository* =
    "https://github.com/inotify-tools/inotify-tools"
  InotifyToolsSourceUrl* =
    InotifyToolsSourceRepository & "/releases/download/" &
      InotifyToolsVersion & "/inotify-tools-" & InotifyToolsVersion & ".tar.gz"
  InotifyToolsSourceHash* =
    "633c012d30a0f66770454ee15e6d5d24003a61206b4a698cc4b32e6715855667"
  InotifyToolsCrate* = "inotify-tools"
    ## The workspace member that holds the two tools.
  InotifyToolsCrateDir* = "src"
    ## That member's directory in the source tree.
  InotifyToolsNativeBuildDeps* = [
    "cargo >=1.63",
    "rustc >=1.63",
    "gcc >=11",
    "sh",
    "dirname",
    "tr",
  ]
  InotifyToolsExecutables* = ["inotifywait", "inotifywatch"]

package inotifyToolsSource:
  versions:
    "4.26.291":
      sourceRevision = InotifyToolsVersion
      sourceUrl = InotifyToolsSourceUrl
      sourceRepository = InotifyToolsSourceRepository

  fetch:
    url: InotifyToolsSourceUrl
    sha256: InotifyToolsSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Upstream's `rust-version` is 1.63.
    "cargo >=1.63"
    "rustc >=1.63"
    ## rustc links the executables through `cc`, which an action's PATH
    ## only holds when the recipe declares a C compiler driver.
    "gcc >=11"
    ## `src/build.rs` stamps the version through `packaging/version.sh`.
    "sh"
    "dirname"
    "tr"

  config:
    discard

  executable inotifywait:
    ## Waits for, or with `--monitor` streams, inotify and fanotify events.
    discard

  executable inotifywatch:
    ## Counts filesystem events and prints a table of them.
    discard

  build:
    setCurrentOwningPackageOverride("inotifyToolsSource")
    try:
      let pkg = cargo_package(
        package = InotifyToolsCrate,
        installPath = InotifyToolsCrateDir)
      discard pkg.executable("inotifywait")
      discard pkg.executable("inotifywatch")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
