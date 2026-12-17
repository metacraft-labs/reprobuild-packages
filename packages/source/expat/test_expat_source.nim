## Smoke test for the from-source ``expatSource`` recipe.
##
## Pins the M9.H/I/K trio's behaviour on the FOURTEENTH real production
## from-source recipe and the FIRST autotools-driven recipe. Prior
## thirteen recipes covered three of the five M9.I flag-injection
## channels (meson + make + cmake). expat's unique coverage angle vs
## the prior thirteen is the ``configureFlags:`` channel — the first
## place to exercise the M9.I per-channel partitioning property from
## the autotools ``./configure`` side. The cross-channel isolation
## pin below would surface a regression that leaks ``./configure``
## flags into the meson, cmake, or make channels (or vice versa).
##
## Coverage includes fetch metadata, configure actions, tool declarations,
## library registration and version metadata.
##
##   * ``fetch:`` block round-trip (M9.H) — URL + sha256 length +
##     algorithm + kind discriminant + extractStrip.
##   * ``configureFlags:`` block round-trip (M9.I) — exact-order
##     sequence equality on the production flag set + channel-isolation
##     spot-check (meson + cmake channels MUST be empty).
##   * SINGLE library artifact registration (M3) — ``libExpat``
##     tagged ``dakLibrary``.
##   * ``versions:`` block round-trip (M2) — upstream tag + URL +
##     repository for ``repro update-source``.

import std/[os, strutils, unittest]

when defined(reproProviderMode):
  import repro_core

import repro_project_dsl

# Side-effect import: triggers the package macro which registers
# fetch spec + configure flags + library artifact under
# ``expatSource`` at module init time.
import ./repro

const ExpectedUrl =
  "https://github.com/libexpat/libexpat/releases/download/R_2_11_0/expat-2.11.0.tar.xz"

const ExpectedHash =
  "61e7614b602201c28a189dafee78f5bceaee192bbde46a930752ff09cf5542fa"

const UpstreamFixPatches = [
  ("01-expat-pr1534-e263ba0223b8.patch",
   "e263ba0223b802e24d2541f6140f667cef505e86"),
  ("02-expat-pr1537-ae1ada35c871.patch",
   "ae1ada35c87169f48202ac37b007c27c92cc5a61"),
  ("03-expat-pr1542-506dc1424afc.patch",
   "506dc1424afcfea4837f3b402aa9de0ce44e08b4"),
  ("04-expat-pr1535-d6febd894fd9.patch",
   "d6febd894fd9e1df62af203d16bd478f7e7e50b4"),
  ("05-expat-pr1545-c878885fe8fb.patch",
   "c878885fe8fbee8b63ab2d7068be70c83cd7f1b4"),
  ("06-expat-pr1545-c878885fe8fb-tests-reanchored.patch",
   "c878885fe8fbee8b63ab2d7068be70c83cd7f1b4"),
  ("07-expat-pr1543-ed7fd9b9f5f6.patch",
   "ed7fd9b9f5f6c1cf6186e6a6b2e52b648f4e5c19"),
]

const ExpectedConfigureFlags = @[
  "--disable-static",
  "--without-docbook",
  "--without-examples",
  "--without-tests",
  "--with-arc4random-buf",
]

