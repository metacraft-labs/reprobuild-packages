## `biome` from source.
##
## Not built: it does not compile with the catalog's Rust. A build in the
## cloud sandbox (V2) with path-provisioned tools (cargo and rustc 1.97.0)
## vendored the whole closure, the git crates included, and then stopped in
## `biome_diagnostics`: 2.6.10 calls `Option::map_or_default`, which Rust
## 1.97 still marks unstable (E0658, `result_option_map_or_default`). It
## needs the newer Rust upstream pins (1.100.1); until the catalog has one,
## the floor below cannot be met by any Rust that builds this source.
##
## ## Where the source comes from
##
## The GitHub archive of the `@biomejs/biome@2.6.10` tag (commit
## `2bd04a2562b4930613dfdf6e394454fb67619f7a`); the tag's `@` and `/` are
## part of the URL path. Its SHA-256 is the one Homebrew's and Arch Linux's
## biome packages record for that URL, and a `git archive` of the tag, gzipped
## with `gzip -n`, reproduces it byte for byte (2026-12-10). The archive's
## top directory is `biome--biomejs-biome-2.6.10`.
##
## ## What gets built
##
## The command is the `biome` binary of the `biome_cli` member of upstream's
## Cargo workspace, so the build selects that package and installs from its
## directory. `BIOME_VERSION` is read at compile time (`option_env!`); without
## it the program reports version `0.0.0`.
##
## ## What the closure needs
##
## 576 crates, pinned by `cargo-vendor.manifest` beside this file: 564 from
## crates.io and 12 `react_compiler*` crates from one commit of the React
## repository's Rust compiler workspace (`git+https://github.com/react/react`
## at `78c2d377d79a7284339fc24b560dd503daf314cc`). Those 12 inherit fields
## from their workspace, so the de-inherited manifests a vendored copy needs
## are committed under `cargo-vendor-overrides/`.
##
## On Linux, two crates of `biome_cli`'s closure compile C: `ring`, through
## the `cc` crate, and `tikv-jemalloc-sys`, which runs the configure script
## and `make` of the jemalloc it bundles. The other `-sys` crates in the
## lockfile (OpenSSL, libgit2, zlib, aws-lc, mimalloc) belong to other
## workspace members or to Windows and are not built for this command.
##
## ## What landing still has to show
##
## * The Rust release. Upstream's `rust-toolchain.toml` names 1.100.1 and the
##   workspace declares no `rust-version`; the catalog's newest Rust is
##   1.97.1, which is what `>=1.97` asks for, and 1.97 does not compile
##   2.6.10 (above). The floor has to rise with the catalog's Rust.
## * Source writes. The build scripts of the `biome_*_analyze` crates touch
##   rule-group files under their own `src/` (`fs::set_times`) to make cargo
##   rebuild them, while `cargo_package` declares the source tree read-only.
## * Link-time optimization. Upstream's `.cargo/config.toml` sets
##   `[profile.release] lto = true`; cargo reads it only when it runs inside
##   the source tree, so whether this build is a fat-LTO one depends on the
##   directory the constructor runs cargo from. nixpkgs limits its test
##   builds to two jobs because each fat-LTO link takes 8 to 10 GB of memory.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/bi/biome/package.nix` at
## `addf7cf5f383a3101ecfba091b98d0a1263dc9b8` (2.3.8, the catalog's pinned
## nixpkgs) and at `f13cc2263db2091fb4650f8029eb334455cbde33` (2.6.8). Spack
## has no biome package (spack-packages at
## `6421b5b7866b8e356568a1fa2b7f83634cb27cb6`). Mirrored: `-p biome_cli` and
## `BIOME_VERSION`. Not mirrored, each for the reason given:
##
## * nixpkgs' `libgit2`, `zlib` and `rust-jemalloc-sys` build inputs. The
##   2.6.10 command links neither libgit2 nor zlib on Linux, and this recipe
##   builds the jemalloc `tikv-jemalloc-sys` bundles rather than a separate
##   jemalloc package.
## * The `configuration_schema.json` nixpkgs installs as `share/schema.json`,
##   and its test run: `cargo_package` installs the command only.
##
## ## What the version pins
##
## 2.6.10, the same version `packages/interfaces/biome` fetches as a release
## binary: an alternative realization of one package, not a second package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  BiomeVersion* = "2.6.10"
  BiomeSourceUrl* =
    "https://github.com/biomejs/biome/archive/refs/tags/@biomejs/biome@" &
    BiomeVersion & ".tar.gz"
  BiomeSourceSha256* =
    "a506b66b050358b98cc55b1de030557a455d5fbd323c7fc82c9bd2a09607fff7"
  BiomeBuildEnv* = @[("BIOME_VERSION", BiomeVersion)]

package biomeSource:
  versions:
    "2.6.10":
      sourceRevision = "@biomejs/biome@" & BiomeVersion
      sourceUrl = BiomeSourceUrl
      sourceRepository = "https://github.com/biomejs/biome.git"

  fetch:
    url: BiomeSourceUrl
    sha256: BiomeSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain.
    "cargo >=1.97"
    "rustc >=1.97"
    # The vendor step clones the React compiler's repository for the twelve
    # `react_compiler*` crates the closure takes from it.
    "git"
    when not defined(windows):
      # `ring` compiles C through the `cc` crate, and `tikv-jemalloc-sys`
      # configures and builds jemalloc with the C compiler and `make`. On
      # Windows the command uses mimalloc instead, compiled by `cc` with the
      # ambient MSVC.
      "gcc >=11"
      "make"

  config:
    discard

  executable biome:
    discard

  build:
    setCurrentOwningPackageOverride("biomeSource")
    try:
      let pkg = cargo_package(package = "biome_cli",
                              installPath = "crates/biome_cli",
                              extraEnv = BiomeBuildEnv)
      discard pkg.executable("biome")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
