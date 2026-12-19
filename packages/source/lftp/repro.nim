## `lftp` from source: the scriptable FTP, FTPS, SFTP (through `ssh`),
## HTTP(S) and BitTorrent client, with `mirror` for whole-tree transfers.
##
## Built in the cloud sandbox (V2): `repro build packages/source/lftp`
## (PATH tool profile; openssl, readline, ncurses, zlib and ca-certificates
## from their catalog source recipes) produced an `lftp` reporting
## `Version 4.9.3` and `Libraries used: OpenSSL, Readline, zlib`, linked
## against the catalog's split `libtinfow`. It downloaded a file served by
## this catalog's `miniserve` intact. `make install` also installs
## `lftpget`, a shell script.
##
## ## Source
##
## lftp 4.9.3, upstream's newest release, from upstream's own download area
## (https://lftp.yar.ru/ftp/). Upstream publishes an MD5 list
## (`lftp-4.9.3.md5sum`) and a detached signature (`lftp-4.9.3.tar.xz.asc`)
## but no SHA-256, so the SHA-256 below was computed over the downloaded
## bytes (2026-12-10); the same bytes match upstream's MD5, verify against
## the signature of Alexander V. Lukyanov
## (C027FA3148652A5513036413A824BB69F2A99A18), and equal the hash nixpkgs
## pins for this tarball.
##
## ## Features
##
## nixpkgs (`pkgs/by-name/lf/lftp`) configures `--with-openssl`,
## `--with-readline`, `--with-zlib` and `--without-expat`; Spack's `lftp`
## (no variants) the same libraries plus expat. This recipe follows nixpkgs:
## TLS from OpenSSL rather than lftp's default GnuTLS (configure's
## `--with-openssl` also turns GnuTLS off), line editing from readline, and
## no expat, which lftp uses only to parse WebDAV (PROPFIND) directory
## listings over HTTP; plain HTTP index pages are parsed without it.
## libidn2 (internationalized host names) and NLS are off: neither is
## needed for transfers, and nixpkgs' libidn2 and gettext are not catalog
## dependencies here.
##
## lftp's configure looks for readline, OpenSSL and zlib only under
## `/usr/local` and `/usr` unless it is given a prefix, so each is passed
## the install root of the catalog package. Its terminfo probe searches
## `libtinfo`, `libcurses` and `libncurses`; the catalog's ncurses is the
## wide-character build (`libtinfow`), so `LIBS=-ltinfow` satisfies the
## probe up front, the way the nano and procps recipes do.
##
## ## Certificate authorities
##
## lftp verifies the server's certificate on HTTPS and FTPS against
## `ssl:ca-file`. Its GnuTLS build fills an empty `ssl:ca-file` from a list
## of well-known bundle paths, but its OpenSSL build does not: it falls back
## to OpenSSL's own default locations, which for the catalog's OpenSSL
## (`--openssldir=/etc/ssl`) are `/etc/ssl/cert.pem` and the hashed files in
## `/etc/ssl/certs`. The catalog's `ca-certificates` installs neither; it
## installs `/etc/ssl/certs/ca-certificates.crt`. `LftpCaFilePatches` makes
## that bundle `ssl:ca-file`'s default (in `src/resource.cc`), so the
## certificate check finds the catalog's authorities. A user setting still
## overrides it, and where the file is missing lftp warns and falls back to
## OpenSSL's default locations.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  LftpVersion* = "4.9.3"
  LftpSourceUrl* = "https://lftp.yar.ru/ftp/lftp-" & LftpVersion & ".tar.xz"
  LftpSourceSha256* =
    "96e7199d7935be33cf6b1161e955b2aab40ab77ecdf2a19cea4fc1193f457edc"
  LftpCaFile* = "/etc/ssl/certs/ca-certificates.crt"
    ## The bundle the catalog's `ca-certificates` installs.
  LftpCaFilePatches* = [
    # `ssl:ca-file` defaults to the catalog's bundle (see the header). The
    # pattern matches one line of the 4.9.3 `src/resource.cc`; the second
    # command stops the build if it no longer does.
    "sed -i 's|^\\( *{\"ssl:ca-file\",[[:space:]]*\\)\"\",|\\1\"" & LftpCaFile &
      "\",|' ./src/src/resource.cc",
    "grep -q '{\"ssl:ca-file\",[[:space:]]*\"" & LftpCaFile &
      "\",' ./src/src/resource.cc",
  ]

proc lftpConfigureOptions*(opensslPrefix, readlinePrefix,
                           zlibPrefix: string): seq[string] =
  ## The configure flags for the given dependency prefixes.
  @[
    "--with-openssl=" & opensslPrefix,
    "--without-gnutls",
    "--with-readline=" & readlinePrefix,
    "--with-zlib=" & zlibPrefix,
    "--without-expat",
    "--without-libidn2",
    "--disable-nls",
    "--without-libiconv-prefix",
    "--without-libintl-prefix",
    "--disable-static",
    "LIBS=-ltinfow",
  ]

package lftpSource:
  versions:
    "4.9.3":
      sourceRevision = "v" & LftpVersion
      sourceUrl = LftpSourceUrl
      sourceRepository = "https://github.com/lavv17/lftp"

  fetch:
    url: LftpSourceUrl
    sha256: LftpSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "make"
    # C and C++: lftp is written in C++.
    "gcc >=11"
    "pkg-config"
    "awk"
    "sed"
    "grep"
    "diff"
    "cmp"

  buildDeps:
    "openssl"
    "readline"
    "ncurses"
    "zlib"

  config:
    discard

  executable lftp:
    discard

  build:
    setCurrentOwningPackageOverride("lftpSource")
    try:
      let opts = lftpConfigureOptions(
        opensslPrefix = sourcePackageInstallRoot("openssl") & "/usr",
        readlinePrefix = sourcePackageInstallRoot("readline") & "/usr",
        zlibPrefix = sourcePackageInstallRoot("zlib") & "/usr")
      let pkg = autotools_package(srcDir = "./src", configureOptions = opts,
                                  srcPatches = @LftpCaFilePatches)
      discard pkg.executable("lftp")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ca-certificates"
    "openssl"
    "readline"
    "ncurses"
    "zlib"
