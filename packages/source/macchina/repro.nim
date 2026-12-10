## `macchina` from source.
##
## macchina is a fast system-information fetch: one command that prints the
## host's distribution, kernel, uptime, package count, shell, terminal,
## resolution, memory and battery beside an ASCII logo, then exits.
##
## ## Source and digest
##
## The crates.io crate `macchina` 6.4.0, the newest release (tag `v6.4.0`,
## 2024-11-03). Its SHA-256 is the `cksum` the crates.io index publishes
## for that version, and the downloaded bytes hash to the same value.
##
## ## What the closure needs
##
## 236 crates, all from crates.io, pinned by the `cargo-vendor.manifest`
## beside this file, which `nim r tools/cargo_vendor_manifest.nim
## <Cargo.lock>` generated from the crate's own `Cargo.lock` (every locked
## crate, including those only other platforms compile). The build is
## `cargo build --release --locked --offline`.
##
## No git library. macchina 6.4.0 and the `libmacchina` 8.0.0 it pins have
## no `git2`/`libgit2` dependency in any feature set: their build scripts
## run `vergen` with its git command-line backend and enable no
## instruction, so they emit nothing and run no `git`, and the tarball's
## missing `.git` does not matter.
##
## One crate compiles C: `sqlite3-src`, the SQLite that `libmacchina`
## counts packages with. Its build script links the host's `libsqlite3`
## when `pkg-config` finds one and otherwise compiles the SQLite 3.45.3
## amalgamation it bundles, with `cc`. The recipe sets
## `SQLITE3_NO_PKG_CONFIG=1` (`MacchinaCargoEnv`), so the bundled copy is
## always the one built, whatever the build host has installed, and the
## executable links no SQLite at run time. Nixpkgs builds the same way: it
## declares neither `pkg-config` nor `sqlite`. `gcc` below is therefore
## both that C compiler and the linker rustc runs.
##
## ## Features and prior art
##
## Built with upstream's defaults. The crate's one feature, `openwrt`
## (OpenWrt readouts in `libmacchina`), is off by default and stays off.
## Nixpkgs (`pkgs/by-name/ma/macchina/package.nix`) builds the same version
## with default features and exposes no override options, and Spack has no
## macchina package, so the recipe declares no options.
##
## ## Not installed: man pages and themes
##
## `cargo install` places the executable only. The crate also carries
## `doc/macchina.1` and `doc/macchina.7`, which Nixpkgs installs, and the
## example themes under `contrib/themes`, which macchina reads from
## `~/.config/macchina/themes` or `/usr/share/macchina/themes`, never from
## its own prefix. Without them `macchina` uses its built-in theme.
##
## ## Verification
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build
## packages/source/macchina --tool-provisioning=path` (repro 0.2.38) with
## rustc and cargo 1.97.0 and gcc 15.2.0 on PATH vendored the 236 crates
## from the manifest, compiled them and the bundled SQLite offline, and
## staged `macchina`. It links no SQLite library (its only `NEEDED` entries
## are libgcc_s, libm and libc), `macchina --version` prints `macchina
## 6.4.0` and `libmacchina 8.0.0`, and a plain `macchina` without a terminal
## prints its readouts and exits 0.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MacchinaVersion* = "6.4.0"
  MacchinaCrateUrl* =
    "https://static.crates.io/crates/macchina/macchina-" & MacchinaVersion &
    ".crate"
  MacchinaCrateSha256* =
    "f92ca81b21940dde543c1b69480274dd60aadbb8704cc192e9ab491b909b3054"
  MacchinaCargoEnv* = @[("SQLITE3_NO_PKG_CONFIG", "1")]
    ## `pkg-config`'s per-library opt-out: `sqlite3-src` then compiles its
    ## bundled SQLite instead of linking whatever the build host has.

package macchinaSource:
  versions:
    "6.4.0":
      sourceRevision = "v" & MacchinaVersion
      sourceUrl = MacchinaCrateUrl
      sourceRepository = "https://github.com/Macchina-CLI/macchina.git"

  fetch:
    url: MacchinaCrateUrl
    sha256: MacchinaCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.92"
    "rustc >=1.92"
    # `sqlite3-src` compiles the bundled SQLite through the `cc` crate, and
    # rustc links the executable through `cc` from PATH.
    "gcc >=11"

  config:
    discard

  executable macchina:
    discard

  build:
    setCurrentOwningPackageOverride("macchinaSource")
    try:
      let pkg = cargo_package(extraEnv = MacchinaCargoEnv)
      discard pkg.executable("macchina")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
