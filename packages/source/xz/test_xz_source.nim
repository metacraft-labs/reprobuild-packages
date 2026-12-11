## Smoke test for the from-source ``xzSource`` recipe.
##
## Covers the pinned archive, the version check against upstream's
## advisories, constructor options and the ``staticLibrary`` configurable,
## configure tools, executable and library exports, and upstream version
## metadata.

import std/[strutils, unittest]

import repro_project_dsl
import repro_solver/version_constraints

# Side-effect import: triggers the package macro which registers
# fetch spec, dependencies and one executable + one library artifact
# under ``xzSource`` at module init time.
import ./repro

when defined(reproProviderMode):
  import std/os
  import repro_core

  proc configureScript(): string =
    ## The shell line of the configure action the recipe lowers into, for
    ## the configurables as currently set.
    let projectRoot = currentSourcePath.parentDir
    let package = PackageDef(
      packageName: "xzSource", sourceFile: projectRoot / "repro.nim",
      hasDevEnv: false, devEnvBodyHash: "", toolUses: @[])
    let request = ProviderGraphRequest(
      kind: prkGraphInvocation, providerArtifactId: "test-provider",
      entryPointId: "xzSource.root", entryPointBodyHash: "test-body",
      reason: girExplicitUserRequest, arguments: projectRoot,
      namespace: "project")
    let fragment = buildPackageFragment(package, request,
      proc() = buildXzSourcePackage(), includeDefault = false)
    for node in fragment.nodes:
      if node.kind == gnkAction:
        let action = decodeBuildActionPayload(toBytes(node.payload))
        if action.commandStatsId == "autotools_package.configure":
          for argument in action.call.arguments:
            if argument.name == "argv":
              let argv = argument.encodedValue.split('\x1f')
              if argv.len >= 3:
                return argv[2]
    raise newException(ValueError, "xz configure action is missing")

const ExpectedVersion = "5.8.5"

const ExpectedUrl =
  "https://github.com/tukaani-project/xz/releases/download/v5.8.5/xz-5.8.5.tar.xz"

const ExpectedHash =
  "753b33d20371fc0765e202763ef7771000b255fcb0b73951cf8c2baa86be47d2"

const ExpectedConfigureFlags = @[
  "--disable-static",
  "--disable-doc",
  "--disable-rpath",
]

## Upstream's advisories for xz / liblzma (https://tukaani.org/xz/,
## "Security issues") and the first release that fixes each.
const FixedIn = [
  ("CVE-2025-31115", "5.8.1"),
  ("CVE-2026-34743", "5.8.3"),
  ("GHSA-5qpq-xqfv-j9pg", "5.8.4"),
  ("GHSA-vhhh-g38j-pr8q", "5.8.5"),
  ("GHSA-6237-3fq8-r2hg", "5.8.5"),
  ("GHSA-jvh7-x64f-69mg", "5.8.5"),
]

## The release tarballs that carry the CVE-2024-3094 backdoor.
const Backdoored = ["5.6.0", "5.6.1"]

