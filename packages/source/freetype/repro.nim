## Source-from-tarball freetype recipe — the TWENTY-THIRD real from-
## source production recipe to exercise the M9.H/I/K trio
## (fetch: + configureFlags: + convention-layer fetch-action emission).
##
## Prior twenty-two from-source recipes — fourteen meson (dbus-broker,
## libdrm, wayland, wlroots, sway, libxkbcommon, pixman, libinput, cairo,
## pango, gdk-pixbuf, glib2, mutter, gnome-shell), one make
## (linux-kernel), five CMake (json-c, kcoreaddons, kwin,
## plasma-workspace, sddm), two autotools (expat, gdm) — collectively
## covered every M9.I flag-injection channel. freetype is the THIRD
## autotools-driven recipe, joining expat + gdm as autotools exemplars
## and exercising the ``configureFlags:`` channel for the FONT-RENDERING
## foundation of the v1 desktop story.
##
## ## Why freetype matters for the v1 desktop story
##
## freetype is the font-glyph rasteriser the entire Linux desktop UI
## stack depends on: pango's font backend, fontconfig's font matcher,
## harfbuzz's complex-script shaper, cairo's font rendering, GTK +
## Qt + every browser. The sibling ``pangoSource`` recipe pins
## ``freetype >=2.10`` in its ``uses:`` block, so this recipe is the
## upstream-source side of that dependency edge. fontconfig + harfbuzz
## are the other immediate downstream consumers landing in the same
## batch.
##
## ## Source and sha256
##
## The ``fetch:`` block names the upstream release tarball on
## download.savannah.gnu.org, as the libacl and libattr recipes do, and
## pins its sha256. The same URL is recorded as ``sourceUrl`` in the
## ``versions:`` block. The tarball's detached ``.sig`` verifies against
## the FreeType release key of Werner Lemberg
## (``E306 7470 7856 409F F194  8010 BE6C 3AAC 63AD 8E3F``).
##
## ## Version choice — 2.15.0
##
## savannah.gnu.org publishes freetype releases at
## ``https://download.savannah.gnu.org/releases/freetype/``. 2.15.0
## (2026-10-12) is the newest release and the first that carries both
## of these upstream fixes, so no older release may be pinned here:
##
##   * 2.14.2: ``tt_var_load_item_variation_store`` checks its array
##     size computation for overflow (upstream commit fc85a255, which
##     31db10d9 folded into ``FT_QALLOC_MULT``; issue #1382,
##     CVE-2026-23865). Malformed HVAR / VVAR / MVAR tables in a
##     variable font no longer lead to out-of-bounds reads.
##   * 2.15.0: ``cid_read_subrs`` caps the subroutine data it reads
##     across all of a CID-keyed font's dictionaries at four times the
##     font file's size (upstream commit f3ca71c9, issue #1457,
##     CVE-2026-95512), so dictionaries that overlap can no longer make
##     the loader allocate and decrypt the same data without bound.
##
## The 2.15.0 ``docs/CHANGES`` names CVE-2026-95512; the CVE-2026-23865
## record names fc85a255 and 2.14.2. libfreetype is libtool interface
## 26 with age 20 (``libfreetype.so.6``), and anything ``>=2.10`` covers
## pango/harfbuzz/fontconfig consumption.
##
## sha256 = 93cd47eb719c325107f2d3cf087d06299e944c3b48a40b55537302304dea1dd5
##  (``freetype-2.15.0.tar.xz``, 2,716,928 bytes).
##
## ## Build shape
##
## The c_cpp_autotools convention (M9.K) reads both the M9.H ``fetch:``
## block and the M9.I ``configureFlags:`` block off this package's
## registries and lowers them into:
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
## downstream ``make`` + install glue lands in M9.L; the recipe records
## the library artifact via the ``library`` block so the M9.K artifact
## registry already knows what shared object to expect.
##
## ## Library artifact
##
## freetype's autotools build emits a single shared library
## (``libfreetype.so``) bundling the TrueType / OpenType / Type1 /
## CFF / WOFF font-format loaders + the glyph rasteriser + the FreeType
## hinting / autohinting engine. We register the artifact under the
## package-level identifier ``libFreetype`` (camelCased to follow the
## expat / json-c / gdk-pixbuf precedent of camelCasing the
## package-level artifact identifier).
##
## ## Configurables
##
## v1 ships NO configurables — the configure flags are hardcoded to the
## modern-desktop baseline per the task brief:
##
##   * ``--disable-static``    — skip the static archive (not used by
##                                the v1 desktop story; cuts build time
##                                + cache size). Matches the
##                                ``BUILD_STATIC_LIBS=OFF`` json-c
##                                precedent and the expat
##                                ``--disable-static`` precedent.
##   * ``--with-zlib=auto``    — let the autotools probe decide whether
##                                to link the host zlib (used for WOFF
##                                font decompression); falls back to
##                                freetype's bundled zlib.
##   * ``--without-bzip2``     — skip the optional bzip2 dependency
##                                (only used for compressed PCF bitmap
##                                fonts which the v1 desktop story
##                                doesn't ship).
##   * ``--with-brotli=no``    — build without brotli, which FreeType
##                                needs only to open WOFF2 fonts.
##   * ``--with-png=auto``     — let the autotools probe decide whether
##                                to link libpng (used for color-emoji
##                                bitmap fonts).
##   * ``--without-harfbuzz``  — break the freetype <-> harfbuzz
##                                dependency cycle (freetype is the
##                                LOWER layer; harfbuzz consumes
##                                freetype, not the other way around;
##                                only the optional auto-hinting
##                                feedback path uses harfbuzz which we
##                                disable here).
##
## Downstream configuration knobs would live here when the per-distro
## variants need different strategies (e.g. a variant that flips
## ``--with-harfbuzz`` for advanced auto-hinting bundles).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

