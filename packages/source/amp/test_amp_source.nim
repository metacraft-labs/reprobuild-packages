## Contract tests for the Amp source recipe, its vendored closure and its
## canonical interface.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor

import ./repro
import ../../interfaces/amp/repro as ampInterface

const VendoredCrates = 219
  ## The registry crates of upstream's `Cargo.lock` for 0.7.1 (every
  ## `[[package]]` but amp itself).

suite "ampSource source recipe":
  test "pins the crates.io release":
    let spec = registeredFetchSpec("ampSource")
    check spec.url == AmpSourceUrl
    check spec.url == "https://static.crates.io/crates/amp/amp-0.7.1.crate"
    check spec.hashHex == AmpSourceHash
    check spec.hashHex ==
      "1437507625c7835618d641dc8af0bcd7c922517a19f03b1ef5269cbb77b17a0c"
    check spec.hashAlg == dshaSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("ampSource")
    check versions.len == 1
    check versions[0].version == AmpVersion
    check versions[0].sourceRevision == AmpVersion
    check versions[0].sourceRepository == AmpSourceRepository

  test "declares a Rust toolchain and a C compiler, and no C library":
    check registeredAuthoredNativeBuildDeps("ampSource") == @AmpNativeBuildDeps
    check registeredBuildDeps("ampSource").len == 0
    check registeredRuntimeDeps("ampSource").len == 0
    # Without pkg-config the libgit2-sys probe cannot find a host libgit2.
    for dep in registeredAuthoredNativeBuildDeps("ampSource"):
      check not dep.startsWith("pkg-config")

  test "builds the bundled C libraries reproducibly":
    check ("CFLAGS", "-std=gnu17") in AmpEnv
    check ("LIBZ_SYS_STATIC", "1") in AmpEnv
    check ("BUILD_REVISION", "dae913c") in AmpEnv

  test "builds through cargo":
    resetBuildActionRegistry()
    buildAmpSourcePackage()
    let actions = registeredBuildActions()
    check actions.anyIt(it.call.packageName == "cargo")
    for action in actions:
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the editor":
    let artifacts = registeredArtifacts("ampSource")
    check artifacts.mapIt(it.artifactName) == @["amp"]
    check artifacts[0].packageName == "ampSource"
    check artifacts[0].kind == dakExecutable

suite "amp vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is upstream's lockfile":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == VendoredCrates

  test "every entry is a full crates.io pin, once":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version
      check entry.name != "amp"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the C-bearing crates are the bundled-source ones":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    for name in ["onig_sys", "libgit2-sys", "libz-sys", "cc"]:
      check name in names
    for name in ["openssl-sys", "libssh2-sys"]:
      check name notin names

suite "amp interface":
  test "offers upstream's static Linux x86_64 executable":
    let hits = registeredPackages().filterIt(it.packageName == "amp")
    check hits.len == 1
    let slices = hits[0].tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.url == "https://github.com/jmacdonald/amp/releases/download/" &
      "0.7.1/amp-x86_64-unknown-linux-musl"
    check slice.sha256 ==
      "b9d3a1fcbdc683ce680a7c7f4f36570ba6772329fe02232a517659fecab56db3"
    check slice.archiveType == "raw"
    check slice.executablePath == "amp"
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.packageId == "amp@" & AmpVersion
    check slice.lockIdentity == "tarball:amp@0.7.1:linux-x86_64:sha256:" &
      slice.sha256
