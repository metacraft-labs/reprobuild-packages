## The `fend` from-source recipe.
##
## Pins the crate, the feature selection that keeps the exchange-rate HTTP
## client out of the build, the vendored closure, and agreement with the
## `fend` interface on the version and the command, so that selecting
## either realization leaves a consumer's `repro.nim` unchanged.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ../../interfaces/fend/repro as fendInterface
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

suite "fend source recipe":
  test "fetches the fend 1.5.9 crate by its crates.io digest":
    let versions = registeredVersions("fendSource")
    check versions.len == 1
    check versions[0].version == "1.5.9"
    check versions[0].sourceRevision == "v1.5.9"
    check versions[0].sourceUrl == FendCrateUrl
    check versions[0].sourceRepository == FendSourceRepository

    let spec = registeredFetchSpec("fendSource")
    check spec.kind == dfkTarball
    check spec.url == "https://static.crates.io/crates/fend/fend-1.5.9.crate"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "edd000fa0a26c69cb4eebe01e12ac0d9f3170859f0a93d953509d427da5cc132"
    check spec.extractStrip == 1

  test "declares the Rust toolchain and the C driver, and links no library":
    check registeredAuthoredNativeBuildDeps("fendSource") ==
      @["cargo >=1.92", "rustc >=1.92", "gcc >=11"]
    check registeredBuildDeps("fendSource").len == 0
    check registeredRuntimeDeps("fendSource").len == 0

  test "builds without the default exchange-rate client":
    resetBuildActionRegistry()
    buildFendSourcePackage()
    let calls = cargoCalls()
    # The compile and the install both resolve features, and they have to
    # agree or the install would rebuild with the defaults.
    check calls.len == 2
    for call in calls:
      check call.argValue("noDefaultFeatures") == "true"
      check call.argValue("features") == ""

  test "publishes the fend command":
    let artifacts = registeredArtifacts("fendSource")
    check artifacts.mapIt(it.artifactName) == @["fend"]
    check artifacts[0].kind == dakExecutable
    check artifacts[0].packageName == "fendSource"

suite "fend interface and source recipe agree":
  proc fendInterfaceDef(): PackageDef =
    let hits = registeredPackages().filterIt(it.packageName == "fend")
    doAssert hits.len == 1
    hits[0]

  test "the interface pins the Linux x86_64 release zip of the same version":
    let slices = fendInterfaceDef().tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.url == "https://github.com/printfn/fend/releases/download/" &
      "v1.5.9/fend-1.5.9-linux-x86_64-musl.zip"
    check slice.sha256 ==
      "af6574d8e89ed78b0b1eaaa5e21fea1feb799f2d93029734cb18f49ee671b408"
    check slice.archiveType == "zip"
    check slice.stripComponents == 0
    check slice.cpu == "x86_64"
    check slice.os == "linux"
    check slice.packageId == "fend@" & FendVersion
    check slice.lockIdentity == "tarball:fend@" & FendVersion &
      ":linux-x86_64:sha256:" & slice.sha256

  test "both realizations publish the same command":
    let slice = fendInterfaceDef().tarballProvisioning[0]
    check slice.executablePath == "fend"
    check registeredArtifacts("fendSource")[0].artifactName ==
      slice.executablePath

suite "fend vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    # 199: every package of the Cargo.lock the 1.5.9 crate ships, less the
    # crate itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 199

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure, and the library is":
    let plan = parseVendorManifest(readFile(manifestPath))
    check not plan.anyIt(it.name == "fend")
    check plan.anyIt(it.name == "fend-core" and it.version == FendVersion)

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the TLS stack is in the lockfile but only behind the default feature":
    # Cargo resolves against the whole lockfile, so the optional HTTP client
    # and its TLS stack are pinned; `--no-default-features` is what keeps
    # them out of the compile (see the recipe header).
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "reqwest" in names
