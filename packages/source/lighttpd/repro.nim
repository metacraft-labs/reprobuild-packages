## lighttpd built from its upstream release with Meson.
##
## lighttpd is an event-driven web server: static files, FastCGI, SCGI, CGI
## and proxy back ends, TLS, compression through mod_deflate, rewrites and
## redirects, all configured from one `lighttpd.conf`. The recipe realizes
## the `lighttpd` interface.
##
## ## Source and digest
##
## 1.4.85, the newest release under `releases-1.4.x/` on
## download.lighttpd.net. The SHA-256 is the one upstream publishes beside
## the tarball in `lighttpd-1.4.85.sha256sum`; the bytes downloaded for this
## recipe matched it and upstream's `.sha512sum`, and nixpkgs pins the same
## digest for 1.4.85.
##
## Build status: not built.
##
## ## Build
##
## Upstream ships Meson, autotools, CMake and SCons builds; this recipe
## drives the Meson one, like the catalog's other Meson recipes. nixpkgs
## (`pkgs/by-name/li/lighttpd`) drives autotools with `--with-openssl` and
## builds against pcre2, zlib and OpenSSL; Spack's `lighttpd` package drives
## CMake against pcre and stops at 1.4.69. The dependency set follows
## nixpkgs, plus zstd: the catalog builds zstd from source, so mod_deflate
## can also answer `Accept-Encoding: zstd`.
##
## * PCRE2 (always): lighttpd's configuration conditionals and mod_rewrite
##   match with it.
## * OpenSSL (`tls`, on): builds the `mod_openssl` TLS module.
## * zlib (`deflateGzip`, on, upstream's default) and zstd (`deflateZstd`,
##   on, upstream's default is off): mod_deflate encodings.
## * xattr (`extendedAttributes`, off, as nixpkgs's `enableExtendedAttrs`):
##   the stat cache reads MIME types from extended attributes. glibc
##   provides `getxattr`, so it needs no further dependency.
##
## nixpkgs's other switches, all off by default there too, select modules
## whose libraries the catalog does not build: `enableMagnet` (Lua for
## mod_magnet), `enableLdap`, `enableDbi`, `enableMysql`, `enableSasl`,
## `enablePam` and `enableWebDAV` (libxml2 and SQLite for WebDAV
## properties). Dependency blocks are resolved when the recipe compiles, not
## from a configurable, so offering one of them would put its library in
## every build. They, and every other optional backend (brotli, bzip2,
## libdeflate, GnuTLS, mbedTLS, Nettle, NSS, wolfSSL, BoringSSL, Kerberos,
## MaxMindDB, PostgreSQL, FAM, libunwind, xxhash), are therefore pinned off
## on the Meson command line, so a library that happens to be on the build
## host cannot switch one on.
##
## The modules install under `lib/lighttpd/`; the binary looks there by
## default (`<prefix>/lib/lighttpd`), and `server.modules-dir` overrides
## it, for example when the install tree is run from where it was staged.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LighttpdVersion* = "1.4.85"
  LighttpdSourceUrl* =
    "https://download.lighttpd.net/lighttpd/releases-1.4.x/lighttpd-" &
    LighttpdVersion & ".tar.xz"
  LighttpdSourceSha256* =
    "18de51b393bac4a6827879e1a7ff377c169e414bae92cd245091d80fc2601d13"
  LighttpdSourceRepository* = "https://git.lighttpd.net/lighttpd/lighttpd1.4.git"

  LighttpdNativeBuildDeps* = [
    "meson >=0.47",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
  ]
  LighttpdBuildDeps* = [
    "pcre2 >=10.34",
    "openssl >=3.0",
    "zlib",
    "zstd",
  ]

  LighttpdTlsKey* = "package.lighttpdSource.tls"
  LighttpdDeflateGzipKey* = "package.lighttpdSource.deflateGzip"
  LighttpdDeflateZstdKey* = "package.lighttpdSource.deflateZstd"
  LighttpdExtendedAttributesKey* = "package.lighttpdSource.extendedAttributes"

  # Backends whose libraries the catalog does not build, pinned off.
  LighttpdPinnedOffOptions* = [
    "with_brotli=disabled",
    "with_bzip=disabled",
    "with_dbi=disabled",
    "with_libdeflate=disabled",
    "with_fam=disabled",
    "with_gnutls=false",
    "with_krb5=disabled",
    "with_ldap=disabled",
    "with_libunwind=disabled",
    "with_lua=false",
    "with_maxminddb=disabled",
    "with_mbedtls=false",
    "with_mysql=disabled",
    "with_nettle=false",
    "with_nss=false",
    "with_pam=disabled",
    "with_pgsql=disabled",
    "with_sasl=disabled",
    "with_webdav_props=disabled",
    "with_wolfssl=false",
    "with_boringssl=false",
    "with_xxhash=disabled",
  ]

