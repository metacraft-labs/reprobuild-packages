## Source-from-tarball gnutls recipe. gnutls is the GNU TLS / DTLS
## library — the non-openssl half of the modern Linux TLS stack. It closes
## the crypto-and-FFI batch (libffi + nettle + libgcrypt + gnutls) and
## provides the GNU TLS / DTLS implementation that consumers like
## NetworkManager (``-Dcrypto=gnutls``), glib-networking's gnutls backend,
## GStreamer's TLS transport and mail clients such as mpop link instead of
## openssl.
##
## ## Version — 3.8.14
##
## gnutls releases are cut on gnupg.org; the gitlab.com project tags them
## by bare version (``3.8.14``). 3.8.14 (2026-11-18) is the newest 3.8.x
## release. Compared with 3.8.8 it carries the fixes of six security
## releases (3.8.9 to 3.8.14), among them, from 3.8.13, the hostname-check
## fixes CVE-2026-42012 and CVE-2026-42013, the certificate-verification
## bypass fixes CVE-2026-3833, CVE-2026-42011 and CVE-2026-3832, and the
## RSA-PSK authentication bypass fix CVE-2026-42010. 3.8.14's name-constraint
## hardening can reject chains that 3.8.8 accepted. The library's SONAME
## stays ``libgnutls.so.30``.
##
## ## Source and sha256
##
## The live ``fetch:`` block downloads the upstream release tarball. Its
## detached OpenPGP signature (``gnutls-3.8.14.tar.xz.sig``) verifies
## against Alexander Sosedkin's key
## ``E987 AB7F 7E89 6677 76D0  5B3B B0E9 DD20 B29F 1432`` (signing subkey
## ``A6AB 53A0 1D23 7A94 F9EE  C4D0 4127 48A4 0AFC C2FB``), one of the
## maintainer keys in the keyring the gnutls.org download page publishes
## (https://www.gnutls.org/gnutls-release-keyring.gpg). Upstream publishes
## no checksum; the sha256 below was computed over the verified 7,375,044
## bytes and equals the digest Spack and Nixpkgs pin for 3.8.14.
##
## ## Dependencies
##
## * nettle and GMP: the crypto backend. 3.8.14 requires nettle >= 3.10
##   (3.8.8 accepted 3.6) and no longer offers ``--with-nettle-mini``.
## * libtasn1: 3.8.14 removed the bundled copy and ``--with-included-libtasn1``;
##   configure now requires libtasn1 >= 4.9. The constraint asks for 4.20,
##   the release GNUTLS-SA-2025-02-07 tells builds to use, and the sibling
##   ``packages/source/libtasn1`` recipe provides 4.21.0.
## * zlib and brotli: certificate compression (RFC 8879) through the
##   catalog's ``packages/source/zlib`` and ``packages/source/brotli``
##   recipes. configure would otherwise ``dlopen`` them by SONAME at run
##   time; ``--with-zlib=link`` and ``--with-brotli=link`` link them, so they
##   are ``DT_NEEDED`` entries of ``libgnutls.so`` and ``Requires.private``
##   entries of ``gnutls.pc``, like every other dependency of this recipe.
##   brotli is asked for at 1.2.1, the catalog's version, rather than
##   configure's 1.0.0 minimum, so an older decoder is not picked up.
## * The CA bundle is read at run time from
##   ``/etc/ssl/certs/ca-certificates.crt`` (see
##   ``--with-default-trust-store-file``). The system provides it, or the
##   catalog's ``packages/source/ca-certificates`` recipe, which installs it
##   at that path; it is not a dependency of the library itself.
##
## ## Configure flags
##
## Kept from the 3.8.8 recipe:
##
##   * ``--disable-static``   — skip the static archive.
##   * ``--disable-doc``      — skip the texinfo / pdf manual build.
##   * ``--without-p11-kit``  — skip the PKCS#11 trust and token layer; the
##                               system trust store is then only the file
##                               named by
##                               ``--with-default-trust-store-file``
##                               (see below).
##   * ``--disable-tools``    — skip gnutls-cli, gnutls-serv and certtool.
##   * ``--disable-cxx``      — skip the C++ wrapper (the ``cxx``
##                               configurable below turns it on).
##   * ``--disable-tests``    — skip the upstream test suite.
##   * ``--with-included-unistring`` — build the Unicode helpers from the
##                               bundled source.
##   * ``--without-idn``      — leave IDNA hostname conversion to callers,
##                               avoiding an undeclared libidn2 runtime edge.
##
## Changed for 3.8.14:
##
##   * ``--with-included-libtasn1`` is dropped (removed upstream; see
##     Dependencies).
##   * ``--with-system-priority-file=/etc/gnutls/config`` keeps the system
##     priority file where 3.8.8 read it. Since 3.8.11 the default is
##     ``${sysconfdir}/gnutls/config``, which under this recipe's ``/usr``
##     prefix would be ``/usr/etc/gnutls/config``.
##   * ``--disable-tls11-support`` compiles out TLS 1.0, TLS 1.1 and DTLS 1.0
##     (and the pre-standard DTLS 0.9), which RFC 8996 deprecates. 3.8.14
##     added the option and still builds these protocols by default; upstream
##     says a later release will not. No catalog package needs them, so the
##     recipe offers no configurable for them. Priority strings that name
##     them still parse, but the versions are never negotiated.
##   * ``--with-zlib=link`` and ``--with-brotli=link`` (the ``zlib`` and
##     ``brotli`` configurables), see Dependencies.
##   * ``--without-zstd``: zstd certificate compression stays off, so the
##     result does not depend on whether the build machine has libzstd.
##   * ``--with-default-trust-store-file=/etc/ssl/certs/ca-certificates.crt``
##     (not new in 3.8.14, but not passed before): without it, configure
##     records the first CA bundle it finds on the build machine, and with
##     ``--without-p11-kit`` that file is the library's whole system trust
##     store. The path is the one the catalog's ``ca-certificates`` recipe
##     installs.
##   * ``--disable-libdane``, ``--without-tpm`` and ``--without-tpm2``: DANE
##     (libunbound), TPM 1.2 (trousers) and TPM 2 (tpm2-tss) stay off. The
##     catalog has none of these libraries, so configure would otherwise
##     enable each one by whether the build machine has it.
##
## The other options added since 3.8.8, ``--enable-hpke``,
## ``--enable-crypto-auditing`` and ``--with-leancrypto``, keep their
## upstream defaults (off).
##
## ## Configurables
##
##   * ``cxx`` (default off) — the C++ wrapper library, as Nixpkgs'
##     ``cxxBindings``. Nixpkgs turns it on for shared builds; the default
##     here stays off, as the recipe built it before, since no catalog
##     package links ``libgnutlsxx``.
##   * ``zlib`` and ``brotli`` (default on) — certificate compression with
##     each library, as Spack's ``zlib`` and ``brotli`` variants with the same
##     defaults. Off passes ``--without-zlib`` / ``--without-brotli``. The
##     dependency stays declared either way: dependency blocks are resolved
##     when the recipe compiles, before any option is read, so they cannot
##     depend on an option.
##
## ## Prior art
##
## Nixpkgs ``pkgs/by-name/gn/gnutls/package.nix`` builds 3.8.13 on master
## and 3.8.14 on staging, with zlib linked (``--with-zlib=link``, "do not
## dlopen in nixpkgs"), a system libtasn1, p11-kit and unbound, and no
## brotli or zstd. Its override arguments are ``cxxBindings``,
## ``tpmSupport`` (off) and ``withP11-kit`` (on); the last two are not
## offered here because their libraries would change the dependency set
## (the recipe keeps ``--without-p11-kit``, and the catalog has no
## trousers). Nixpkgs' patch makes the system trust store honour
## ``NIX_SSL_CERT_FILE``, which is Nix-specific and not carried. Spack's
## ``gnutls/package.py`` lists 3.8.14 with this sha256 and passes
## ``--with-included-unistring --without-p11-kit`` with its ``zlib``,
## ``brotli`` and ``zstd`` variants on; ``zstd`` is not offered here (see
## ``--without-zstd``). Neither sets ``--enable-tls11-support``, so both
## keep upstream's TLS 1.0 and 1.1; this recipe compiles them out (see
## Configure flags).
##
## ## Library artifact
##
## gnutls's autotools build emits a single shared library
## (``libgnutls.so``) bundling the TLS 1.2/1.3 record layer + handshake
## state machine + certificate-validation pipeline + DTLS 1.2 datagram
## support + SRP / PSK / anonymous KEX layers. It is registered
## as ``libGnutls`` (PascalCased from the upstream SONAME ``gnutls`` per
## the libCrypto / libExpat / libGlib2 precedent of preserving the
## canonical ``lib`` prefix while PascalCasing the SONAME body).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GnutlsVersion* = "3.8.14"
  GnutlsSourceUrl* =
    "https://www.gnupg.org/ftp/gcrypt/gnutls/v3.8/gnutls-" & GnutlsVersion &
      ".tar.xz"
  GnutlsSourceHash* =
    "7e2d258071f5db9620aa7ff34259331d004f7beafa3eb18560cfaf60acfbf02a"
  GnutlsSourceRevision* = GnutlsVersion
  GnutlsSourceRepository* = "https://gitlab.com/gnutls/gnutls"
  GnutlsCxxConfigKey* = "package.gnutlsSource.cxx"
    ## The ``cxx`` configurable: build ``libgnutlsxx``.
  GnutlsZlibConfigKey* = "package.gnutlsSource.zlib"
    ## The ``zlib`` configurable: zlib certificate compression.
  GnutlsBrotliConfigKey* = "package.gnutlsSource.brotli"
    ## The ``brotli`` configurable: brotli certificate compression.
  GnutlsNativeBuildDeps* = [
    "awk",
    "diff",
    "autoconf",
    "automake",
    "libtool",
    "make",
    "gcc >=11",
    "pkg-config",
  ]
  GnutlsLibraryDeps* = [
    "nettle >=3.10",
    "gmp >=6.2",
    "libtasn1 >=4.20",
    "zlib",
    "brotli >=1.2.1",
  ]
    ## Both the build and the runtime dependencies: every one is a
    ## ``DT_NEEDED`` entry of ``libgnutls.so`` (zlib and brotli while their
    ## options are on).

