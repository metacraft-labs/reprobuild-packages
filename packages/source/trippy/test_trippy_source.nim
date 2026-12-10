## The `trippy` from-source recipe and its interface.
##
## The recipe and `packages/interfaces/trippy` are two realizations of one
## package, so they must publish the same command at the same version. The
## closure cases pin the vendored crates to the count in the lockfile.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/trippy/repro as trippyInterface

proc theInterface(): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == "trippy")
  doAssert hits.len == 1
  hits[0]

suite "trippy source recipe":
  test "fetches the crates.io release with the index checksum":
    let spec = registeredFetchSpec("trippySource")
    check spec.url ==
      "https://static.crates.io/crates/trippy/trippy-0.13.0.crate"
    check spec.hashHex == TrippyCrateSha256
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("trippySource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "trip"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain, the link driver and the vendor tools":
    let deps = registeredNativeBuildDeps("trippySource")
    for tool in ["cargo", "rustc", "gcc", "tar", "gzip"]:
      check deps.anyIt(it.startsWith(tool))
    check registeredBuildDeps("trippySource").len == 0

  test "compiles no C, so declares no make, cmake or perl":
    let deps = registeredNativeBuildDeps("trippySource")
    for absent in ["make", "cmake", "perl", "nasm", "clang"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredRuntimeDeps("trippySource").len == 0

suite "trippy interface":
  test "has one Linux x86_64 release slice publishing the same command":
    let slices = theInterface().tarballProvisioning
    check slices.len == 1
    check slices[0].os == "linux"
    check slices[0].cpu == "x86_64"
    check slices[0].executablePath.extractFilename == "trip"
    check slices[0].sha256.len == 64
    check slices[0].lockIdentity.endsWith(
      ":linux-x86_64:sha256:" & slices[0].sha256)

  test "pins the release the source recipe builds":
    let slices = theInterface().tarballProvisioning
    check slices[0].url.contains("0.13.0")
    check slices[0].lockIdentity.startsWith("tarball:trippy@0.13.0:")
    check TrippyVersion == "0.13.0"

suite "trippy vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's count":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 269

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure, and no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.name != "trippy"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)
