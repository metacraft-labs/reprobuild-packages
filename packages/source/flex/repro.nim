## Source-from-tarball flex recipe.
##
## flex is the fast lexical-analyser generator and the catalog's ``lex``.
## gcc, binutils, gobject-introspection and ksolid generate scanners with it
## at build time, and scanners link its ``libfl`` runtime. This recipe
## realizes the ``flex`` interface owned by reprobuild's standard library
## (which also offers it through Nix); it does not redefine that interface.
##
## ## Source and digest
##
## flex 2.7.18, the latest release upstream marks stable (``NEWS``:
## "release 2.7.18 (2026-12-09) [stable]"), from the upstream GitHub release.
## The SHA-256 below was computed over bytes downloaded from that release,
## after its detached signature (``flex-2.7.18.tar.gz.sig``) verified against
## the "Flex Releases" key upstream publishes on keys.openpgp.org (fingerprint
## 56D664C70CC2364CF5164914B7DFE8BB6C241FED). Nixpkgs still pins 2.6.4 and
## Spack's newest is 2.7.11, so neither carries this digest.
##
## Build status: not built.
##
## ## Build shape and options
##
## Plain autotools: the release tarball ships a generated ``configure`` and
## flex's own generated scanner and parser, so no flex bootstrap loop. The
## dependencies follow Nixpkgs (``pkgs/by-name/fl/flex``: bison as a build
## input, m4 propagated) and Spack (``flex/package.py``: bison for the build,
## m4 for build and run). Nixpkgs' two patches and its autoreconf are for
## 2.6.4 and are part of 2.7.18, as Spack also concludes for 2.7.x.
##
##   * ``M4=m4`` records a bare ``m4`` as the macro processor flex runs, so
##     the installed flex finds m4 on ``PATH`` (or through ``$M4``) instead
##     of the build sandbox's m4 path.
##   * ``--disable-bootstrap`` and ``LEX=:``, as Spack: build flex from the
##     shipped scanner without a second self-hosting pass, and never pick up
##     a ``lex`` from the build host.
##   * ``nls`` (Spack variant, off by default): ``--enable-nls`` or
##     ``--disable-nls``.
##   * ``lex`` (Spack variant, on by default; Nixpkgs always): install
##     ``bin/lex`` as a link to ``flex``, and ``lib/libl.a`` to ``libfl.a``.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  FlexVersion* = "2.7.18"
  FlexUrl* =
    "https://github.com/westes/flex/releases/download/v2.7.18/flex-2.7.18.tar.gz"
  FlexSha256* =
    "c4c3c44ba8b8688b5004224a4667ba86a5a896b513ed67559bc63f474e58f261"
  FlexNlsConfigKey* = "package.flexSource.nls"
    ## The key of the ``nls`` configurable in the ``config:`` block.
  FlexLexConfigKey* = "package.flexSource.lex"
    ## The key of the ``lex`` configurable in the ``config:`` block.

func flexConfigureOptions*(withNls: bool = false): seq[string] =
  ## The ``./configure`` flags, rendered from the configurables so the
  ## build and the contract test cannot disagree.
  @[
    "M4=m4",
    "LEX=:",
    "--disable-bootstrap",
    (if withNls: "--enable-nls" else: "--disable-nls"),
  ]

func flexPostInstallCommands*(withLex: bool = true): seq[string] =
  ## The ``lex`` compatibility links, run in the staged install tree.
  if withLex:
    @[
      "cd \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin\" && ln -sf flex lex",
      "cd \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/lib\" && " &
        "if [ -e libfl.a ]; then ln -sf libfl.a libl.a; fi",
    ]
  else:
    @[]

proc flexNlsRequested*(): bool =
  ## The ``nls`` configurable, read through the key-only reader.
  readConfigurable[bool](FlexNlsConfigKey)

proc flexLexRequested*(): bool =
  ## The ``lex`` configurable, read through the key-only reader.
  readConfigurable[bool](FlexLexConfigKey)

package flexSource:
  versions:
    "2.7.18":
      sourceRevision = "v2.7.18"
      sourceUrl = "https://github.com/westes/flex/releases/download/v2.7.18/flex-2.7.18.tar.gz"
      sourceRepository = "https://github.com/westes/flex"

  fetch:
    url: "https://github.com/westes/flex/releases/download/v2.7.18/flex-2.7.18.tar.gz"
    sha256: "c4c3c44ba8b8688b5004224a4667ba86a5a896b513ed67559bc63f474e58f261"
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## configure looks for an m4 that supports ``-P``.
    "m4"
    ## Declared as by Nixpkgs and Spack: configure probes for GNU Bison and
    ## a maintainer rebuild of ``parse.y`` needs it.
    "bison >=3.0"

  config:
    ## Native language support (Spack ``nls``, off by default).
    nls: bool = false
    ## ``lex`` compatibility links (Spack ``lex``, on by default).
    lex: bool = true

  executable flex:
    ## ``bin/flex``, the scanner generator.
    discard

  library libfl:
    ## ``lib/libfl``, the runtime support library generated scanners link.
    discard

  build:
    setCurrentOwningPackageOverride("flexSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = flexConfigureOptions(flexNlsRequested()),
        postInstallCommands = flexPostInstallCommands(flexLexRequested()))
      discard pkg.executable("flex")
      discard pkg.library("libfl")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## flex pipes its generated scanner through m4 on every run.
    "m4"
