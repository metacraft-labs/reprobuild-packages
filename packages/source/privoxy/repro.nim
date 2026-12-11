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
## Patches (`patches/`, applied in order with `git apply` before
## `autoheader`): three upstream fixes that came after 4.2.0. Each is the
## commit as `git format-patch` writes it, and its `From` line names that
## commit. Nixpkgs carries none of them.
##
##   0001  e8f6884f  OVE-20260829-0001  a pcrs job with too many submatches
##                                      no longer corrupts memory
##   0002  81fbde2a  -                  chunked_body_is_complete() always
##                                      sets the length it hands back
##   0003  5b06bd90  OVE-20261004-0001  ...and passes parse_chunk_size() the
##                                      real buffer length, not that
##                                      uninitialized value
##
## The first is reachable remotely only through a custom dynamic filter that
## puts a client-controlled variable such as `$path` in a pcrs pattern; for
## the third, upstream could not show more than a read of an uninitialized
## value. 0002 is the commit 0003 builds on. The patches change only C
## sources and headers, so they do not affect the regenerated `configure`.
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
## (`--with-brotli`). This recipe passes `--without-brotli` and offers no
## brotli option. It was written and built before the catalog had a
## brotli package, and linking the catalog's brotli 1.2.1 needs a rebuild
## that has not been done.
##
## Prior art: Nixpkgs `pkgs/by-name/pr/privoxy/package.nix` (4.2.0). Spack
## has no privoxy package.
##
## Build status: built in the cloud sandbox (V2), with the patches applied,
## against the catalog's pcre2, zlib and openssl: `privoxy` links
## `libpcre2-8.so.0`, `libpcre2-posix.so.3`, `libz.so.1`, `libssl.so.3` and
## `libcrypto.so.3`.

import std/strutils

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
  # The patches in the order they are applied: the file under `patches/`,
  # the upstream commit its `From` line names, and the advisory it fixes
  # ("" for none).
  PrivoxyPatchSet*: array[3, tuple[file, commit, advisory: string]] = [
    ("0001-pcrs-Properly-deal-with-too-many-submatches.patch",
      "e8f6884f9750941d9af6f90ffff6f72158c6514e", "OVE-20260829-0001"),
    ("0002-chunked_body_is_complete-Always-initialize-length.patch",
      "81fbde2a6c7cbc383ab031f0273fc9d628b66e1c", ""),
    ("0003-chunked_body_is_complete-Pass-valid-buffer-length-to.patch",
      "5b06bd9062b002de4f8aca3ac712c3e42e76da23", "OVE-20261004-0001"),
  ]

func patchFiles(patches: openArray[tuple[file, commit, advisory: string]]):
    seq[string] =
  for patch in patches:
    result.add(patch.file)

const
  PrivoxyPatches* = patchFiles(PrivoxyPatchSet)
  # Runs from the recipe root. `GIT_CEILING_DIRECTORIES` stops git at the
  # extracted tree, so `git apply` patches it as a plain directory. A stamp
  # per patch keeps a repeated configure from applying it twice.
  PrivoxyPatchCommand* =
    "(ceiling=\"$PWD\"; cd ./src && for p in " & PrivoxyPatches.join(" ") &
      "; do if [ ! -f \".repro-applied-$p\" ]; then " &
      "GIT_CEILING_DIRECTORIES=\"$ceiling\" git apply -p1 " &
      "--whitespace=nowarn \"../patches/$p\"; " &
      ": > \".repro-applied-$p\"; fi; done)"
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
    "git",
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
    ## Applies `patches/` as a plain patch tool (`git apply`).
    "git"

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
        srcPatches = @[PrivoxyPatchCommand, PrivoxyAutogenCommand],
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
