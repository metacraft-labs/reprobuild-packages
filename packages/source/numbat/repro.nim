## `numbat` from source.
##
## Numbat is a statically typed language and calculator for scientific
## computations with physical units (https://github.com/sharkdp/numbat).
## The crate is `numbat-cli` and the command is `numbat`; the package this
## recipe realizes is `numbat` (`packages/interfaces/numbat`). The crate
## name appears only in the fetch URL, because that is the name crates.io
## publishes under.
##
## ## What the version pins
##
## 1.24.0, the latest release (2026-08-23, tag `v1.24.0`) and the version
## the interface's release archive pins. The SHA-256 of the crate is the one
## crates.io publishes in its index (`cksum`) for `numbat-cli` 1.24.0; the
## crate downloaded from static.crates.io hashes to it. The crate declares
## `rust-version = "1.88"`.
##
## ## The standard library modules
##
## The `numbat` library crate embeds its `modules/` (the prelude, the units,
## the math and physics libraries) into the executable, so the command runs
## without any file beside it. Upstream also reads a system-wide module
## directory, fixed at compile time through `NUMBAT_SYSTEM_MODULE_PATH`;
## the recipe leaves it unset, which keeps upstream's default of
## `/usr/share/numbat/modules`. Nixpkgs points it into the package's own
## output and copies the modules there; with the modules embedded, that copy
## is only a second place to look, and this recipe does not install one.
##
## ## Exchange rates
##
## The `numbat` library's default features include `fetch-exchangerates`:
## when an expression first uses a currency, the command downloads the
## European Central Bank's reference rates. `numbat-cli` exposes no feature
## to turn that off, and switching the library's default features off needs
## a patched `Cargo.toml` and a re-resolved lockfile, which a recipe built
## with `cargo_package` has no step for. So the recipe keeps upstream's
## features, as Nixpkgs does. The build itself never reaches the network
## (the closure is vendored and cargo runs `--offline`). At run time,
## upstream's default `fetching-policy` is `on-startup`: the interactive
## session starts the download in the background when it opens, while an
## expression run with `--expression` or from a file fetches only if it
## names a currency. A user who wants no fetch at all sets
## `fetching-policy = "never"` under `[exchange-rates]` in
## `~/.config/numbat/config.toml`.
##
## ## Time zones
##
## The date and time functions use `jiff`, which bundles no time-zone
## database on Linux: it reads the system's `/usr/share/zoneinfo` (or the
## directory `TZDIR` names). The catalog's `iana-tzdata` installs that
## directory, so it is a runtime dependency. Arithmetic with units does not
## touch it.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of the
## `Cargo.lock` the crate ships (246), generated with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. The build is
## `--locked --offline`.
##
## `ring`, the TLS stack's cryptography, compiles C through the `cc` crate,
## and rustc links the executable through the same compiler, so `gcc` is a
## real build dependency here.
##
## Prior art: Nixpkgs (`pkgs/by-name/nu/numbat/package.nix`) builds the same
## version with the default features, sets `NUMBAT_SYSTEM_MODULE_PATH` and
## installs the modules, a desktop entry and icons from the git tree.
## Spack has no package for numbat.
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build
## --tool-provisioning=path` with the engine of reprobuild 053c9e1, cargo and
## rustc 1.97 and gcc 15.2 installs `numbat` in 395 s; `numbat --version`
## answers 1.24.0 and `numbat -e '3 ft -> m'` prints `0.9144 m`; a
## conversion with `tz("Europe/Berlin")` resolves against the host's
## zoneinfo, and the executable holds no copy of the database.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  NumbatVersion* = "1.24.0"
  NumbatCrateUrl* =
    "https://static.crates.io/crates/numbat-cli/numbat-cli-" & NumbatVersion &
    ".crate"
  NumbatCrateSha256* =
    "6edeb5447fff057a7a5ae348ab8e2d8017b4e17039f76da54b497456baa5488d"
  NumbatSourceRepository* = "https://github.com/sharkdp/numbat.git"

package numbatSource:
  versions:
    "1.24.0":
      sourceRevision = "v" & NumbatVersion
      sourceUrl = NumbatCrateUrl
      sourceRepository = NumbatSourceRepository

  fetch:
    url: NumbatCrateUrl
    sha256: NumbatCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain.
    "cargo >=1.92"
    "rustc >=1.92"
    # `ring` compiles C through the `cc` crate, and rustc links through the
    # same driver.
    "gcc >=11"

  config:
    discard

  executable numbat:
    discard

  build:
    setCurrentOwningPackageOverride("numbatSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("numbat")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # jiff reads /usr/share/zoneinfo for time zones; no database is
    # compiled in on Linux.
    "iana-tzdata"
