## Privoxy built from its upstream release tarball.
##
## Privoxy is a non-caching web proxy that filters content (ads, tracking
## headers, banners) by action and filter files, and with OpenSSL can
## inspect HTTPS. It is the daemon `privoxy` plus its configuration tree.
##
## The archive is the release source tarball on SourceForge, the location
## upstream publishes releases to (Nixpkgs fetches the same path through
## its SourceForge mirror). Its SHA-256 was computed over bytes downloaded
## from it (2026-12-10) and equals the hash Nixpkgs records for the same
## file; upstream publishes a detached GPG signature beside it, which
## verifies against the maintainer's release key, but no checksum file.
##
## The tarball ships `configure.in` and `GNUmakefile.in` but neither a
## generated `configure` nor `config.h.in`, so the recipe regenerates them
## first with `autoheader` and `autoconf`, as upstream's INSTALL describes
## (Nixpkgs runs autoreconf for the same reason). The generated
## `GNUmakefile` has no VPATH support, so the build runs in the source tree
## (`buildDir = "src"`), with `GNUmakefile` and `config.h` as the configure
## outputs.
##
## `--sysconfdir=/etc/privoxy` and `--localstatedir=/var` are the system
## paths: the configuration, actions, filters and templates install under
## `/etc/privoxy`. The install step also creates an empty log file under
## `/var/log/privoxy`; the recipe removes the staged `var` tree afterwards,
## as Nixpkgs does. `STRIP=` keeps the install from stripping the binary,
## as in Nixpkgs.
##
## PCRE2 is mandatory (Privoxy links `libpcre2-8` and `libpcre2-posix`);
## zlib backs filtering and recompressing compressed content; OpenSSL backs
## HTTPS inspection.
##
## Options (`config:` below), each rendered by `privoxyConfigureOptions`,
## default to the configure flags Nixpkgs passes:
## `httpsInspection` (`--with-openssl`), `compression`
## (`--enable-compression`) and `externalFilters`
## (`--enable-external-filters`). Nixpkgs also links brotli
## (`--with-brotli`); the catalog has no brotli package, so this recipe
## passes `--without-brotli` and offers no brotli option.
##
## Prior art: Nixpkgs `pkgs/by-name/pr/privoxy/package.nix` (4.2.0). Spack
## has no privoxy package.
##
## Build status: not built.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  PrivoxyVersion* = "4.2.0"
  PrivoxySourceUrl* =
    "https://downloads.sourceforge.net/project/ijbswa/Sources/" &
      PrivoxyVersion & "%20%28stable%29/privoxy-" & PrivoxyVersion &
      "-stable-src.tar.gz"
  PrivoxySourceSha256* =
    "6f91267f81f626c416994db89ab62f4d09246eebf4754b81186e13a18ee9028f"
  PrivoxySourceRepository* = "https://www.privoxy.org/git/privoxy.git"
  ## Regenerates `config.h.in` and `configure` from `configure.in`.
  PrivoxyAutogenCommand* = "(cd ./src && autoheader && autoconf)"
  PrivoxyBaseConfigureOptions* = [
    "--sysconfdir=/etc/privoxy",
    "--localstatedir=/var",
    "--without-brotli",
  ]
  PrivoxyMakeVars* = [
    "STRIP=",
  ]
  ## Drops the empty log file the install step stages under `var/`.
  PrivoxyPostInstallCommand* = "rm -rf \"$REPRO_AUTOTOOLS_INSTALL_ROOT/var\""
  PrivoxyNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "autoconf",
    "sed",
    "grep",
    "awk",
    "mkdir",
    "chmod",
    "touch",
    "cp",
    "rm",
  ]
  PrivoxyLibraryDeps* = [
    "pcre2",
    "zlib",
    "openssl",
  ]

  PrivoxyHttpsInspectionConfigKey* = "package.privoxySource.httpsInspection"
  PrivoxyCompressionConfigKey* = "package.privoxySource.compression"
  PrivoxyExternalFiltersConfigKey* = "package.privoxySource.externalFilters"

func privoxyConfigureOptions*(httpsInspection: bool = true;
                              compression: bool = true;
                              externalFilters: bool = true): seq[string] =
  ## The configure options for one choice of the recipe's options. Rendered
  ## rather than written out, so the build and the tests cannot disagree.
  result = @PrivoxyBaseConfigureOptions
  result.add(if httpsInspection: "--with-openssl" else: "--without-openssl")
  result.add(if compression: "--enable-compression"
             else: "--disable-compression")
  result.add(if externalFilters: "--enable-external-filters"
             else: "--disable-external-filters")

proc privoxyRequestedConfigureOptions*(): seq[string] =
  ## The configure options for the options this build was given, read
  ## through the key-only reader so a misspelt key fails.
  privoxyConfigureOptions(
    httpsInspection = readConfigurable[bool](PrivoxyHttpsInspectionConfigKey),
    compression = readConfigurable[bool](PrivoxyCompressionConfigKey),
    externalFilters = readConfigurable[bool](PrivoxyExternalFiltersConfigKey))

package privoxySource:
  versions:
    "4.2.0":
      sourceRevision = "v_4_2_0"
      sourceUrl = PrivoxySourceUrl
      sourceRepository = PrivoxySourceRepository

  fetch:
    url: PrivoxySourceUrl
    sha256: PrivoxySourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## `autoheader` and `autoconf` generate `config.h.in` and `configure`,
    ## which the release tarball does not carry. autoconf brings m4 and
    ## perl as its own runtime dependencies.
    "autoconf"
    ## Configure probes; `default.action` is generated with grep.
    "sed"
    "grep"
    ## `config.status` writes GNUmakefile and config.h with awk.
    "awk"
    ## The install target creates directories, sets modes, touches the log
    ## file and copies the configuration tree.
    "mkdir"
    "chmod"
    "touch"
    "cp"
    "rm"

  buildDeps:
    ## `libpcre2-8` and `libpcre2-posix`; configure fails without them.
    "pcre2"
    ## Filtering compressed content, and `compression`.
    "zlib"
    ## `libssl` and `libcrypto` for `httpsInspection`.
    "openssl"

  config:
    ## HTTPS inspection through OpenSSL (`--with-openssl`).
    httpsInspection: bool = true
    ## Recompressing buffered content for clients that accept it
    ## (`--enable-compression`; needs zlib).
    compression: bool = true
    ## Filters that run external programs (`--enable-external-filters`).
    externalFilters: bool = true

  executable privoxy:
    ## The proxy daemon (`privoxy --no-daemon <config>` runs it in the
    ## foreground).
    discard

  build:
    setCurrentOwningPackageOverride("privoxySource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        buildDir = "src",
        configureOptions = privoxyRequestedConfigureOptions(),
        srcPatches = @[PrivoxyAutogenCommand],
        makeVars = @PrivoxyMakeVars,
        postInstallCommands = @[PrivoxyPostInstallCommand],
        configureOutputFiles = @["GNUmakefile", "config.h"])
      discard pkg.executable("privoxy")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "pcre2"
    "zlib"
    "openssl"