# ---------------------------------------------------------------------------
# Package declaration
# ---------------------------------------------------------------------------

package freetypeSource:
  ## From-source freetype — twenty-third M9.H/I/K production recipe and
  ## THIRD autotools-driven recipe (expat + gdm precedents). The font
  ## rasteriser foundation that pango / harfbuzz / fontconfig / cairo /
  ## every Linux UI toolkit links against.
  ##
  ## Tier-2b c_cpp_autotools convention consumer: the convention layer
  ## reads the ``fetch:`` block (registered via ``registeredFetchSpec``)
  ## and the ``configureFlags:`` block (registered via
  ## ``registeredBuildFlags`` on the ``"configure"`` channel) and lowers
  ## them into fetch + configure BuildActions wired with the right URL +
  ## hash + flags. Single library artifact recipe.

  versions:
    ## Pinned upstream tag. ``sourceUrl`` records the canonical
    ## download.savannah.gnu.org release tarball URL, the one the
    ## ``fetch:`` block below fetches, so a future maintainer running
    ## ``repro update-source`` can re-fetch from upstream.
    ##
    ## ``sourceRepository`` points at the upstream
    ## gitlab.freedesktop.org repository — freetype's canonical home.
    "2.15.0":
      sourceRevision = "VER-2-15-0"
      sourceUrl = "https://download.savannah.gnu.org/releases/freetype/freetype-2.15.0.tar.xz"
      sourceRepository = "https://gitlab.freedesktop.org/freetype/freetype"

  fetch:
    ## The upstream release tarball, pinned by sha256 (see "Source and
    ## sha256" above). The convention layer's argv carries this URL and
    ## hash verbatim, so the engine's content-addressed cache
    ## fingerprint stays stable across rebuilds.
    url: "https://download.savannah.gnu.org/releases/freetype/freetype-2.15.0.tar.xz"
    sha256: "93cd47eb719c325107f2d3cf087d06299e944c3b48a40b55537302304dea1dd5"
    extractStrip: 1

  nativeBuildDeps:
    "awk"
    "cmp"
    "diff"
    ## autoconf generates the upstream ``configure`` script when the
    ## release tarball ships a stale ``configure.ac``.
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
    ## gcc is the host C toolchain — freetype is plain C99 with light
    ## use of autoconf macros.
    "gcc >=11"
    ## pkg-config is used by the configure script to probe for optional
    ## zlib / libpng dependencies that the ``=auto`` flag values enable
    ## when present on the host.
    "pkg-config"

  config:
    ## No prefix lifted from `configureFlags:`; flags inlined in the `build:` block.
    discard
  library libFreetype:
    ## ``libfreetype.so`` — the TrueType / OpenType / Type1 / CFF /
    ## WOFF font-format loader + glyph rasteriser + hinting /
    ## autohinting engine. Every Linux UI toolkit (GTK, Qt, browsers,
    ## terminal emulators) links against this transitively via pango +
    ## harfbuzz + fontconfig + cairo. v1 records the artifact only; the
    ## per-artifact build body lands in M9.L when the convention's
    ## make-spawn + install-glue closes.
    discard

  build:
    ## M9.R.5b — explicit `build:` block constructed from the lifted `config:` values + the inlined verbatim flags. Calls the M9.R.2b high-level `autotools_package(...)` constructor.
    setCurrentOwningPackageOverride("freetypeSource")
    try:
      let opts = @[
        "--disable-static",
        # M9.R.14f.6 — freetype's configure recognises EITHER
        # ``--with-zlib`` or ``--without-zlib`` for the auto-detection
        # gate, NOT ``--without-zlib=auto`` (which the autoconf macros
        # reject as "invalid package name"). The v1 desktop story
        # wants zlib + libpng + harfbuzz auto-detected when present, so
        # use the ``--with-X=auto`` form for both.
        "--with-zlib=auto",
        "--without-bzip2",
        "--with-brotli=no",
        "--with-png=auto",
        "--without-harfbuzz",
      ]
      let pkg = autotools_package(srcDir = "./src", configureOptions = opts)
      discard pkg.library("libFreetype")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## TODO(M9.R.5b): derive runtime closure from pkg-config /
    ## DT_NEEDED inspection of the linked artifacts. Empty until
    ## the M9.R.5b per-recipe pass populates per-output ELF
    ## interrogation.
    discard
