## Interface, feature and vendored-closure tests for the sccache source
## recipe.

import std/[os, sequtils, sets, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor

import ./repro
import ../../interfaces/sccache/repro as sccacheInterface

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one interface named " & name &
    ", found " & $hits.len
  hits[0]

proc cargoActions(): seq[BuildActionDef] =
  resetBuildActionRegistry()
  buildSccacheSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "cargo":
      result.add(action)

suite "sccacheSource source recipe":
  test "fetches the 0.21.0 crate and publishes the sccache command":
    let spec = registeredFetchSpec("sccacheSource")
    check spec.url == SccacheCrateUrl
    check spec.url ==
      "https://static.crates.io/crates/sccache/sccache-0.21.0.crate"
    check spec.hashHex == SccacheCrateSha256
    check spec.hashAlg == dshaSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("sccacheSource")
    check versions.len == 1
    check versions[0].version == SccacheVersion
    check versions[0].sourceRevision == "v0.21.0"
    check versions[0].sourceRepository == SccacheSourceRepository

    let artifacts = registeredArtifacts("sccacheSource")
    check artifacts.mapIt(it.artifactName) == @["sccache"]
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the C compiler cc runs":
    let deps = registeredNativeBuildDeps("sccacheSource")
    check "cargo >=1.91" in deps
    check "rustc >=1.91" in deps
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check "gcc >=11" in deps
    for absent in ["openssl", "pkg-config", "perl", "cmake", "nasm"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("sccacheSource").len == 0

  test "builds and installs with no default features":
    let actions = cargoActions()
    var seen = 0
    for action in actions:
      if action.call.subcommand notin ["build", "install"]:
        continue
      inc seen
      checkpoint(action.call.subcommand)
      check action.call.arguments.anyIt(it.name == "noDefaultFeatures" and
        it.encodedValue notin ["", "false", "0"])
      check not action.call.arguments.anyIt(it.name == "features" and
        it.encodedValue.len > 0)
    check seen == 2

suite "sccache vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock file's":
    # 486 registry packages in the crate's Cargo.lock, besides sccache.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 486

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure, and nothing is listed twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var dirs = initHashSet[string]()
    for entry in plan:
      check entry.name != "sccache"
      check entry.directoryName notin dirs
      dirs.incl(entry.directoryName)

suite "sccache interface":
  test "realizes upstream's Linux x86_64 build of the same release":
    let pkg = interfaceNamed("sccache")
    check pkg.nixProvisioning.len == 0
    check pkg.tarballProvisioning.len == 1
    let slice = pkg.tarballProvisioning[0]
    check slice.url ==
      "https://github.com/mozilla/sccache/releases/download/v0.21.0/" &
        "sccache-v0.21.0-x86_64-unknown-linux-musl.tar.gz"
    check SccacheVersion in slice.url
    check slice.archiveType == "tar.gz"
    check slice.stripComponents == 1
    check slice.executablePath == "sccache"
    check slice.cpu == "x86_64"
    check slice.os == "linux"
    check slice.packageId == "sccache@" & SccacheVersion
    check slice.sha256.len == 64
    check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
    check slice.lockIdentity == "tarball:sccache@" & SccacheVersion &
      ":linux-x86_64:sha256:" & slice.sha256
