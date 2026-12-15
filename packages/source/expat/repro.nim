## Source-from-tarball expat recipe — the FOURTEENTH real from-source
## production recipe to exercise the M9.H/I/K trio and the FIRST recipe
## to drive the ``configureFlags:`` channel (autotools-style
## ``./configure``).
##
## Prior thirteen from-source recipes — eleven meson (dbus-broker,
## libdrm, wayland, wlroots, sway, libxkbcommon, pixman, libinput,
## cairo, pango, gdk-pixbuf), one make (linux-kernel), one CMake
## (json-c) — collectively covered three of the five M9.I flag-injection
## channels (``mesonOptions:`` + ``makeFlags:`` + ``cmakeFlags:``).
## expat is the first autotools-driven upstream in the recipe suite,
## so it pins the M9.I per-channel isolation property from a third
## convention angle: a regression that misroutes a ``./configure``
## flag onto the meson or CMake channel would surface in the
## cross-channel-isolation pin in ``test_expat_source.nim``.
##
## ## Why expat matters for the v1 desktop story
##
## expat is a fast, stream-oriented C XML parser used as the canonical
## XML backend by a wide swath of desktop infrastructure: D-Bus's
## introspection XML parser, fontconfig's font-cache XML reader,
## shared-mime-info's MIME-database parser, and the GNOME accessibility
## stack's at-spi XML message decoder. It is a transitive dependency
## of every modern Linux desktop. In this catalog, ``dbus`` builds
## against ``expat >=2.6``, ``polkit`` and ``wayland`` against
## ``expat >=2.4``, and ``dbus-broker``, ``mesa`` and ``python3``
## (``--with-system-expat``) against ``expat``; this recipe is the
## upstream-source side of those dependency edges. (The catalog's
## fontconfig parses its configuration with libxml2, not expat.)
##
## ## Source and release signing key
##
## expat 2.11.0, the ``expat-2.11.0.tar.xz`` asset of the upstream
## ``R_2_11_0`` GitHub release (559,812 bytes). Its detached ``.asc``
## signature verifies (GOODSIG/VALIDSIG) by the signing subkey
## ``CB8D E70A 90CF BF6C 3BF5 CC56 9626 2ACF FBD3 AEC6`` of
## ``3176 EF7D B236 7F1F CA4F 306B 1F9B 0E90 9AF3 7285``
## (Sebastian Pipping, the libexpat maintainer). The same subkey signed
## the 2.7.0 tarball this recipe built before, and it signed the
## ``R_2_11_0`` tag object, which GitHub reports as verified; the GitHub
## account that published the release lists the same key.
##
## ``ExpatReleaseKeyFingerprint`` records the primary fingerprint and
## ``ExpatReleaseSigningSubkey`` the signing subkey: a future release is
## to be checked against this record by hand (nothing in the build
## verifies signatures).
##
## Key expiry: the primary key and its signing subkey expire on
## 2026-12-28. The next bump must expect a renewed or rotated key and
## establish its provenance (a renewal of the same primary key
## ``3176 EF7D ...``, or a new key cross-signed by it or announced by
## upstream) before recording it here; a different signer is never
## swapped in silently.
##
## sha256 = 61e7614b602201c28a189dafee78f5bceaee192bbde46a930752ff09cf5542fa
##
## ## Version choice — 2.11.0 (current upstream release)
##
## libexpat releases are cut on GitHub under tags of the form
## ``R_<major>_<minor>_<patch>``; ``R_2_11_0`` (2026-11-23) is the
## newest. The shared library keeps the ``libexpat.so.1`` soname
## (libtool version 15:0:14, ``libexpat.so.1.14.0``), so ``>=2.4`` and
## ``>=2.6`` consumers are unaffected by the move from 2.7.0. Between
## the two releases upstream:
##
##   * dropped libbsd support and added symbol versioning, off by
##     default (2.7.4);
##   * added ``getentropy`` as an entropy source and the
##     ``--without-arc4random`` / ``--without-arc4random-buf`` switches
##     (2.8.0);
##   * stopped using ``/dev/urandom`` by default: the fallback is used
##     only with ``--with-dev-urandom`` (2.8.2);
##   * removed the off-by-default attribute-info and minimum-size build
##     features (2.9.0; neither is used here);
##   * restored ``-fno-strict-aliasing`` in its own build flags and made
##     its Automake minimum (1.13) explicit.
##
## The configure flags used for 2.7.0 still apply; with 2.11.0 the
## recipe adds ``--with-arc4random-buf`` (see Configurables).
##
## ## Hash-salt entropy source
##
## The parser seeds its hash salt from ``arc4random_buf``. configure
## picks the source by link tests against the toolchain's C library (the
## pinned glibc 2.40, which has ``arc4random_buf`` since 2.36), not
## against the host, and ``--with-arc4random-buf`` makes it fail if the
## function is missing. With ``HAVE_ARC4RANDOM_BUF`` defined,
## ``xmlparse.c``'s ``generate_hash_secret_salt`` calls only
## ``arc4random_buf`` and compiles out every other source; the
## ``/dev/urandom`` reader is also guarded by ``XML_DEV_URANDOM``, which
## stays undefined without ``--with-dev-urandom``. The readers for the
## other sources (``/dev/urandom``, ``getrandom``, ``getentropy``,
## ``arc4random``) are still linked into the library, but nothing calls
## them. The built ``expat_config.h`` defines ``HAVE_ARC4RANDOM_BUF`` and
## leaves ``XML_DEV_URANDOM`` undefined, and in the built
## ``libexpat.so.1`` the only calls to an entropy reader go to
## ``writeRandomBytes_arc4random_buf``.
## CVE-2026-139881 (a short read from ``/dev/urandom``) therefore does
## not apply to this build.
##
## ## Advisories tracked against 2.11.0
##
## CVE-2026-137951, CVE-2026-137992, CVE-2026-139881, CVE-2026-141595
## and CVE-2026-141596 are listed as affecting 2.11.0, and their fixes
## are not yet in an upstream release. Tracked under SEC-830 and the
## reprobuild-pm issue
## ``2026-12-15-expat-2-11-0-advisories-fixed-upstream-unreleased.md``;
## to be checked again at the next expat release.
##
## ## Build shape
##
## The c_cpp_autotools convention (M9.K) reads both the M9.H
## ``fetch:`` block and the M9.I ``configureFlags:`` block off this
## package's registries and lowers them into:
##
##   1. a fetch BuildAction whose argv carries the URL + sha256 +
##      extract dest (content-addressed so a re-run hits the cache).
##   2. a ``./configure`` BuildAction that depends on the fetch action
##      and passes every flag in ``configureFlags:`` to the upstream
##      configure script, in declared order.
##   3. a ``make`` compile BuildAction (M9.L).
##   4. install/output collection actions for the library artifact
##      (M9.L).
##
## M9.K only wires (1) + the flag-injection portion of (2). The
## downstream ``make`` + install glue lands in M9.L; the recipe
## records the library artifact via the ``library`` block so the
## M9.K artifact registry already knows what shared object to expect.
##
## ## Library artifact
##
## expat's autotools build emits a single shared library
## (``libexpat.so``) bundling the SAX/expat parser core, the namespace
## parser, and the XML decoder helpers. We register the artifact under
## the package-level identifier ``libExpat`` (camelCased to follow
## the gdk-pixbuf / json-c precedent of camelCasing the package-level
## artifact identifier).
##
## ## Configurables
##
## v1 ships NO configurables — the configure flags are hardcoded to
## the modern-desktop baseline per the task brief:
##
##   * ``--disable-static``  — skip the static archive (not used by
##                              the v1 desktop story; cuts build time
##                              + cache size). Matches the
##                              ``BUILD_STATIC_LIBS=OFF`` json-c
##                              precedent.
##   * ``--without-docbook`` — skip the DocBook documentation build
##                              (heavy XSLT dependency surface, not
##                              needed at runtime).
##   * ``--without-examples`` — skip the bundled examples (XML pretty
##                               printer + element counter) that are
##                               not needed at runtime.
##   * ``--without-tests``   — skip the upstream test suite to keep
##                              the build hermetic + fast. Matches the
##                              ``BUILD_TESTING=OFF`` json-c precedent
##                              and the ``-Dtests=disabled`` cairo
##                              precedent.
##   * ``--with-arc4random-buf`` — require ``arc4random_buf`` as the
##                              hash-salt entropy source; configure
##                              fails when the C library lacks it (see
##                              "Hash-salt entropy source").
##
## Downstream configuration knobs would live here when the per-distro
## variants need different strategies (e.g. a developer variant that
## flips ``--with-tests`` for CI bundles).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const ExpatReleaseKeyFingerprint* = "3176EF7DB2367F1FCA4F306B1F9B0E909AF37285"
  ## Sebastian Pipping's primary key; expires 2026-12-28.

