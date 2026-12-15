import std/[strutils, unittest]

import repro_project_dsl

import ./repro

when defined(reproProviderMode):
  import std/os
  import repro_core

  proc configureAction(): BuildActionDef =
    let projectRoot = currentSourcePath.parentDir
    let package = PackageDef(
      packageName: "rsyncSource", sourceFile: projectRoot / "repro.nim",
      hasDevEnv: false, devEnvBodyHash: "", toolUses: @[])
    let request = ProviderGraphRequest(
      kind: prkGraphInvocation, providerArtifactId: "test-provider",
      entryPointId: "rsyncSource.root", entryPointBodyHash: "test-body",
      reason: girExplicitUserRequest, arguments: projectRoot,
      namespace: "project")
    let fragment = buildPackageFragment(package, request,
      proc() = buildRsyncSourcePackage(), includeDefault = false)
    for node in fragment.nodes:
      if node.kind == gnkAction:
        let action = decodeBuildActionPayload(toBytes(node.payload))
        if action.commandStatsId == "autotools_package.configure":
          return action
    raise newException(ValueError, "rsync configure action is missing")

  proc configureScript(action: BuildActionDef): string =
    for arg in action.call.arguments:
      if arg.name == "argv":
        let argv = arg.encodedValue.split("\x1f")
        if argv.len >= 3:
          return argv[2]
    raise newException(ValueError, "rsync configure command is missing")

const ExpectedUrl =
  "https://download.samba.org/pub/rsync/src/rsync-3.5.2.tar.gz"
const ExpectedHash =
  "a10d591825251e070f74c98df3daad195def4ed81b4a2de16169026aea33f6c8"
const ExpectedConfigureFlags = [
  "--disable-xxhash", "--disable-zstd", "--disable-lz4", "--disable-openssl",
  "--disable-idn", "--disable-md2man"]

suite "rsyncSource from-source recipe":
  test "pins the official release tarball":
    let spec = registeredFetchSpec("rsyncSource")
    check spec.packageName == "rsyncSource"
    check spec.url == ExpectedUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex == ExpectedHash
    check spec.extractStrip == 1

  test "records both release signing keys":
    check RsyncReleaseKeyFingerprints.len == 2
    check "C0E1054505704F757D925AB26A64E8AA2EFBCF5D" in RsyncReleaseKeyFingerprints
    check "9FEF112DCE19A0DC7E882CB81BB24997A8535F6F" in RsyncReleaseKeyFingerprints
    # The header gives the same keys, in groups of four.
    const recipe = staticRead("repro.nim")
    for fingerprint in RsyncReleaseKeyFingerprints:
      var spaced = ""
      for i in countup(0, fingerprint.high, 4):
        if spaced.len > 0: spaced.add ' '
        spaced.add fingerprint[i ..< i + 4]
      check spaced in recipe

  test "declares the text tools used by configure and config.status":
    let dependencies = registeredAuthoredNativeBuildDeps("rsyncSource")
    for tool in ["awk", "diff"]:
      check tool in dependencies

  when defined(reproProviderMode):
    test "binds configure text tools to their package identities":
      let action = configureAction()
      for tool in ["awk", "diff"]:
        check tool in action.toolIdentityRefs

    test "configure turns off every optional library it would probe for":
      let script = configureAction().configureScript()
      for flag in ExpectedConfigureFlags:
        check (" " & flag & " ") in (script & " ")