func lighttpdMesonOptions*(tls: bool = true; deflateGzip: bool = true;
                           deflateZstd: bool = true;
                           extendedAttributes: bool = false): seq[string] =
  ## The `-D` options (without the `-D`, as `meson_package` takes them) for
  ## one choice of the recipe's configurables. Rendered by a function so the
  ## build and the tests cannot disagree.
  func feature(on: bool): string =
    if on: "enabled" else: "disabled"
  result = @[
    "with_pcre2=true",
    "with_openssl=" & $tls,
    "with_zlib=" & feature(deflateGzip),
    "with_zstd=" & feature(deflateZstd),
    "with_xattr=" & $extendedAttributes,
  ]
  for option in LighttpdPinnedOffOptions:
    result.add(option)

package lighttpdSource:
  versions:
    "1.4.85":
      sourceRevision = "lighttpd-" & LighttpdVersion
      sourceUrl = LighttpdSourceUrl
      sourceRepository = LighttpdSourceRepository

  fetch:
    url: LighttpdSourceUrl
    sha256: LighttpdSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.47"
    "ninja >=1.10"
    "gcc >=11"
    ## pcre2, OpenSSL, zlib and zstd are found through pkg-config.
    "pkg-config"

  buildDeps:
    "pcre2 >=10.34"
    "openssl >=3.0"
    "zlib"
    "zstd"

  config:
    ## Build `mod_openssl`, TLS through the catalog's OpenSSL. On, as
    ## nixpkgs builds it (`--with-openssl`).
    tls: bool = true
    ## gzip and deflate encodings in mod_deflate, through zlib. On, as
    ## upstream's Meson default.
    deflateGzip: bool = true
    ## zstd encoding in mod_deflate. On here; upstream's default is off.
    deflateZstd: bool = true
    ## Read MIME types from extended attributes in the stat cache. Off, as
    ## nixpkgs's `enableExtendedAttrs`.
    extendedAttributes: bool = false

  executable lighttpd:
    ## `sbin/lighttpd`, the server.
    discard

  # Backticks because the name carries a hyphen.
  executable `lighttpd-angel`:
    ## `sbin/lighttpd-angel`, the small supervisor that starts lighttpd
    ## and restarts it on SIGHUP.
    discard

  build:
    setCurrentOwningPackageOverride("lighttpdSource")
    try:
      let pkg = meson_package(srcDir = "./src",
        configureOptions = lighttpdMesonOptions(
          tls = readConfigurable[bool](LighttpdTlsKey),
          deflateGzip = readConfigurable[bool](LighttpdDeflateGzipKey),
          deflateZstd = readConfigurable[bool](LighttpdDeflateZstdKey),
          extendedAttributes =
            readConfigurable[bool](LighttpdExtendedAttributesKey)))
      discard pkg.executable("lighttpd")
      discard pkg.executable("lighttpd-angel")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "pcre2 >=10.34"
    "openssl >=3.0"
    "zlib"
    "zstd"
