## RHash from its upstream source release.
##
## The `rhash` checksum command and the `librhash` library it links,
## built against the catalog's OpenSSL. Built in the cloud sandbox (V2).
##
## ## What the pin is
##
## 1.4.6, the newest release (2025-05-14). The fetch pins upstream's source
## tarball on SourceForge, `rhash-1.4.6-src.tar.gz`. Upstream publishes no
## SHA-256: the one pinned here was computed over the downloaded tarball
## (2026-12-10), whose SHA-1 and MD5 match the ones SourceForge publishes
## for the file and which upstream's detached signature
## (`rhash-1.4.6-src.tar.gz.asc`, key
## `2875F6B1C2D27A4F0C8AF60B2A714497E37363AE`) verifies. The tarball is the
## `v1.4.6` tag tree, the same tree the pinned nixpkgs builds.
##
## ## What the build does
##
## RHash's `configure` is a hand-written script that only runs from the
## top of the source tree and rejects options it does not know, so, as for
## iproute2, the recipe runs it there and lets the constructor copy the
## configured tree into the build directory. Its flags are nixpkgs':
## `--disable-static --disable-lib-static` (a shared `librhash.so.1` that
## `rhash` links) and `--disable-shani` (the `shani` option below), with
## `--prefix=/usr`; nixpkgs' `--ar` and `--target` name the default
## toolchain of a native build and are left out. The configure step also
## adds a `repro-install` target that runs, one after another, the install
## targets nixpkgs and Spack use: `install` (the command, its eleven
## alias links, the man pages, `rhashrc` and the shared library),
## `install-lib-headers`, `install-lib-so-link` and Spack's
## `install-pkg-config` (`librhash.pc`).
##
## ## Options
##
## * `openssl` (on): `--enable-openssl`, which links `librhash` against the
##   catalog's `libcrypto` for its optimized MD4, MD5, SHA-1, SHA-2,
##   RIPEMD-160 and Whirlpool code; the digests are the same either way.
##   This deviates from nixpkgs and Spack, which build without OpenSSL:
##   left to itself the script would `dlopen` whichever `libcrypto` the host
##   has at run time, and linking the declared one keeps the result the
##   same on every host. Off passes `--disable-openssl`; the dependency
##   stays declared, because dependency blocks are fixed when the recipe
##   compiles.
## * `shani` (off): when off, `--disable-shani`, as nixpkgs passes. On
##   lets the script build `librhash` with `-msse4 -msha` for its x86
##   SHA-NI code (chosen at run time), which also lets the compiler use
##   SSE4.1 anywhere in the library.
##
## nixpkgs' `enableStatic` follows its static platforms and is not
## mirrored; Spack's only variant-like switch is a patch for Intel
## compilers.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  RhashVersion* = "1.4.6"
  RhashSourceUrl* =
    "https://downloads.sourceforge.net/project/rhash/rhash/" & RhashVersion &
      "/rhash-" & RhashVersion & "-src.tar.gz"
  RhashSourceHash* =
    "9f6019cfeeae8ace7067ad22da4e4f857bb2cfa6c2deaa2258f55b2227ec937a"
  RhashSourceRepository* = "https://github.com/rhash/RHash"
  RhashBaseConfigureFlags* = [
    "--prefix=/usr",
    "--disable-static",
    "--disable-lib-static",
  ]
  RhashInstallTarget* = "repro-install"
  RhashInstallSteps* = [
    "install",
    "install-lib-headers",
    "install-lib-so-link",
    "install-pkg-config",
  ]
  RhashNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "sed",
    "grep",
    "cut",
    "tr",
    "uname",
  ]
  RhashBuildDeps* = [
    "openssl >=3.0",
  ]
  RhashRuntimeDeps* = [
    "openssl >=3.0",
  ]
  RhashOpensslConfigKey* = "package.rhashSource.openssl"
  RhashShaniConfigKey* = "package.rhashSource.shani"

func rhashConfigureFlags*(openssl, shani: bool): seq[string] =
  ## The `configure` flags for a choice of the two options.
  result = @RhashBaseConfigureFlags
  result.add(if openssl: "--enable-openssl" else: "--disable-openssl")
  if not shani:
    result.add("--disable-shani")

func rhashSourcePatches*(configureFlags: openArray[string]): seq[string] =
  ## Configure in the source tree, then add the `repro-install` target (once,
  ## so a second configure leaves the Makefile as the first one did).
  var recipe = "\\n" & RhashInstallTarget & ":\\n"
  for step in RhashInstallSteps:
    recipe.add("\\t$(MAKE) " & step & "\\n")
  @[
    "(cd src && ./configure " & configureFlags.join(" ") & ")",
    "grep -q '^" & RhashInstallTarget & ":' src/Makefile || printf '" &
      recipe & "' >> src/Makefile",
  ]

proc rhashConfiguredFlags*(): seq[string] =
  ## The `configure` flags this build uses, from the `openssl` and `shani`
  ## configurables.
  rhashConfigureFlags(readConfigurable[bool](RhashOpensslConfigKey),
    readConfigurable[bool](RhashShaniConfigKey))

package rhashSource:
  versions:
    "1.4.6":
      sourceRevision = "v" & RhashVersion
      sourceUrl = RhashSourceUrl
      sourceRepository = RhashSourceRepository

  fetch:
    url: RhashSourceUrl
    sha256: RhashSourceHash
    # The tarball wraps its tree in one `RHash-1.4.6/` directory.
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## `configure` reads the version with cut, detects the host with uname,
    ## and writes the man page with sed; the Makefiles use grep, sed and tr.
    "sed"
    "grep"
    "cut"
    "tr"
    "uname"

  buildDeps:
    ## `libcrypto` and its headers, for `--enable-openssl`.
    "openssl >=3.0"

  config:
    ## Link `librhash` against the catalog's OpenSSL. On by default.
    openssl: bool = true
    ## Build the x86 SHA-NI code (`-msse4 -msha`). Off by default, as in
    ## nixpkgs.
    shani: bool = false

  executable rhash:
    discard

  library librhash:
    ## `librhash.so.1`, with `rhash.h`, `rhash_torrent.h` and `librhash.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("rhashSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        srcPatches = rhashSourcePatches(rhashConfiguredFlags()),
        installTarget = RhashInstallTarget)
      discard pkg.executable("rhash")
      discard pkg.library("librhash")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "openssl >=3.0"
