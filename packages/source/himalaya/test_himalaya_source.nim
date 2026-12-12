## Interface and graph-shape tests for the himalaya source recipe, its
## vendored closure, and a version check of a present build output.

import std/[os, sequtils, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import repro_project_dsl/cargo_vendor

import ./repro
import ../../interfaces/himalaya/repro as himalayaInterface

proc cargoActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "cargo":
      result.add(action)

proc argValue(action: BuildActionDef; name: string): string =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg.encodedValue
  ""

suite "himalaya source recipe":
  test "fetches the himalaya crate and publishes the himalaya command":
    let spec = registeredFetchSpec("himalayaSource")
    check spec.url == HimalayaCrateUrl
    check spec.url ==
      "https://static.crates.io/crates/himalaya/himalaya-3.0.0.crate"
    check spec.hashHex == HimalayaCrateSha256
    check spec.hashAlg == dshaSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("himalayaSource")
    check versions.len == 1
    check versions[0].version == HimalayaVersion
    check versions[0].sourceRevision == "v3.0.0"
    check versions[0].sourceRepository == HimalayaSourceRepository

    let artifacts = registeredArtifacts("himalayaSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "himalaya"
    check artifacts[0].packageName == "himalayaSource"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the C compiler cc runs":
    when defined(windows):
      check registeredAuthoredNativeBuildDeps("himalayaSource") ==
        @["cargo >=1.89", "rustc >=1.89"]
    else:
      check registeredAuthoredNativeBuildDeps("himalayaSource") ==
        @["cargo >=1.89", "rustc >=1.89", "gcc >=11"]
    # rustls on ring: nothing to link from another recipe.
    check registeredBuildDeps("himalayaSource").len == 0
    check registeredRuntimeDeps("himalayaSource").len == 0

  test "the configurables mirror nixpkgs' defaults":
    check HimalayaFeaturesConfigKey in registeredConfigKeys()
    check HimalayaNoDefaultFeaturesConfigKey in registeredConfigKeys()
    check readConfigurable[seq[string]](HimalayaFeaturesConfigKey).len == 0
    check readConfigurable[bool](HimalayaNoDefaultFeaturesConfigKey) == false

  test "features needing undeclared libraries are refused":
    check himalayaCargoFeatures(@[]).len == 0
    check himalayaCargoFeatures(@["pimdir", "imap"]) == @["pimdir", "imap"]
    expect ValueError:
      discard himalayaCargoFeatures(@["native-tls"])
    expect ValueError:
      discard himalayaCargoFeatures(@["rustls-aws"])

  test "the default build uses upstream's default features":
    resetBuildActionRegistry()
    buildHimalayaSourcePackage()
    let actions = cargoActions()
    check actions.len >= 2
    for action in actions:
      check action.argValue("features") == ""
      check action.argValue("noDefaultFeatures") notin ["true", "1"]

  test "the version stamp names the release, never an enclosing repository":
    check ("GIT_DESCRIBE", "v3.0.0") in @HimalayaBuildEnv
    check ("GIT_REV", HimalayaSourceCommit) in @HimalayaBuildEnv
    check HimalayaSourceCommit.len == 40

suite "himalaya interface":
  test "the prebuilt archive pins the version the recipe builds":
    let hits = registeredPackages().filterIt(it.packageName == "himalaya")
    check hits.len == 1
    let slices = hits[0].tarballProvisioning
    check slices.len == 1
    check slices[0].os == "linux"
    check slices[0].cpu == "x86_64"
    check slices[0].executablePath == "himalaya"
    check slices[0].packageId == "himalaya@" & HimalayaVersion
    check slices[0].url == "https://github.com/pimalaya/himalaya/releases/" &
      "download/v" & HimalayaVersion & "/himalaya.x86_64-linux.tgz"
    check slices[0].lockIdentity.endsWith(":sha256:" & slices[0].sha256)

suite "himalaya vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock file's":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 279

  test "every entry is a full crates.io pin":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check not entry.isGit
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate itself is not in its own closure":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.name != "himalaya"

  test "no crate appears twice":
    var seen: seq[string] = @[]
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates that compile C are the ones documented":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    for name in ["ring", "blake3", "libsqlite3-sys"]:
      check name in names

suite "himalaya build output":
  test "a present build output reports the pinned version":
    let himalaya = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "himalaya"
    if not fileExists(himalaya):
      skip("no build output in this checkout; run `repro build " &
        "packages/source/himalaya` first")
    else:
      let short = uncontrolledExecCmdEx(quoteShell(himalaya) & " -V")
      check short.exitCode == 0
      check short.output.strip == "himalaya " & HimalayaVersion
      let long = uncontrolledExecCmdEx(quoteShell(himalaya) & " --version")
      check long.exitCode == 0
      check "v3.0.0" in long.output
