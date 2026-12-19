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
## ## Upstream fixes carried on top of 2.11.0
##
## CVE-2026-137951, CVE-2026-137992, CVE-2026-139881, CVE-2026-141595
## and CVE-2026-141596 are listed as affecting 2.11.0. Their fixes are
## merged on libexpat's master but not yet in a release, so this recipe
## carries them as patches in ``patches/`` (tracked under SEC-830 and the
## reprobuild-pm issue
## ``2026-12-15-expat-2-11-0-advisories-fixed-upstream-unreleased.md``),
## together with libexpat PR 1543 (``XML_SetHashSalt(0)`` after a
## non-zero salt).
## CVE-2026-154165 (GHSA-fc85-fwhq-fx96), also listed as affecting 2.11.0,
## is carried as well: its fix, libexpat PR 1575 (merge d2fde09e),
## together with the three merges that fix builds on, libexpat PR 1531
## (d1ad6236), PR 1558 (c50efcc7) and PR 1582 (91590ace).
##
## Each patch numbered 01-05, 07-11 and 12 is ``git diff <merge>^1
## <merge>`` of the upstream merge commit, limited to the paths listed,
## byte for byte:
##
##   * ``01-expat-pr1534-e263ba0223b8.patch``: libexpat PR 1534, merge
##     ``e263ba0223b802e24d2541f6140f667cef505e86``, ``expat/lib``
##     (CVE-2026-137951). Left out: ``.github/workflows/mingw-clang.yml``
##     (a CI job).
##   * ``02-expat-pr1537-ae1ada35c871.patch``: libexpat PR 1537, merge
##     ``ae1ada35c87169f48202ac37b007c27c92cc5a61``, ``expat/lib``
##     (CVE-2026-137992). Nothing left out.
##   * ``03-expat-pr1542-506dc1424afc.patch``: libexpat PR 1542, merge
##     ``506dc1424afcfea4837f3b402aa9de0ce44e08b4``, ``expat/lib``
##     (CVE-2026-139881). Nothing left out.
##   * ``04-expat-pr1535-d6febd894fd9.patch``: libexpat PR 1535, merge
##     ``d6febd894fd9e1df62af203d16bd478f7e7e50b4``, ``expat/lib`` and
##     ``expat/tests`` (CVE-2026-141595, with its upstream tests). Nothing
##     left out.
##   * ``05-expat-pr1545-c878885fe8fb.patch``: libexpat PR 1545, merge
##     ``c878885fe8fbee8b63ab2d7068be70c83cd7f1b4``, ``expat/lib``
##     (CVE-2026-141596).
##   * ``06-expat-pr1545-c878885fe8fb-tests-reanchored.patch``: the same
##     merge's test hunks (``expat/tests/misc_tests.c``), the only
##     non-byte-identical patch, and it touches only that test file. Its
##     added lines are byte-identical to upstream's; its context lines and
##     hunk headers come from 2.11.0. Upstream's context is a test that a
##     later, unrelated master commit added
##     (8ee5a2dfffad1349432953e9ba0fce171ec15bfe, the test commit of libexpat
##     PR 1538, whose library fix this recipe does not carry) and 2.11.0
##     lacks, so upstream's hunks do not apply to 2.11.0.
##   * ``07-expat-pr1543-ed7fd9b9f5f6.patch``: libexpat PR 1543, merge
##     ``ed7fd9b9f5f6c1cf6186e6a6b2e52b648f4e5c19``, ``expat/lib``. Nothing
##     left out (the PR has no tests).
##   * ``08-expat-pr1531-d1ad6236463e.patch``: libexpat PR 1531, merge
##     ``d1ad6236463e56f3ea594cb74418c920db6e85c1``, ``expat/lib`` (a
##     comment in ``expat.h``, which libexpat PR 1575's ``expat.h`` hunk
##     needs as context).
##   * ``09-expat-pr1558-c50efcc773af.patch``: libexpat PR 1558, merge
##     ``c50efcc773af493b39721dd8c05c61b6e7810f60``, ``expat/lib``.
##     Behaviour change: subparsers register with their parent, and
##     ``XML_ParserFree`` and ``XML_ParserReset`` refuse to act on a parser
##     that still has subparsers (``XML_ParserFree`` then leaves the parser
##     allocated; ``XML_ParserReset`` returns ``XML_FALSE``), so they no
##     longer damage those subparsers.
##   * ``10-expat-pr1582-91590ace724e.patch``: libexpat PR 1582, merge
##     ``91590ace724e796cb177e1c14051ff937bc1c2ae``, ``expat/lib`` (parent
##     parsers keep a list of their subparsers; the PR has no tests).
##   * ``11-expat-pr1575-d2fde09e5503.patch``: libexpat PR 1575, merge
##     ``d2fde09e5503f8ff70750f92f37292be2748b15c``, ``expat/lib``
##     (CVE-2026-154165). Left out: ``expat/doc/reference.html``
##     (documentation). Behaviour change: ``XML_Parse`` and
##     ``XML_ParseBuffer`` fail with ``XML_ERROR_NOT_SAFE_TO_START`` when
##     another parser sharing the DTD is busy; an external parameter-entity
##     handler that leaves the shared DTD state changed yields
##     ``XML_ERROR_EXTERNAL_ENTITY_HANDLING``; and a nested ``<!ELEMENT`` is
##     a syntax error.
##   * ``12-expat-pr1531-d1ad6236463e-tests.patch``: libexpat PR 1531's
##     ``expat/tests`` hunks (a test of ``XML_ErrorString`` for every
##     error code).
##   * ``13-expat-pr1558-c50efcc773af-tests-reanchored.patch``: libexpat
##     PR 1558's two new tests and their registrations, added lines as
##     upstream's, context from this tree. Left out: upstream's hunks
##     renaming ``test_props_hash_salt_refused_after_parsing_finished``, a
##     test libexpat PR 1555 (merge 33aca750) added and 2.11.0 does not
##     have.
##   * ``14-expat-pr1575-d2fde09e5503-tests-reanchored.patch``: libexpat
##     PR 1575's test hunks (the ``XML_ErrorString`` loop bound and three
##     new tests), added and removed lines as upstream's; the registration
##     hunk's context is this tree's (upstream's includes the test 13
##     leaves out).
##
## The library hunks of all ten merges (01-05, 07-11) are byte-identical
## to upstream and apply to 2.11.0 with exact context; only their line
## offsets differ, because the merges' parents are later master commits.
##
## ABI: 11 appends ``XML_ERROR_NOT_SAFE_TO_START`` to ``enum XML_Error``,
## after ``XML_ERROR_NOT_STARTED``; the existing values are unchanged, so
## the change is additive (upstream marks the value "Added in 2.12.0").
## The soname stays ``libexpat.so.1``.
## The configure step runs ``patches/apply-upstream-fixes.sh`` before
## ``./configure``. It fails closed: each patch and
## ``patches/post-checks.tsv`` must match its pinned sha256; every file the
## patches touch must be byte-identical to 2.11.0 (or to the pinned
## patched result, when the step re-runs on a tree it already patched;
## then nothing is applied twice); each post-check line in
## ``post-checks.tsv`` (lines the patches add, with their counts in
## 2.11.0 and after patching: at least one per patch; the parsing
## hunks of 04 (storeAtts and defineAttribute) and 05 (doContent and
## internalEntityProcessor); the subparser refusals and the
## out-of-memory ``parserFree`` call of 10; and one in
## every library hunk of 11) must occur exactly its 2.11.0
## count beforehand; every hunk must apply (``git apply``, no fuzz, run
## without inherited git repository or configuration variables and with
## discovery stopped above the source tree); and after patching every
## post-check line must occur exactly its patched count and every
## patched file's sha256 must match. The build
## block also refuses any recipe version other than
## ``ExpatUpstreamFixesBase``.
##
## Drop the whole set (``patches/``, the ``srcPatches`` entry and
## ``ExpatUpstreamFixesBase``) at the first expat release that contains
## all ten merges.
##
## CVE-2026-137951 needs a build with both ``XML_UNICODE`` and
## ``XML_GE == 0``, and CVE-2026-139881 needs the ``/dev/urandom`` reader
## to be called; neither holds for this build (see "Hash-salt entropy
## source"). Both fixes are carried anyway, so that the source matches
## upstream.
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

