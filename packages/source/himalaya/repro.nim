## `himalaya` from source: the Pimalaya command-line mail client.
##
## Himalaya 3.0.0 (2026-11-26), the `himalaya` crate as published on
## crates.io, built with upstream's default Cargo features. Those use rustls
## on the `ring` backend for every TLS connection, so no OpenSSL is linked.
##
## Built from this recipe: a path-mode `repro build` on Linux
## x86_64 on 2026-12-10 with Rust 1.97; `himalaya --version` printed
## `himalaya v3.0.0 ... +rustls-ring ...` and the executable links only
## libc, libm and libgcc_s.
##
## ## Source and sha256
##
## The crate's sha256 is the checksum the crates.io index publishes for
## `himalaya 3.0.0`; it matched the bytes downloaded from the URL below on
## 2026-12-10. The crate carries upstream's `Cargo.lock`.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of that
## `Cargo.lock` (279, all from crates.io), generated with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. The build is
## `--locked --offline`. Three crates compile C with the `cc` crate: `ring`,
## `blake3` and `libsqlite3-sys`; the last builds the SQLite amalgamation it
## bundles, because the default `vendored` feature asks for it. `openssl-sys`
## and `aws-lc-sys` are in the lock file for the non-default `native-tls`
## and `rustls-aws` features and are not built.
##
## ## Version stamp
##
## `build.rs` stamps `himalaya --version` with `GIT_DESCRIBE` and `GIT_REV`
## when they are set, and asks git otherwise. The recipe sets them to the
## release tag and its commit, so the stamp names the release rather than
## `unknown`.
##
## ## Configuration
##
## nixpkgs' `pkgs/by-name/hi/himalaya/package.nix` (and the `package.nix`
## upstream ships in the crate) take `buildFeatures ? [ ]` and
## `buildNoDefaultFeatures ? false`. They are mirrored here, with the same
## defaults, as the `features` and `noDefaultFeatures` configurables. The
## features offered are upstream's except `native-tls` and `rustls-aws`,
## which need OpenSSL and AWS-LC, build dependencies this recipe does not
## declare. nixpkgs' `installManPages` and `installShellCompletions` run the
## built binary to generate the manual pages and shell completions; this
## recipe installs the executable alone. Spack does not package himalaya.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  HimalayaVersion* = "3.0.0"
  HimalayaCrateUrl* =
    "https://static.crates.io/crates/himalaya/himalaya-" & HimalayaVersion &
    ".crate"
  HimalayaCrateSha256* =
    "1327344fb66932bb9b3f56651b795cdcb40c1e41e1caab2527a48e81f4331232"
  HimalayaSourceRevision* = "v" & HimalayaVersion
  HimalayaSourceCommit* = "24f28e0f0a98d646cc72f68680891e8e1aa5ff29"
    ## The commit tag `v3.0.0` points to.
  HimalayaSourceRepository* = "https://github.com/pimalaya/himalaya.git"
  HimalayaFeaturesConfigKey* = "package.himalayaSource.features"
  HimalayaNoDefaultFeaturesConfigKey* =
    "package.himalayaSource.noDefaultFeatures"
  HimalayaOfferedFeatures* = [
    "rustls-ring", "imap", "smtp", "jmap", "gmail", "msgraph", "maildir",
    "mbox", "sieve", "pimdir", "vendored",
  ]
    ## Upstream's features this recipe can build. `native-tls` and
    ## `rustls-aws` are left out; see the header.
  HimalayaBuildEnv* = [
    ("GIT_DESCRIBE", HimalayaSourceRevision),
    ("GIT_REV", HimalayaSourceCommit),
  ]

proc himalayaCargoFeatures*(requested: seq[string]): seq[string] =
  ## The `--features` list for the `features` configurable. A feature this
  ## recipe cannot build is refused here rather than failing inside cargo.
  for feature in requested:
    if feature notin HimalayaOfferedFeatures:
      raise newException(ValueError, "himalaya: feature '" & feature &
        "' is not offered by this recipe; offered: " &
        $HimalayaOfferedFeatures)
    result.add(feature)

package himalayaSource:
  versions:
    "3.0.0":
      sourceRevision = HimalayaSourceRevision
      sourceUrl = HimalayaCrateUrl
      sourceRepository = HimalayaSourceRepository

  fetch:
    url: HimalayaCrateUrl
    sha256: HimalayaCrateSha256
    # A crate wraps its tree in one `<name>-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain, at the crate's `rust-version`.
    "cargo >=1.89"
    "rustc >=1.89"
    when not defined(windows):
      # `ring`, `blake3` and the bundled SQLite compile C through the `cc`
      # crate. On the msvc target `cc` resolves `cl.exe` from the ambient
      # MSVC environment, so this entry would be an unused install there.
      "gcc >=11"

  config:
    ## Extra Cargo features, as nixpkgs' `buildFeatures`.
    features: seq[string] = @[]
    ## Leave upstream's default features off, as nixpkgs'
    ## `buildNoDefaultFeatures`.
    noDefaultFeatures: bool = false

  executable himalaya:
    discard

  build:
    setCurrentOwningPackageOverride("himalayaSource")
    try:
      let pkg = cargo_package(
        features = himalayaCargoFeatures(
          readConfigurable[seq[string]](HimalayaFeaturesConfigKey)),
        noDefaultFeatures =
          readConfigurable[bool](HimalayaNoDefaultFeaturesConfigKey),
        extraEnv = @HimalayaBuildEnv)
      discard pkg.executable("himalaya")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