const ExpatReleaseSigningSubkey* = "CB8DE70A90CFBF6C3BF5CC5696262ACFFBD3AEC6"
  ## The subkey of ``ExpatReleaseKeyFingerprint`` that signed 2.7.0 and
  ## 2.11.0; expires 2026-12-28.

# ---------------------------------------------------------------------------
# Package declaration
# ---------------------------------------------------------------------------

package expatSource:
  ## From-source expat — fourteenth M9.H/I/K production recipe and
  ## FIRST autotools-driven from-source recipe (every prior recipe used
  ## meson, make, or CMake).
  ##
  ## Tier-2b c_cpp_autotools convention consumer: the convention
  ## layer reads the ``fetch:`` block (registered via
  ## ``registeredFetchSpec``) and the ``configureFlags:`` block
  ## (registered via ``registeredBuildFlags`` on the ``"configure"``
  ## channel) and lowers them into fetch + configure BuildActions
  ## wired with the right URL + hash + flags. Single library artifact
  ## recipe.

  versions:
    ## Pinned upstream tag. ``sourceUrl`` records the canonical
    ## github.com release tarball URL, the same one the ``fetch:``
    ## block below downloads.
    ##
    ## ``sourceRepository`` points at the canonical GitHub project
    ## that hosts the libexpat source tree.
    "2.11.0":
      sourceRevision = "R_2_11_0"
      sourceUrl = "https://github.com/libexpat/libexpat/releases/download/R_2_11_0/expat-2.11.0.tar.xz"
      sourceRepository = "https://github.com/libexpat/libexpat"

  fetch:
    ## The upstream release tarball; the convention layer's argv
    ## carries this URL verbatim and the sha256 pins its content (see
    ## the header for how it was verified).
    url: "https://github.com/libexpat/libexpat/releases/download/R_2_11_0/expat-2.11.0.tar.xz"
    sha256: "61e7614b602201c28a189dafee78f5bceaee192bbde46a930752ff09cf5542fa"
    extractStrip: 1

  nativeBuildDeps:
    # The release configure script and config.status invoke these tools.
    "awk"
    "cmp"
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
    ## gcc is the host C toolchain — expat is plain C99 with light
    ## use of autoconf macros.
    "gcc >=11"

  config:
    ## No prefix lifted from `configureFlags:`; flags inlined in the `build:` block.
    discard
  library libExpat:
    ## ``libexpat.so`` — the SAX/expat XML parser consumed by
    ## D-Bus's introspection XML layer, fontconfig's font-cache XML
    ## reader, shared-mime-info's MIME-database parser, and the GNOME
    ## at-spi accessibility XML message decoder. v1 records the
    ## artifact only; the per-artifact build body lands in M9.L when
    ## the convention's make-spawn + install-glue closes.
    discard

  build:
    ## M9.R.5b — explicit `build:` block constructed from the lifted `config:` values + the inlined verbatim flags. Calls the M9.R.2b high-level `autotools_package(...)` constructor.
    setCurrentOwningPackageOverride("expatSource")
    try:
      let opts = @[
        "--disable-static",
        "--without-docbook",
        "--without-examples",
        "--without-tests",
        "--with-arc4random-buf",
      ]
      let pkg = autotools_package(srcDir = "./src", configureOptions = opts)
      discard pkg.library("libExpat")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## TODO(M9.R.5b): derive runtime closure from pkg-config /
    ## DT_NEEDED inspection of the linked artifacts. Empty until
    ## the M9.R.5b per-recipe pass populates per-output ELF
    ## interrogation.
    discard
