## `zola` from source.
##
## The package this realizes is `zola` (`packages/interfaces/zola`).
##
## ## What the version pins, and where the digest comes from
##
## 0.23.6, the latest stable release. Zola is not published on crates.io
## (the `zola` crate there is an unrelated, yanked placeholder), and
## upstream publishes no source archive or checksum of its own, so the
## source is a `git archive` of the commit the `v0.23.6` tag names (a
## lightweight tag). The SHA-256 is of that archive, computed here from a
## clone of the tag: `git archive --format=tar` of the commit gave the same
## bytes with git 2.43 and 2.56. The tree carries upstream's `Cargo.lock`;
## `cargo-vendor.manifest` beside this file pins every crate of it (665,
## all from crates.io), generated with `nim r tools/cargo_vendor_manifest.nim`.
##
## ## Features, as configuration values
##
## Upstream's own release builds, Nixpkgs and Spack (which has no zola
## package) add no feature. The two optional ones are search-index
## tokenizers for Chinese and Japanese content, `indexing-zh` and
## `indexing-ja`; they are the `indexingZh` and `indexingJa` configuration
## values below, off by default.
##
## ## TLS and the C in the closure
##
## Zola's HTTP client (the link checker, theme downloads) is `reqwest` with
## its default `rustls` backend, whose crypto provider is `aws-lc-rs`; there
## is no OpenSSL in the closure. The crates that compile C through the `cc`
## crate are `aws-lc-sys`, `ring`, `libwebp-sys` (image processing),
## `onig_sys` (the Oniguruma regex engine of the syntax highlighter),
## `zstd-sys` and `alloca`. Nixpkgs links system `aws-lc`, `oniguruma` and
## `zstd` instead (`RUSTONIG_SYSTEM_LIBONIG`); this recipe builds the copies
## the crates bundle, because the catalog has no `oniguruma` or `aws-lc`
## package and the crates' own build is what upstream's release binaries
## use. Hence `gcc`.
##
## Build status: built in the cloud sandbox (V2), 2026-12-10:
## `repro build packages/source/zola --tool-provisioning=path` with
## reprobuild 0.2.38 and rustc/cargo 1.97 from the host, 665 crates vendored
## and compiled offline in 1389 s on 4 cores; the executable reports
## `zola 0.23.6` and builds a one-page site. That build is what showed the
## vendor step needs `tar` and `gzip` declared (see `nativeBuildDeps:`).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ZolaVersion* = "0.23.6"
  ZolaGitUrl* = "https://github.com/getzola/zola.git"
  ZolaCommit* = "1969d846a7ca7536dc547da500bcf9be9c631f40"
    ## The commit tag `v0.23.6` names.
  ZolaArchiveSha256* =
    "e258c7792a008d5d44382c38b4358b8f6be4f2aee83750ac3eff048bfb17eba5"
    ## sha256 of `git archive --format=tar <ZolaCommit>`.
  IndexingZhConfigKey* = "package.zolaSource.indexingZh"
  IndexingJaConfigKey* = "package.zolaSource.indexingJa"

func zolaFeatures*(indexingZh, indexingJa: bool): seq[string] =
  ## The cargo features the configuration values add to upstream's
  ## (empty) default set.
  if indexingZh:
    result.add("indexing-zh")
  if indexingJa:
    result.add("indexing-ja")

package zolaSource:
  versions:
    "0.23.6":
      sourceRevision = ZolaCommit
      sourceUrl = ZolaGitUrl
      sourceRepository = ZolaGitUrl

  fetch:
    gitUrl: ZolaGitUrl
    gitRevision: ZolaCommit
    sha256: ZolaArchiveSha256
    # `git archive` has no top-level directory: the workspace root lands at
    # `src/` as is.
    extractStrip: 0

  nativeBuildDeps:
    "cargo >=1.94"
    "rustc >=1.94"
    # The C of `aws-lc-sys`, `ring`, `libwebp-sys`, `onig_sys`, `zstd-sys`
    # and `alloca`, compiled by the `cc` crate; also the linker.
    "gcc >=11"
    # The vendor step unpacks the `.crate` gzip tarballs, and tar execs
    # gzip. A crates.io source brings both in through its own fetch; a
    # `git archive` source is a plain tar, so they are named here.
    "tar"
    "gzip"

  config:
    ## The Chinese tokenizer for the search index (upstream's
    ## `indexing-zh` feature, off by default).
    indexingZh: bool = false
    ## The Japanese tokenizer for the search index (upstream's
    ## `indexing-ja` feature, off by default).
    indexingJa: bool = false

  executable zola:
    discard

  build:
    setCurrentOwningPackageOverride("zolaSource")
    try:
      let pkg = cargo_package(
        features = zolaFeatures(
          readConfigurable[bool](IndexingZhConfigKey),
          readConfigurable[bool](IndexingJaConfigKey)))
      discard pkg.executable("zola")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
