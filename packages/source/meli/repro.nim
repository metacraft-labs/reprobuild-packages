## `meli` from source: a terminal mail client, on the catalog's OpenSSL and
## SQLite.
##
## meli 0.9.0 (2026-11-01), the `meli` crate as published on crates.io. It
## carries upstream's `Cargo.lock`, which takes `melib`, the mail library,
## from crates.io at the same version.
##
## Not built.
##
## ## Source and sha256
##
## The crate's sha256 is the checksum the crates.io index publishes for
## `meli 0.9.0`; it matched the bytes downloaded from the URL below on
## 2026-12-10. The crate's files are those of tag `v0.9.0` (commit
## a8da0b6c3be6ec2ccd306ec5ba1fe3c97a986bcd), apart from Cargo's generated
## files.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of that
## `Cargo.lock` (443, all from crates.io), generated with
## `nim r tools/cargo_vendor_manifest.nim <Cargo.lock>`. The build is
## `--locked --offline`.
##
## ## Features, and the libraries linked
##
## Upstream's default features are `sqlite3`, `notmuch`, `smtp`, `http`,
## `dbus-notifications`, `gpgme`, `sequoia`, `cli-docs`, `jmap` and
## `static`. The recipe builds without them and asks for:
##
## * `sqlite3`, `smtp`, `http`, `jmap`, `gpgme` and `notmuch` as upstream
##   does. gpgme and notmuch are loaded with `dlopen` when an account uses
##   them, so neither is a build dependency.
## * `dbus-notifications` with `dbus-static`, `http-static` and
##   `libz-static`: libdbus, curl (with nghttp2) and zlib are compiled from
##   the sources their `-sys` crates bundle, as upstream's `static` feature
##   does. melib's default features (IMAP, NNTP, Maildir, mbox, SMTP,
##   WebDAV) stay on, so curl is always part of the build.
##
## Left out: `sequoia` needs capnproto and libclang at build time, and
## `cli-docs` needs mandoc; the catalog has neither. Without `cli-docs`,
## `meli man` cannot print the manual pages built into the executable.
##
## OpenSSL is the sibling `packages/source/openssl` recipe, not the copy
## upstream's `tls-static` would build: `OPENSSL_NO_VENDOR=1` and
## `OPENSSL_DIR` point `openssl-sys` at it. SQLite is the sibling
## `packages/source/sqlite` recipe: `sqlite3` always asks for the bundled
## amalgamation, and `LIBSQLITE3_SYS_USE_PKG_CONFIG=1` makes
## `libsqlite3-sys` link the sibling's library instead, found through
## `SQLITE3_LIB_DIR`. Both are linked as shared libraries, so they are run
## time dependencies too.
##
## `build.rs` regenerates `src/conf/overrides.rs` inside the extracted
## source on every build. The engine records that as a write to the source
## tree, which keeps the result local rather than publishable.
##
## ## Configuration
##
## nixpkgs' `pkgs/by-name/me/meli/package.nix` takes `withNotmuch ? true`,
## which puts notmuch on the wrapped executable's library path. It is
## mirrored by the `notmuch` configurable, default on, which keeps or drops
## the notmuch backend (the `notmuch` feature). The configurable does not
## add notmuch to any library path: libnotmuch is found where the system
## keeps it, or through the account's `library_file_path` setting.
##
## ## Prior art
##
## nixpkgs builds the tag's tree with upstream's default features and
## `OPENSSL_NO_VENDOR = 1`, so it links its OpenSSL and builds SQLite,
## libdbus, curl and zlib from the bundled sources; it has capnproto,
## mandoc and libclang, so `sequoia` and `cli-docs` stay on there. It also
## installs the manual pages and generated shell completions, and wraps
## the executable so gpgme and notmuch are found. This recipe installs the
## executable alone. Spack does not package meli.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  MeliVersion* = "0.9.0"
  MeliCrateUrl* =
    "https://static.crates.io/crates/meli/meli-" & MeliVersion & ".crate"
  MeliCrateSha256* =
    "fa42190cf71be36e1c9cb1bb85626781a67200b31a07ba3002cf9854ed5117df"
  MeliSourceRevision* = "v" & MeliVersion
  MeliSourceRepository* = "https://git.meli-email.org/meli/meli.git"
  MeliNotmuchConfigKey* = "package.meliSource.notmuch"
    ## The key of the `notmuch` configurable the `config:` block declares.
  MeliBaseFeatures* = [
    "sqlite3", "smtp", "http", "jmap", "gpgme", "dbus-notifications",
    "dbus-static", "http-static", "libz-static",
  ]
  OpensslRecipe = "openssl"
  SqliteRecipe = "sqlite"
  MeliNativeBuildDeps* = [
    "cargo >=1.88",
    "rustc >=1.88",
    "gcc >=11",
    "pkg-config",
  ]
  MeliBuildDeps* = [
    "openssl >=3.0",
    "sqlite >=3.40",
  ]

proc meliCargoFeatures*(notmuch: bool = true): seq[string] =
  ## The `--features` list, for the `notmuch` setting.
  result = @MeliBaseFeatures
  if notmuch:
    result.add("notmuch")

proc meliBuildEnv*(opensslPrefix, sqliteLibDir: string):
    seq[(string, string)] =
  ## Points `openssl-sys` and `libsqlite3-sys` at the sibling recipes.
  @[
    ("OPENSSL_NO_VENDOR", "1"),
    ("OPENSSL_DIR", opensslPrefix),
    ("LIBSQLITE3_SYS_USE_PKG_CONFIG", "1"),
    ("SQLITE3_LIB_DIR", sqliteLibDir),
  ]

package meliSource:
  versions:
    "0.9.0":
      sourceRevision = MeliSourceRevision
      sourceUrl = MeliCrateUrl
      sourceRepository = MeliSourceRepository

  fetch:
    url: MeliCrateUrl
    sha256: MeliCrateSha256
    # A crate wraps its tree in one `<name>-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain, at the crate's `rust-version`.
    "cargo >=1.88"
    "rustc >=1.88"
    # curl, nghttp2, libdbus and zlib are compiled through the `cc` crate.
    "gcc >=11"
    # `libsqlite3-sys` asks pkg-config for the sibling SQLite.
    "pkg-config"

  buildDeps:
    "openssl >=3.0"
    "sqlite >=3.40"

  config:
    ## The notmuch backend, as nixpkgs' `withNotmuch`.
    notmuch: bool = true

  executable meli:
    discard

  build:
    setCurrentOwningPackageOverride("meliSource")
    try:
      let pkg = cargo_package(
        features = meliCargoFeatures(
          readConfigurable[bool](MeliNotmuchConfigKey)),
        noDefaultFeatures = true,
        extraEnv = meliBuildEnv(
          sourcePackageInstallPath(OpensslRecipe, "usr"),
          sourcePackageInstallPath(SqliteRecipe, "usr", "lib")))
      discard pkg.executable("meli")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "openssl >=3.0"
    "sqlite >=3.40"