suite "xzSource — from-source recipe smoke test":

  test "fetch spec carries the upstream URL verbatim":
    # M9.H registry round-trip — URL is recorded exactly as declared.
    let spec = registeredFetchSpec("xzSource")
    check spec.packageName == "xzSource"
    check spec.url == ExpectedUrl
    check spec.url == XzSourceUrl

  test "fetch spec hash is a 64-char sha256 hex string":
    # sha256 of the 1,677,716-byte release tarball, recorded after its
    # upstream signature verified; the literal guards against a bump that
    # forgets to move the hash alongside the URL.
    let spec = registeredFetchSpec("xzSource")
    check spec.hashHex.len == 64
    check spec.hashHex == ExpectedHash
    check spec.hashHex == XzSourceHash
    check spec.hashAlg == dshaSha256

  test "fetch spec is the tarball variant with extractStrip = 1":
    # Tarball vs git-archive discriminant + the canonical
    # ``--strip-components=1`` convention upstream release tarballs use.
    let spec = registeredFetchSpec("xzSource")
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "the pinned release fixes every advisory upstream lists":
    # The version check: the release this recipe builds is at or past the
    # fix for each advisory, and is not a backdoored release. The URL and
    # tag name the same version, so the archive is the release checked.
    let versions = registeredVersions("xzSource")
    require versions.len == 1
    let pinned = versions[0].version
    check pinned == ExpectedVersion
    check pinned == XzVersion
    for (advisory, fixed) in FixedIn:
      checkpoint advisory & " is fixed in " & fixed & "; pinned " & pinned
      check satisfies(pinned, ">=" & fixed)
    check pinned notin Backdoored
    check versions[0].sourceRevision == "v" & pinned
    let spec = registeredFetchSpec("xzSource")
    check ("/v" & pinned & "/xz-" & pinned & ".tar.xz") in spec.url

  test "autotools constructor receives the exact production options":
    check xzConfigureOptions() == ExpectedConfigureFlags
    check xzConfigureOptions(staticLibrary = false) == ExpectedConfigureFlags

  test "the staticLibrary configurable is registered and defaults to off":
    check XzStaticLibraryConfigKey in registeredConfigKeys()
    check not readConfigurable[bool](XzStaticLibraryConfigKey)

  test "turning staticLibrary on asks configure for the archive too":
    check xzConfigureOptions(staticLibrary = true) ==
      @["--enable-static", "--disable-doc", "--disable-rpath"]
    setConfigurable[bool](XzStaticLibraryConfigKey, true)
    try:
      let options = xzConfigureOptions()
      check "--enable-static" in options
      check "--disable-static" notin options
      # Never static-only: the shared library is what the artifacts use.
      check "--disable-shared" notin options
    finally:
      resetConfigurable(XzStaticLibraryConfigKey)
    check xzConfigureOptions() == ExpectedConfigureFlags

  when defined(reproProviderMode):
    test "the configure action carries the options the configurables select":
      let script = configureScript()
      var previous = -1
      for flag in ExpectedConfigureFlags:
        let position = script.find(flag)
        check position > previous
        previous = position
      check "--enable-static" notin script
      setConfigurable[bool](XzStaticLibraryConfigKey, true)
      try:
        let staticScript = configureScript()
        check "--enable-static" in staticScript
        check "--disable-static" notin staticScript
      finally:
        resetConfigurable(XzStaticLibraryConfigKey)

  test "declares the tools invoked by upstream configure":
    let dependencies = registeredNativeBuildDeps("xzSource")
    for tool in ["awk", "cmp", "diff"]:
      check tool in dependencies

  test "artifacts register one executable + one library mixed-kind":
    # M3 artifact registry: ``xz`` is tagged ``dakExecutable`` while
    # ``libLzma`` is tagged ``dakLibrary``. The unique coverage of THIS
    # recipe vs less / bash / gnutls is the MIXED autotools shape where
    # a single ``./configure`` + ``make`` emits BOTH kinds — a
    # regression that flattened the kind discriminator at the autotools
    # convention layer would mis-route the M9.L install path (``lib/``
    # vs ``bin/``) for one of the two.
    let arts = registeredArtifacts("xzSource")
    check arts.len == 2
    var seenXz = false
    var seenLzma = false
    for art in arts:
      check art.packageName == "xzSource"
      case art.artifactName
      of "xz":
        seenXz = true
        check art.kind == dakExecutable
      of "libLzma":
        seenLzma = true
        check art.kind == dakLibrary
      else:
        discard
    check seenXz
    check seenLzma

  test "versions block records the upstream tag + URL + repository":
    # M2 versions registry: the upstream release tag, its tarball and
    # upstream's primary Git repository (github.com/tukaani-project/xz,
    # where development moved after the CVE-2024-3094 incident).
    let vs = registeredVersions("xzSource")
    check vs.len == 1
    check vs[0].version == "5.8.5"
    check vs[0].sourceRevision == "v5.8.5"
    check vs[0].sourceUrl == ExpectedUrl
    check vs[0].sourceRepository ==
      "https://github.com/tukaani-project/xz.git"
