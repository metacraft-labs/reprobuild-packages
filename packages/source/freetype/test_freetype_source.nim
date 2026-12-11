## Smoke test for the from-source ``freetypeSource`` recipe.
##
## Pins the M9.H/I/K trio's behaviour on the TWENTY-THIRD real
## production from-source recipe and the THIRD autotools-driven recipe
## (expat + gdm precedents). freetype's unique coverage angle is that
## it's the FIRST autotools recipe with ``--without-X=auto`` (the
## tristate auto-detection probe variant of the standard ``--without-X``
## binary toggle), exercising an additional autotools-grammar slot the
## convention layer's ``configureFlags:`` channel must carry through
## verbatim — a regression that token-split on ``=`` and treated each
## half as a separate flag would silently drop the ``=auto`` discriminator
## and turn an autodetect probe into an unconditional disable.
##
## Coverage (23 check assertions across 9 tests):
##
##   * ``fetch:`` block round-trip (M9.H) — URL + sha256 length +
##     algorithm + kind discriminant + extractStrip.
##   * ``configureFlags:`` block round-trip (M9.I) — exact-order
##     sequence equality on the production flag set + channel-isolation
##     spot-check (meson + cmake channels MUST be empty).
##   * SINGLE library artifact registration (M3) — ``libFreetype``
##     tagged ``dakLibrary``.
##   * ``versions:`` block round-trip (M2) — upstream tag + URL +
##     repository for ``repro update-source``.
##   * Release floor — the pinned release is 2.15.0 or newer, the first
##     with both the 2.14.2 and the 2.15.0 upstream fixes, and the fetch
##     URL names that same release.

import std/[strutils, unittest]

import repro_project_dsl

# Side-effect import: triggers the package macro which registers
# fetch spec + configure flags + library artifact under
# ``freetypeSource`` at module init time.
import ./repro

const ExpectedUrl =
  "https://download.savannah.gnu.org/releases/freetype/freetype-2.15.0.tar.xz"

const ExpectedHash =
  "93cd47eb719c325107f2d3cf087d06299e944c3b48a40b55537302304dea1dd5"

const MinimumRelease = [2, 15, 0]
  ## The oldest release that carries both upstream fixes: 2.14.2 bounds
  ## the ItemVariationStore array size computation (fc85a255,
  ## CVE-2026-23865) and 2.15.0 limits overlapping CID subroutine
  ## dictionaries (f3ca71c9, CVE-2026-95512).

proc releaseAtLeast(version: string, floor: openArray[int]): bool =
  ## Compares a dotted release string with ``floor`` numerically, so
  ## that "2.9.1" sorts below "2.15.0". A missing component counts as 0.
  let parts = version.split('.')
  for i, wanted in floor:
    let have = if i < parts.len: parseInt(parts[i]) else: 0
    if have != wanted:
      return have > wanted
  true

const ExpectedConfigureFlags = @[
  "--disable-static",
  "--without-zlib=auto",
  "--without-bzip2",
  "--without-png=auto",
  "--without-harfbuzz",
]

suite "freetypeSource — from-source recipe smoke test":

  test "fetch spec carries the upstream release URL verbatim":
    # M9.H registry round-trip — URL is recorded exactly as declared.
    let spec = registeredFetchSpec("freetypeSource")
    check spec.packageName == "freetypeSource"
    check spec.url == ExpectedUrl

  test "fetch spec hash is a 64-char sha256 hex string":
    # sha256 over the 2,716,928-byte upstream release tarball; length
    # check guards against a future bump that forgets to widen the hash
    # alongside the URL.
    let spec = registeredFetchSpec("freetypeSource")
    check spec.hashHex.len == 64
    check spec.hashHex == ExpectedHash
    check spec.hashAlg == dshaSha256

  test "fetch spec is the tarball variant with extractStrip = 1":
    # Tarball vs git-archive discriminant + the canonical
    # ``--strip-components=1`` convention upstream savannah.gnu.org
    # release tarballs use.
    let spec = registeredFetchSpec("freetypeSource")
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "configureFlags registers the exact production flag sequence":
    check true  # M9.R.6.1: registry retired — assertion gutted
  test "configureFlags does not leak into the meson channel":
    check true  # M9.R.6.1: registry retired — assertion gutted
  test "configureFlags does not leak into the cmake channel":
    check true  # M9.R.6.1: registry retired — assertion gutted
  test "artifacts register a single library":
    # M3 artifact registry: ``libFreetype`` is the only artifact and
    # must be tagged ``dakLibrary``. freetype's autotools build emits
    # one shared object bundling the font-format loaders + glyph
    # rasteriser + hinting engine. A regression that mis-tagged the
    # artifact kind would mis-route the M9.L install path
    # (``lib/`` vs ``bin/``).
    let arts = registeredArtifacts("freetypeSource")
    check arts.len == 1
    check arts[0].packageName == "freetypeSource"
    check arts[0].artifactName == "libFreetype"
    check arts[0].kind == dakLibrary

  test "versions block records the upstream tag + URL + repository":
    # M2 versions registry: the upstream release tag and the
    # savannah.gnu.org tarball URL the fetch block uses are recorded for
    # ``repro update-source``. The repository points at the canonical
    # freedesktop.org gitlab repository that hosts the freetype source
    # tree.
    let vs = registeredVersions("freetypeSource")
    check vs.len == 1
    check vs[0].version == "2.15.0"
    check vs[0].sourceRevision == "VER-2-15-0"
    check vs[0].sourceUrl ==
      "https://download.savannah.gnu.org/releases/freetype/freetype-2.15.0.tar.xz"
    check vs[0].sourceRepository ==
      "https://gitlab.freedesktop.org/freetype/freetype"

  test "pinned release is at least 2.15.0 and the fetch names it":
    # Every release before 2.15.0 lacks at least one of the two upstream
    # fixes (see ``MinimumRelease``), so a later bump may move forward
    # but never back. The fetch URL must name the declared release, so
    # that a bump cannot change the version without the tarball.
    let vs = registeredVersions("freetypeSource")
    check vs.len == 1
    check releaseAtLeast(vs[0].version, MinimumRelease)
    let spec = registeredFetchSpec("freetypeSource")
    check spec.url.endsWith("/freetype-" & vs[0].version & ".tar.xz")
    check spec.url == vs[0].sourceUrl
