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

import std/[os, osproc, strutils, unittest]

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
  ("08-expat-pr1531-d1ad6236463e.patch",
   "d1ad6236463e56f3ea594cb74418c920db6e85c1"),
  ("09-expat-pr1558-c50efcc773af.patch",
   "c50efcc773af493b39721dd8c05c61b6e7810f60"),
  ("10-expat-pr1582-91590ace724e.patch",
   "91590ace724e796cb177e1c14051ff937bc1c2ae"),
  ("11-expat-pr1575-d2fde09e5503.patch",
   "d2fde09e5503f8ff70750f92f37292be2748b15c"),
  ("12-expat-pr1531-d1ad6236463e-tests.patch",
   "d1ad6236463e56f3ea594cb74418c920db6e85c1"),
  ("13-expat-pr1558-c50efcc773af-tests-reanchored.patch",
   "c50efcc773af493b39721dd8c05c61b6e7810f60"),
  ("14-expat-pr1575-d2fde09e5503-tests-reanchored.patch",
   "d2fde09e5503f8ff70750f92f37292be2748b15c"),
]

const ExpectedConfigureFlags = @[
  "--disable-static",
  "--without-docbook",
  "--without-examples",
  "--without-tests",
  "--with-arc4random-buf",
]

proc fileSha256(path: string): string =
  let (output, code) = execCmdEx("sha256sum " & quoteShell(path))
  doAssert code == 0, output
  output.splitWhitespace()[0]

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
    check "expat/doc/reference.html" in recipe
    check "test_props_hash_salt_refused_after_parsing_finished" in recipe
    # The left-out rename names the libexpat PR that added that test.
    check "test libexpat PR 1555 (merge 33aca750) added" in
      recipe.replace("\r\n", "\n").replace("\n##     ", " ")
    # CVE-2026-154165 is carried now, with the ABI and behaviour notes.
    check "not yet carried" notin recipe
    check "CVE-2026-154165" in recipe
    check "XML_ERROR_NOT_SAFE_TO_START" in recipe
    check "``XML_ParserFree`` and ``XML_ParserReset`` refuse" in recipe
    # The patch files exist next to the recipe.
    const patchTexts = [
      staticRead("patches/01-expat-pr1534-e263ba0223b8.patch"),
      staticRead("patches/02-expat-pr1537-ae1ada35c871.patch"),
      staticRead("patches/03-expat-pr1542-506dc1424afc.patch"),
      staticRead("patches/04-expat-pr1535-d6febd894fd9.patch"),
      staticRead("patches/05-expat-pr1545-c878885fe8fb.patch"),
      staticRead("patches/06-expat-pr1545-c878885fe8fb-tests-reanchored.patch"),
      staticRead("patches/07-expat-pr1543-ed7fd9b9f5f6.patch"),
      staticRead("patches/08-expat-pr1531-d1ad6236463e.patch"),
      staticRead("patches/09-expat-pr1558-c50efcc773af.patch"),
      staticRead("patches/10-expat-pr1582-91590ace724e.patch"),
      staticRead("patches/11-expat-pr1575-d2fde09e5503.patch"),
      staticRead("patches/12-expat-pr1531-d1ad6236463e-tests.patch"),
      staticRead("patches/13-expat-pr1558-c50efcc773af-tests-reanchored.patch"),
      staticRead("patches/14-expat-pr1575-d2fde09e5503-tests-reanchored.patch"),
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
      let text = readFile(patches / fields[0])
      # The patched count is how often the patch adds the line.
      check fields[3] == $text.count("\n+" & fields[4] & "\n")
      check fields[3] != "0"
      check ("+++ b/expat/" & fields[1] & "\n") in text
    var expected: seq[string]
    for (name, _) in UpstreamFixPatches: expected.add(name)
    check names == expected

  test "the fix hunks have their own post-checks":
    let tsv = readFile(currentSourcePath.parentDir / "patches" /
      "post-checks.tsv")
    for line in [
        "04-expat-pr1535-d6febd894fd9.patch\tlib/xmlparse.c\t0\t1\t" &
          "  for (size_t i = 0; i < elementType->nValueDefaultIndex; i++) {",
        "05-expat-pr1545-c878885fe8fb.patch\tlib/xmlparse.c\t0\t1\t" &
          "          openEntity->entity->insideCdata = true;",
        "05-expat-pr1545-c878885fe8fb.patch\tlib/xmlparse.c\t0\t1\t" &
          "      if (entity->insideCdata) {",
        "10-expat-pr1582-91590ace724e.patch\tlib/xmlparse.c\t0\t1\t" &
          "      || parser->m_subParsers)",
        "10-expat-pr1582-91590ace724e.patch\tlib/xmlparse.c\t0\t1\t" &
          "  if (isCalledFromInsideHandler(parser) || parser->m_subParsers)",
        "10-expat-pr1582-91590ace724e.patch\tlib/xmlparse.c\t0\t1\t" &
          "    parserFree(parser, /*unregisterFromParent=*/! registrationFailed);",
        "11-expat-pr1575-d2fde09e5503.patch\tlib/xmlparse.c\t0\t3\t" &
          "        if (dtd->scaffLevel == 0)",
        "11-expat-pr1575-d2fde09e5503.patch\tlib/xmlparse.c\t0\t2\t" &
          "      parser->m_errorCode = XML_ERROR_NOT_SAFE_TO_START;",
        "11-expat-pr1575-d2fde09e5503.patch\tlib/xmlparse.c\t0\t3\t" &
          "              = callExternalEntityRefHandler(parser, " &
          "/*context=*/NULL, entity);",
        "11-expat-pr1575-d2fde09e5503.patch\tlib/xmlparse.c\t0\t1\t" &
          "            const int status = callExternalEntityRefHandler(",
        "11-expat-pr1575-d2fde09e5503.patch\tlib/xmlparse.c\t0\t1\t" &
          "      // NOTE: `<!ELEMENT ...>` does not nest",
        "11-expat-pr1575-d2fde09e5503.patch\tlib/xmlparse.c\t0\t1\t" &
          "          if (! handleDefault && dtd->scaffCount > 0) {"]:
      check line in tsv

  test "every library hunk of 11 has a post-check line":
    let patches = currentSourcePath.parentDir / "patches"
    var lines: seq[string]
    for row in readFile(patches / "post-checks.tsv").splitLines():
      let fields = row.split('\t')
      if fields.len == 5 and fields[0] == "11-expat-pr1575-d2fde09e5503.patch":
        lines.add(fields[4])
    var hunks: seq[seq[string]]
    for line in readFile(patches / "11-expat-pr1575-d2fde09e5503.patch").
        splitLines():
      if line.startsWith("@@ "): hunks.add(@[])
      elif hunks.len > 0 and line.startsWith("+") and
          not line.startsWith("+++"):
        hunks[^1].add(line[1 .. ^1])
    check hunks.len == 16
    for i, added in hunks:
      var covered = false
      for line in lines:
        if line in added: covered = true
      checkpoint("hunk " & $(i + 1))
      check covered
    const script = staticRead("patches/apply-upstream-fixes.sh")
    check "post-checks.tsv" in script

  test "each patch and the post-check list match their pins in the applier":
    let patches = currentSourcePath.parentDir / "patches"
    let script = readFile(patches / "apply-upstream-fixes.sh")
    for (name, _) in UpstreamFixPatches:
      var pin = ""
      for line in script.splitLines():
        let fields = line.splitWhitespace()
        if fields.len == 2 and fields[1] == name:
          pin = fields[0]
      check pin.len == 64
      check fileSha256(patches / name) == pin
    check ("post_checks_sha=" & fileSha256(patches / "post-checks.tsv")) in
      script

  test "the build block refuses other versions through the guard":
    const recipe = staticRead("repro.nim")
    let build = recipe[recipe.find("\n  build:") .. ^1]
    check "for version in registeredVersions(\"expatSource\"):" in build
    check "checkUpstreamFixesBase(version.version)" in build

  test "the fixes apply only to the version they were made for":
    let vs = registeredVersions("expatSource")
    check vs.len == 1
    check vs[0].version == ExpatUpstreamFixesBase
    checkUpstreamFixesBase(ExpatUpstreamFixesBase)
    expect ValueError:
      checkUpstreamFixesBase("2.12.0")
    const recipe = staticRead("repro.nim")
    check "at the first expat release that contains\n## all ten merges" in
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