proc gnutlsConfigureOptions*(cxx: bool = false; withZlib: bool = true;
                             withBrotli: bool = true): seq[string] =
  ## The configure arguments after ``--prefix``, for the configurables'
  ## values.
  result = @[
    "--disable-static",
    "--disable-doc",
    "--without-p11-kit",
    "--disable-tools",
    (if cxx: "--enable-cxx" else: "--disable-cxx"),
    "--disable-tests",
    "--with-included-unistring",
    "--without-idn",
    "--with-system-priority-file=/etc/gnutls/config",
    "--disable-tls11-support",
    (if withZlib: "--with-zlib=link" else: "--without-zlib"),
    (if withBrotli: "--with-brotli=link" else: "--without-brotli"),
    "--without-zstd",
    "--with-default-trust-store-file=/etc/ssl/certs/ca-certificates.crt",
    "--disable-libdane",
    "--without-tpm",
    "--without-tpm2",
  ]

# ---------------------------------------------------------------------------
# Package declaration
# ---------------------------------------------------------------------------

package gnutlsSource:
  ## From-source gnutls. Single library artifact recipe driven by
  ## autotools; the ``fetch:`` block and the configure flags built in
  ## ``build:`` are lowered into fetch + configure + make BuildActions by
  ## the ``autotools_package`` constructor.

  versions:
    ## ``sourceUrl`` records the canonical gnupg.org release tarball and
    ## ``sourceRepository`` the gitlab.com project that hosts the GnuTLS
    ## source tree; ``sourceRevision`` is the upstream tag.
    "3.8.14":
      sourceRevision = GnutlsSourceRevision
      sourceUrl = GnutlsSourceUrl
      sourceRepository = GnutlsSourceRepository

  fetch:
    ## The upstream release tarball, checked against the sha256 recorded
    ## above (see "Source and sha256").
    url: GnutlsSourceUrl
    sha256: GnutlsSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "awk"
    "diff"
    ## autoconf generates the upstream ``configure`` script when the
    ## release tarball ships a stale ``configure.ac`` (the upstream
    ## release tarball does ship a pre-generated ``configure`` but we
    ## list autoconf so the convention layer can re-bootstrap if the
    ## tarball gets re-archived without ``configure``).
    "autoconf"
    ## automake provides the upstream ``Makefile.in`` templates the
    ## release tarball pre-generates.
    "automake"
    ## libtool provides the ``./libtool`` shim the autotools build
    ## drives for ``--disable-static`` to honour the shared-only build
    ## semantics correctly.
    "libtool"
    ## make is the build-system driver — the c_cpp_autotools
    ## convention's compile action invokes ``make`` after
    ## ``./configure``.
    "make"
    ## gcc is the host C toolchain — gnutls is C99 with assembly
    ## fast-paths for the AES-NI / SHA-NI primitives.
    "gcc >=11"
    ## pkg-config is used by the autotools configure step to probe for
    ## nettle, libtasn1, zlib and brotli.
    "pkg-config"

  buildDeps:
    ## nettle is gnutls's symmetric-cipher + hash backend; 3.8.14's
    ## configure requires nettle and hogweed >= 3.10.
    "nettle >=3.10"
    ## GnuTLS and Nettle's Hogweed primitives require GMP integers.
    ## Configure fails early when this direct dependency is omitted.
    "gmp >=6.2"
    ## The ASN.1 parser, no longer bundled since 3.8.14.
    "libtasn1 >=4.20"
    ## Certificate compression (``--with-zlib=link``). Declared even when
    ## the ``zlib`` option is off: dependency blocks are resolved when the
    ## recipe compiles, before any option is read.
    "zlib"
    ## Certificate compression (``--with-brotli=link``); configure probes
    ## ``libbrotlienc`` and ``libbrotlidec`` >= 1.0.0, and the recipe asks
    ## for 1.2.1 (see Dependencies). Declared even when the ``brotli``
    ## option is off, as zlib is.
    "brotli >=1.2.1"

  config:
    ## The C++ wrapper library ``libgnutlsxx`` (Nixpkgs ``cxxBindings``).
    cxx: bool = false
    ## zlib certificate compression (Spack variant ``zlib``).
    zlib: bool = true
    ## brotli certificate compression (Spack variant ``brotli``).
    brotli: bool = true

  library libGnutls:
    ## ``libgnutls.so`` — the GNU TLS / DTLS library bundling the
    ## TLS 1.2/1.3 record layer + handshake state machine +
    ## certificate-validation pipeline + DTLS 1.2 datagram support + SRP /
    ## PSK / anonymous KEX layers.
    discard

  build:
    ## Calls the high-level ``autotools_package(...)`` constructor with
    ## the flags ``gnutlsConfigureOptions`` builds from the configurables.
    setCurrentOwningPackageOverride("gnutlsSource")
    try:
      let opts = gnutlsConfigureOptions(
        cxx = readConfigurable[bool](GnutlsCxxConfigKey),
        withZlib = readConfigurable[bool](GnutlsZlibConfigKey),
        withBrotli = readConfigurable[bool](GnutlsBrotliConfigKey))
      let pkg = autotools_package(srcDir = "./src", configureOptions = opts)
      discard pkg.library("libGnutls")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## ``libgnutls.so``'s ``DT_NEEDED`` entries beyond the C library.
    ## libunistring is compiled from the bundled source above. zlib and
    ## brotli are needed only while their options are on, and stay declared
    ## for the reason given under ``buildDeps:``.
    "nettle >=3.10"
    "gmp >=6.2"
    "libtasn1 >=4.20"
    "zlib"
    "brotli >=1.2.1"
