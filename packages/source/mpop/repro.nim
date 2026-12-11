## `mpop` from source: a POP3 mail retriever, with its small POP3 server
## `mpopd`, on GnuTLS.
##
## mpop 1.4.23 (2026-07-31), the release tarball upstream publishes at
## marlam.de. It is a `make dist` tarball: `configure`, the Info manual and
## the message catalogs are generated already, so the build is a plain
## configure and make.
##
## Built from this recipe: a path-mode `repro build` on Linux
## x86_64 on 2026-12-10, against the catalog's GnuTLS, Nettle and GMP built
## from their source recipes; `mpop --version` reported 1.4.23 with
## GnuTLS, and the executable links only libgnutls, libresolv and libc.
##
## ## Source and sha256
##
## The sha256 was computed from bytes downloaded from the URL below on
## 2026-12-10. Upstream publishes no checksum file, only an OpenPGP
## signature (`.sig`); the digest equals the one nixpkgs pins for 1.4.23.
##
## ## Configure options
##
## * `--with-tls=gnutls` against the sibling `packages/source/gnutls`
##   recipe. mpop's configure looks GnuTLS up through pkg-config and, when
##   it is not found, only warns and builds without TLS, so the recipe
##   checks `config.h` after configure and fails the build unless
##   `HAVE_LIBGNUTLS` is defined. The test beside this recipe also checks
##   that a present build output reports GnuTLS.
## * `--without-libgsasl`, `--without-libidn`, `--without-libsecret`: the
##   optional libraries are named explicitly, so the result does not depend
##   on what the build machine happens to have. The catalog packages
##   neither GNU SASL nor libidn2; mpop then authenticates with its own
##   built-in methods.
## * `nls` (configurable, default on): `--enable-nls` or `--disable-nls`.
##   The message catalogs use the C library's gettext.
##
## ## GnuTLS version
##
## mpop links the catalog's GnuTLS, 3.8.8 when this recipe was written, and
## takes its TLS fixes from that recipe: a newer GnuTLS in the catalog
## reaches mpop when mpop is rebuilt. The declared floor is upstream's own,
## `gnutls >=3.7.2`.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/mp/mpop/package.nix` builds the same tarball with
## pkg-config and, by default, GnuTLS, GNU SASL and libidn2. Its override
## arguments are `nlsSupport ? true`, `idnSupport ? true`,
## `gsaslSupport ? true` and `sslLibrary ? "gnutls"`. `nlsSupport` is
## mirrored by the `nls` configurable above, with the same default.
## `idnSupport` and `gsaslSupport` are not offered: their libraries are not
## in the catalog, so both are off. `sslLibrary` is not offered: this recipe
## is GnuTLS-only, and the OpenSSL variant would need a different build
## dependency. nixpkgs passes `--with-idn` and `--with-gsasl`, which this
## configure does not know (its options are `--with-libidn` and
## `--with-libgsasl`); auto-detection does the work there. Spack does not
## package mpop.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MpopVersion* = "1.4.23"
  MpopSourceUrl* =
    "https://marlam.de/mpop/releases/mpop-" & MpopVersion & ".tar.xz"
  MpopSourceHash* =
    "02fc2ff44f62b8fbf427ed6d8b16e0d374751198254fb1e6ad36eb6d9a938017"
  MpopSourceRevision* = "mpop-" & MpopVersion
  MpopSourceRepository* = "https://git.marlam.de/git/mpop.git"
  MpopNlsConfigKey* = "package.mpopSource.nls"
    ## The key of the `nls` configurable the `config:` block declares.
  MpopNativeBuildDeps* = [
    "awk",
    "grep",
    "make",
    "gcc >=11",
    "pkg-config",
  ]
  MpopTlsCheck* = "grep -q '^#define HAVE_LIBGNUTLS 1' config.h"
    ## Run after configure: fail unless configure found GnuTLS.
  MpopBuildDeps* = [
    "gnutls >=3.7.2",
    "nettle >=3.7",
  ]
  MpopRuntimeDeps* = [
    "gnutls >=3.7.2",
  ]

proc mpopConfigureOptions*(nls: bool = true): seq[string] =
  ## The configure arguments after `--prefix`, for the `nls` setting.
  result = @[
    "--with-tls=gnutls",
    "--without-libgsasl",
    "--without-libidn",
    "--without-libsecret",
  ]
  result.add(if nls: "--enable-nls" else: "--disable-nls")

package mpopSource:
  versions:
    "1.4.23":
      sourceRevision = MpopSourceRevision
      sourceUrl = MpopSourceUrl
      sourceRepository = MpopSourceRepository

  fetch:
    url: MpopSourceUrl
    sha256: MpopSourceHash
    # The tarball wraps its tree in one `mpop-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    "awk"
    ## The post-configure check that GnuTLS was found.
    "grep"
    "make"
    "gcc >=11"
    ## configure finds GnuTLS through pkg-config, and fails without it.
    "pkg-config"

  buildDeps:
    "gnutls >=3.7.2"
    ## `gnutls.pc` names nettle and hogweed as private requirements, which
    ## pkg-config resolves while configure checks for GnuTLS.
    "nettle >=3.7"

  config:
    ## Native-language messages (`--enable-nls`), as nixpkgs' `nlsSupport`.
    nls: bool = true

  executable mpop:
    discard

  executable mpopd:
    discard

  build:
    setCurrentOwningPackageOverride("mpopSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = mpopConfigureOptions(
          readConfigurable[bool](MpopNlsConfigKey)),
        # configure only warns when it does not find GnuTLS.
        postConfigureCommands = @[MpopTlsCheck],
        # `install-info`, when the build machine has it, writes an Info
        # directory file that belongs to no package.
        postInstallCommands = @[
          "rm -f \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/share/info/dir\""])
      discard pkg.executable("mpop")
      discard pkg.executable("mpopd")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "gnutls >=3.7.2"
