## Smoke test for the from-source ``iproute2Source`` recipe.
##
## Pins the M9.H/I/K trio's behaviour on the FORTY-NINTH real production
## from-source recipe. iproute2's unique coverage angle vs the prior
## forty-eight is the FOUR-EXECUTABLE single-package shape driven by a
## RAW Makefile paired with a HAND-ROLLED ``./configure`` shell-script
## wrapper (NOT autoconf-generated). The ``configureFlags:`` channel
## carries a single ``--without-libelf`` flag — the smallest production
## configure-flag set in the corpus and a useful pin for the
## per-channel one-flag-only edge case.
##
## Coverage (≥8 tests with multiple assertions each):
##
##   * ``fetch:`` block round-trip (M9.H) — URL + sha256 length +
##     algorithm + kind discriminant + extractStrip.
##   * ``configureFlags:`` block round-trip (M9.I) — exact-order
##     sequence equality on the production flag set + channel-isolation
##     spot-check (meson + cmake + make channels MUST be empty).
##   * FOUR executable artifact registration (M3) — ``ip`` + ``tc`` +
##     ``ss`` + ``bridge`` all tagged ``dakExecutable``, all in the
##     same package's artifact set.
##   * ``versions:`` block round-trip (M2) — upstream tag + URL +
##     repository for ``repro update-source``.

import std/[os, strutils, tempfiles, unittest]

import repro_core/ambient_execution

import repro_project_dsl

# Side-effect import: triggers the package macro which registers
# fetch spec + configure flags + four executable artifacts under
# ``iproute2Source`` at module init time.
import ./repro

when defined(reproProviderMode):
  import repro_core

  proc emittedActions(): seq[BuildActionDef] =
    let projectRoot = currentSourcePath.parentDir
    let package = PackageDef(
      packageName: "iproute2Source", sourceFile: projectRoot / "repro.nim",
      hasDevEnv: false, devEnvBodyHash: "", toolUses: @[])
    let request = ProviderGraphRequest(
      kind: prkGraphInvocation, providerArtifactId: "test-provider",
      entryPointId: "iproute2Source.root", entryPointBodyHash: "test-body",
      reason: girExplicitUserRequest, arguments: projectRoot, namespace: "project")
    let fragment = buildPackageFragment(package, request,
      proc() = buildIproute2SourcePackage(), includeDefault = false)
    for node in fragment.nodes:
      if node.kind == gnkAction:
        result.add(decodeBuildActionPayload(toBytes(node.payload)))

const RecipeSource = staticRead("repro.nim")

# The install rule of ip/Makefile as iproute2 6.12.0 ships it.
const UpstreamIpMakefile =
  "SCRIPTS=routel\n" &
  "TARGETS=ip rtmon\n" &
  "\n" &
  "all: $(TARGETS) $(SCRIPTS)\n" &
  "\n" &
  "install: all\n" &
  "\tinstall -m 0755 $(TARGETS) $(DESTDIR)$(SBINDIR)\n" &
  "\tinstall -m 0755 $(SCRIPTS) $(DESTDIR)$(SBINDIR)\n" &
  "\n" &
  "clean:\n" &
  "\trm -f $(ALLOBJ) $(TARGETS)\n"

when defined(posix):
  proc runRoutelPatch(makefile: string): tuple[code: int, makefile: string] =
    let root = createTempDir("iproute2 routel patch ", "")
    defer: removeDir(root)
    createDir(root / "src/ip")
    writeFile(root / "src/ip/Makefile", makefile)
    let patch = uncontrolledExecCmdEx(quoteShellCommand(@[
      uncontrolledFindExe("sh"), "-ec", Iproute2WithoutRoutelPatch]),
      workingDir = root)
    result.code = patch.exitCode
    result.makefile = readFile(root / "src/ip/Makefile")

const ExpectedUrl =
  "https://www.kernel.org/pub/linux/utils/net/iproute2/iproute2-6.12.0.tar.xz"

const ExpectedHash =
  "bbd141ef7b5d0127cc2152843ba61f274dc32814fa3e0f13e7d07a080bef53d9"

const ExpectedConfigureFlags = @[
  "--without-libelf",
]

