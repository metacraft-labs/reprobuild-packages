## The `numbat` from-source recipe.
##
## The crate is `numbat-cli`, the command is `numbat`, and the package the
## recipe realizes is `numbat`; these cases pin that, the crate, the
## vendored closure, and agreement with the `numbat` interface on the
## version and the command.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ../../interfaces/numbat/repro as numbatInterface
import ./repro

proc cargoCalls(): seq[PublicCliCall] =
  ## The cargo invocations the recipe's build registers.
  for action in registeredBuildActions():
    if action.call.packageName == "cargo":
      result.add(action.call)

proc argValue(call: PublicCliCall; name: string): string =
  for arg in call.arguments:
    if arg.name == name:
      return arg.encodedValue
  ""

suite "numbat source recipe":
  test "fetches the numbat-cli 1.24.0 crate by its crates.io digest":
    let versions = registeredVersions("numbatSource")
    check versions.len == 1
    check versions[0].version == "1.24.0"
    check versions[0].sourceRevision == "v1.24.0"
    check versions[0].sourceUrl == NumbatCrateUrl
    check versions[0].sourceRepository == NumbatSourceRepository

    let spec = registeredFetchSpec("numbatSource")
    check spec.kind == dfkTarball
    check spec.url ==
      "https://static.crates.io/crates/numbat-cli/numbat-cli-1.24.0.crate"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "6edeb5447fff057a7a5ae348ab8e2d8017b4e17039f76da54b497456baa5488d"
    check spec.extractStrip == 1

  test "declares the Rust toolchain and the C compiler, and links no library":
    check registeredAuthoredNativeBuildDeps("numbatSource") ==
      @["cargo >=1.92", "rustc >=1.92", "gcc >=11"]
    check registeredBuildDeps("numbatSource").len == 0

  test "runs on the system's time-zone database":
    # jiff compiles no database in on Linux; it reads /usr/share/zoneinfo,
    # which the catalog's iana-tzdata installs.
    check registeredRuntimeDeps("numbatSource") == @["iana-tzdata"]

  test "builds upstream's feature set and fixes no module path":
    resetBuildActionRegistry()
    buildNumbatSourcePackage()
    let calls = cargoCalls()
    check calls.len == 2
    for call in calls:
      check call.argValue("noDefaultFeatures") in ["", "false"]
      check call.argValue("features") == ""
    # The system module path keeps upstream's default (see the header).
    for action in registeredBuildActions():
      for (key, _) in action.env:
        check key != "NUMBAT_SYSTEM_MODULE_PATH"

  test "publishes the numbat command, not the crate name":
    let artifacts = registeredArtifacts("numbatSource")
    check artifacts.mapIt(it.artifactName) == @["numbat"]
    check artifacts[0].kind == dakExecutable
    check artifacts[0].packageName == "numbatSource"

suite "numbat interface and source recipe agree":
  proc numbatInterfaceDef(): PackageDef =
    let hits = registeredPackages().filterIt(it.packageName == "numbat")
    doAssert hits.len == 1
    hits[0]

  test "the interface pins the Linux x86_64 release archive of the same version":
    let slices = numbatInterfaceDef().tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.url == "https://github.com/sharkdp/numbat/releases/download/" &
      "v1.24.0/numbat-v1.24.0-x86_64-unknown-linux-musl.tar.gz"
    check slice.sha256 ==
      "2025bc4196774336b774c1f7a9c6f45a003b9b2cbac62e577809ddd3a431c9ca"
    check slice.archiveType == "tar.gz"
    check slice.stripComponents == 1
    check slice.cpu == "x86_64"
    check slice.os == "linux"
    check slice.packageId == "numbat@" & NumbatVersion
    check slice.lockIdentity == "tarball:numbat@" & NumbatVersion &
      ":linux-x86_64:sha256:" & slice.sha256

  test "both realizations publish the same command":
    let slice = numbatInterfaceDef().tarballProvisioning[0]
    check slice.executablePath == "numbat"
    check registeredArtifacts("numbatSource")[0].artifactName ==
      slice.executablePath

suite "numbat vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    # 246: every package of the Cargo.lock the 1.24.0 crate ships, less the
    # crate itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 246

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure, and the library is":
    let plan = parseVendorManifest(readFile(manifestPath))
    check not plan.anyIt(it.name == "numbat-cli")
    check plan.anyIt(it.name == "numbat" and it.version == NumbatVersion)

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crate that compiles C is the one documented":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "ring" in names
    check "attohttpc" in names