const ExpatUpstreamFixesBase* = "2.11.0"
  ## The only expat release the patches in ``patches/`` apply to.

proc checkUpstreamFixesBase*(version: string) =
  ## Refuses a version the patches in ``patches/`` were not made for.
  if version != ExpatUpstreamFixesBase:
    raise newException(ValueError,
      "expat " & version & ": the patches in patches/ apply only to " &
      ExpatUpstreamFixesBase & "; drop them (or rebase them) together " &
      "with the version change")

const ExpatUpstreamFixesPatch* =
  "sh ./patches/apply-upstream-fixes.sh ./patches ./src"
  ## Applies, then verifies, the pinned upstream fixes before configure.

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
    ## patches/apply-upstream-fixes.sh applies the patches with git
    ## (``git apply``; the catalog has no patch(1) tool; 2.32 or later
    ## for ``GIT_CONFIG_GLOBAL``) and checks pinned hashes and post-check
    ## lines with sha256sum and grep.
    "git >=2.32"
    "sha256sum"
    "grep"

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
      for version in registeredVersions("expatSource"):
        checkUpstreamFixesBase(version.version)
      let opts = @[
        "--disable-static",
        "--without-docbook",
        "--without-examples",
        "--without-tests",
        "--with-arc4random-buf",
      ]
      let pkg = autotools_package(srcDir = "./src", configureOptions = opts,
        srcPatches = @[ExpatUpstreamFixesPatch])
      discard pkg.library("libExpat")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## TODO(M9.R.5b): derive runtime closure from pkg-config /
    ## DT_NEEDED inspection of the linked artifacts. Empty until
    ## the M9.R.5b per-recipe pass populates per-output ELF
    ## interrogation.
    discard
