## `aria2` from source: the segmented HTTP(S)/FTP, BitTorrent and Metalink
## downloader (`aria2c`).
##
## Built in the cloud sandbox (V2): `repro build packages/source/aria2`
## (PATH tool profile; openssl, libxml2, sqlite, zlib and ca-certificates
## from their catalog source recipes) produced an `aria2c` reporting
## `aria2 version 1.37.0` with BitTorrent, HTTPS, Metalink and XML-RPC
## enabled, compiled against those four libraries. It downloaded a file
## served by this catalog's `miniserve` and `dufs` intact.
##
## ## Source
##
## aria2 1.37.0, upstream's newest release, from the release asset
## `aria2-1.37.0.tar.xz`, which carries the generated `configure` (the tag
## archive does not). Upstream publishes no checksum for it; the SHA-256
## below was computed over bytes downloaded from the release (2026-12-10).
## The `.tar.gz` asset of the same release, downloaded the same way, hashes
## to the digest Spack records for 1.37.0, so the release was not
## re-rolled.
##
## ## Features
##
## The dependency set the catalog asks of a downloader: OpenSSL for TLS,
## BitTorrent's crypto and message digests; libxml2 for Metalink and
## XML-RPC; SQLite for loading Firefox/Chromium cookie stores; zlib for
## gzip content encoding. c-ares (asynchronous DNS) and libssh2 (SFTP) are
## off.
##
## Prior art: nixpkgs (`pkgs/by-name/ar/aria2`) builds against GnuTLS with
## c-ares and libssh2. Spack's `aria2` (no variants) declares libgcrypt,
## c-ares and libssh2 and no TLS library; aria2's configure uses libgcrypt
## only when OpenSSL is absent. This recipe uses OpenSSL, the TLS library the rest of
## the catalog's network clients (curl, Python) link, and leaves c-ares and
## libssh2 out because neither is a catalog package; both stay available as
## a later dependency. aria2's configure tries GnuTLS before OpenSSL, so
## `--without-gnutls` is passed even though no GnuTLS is declared, to keep
## the choice from depending on the host.
##
## Like nixpkgs and the catalog's curl, the default CA bundle is the
## distribution path `/etc/ssl/certs/ca-certificates.crt`, which the
## `ca-certificates` runtime dependency provides.
##
## ## Configuration
##
## `bittorrent` and `metalink` (both on, upstream's defaults) map to
## `--disable-bittorrent` / `--disable-metalink` when turned off, for a
## plain HTTP/FTP downloader. Neither changes the dependency set: libxml2
## also serves XML-RPC, and OpenSSL TLS.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Aria2Version* = "1.37.0"
  Aria2SourceUrl* = "https://github.com/aria2/aria2/releases/download/" &
    "release-" & Aria2Version & "/aria2-" & Aria2Version & ".tar.xz"
  Aria2SourceSha256* =
    "60a420ad7085eb616cb6e2bdf0a7206d68ff3d37fb5a956dc44242eb2f79b66b"
  Aria2BittorrentConfigKey* = "package.aria2Source.bittorrent"
  Aria2MetalinkConfigKey* = "package.aria2Source.metalink"

proc aria2ConfigureOptions*(bittorrent: bool = true;
                            metalink: bool = true): seq[string] =
  ## The configure flags, rendered from the two configurables so the build
  ## and the contract test cannot disagree.
  result = @[
    # TLS, crypto and digests from OpenSSL. configure probes AppleTLS,
    # WinTLS and GnuTLS before OpenSSL; rule each out explicitly.
    "--with-openssl",
    "--without-gnutls",
    "--without-appletls",
    "--without-wintls",
    "--without-libnettle",
    "--without-libgmp",
    "--without-libgcrypt",
    # Metalink and XML-RPC through libxml2, not expat.
    "--with-libxml2",
    "--without-libexpat",
    "--with-sqlite3",
    "--with-libz",
    "--without-libcares",
    "--without-libssh2",
    "--without-libuv",
    "--without-tcmalloc",
    "--without-jemalloc",
    "--disable-nls",
    "--with-ca-bundle=/etc/ssl/certs/ca-certificates.crt",
  ]
  if not bittorrent:
    result.add("--disable-bittorrent")
  if not metalink:
    result.add("--disable-metalink")

proc aria2RequestedOptions*(): seq[string] =
  ## The configure flags for this build's configurables.
  aria2ConfigureOptions(
    bittorrent = readConfigurable[bool](Aria2BittorrentConfigKey),
    metalink = readConfigurable[bool](Aria2MetalinkConfigKey))

package aria2Source:
  versions:
    "1.37.0":
      sourceRevision = "release-" & Aria2Version
      sourceUrl = Aria2SourceUrl
      sourceRepository = "https://github.com/aria2/aria2"

  fetch:
    url: Aria2SourceUrl
    sha256: Aria2SourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "make"
    # C and C++11: aria2 is C++ with a bundled C library (wslay).
    "gcc >=11"
    # Every library is found through PKG_CHECK_MODULES.
    "pkg-config"
    "awk"
    "sed"
    "grep"
    "diff"
    "cmp"

  buildDeps:
    "openssl"
    "libxml2"
    "sqlite"
    "zlib"

  config:
    bittorrent: bool = true
    metalink: bool = true

  executable aria2c:
    discard

  build:
    setCurrentOwningPackageOverride("aria2Source")
    try:
      let pkg = autotools_package(srcDir = "./src",
        configureOptions = aria2RequestedOptions())
      discard pkg.executable("aria2c")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ca-certificates"
    "openssl"
    "libxml2"
    "sqlite"
    "zlib"
