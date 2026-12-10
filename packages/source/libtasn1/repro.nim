## `libtasn1` from source: GNU Libtasn1, the ASN.1 DER/BER library.
##
## GnuTLS parses certificates, keys and PKCS structures with it. GnuTLS
## 3.8.14 removed the copy it used to bundle (`--with-included-libtasn1`), so
## the sibling `packages/source/gnutls` recipe links this one.
##
## libtasn1 4.21.0 (2026-01-08) is the current stable release. It fixes
## CVE-2025-13151 (a stack-based buffer overflow); 4.20.0 fixed
## CVE-2024-12133, which GnuTLS's advisory GNUTLS-SA-2025-02-07 asks
## builds to pick up.
##
## ## Source and sha256
##
## The release tarball from ftp.gnu.org. Its detached OpenPGP signature
## (`.sig`) verifies against Simon Josefsson's key
## `B1D2 BD13 75BE CB78 4CF4  F8C4 D73C F638 C53C 06BE` (signing subkey
## `A3CC 9C87 0B9D 310A BAD4  CF2F 5172 2B08 FE47 45A2`) as published in the
## GNU keyring (https://ftp.gnu.org/gnu/gnu-keyring.gpg). The signature was
## made on 2026-01-08, within that key's validity (the copy in the keyring
## expired on 2026-11-18). The sha256 below was computed over the verified
## bytes.
##
## ## Configure options
##
## * `--disable-static`: the shared library only, as the catalog's other
##   from-source libraries.
## * `--disable-doc`: skips the GTK-Doc and Texinfo manuals and the examples.
##
## The release tarball ships its generated parser and `configure`, so the
## build needs no bison, autoconf or help2man. `asn1Parser`, `asn1Coding` and
## `asn1Decoding` are installed as upstream builds them.
##
## Configure touches `NEWS.md` and the Texinfo manual in the source tree
## to a fixed time (upstream's reproducible-build step); it changes no
## content. It does so unconditionally, so the build allows writes to the
## source tree (`allowSourceWrites`, as alsa-lib and grep do); with the
## source tree read-only the configure step is refused.
##
## ## Prior art
##
## Nixpkgs `pkgs/by-name/li/libtasn1/package.nix` builds the same tarball
## (same sha256) with no configure flags, texinfo and perl for the manual,
## and the test suite on. Spack's `libtasn1/package.py` lists 4.21.0 with
## the same sha256 and configures with only `--disable-dependency-tracking
## --disable-silent-rules`. Neither offers build options, so this recipe
## offers none; it differs only in leaving out the manuals and the static
## archive, as the catalog's other from-source libraries do. Upstream
## development moved to Codeberg; the tag is the same object there as on
## the GitLab mirror.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Libtasn1Version* = "4.21.0"
  Libtasn1SourceUrl* =
    "https://ftp.gnu.org/gnu/libtasn1/libtasn1-" & Libtasn1Version & ".tar.gz"
  Libtasn1SourceHash* =
    "1d8a444a223cc5464240777346e125de51d8e6abf0b8bac742ac84609167dc87"
  Libtasn1SourceRevision* = "v" & Libtasn1Version
  Libtasn1SourceRepository* = "https://codeberg.org/libtasn1/libtasn1"
  Libtasn1NativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "make",
    "gcc >=11",
  ]
  Libtasn1ConfigureOptions* = [
    "--disable-static",
    "--disable-doc",
  ]

package libtasn1Source:
  versions:
    "4.21.0":
      sourceRevision = Libtasn1SourceRevision
      sourceUrl = Libtasn1SourceUrl
      sourceRepository = Libtasn1SourceRepository

  fetch:
    url: Libtasn1SourceUrl
    sha256: Libtasn1SourceHash
    # The tarball wraps its tree in one `libtasn1-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    ## The release `configure` and `config.status` run awk, cmp and diff.
    "awk"
    "cmp"
    "diff"
    "make"
    "gcc >=11"

  config:
    discard

  library libTasn1:
    ## `libtasn1.so.6`, with `libtasn1.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("libtasn1Source")
    try:
      # configure stamps two files of the source tree (see the header), so
      # the source tree cannot be read-only for it.
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @Libtasn1ConfigureOptions,
        allowSourceWrites = true)
      discard pkg.library("libTasn1")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