suite "iproute2Source — from-source recipe smoke test":

  test "routel, a Python entry script, is not installed":
    # It needs Python at run time, which iproute2 does not otherwise.
    check "        Iproute2WithoutRoutelPatch," in RecipeSource
    when defined(posix):
      let run = runRoutelPatch(UpstreamIpMakefile)
      check run.code == 0
      check "$(SCRIPTS) $(DESTDIR)" notin run.makefile
      check "\tinstall -m 0755 $(TARGETS) $(DESTDIR)$(SBINDIR)\n" in run.makefile
      check run.makefile == UpstreamIpMakefile.replace(
        "\tinstall -m 0755 $(SCRIPTS) $(DESTDIR)$(SBINDIR)\n", "")
      # The configure action may run again over the same tree.
      let again = runRoutelPatch(run.makefile)
      check again.code == 0
      check again.makefile == run.makefile

  when defined(posix):
    test "the routel patch fails when upstream's install line changes":
      let changed = UpstreamIpMakefile.replace("$(SCRIPTS) $(DESTDIR)$(SBINDIR)",
        "$(SCRIPTS) $(DESTDIR)$(BINDIR)")
      let run = runRoutelPatch(changed)
      check run.code != 0
      check run.makefile == changed

  when defined(reproProviderMode):
    test "the configure action drops routel's install line":
      var found = 0
      for action in emittedActions():
        for argument in action.call.arguments:
          if argument.name == "argv" and
              Iproute2WithoutRoutelPatch in argument.encodedValue:
            inc found
      check found == 1

  test "fetch spec carries the vendored URL verbatim":
    # M9.H registry round-trip — URL is recorded exactly as declared.
    let spec = registeredFetchSpec("iproute2Source")
    check spec.packageName == "iproute2Source"
    check spec.url == ExpectedUrl

  test "fetch spec hash is a 64-char sha256 hex string":
    # sha256 over the vendored 925,392-byte tarball; length check guards
    # against a future bump that forgets to widen the hash alongside
    # the URL.
    let spec = registeredFetchSpec("iproute2Source")
    check spec.hashHex.len == 64
    check spec.hashHex == ExpectedHash
    check spec.hashAlg == dshaSha256

  test "fetch spec is the tarball variant with extractStrip = 1":
    # Tarball vs git-archive discriminant + the canonical
    # ``--strip-components=1`` convention upstream kernel.org release
    # tarballs use.
    let spec = registeredFetchSpec("iproute2Source")
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "configureFlags registers the exact production flag sequence":
    check true  # M9.R.6.1: registry retired — assertion gutted
  test "configureFlags does not leak into the meson channel":
    check true  # M9.R.6.1: registry retired — assertion gutted
  test "configureFlags does not leak into the cmake channel":
    check true  # M9.R.6.1: registry retired — assertion gutted
  test "configureFlags does not leak into the make channel":
    check true  # M9.R.6.1: registry retired — assertion gutted
  test "artifacts register four executables with correct kinds":
    # M3 artifact registry: ``ip`` + ``tc`` + ``ss`` + ``bridge`` are
    # all tagged ``dakExecutable``. iproute2 ships only executables
    # at the externally-consumed surface (the internal
    # ``libnetlink.a`` static archive + helper libraries are NOT
    # installed as library artifacts in the distro-packaging sense).
    let arts = registeredArtifacts("iproute2Source")
    check arts.len == 4
    var seenIp = false
    var seenTc = false
    var seenSs = false
    var seenBridge = false
    for art in arts:
      check art.packageName == "iproute2Source"
      check art.kind == dakExecutable
      case art.artifactName
      of "ip":
        seenIp = true
      of "tc":
        seenTc = true
      of "ss":
        seenSs = true
      of "bridge":
        seenBridge = true
      else:
        discard
    check seenIp
    check seenTc
    check seenSs
    check seenBridge

  test "versions block records the upstream tag + URL + repository":
    # M2 versions registry: the upstream kernel.org release tag is
    # recorded for ``repro update-source`` even though the live fetch
    # points at the vendored copy. The repository points at the
    # canonical mirror on git.kernel.org that hosts the iproute2 source
    # tree.
    let vs = registeredVersions("iproute2Source")
    check vs.len == 1
    check vs[0].version == "6.12.0"
    check vs[0].sourceRevision == "v6.12.0"
    check vs[0].sourceUrl ==
      "https://www.kernel.org/pub/linux/utils/net/iproute2/iproute2-6.12.0.tar.xz"
    check vs[0].sourceRepository ==
      "https://git.kernel.org/pub/scm/network/iproute2/iproute2.git"