suite "expatSource — from-source recipe smoke test":

  test "fetch spec carries the upstream release URL verbatim":
    # M9.H registry round-trip — URL is recorded exactly as declared.
    let spec = registeredFetchSpec("expatSource")
    check spec.packageName == "expatSource"
    check spec.url == ExpectedUrl

  test "fetch spec hash is a 64-char sha256 hex string":
    # sha256 over the 559,812-byte upstream release tarball; the
    # header records the same digest.
    let spec = registeredFetchSpec("expatSource")
    check spec.hashHex.len == 64
    check spec.hashHex == ExpectedHash
    check spec.hashAlg == dshaSha256
    const recipe = staticRead("repro.nim")
    check ("sha256 = " & ExpectedHash) in recipe

  test "records the release signing key and subkey":
    check ExpatReleaseKeyFingerprint ==
      "3176EF7DB2367F1FCA4F306B1F9B0E909AF37285"
    check ExpatReleaseSigningSubkey ==
      "CB8DE70A90CFBF6C3BF5CC5696262ACFFBD3AEC6"
    # The header gives the same keys, in groups of four.
    const recipe = staticRead("repro.nim")
    for fingerprint in [ExpatReleaseKeyFingerprint, ExpatReleaseSigningSubkey]:
      var spaced = ""
      for i in countup(0, fingerprint.high, 4):
        if spaced.len > 0: spaced.add ' '
        spaced.add fingerprint[i ..< i + 4]
      check spaced in recipe

  test "header records the signing key's expiry":
    const recipe = staticRead("repro.nim")
    check "expire on\n## 2026-12-28" in recipe.replace("\r\n", "\n")

  test "header tracks the advisories open against 2.11.0":
    const recipe = staticRead("repro.nim")
    for id in ["CVE-2026-137951", "CVE-2026-137992", "CVE-2026-139881",
               "CVE-2026-141595", "CVE-2026-141596"]:
      check id in recipe
    check "SEC-830" in recipe
    check "2026-12-15-expat-2-11-0-advisories-fixed-upstream-unreleased.md" in
      recipe

  test "carries the pinned upstream fix patches, in order":
    const recipe = staticRead("repro.nim")
    const script = staticRead("patches/apply-upstream-fixes.sh")
    var previous = -1
    for (name, merge) in UpstreamFixPatches:
      # The header names each patch and the merge commit it comes from;
      # the applier lists each patch, in this order.
      check name in recipe
      check merge in recipe
      let position = script.find("  " & name & "\n")
      check position > previous
      previous = position
    # The non-library hunks left out are named.
    check ".github/workflows/mingw-clang.yml" in recipe
    # The advisory whose fix is not carried is named as such.
    check "CVE-2026-154165 (GHSA-fc85-fwhq-fx96): not yet carried." in recipe
    # The patch files exist next to the recipe.
    const patchTexts = [
      staticRead("patches/01-expat-pr1534-e263ba0223b8.patch"),
      staticRead("patches/02-expat-pr1537-ae1ada35c871.patch"),
      staticRead("patches/03-expat-pr1542-506dc1424afc.patch"),
      staticRead("patches/04-expat-pr1535-d6febd894fd9.patch"),
      staticRead("patches/05-expat-pr1545-c878885fe8fb.patch"),
      staticRead("patches/06-expat-pr1545-c878885fe8fb-tests-reanchored.patch"),
      staticRead("patches/07-expat-pr1543-ed7fd9b9f5f6.patch"),
    ]
    for text in patchTexts:
      check text.startsWith("diff --git a/expat/")
      # Upstream's CI files are not carried.
      check "diff --git a/.github/" notin text

  test "each post-check line the applier reads is a line its patch adds":
    # The applier reads post-checks.tsv (patch, file, count in 2.11.0,
    # count after patching, line); check that very file: rows in patch
    # order, at least one per patch, each line one its patch adds (absent
    # from 2.11.0, present after).
    let patches = currentSourcePath.parentDir / "patches"
    var names: seq[string]
    for row in readFile(patches / "post-checks.tsv").splitLines():
      if row.len == 0: continue
      let fields = row.split('\t')
      check fields.len == 5
      if fields.len != 5: continue
      if names.len == 0 or names[^1] != fields[0]: names.add(fields[0])
      check fields[2] == "0"
      check fields[3] == "1"
      let text = readFile(patches / fields[0])
      check ("\n+" & fields[4] & "\n") in text
      check ("+++ b/expat/" & fields[1] & "\n") in text
    var expected: seq[string]
    for (name, _) in UpstreamFixPatches: expected.add(name)
    check names == expected

  test "the fix hunks of 04 and 05 have their own post-checks":
    let tsv = readFile(currentSourcePath.parentDir / "patches" /
      "post-checks.tsv")
    for line in [
        "04-expat-pr1535-d6febd894fd9.patch\tlib/xmlparse.c\t0\t1\t" &
          "  for (size_t i = 0; i < elementType->nValueDefaultIndex; i++) {",
        "05-expat-pr1545-c878885fe8fb.patch\tlib/xmlparse.c\t0\t1\t" &
          "          openEntity->entity->insideCdata = true;",
        "05-expat-pr1545-c878885fe8fb.patch\tlib/xmlparse.c\t0\t1\t" &
          "      if (entity->insideCdata) {"]:
      check line in tsv
    const script = staticRead("patches/apply-upstream-fixes.sh")
    check "post-checks.tsv" in script

  test "the fixes apply only to the version they were made for":
    let vs = registeredVersions("expatSource")
    check vs.len == 1
    check vs[0].version == ExpatUpstreamFixesBase
    checkUpstreamFixesBase(ExpatUpstreamFixesBase)
    expect ValueError:
      checkUpstreamFixesBase("2.12.0")
    const recipe = staticRead("repro.nim")
    check "at the first expat release that contains\n## all six merges" in
      recipe.replace("\r\n", "\n")

  test "fetch spec is the tarball variant with extractStrip = 1":
    # Tarball vs git-archive discriminant + the canonical
    # ``--strip-components=1`` convention upstream GitHub release
    # tarballs use.
    let spec = registeredFetchSpec("expatSource")
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "declares the text tools used by configure and config.status":
    let dependencies = registeredAuthoredNativeBuildDeps("expatSource")
    for tool in ["awk", "cmp", "diff"]:
      check tool in dependencies

  test "artifacts register a single library":
    # M3 artifact registry: ``libExpat`` is the only artifact and
    # must be tagged ``dakLibrary``. expat's autotools build emits
    # one shared object bundling the SAX/expat parser core + the
    # namespace parser + the XML decoder helpers. A regression that
    # mis-tagged the artifact kind would mis-route the M9.L install
    # path (``lib/`` vs ``bin/``).
    let arts = registeredArtifacts("expatSource")
    check arts.len == 1
    check arts[0].packageName == "expatSource"
    check arts[0].artifactName == "libExpat"
    check arts[0].kind == dakLibrary

  test "versions block records the upstream tag + URL + repository":
    # M2 versions registry: the upstream GitHub release tag is
    # recorded for ``repro update-source``; ``sourceUrl`` is the URL
    # the fetch block downloads. The repository points at
    # the canonical GitHub project that hosts the libexpat source
    # tree.
    let vs = registeredVersions("expatSource")
    check vs.len == 1
    check vs[0].version == "2.11.0"
    check vs[0].sourceRevision == "R_2_11_0"
    check vs[0].sourceUrl == ExpectedUrl
    check vs[0].sourceRepository ==
      "https://github.com/libexpat/libexpat"

  when defined(reproProviderMode):
    proc emittedActions(): seq[BuildActionDef] =
      let projectRoot = currentSourcePath.parentDir
      let package = PackageDef(
        packageName: "expatSource", sourceFile: projectRoot / "repro.nim",
        hasDevEnv: false, devEnvBodyHash: "", toolUses: @[])
      let request = ProviderGraphRequest(
        kind: prkGraphInvocation, providerArtifactId: "test-provider",
        entryPointId: "expatSource.root", entryPointBodyHash: "test-body",
        reason: girExplicitUserRequest, arguments: projectRoot,
        namespace: "project")
      let fragment = buildPackageFragment(package, request,
        proc() = buildExpatSourcePackage(), includeDefault = false)
      for node in fragment.nodes:
        if node.kind == gnkAction:
          result.add(decodeBuildActionPayload(toBytes(node.payload)))

    proc configureAction(): BuildActionDef =
      for action in emittedActions():
        if action.commandStatsId == "autotools_package.configure":
          return action
      raise newException(ValueError, "Expat configure action is missing")

    proc configureScript(action: BuildActionDef): string =
      for arg in action.call.arguments:
        if arg.name == "argv":
          let argv = arg.encodedValue.split("\x1f")
          if argv.len >= 3:
            return argv[2]
      raise newException(ValueError, "Expat configure command is missing")

    test "configure action preserves the production flag order":
      let script = configureAction().configureScript()
      var previous = -1
      for flag in ExpectedConfigureFlags:
        let position = script.find(flag)
        check position > previous
        previous = position

    test "configureFlags does not leak into the meson channel":
      for action in emittedActions():
        check action.call.packageName != "meson"
        check not action.commandStatsId.startsWith("meson")

    test "configureFlags does not leak into the cmake channel":
      for action in emittedActions():
        check action.call.packageName != "cmake"
        check not action.commandStatsId.startsWith("cmake")

    test "configure action includes the declared text tools":
      let configure = configureAction()
      for tool in ["awk", "cmp", "diff", "git", "sha256sum", "grep"]:
        check tool in configure.toolIdentityRefs

    test "configure applies the upstream fixes before ./configure":
      let script = configureAction().configureScript()
      let patchAt = script.find(ExpatUpstreamFixesPatch)
      check patchAt >= 0
      check patchAt < script.find("/configure ")
      # srcPatches run under set -e, so a failing apply stops the step.
      check script.startsWith("set -e; " & ExpatUpstreamFixesPatch & "; ")
