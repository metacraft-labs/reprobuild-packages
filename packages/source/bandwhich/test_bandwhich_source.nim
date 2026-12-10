## The `bandwhich` from-source recipe and its interface.
##
## The recipe and `packages/interfaces/bandwhich` are two realizations of one
## package, so they must publish the same command at the same version. The
## closure cases pin the vendored crates to the count in the lockfile.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/bandwhich/repro as bandwhichInterface

proc theInterface(): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == "bandwhich")
  doAssert hits.len == 1
  hits[0]

suite "bandwhich source recipe":
  test "fetches the crates.io release with the index checksum":
    let spec = registeredFetchSpec("bandwhichSource")
    check spec.url ==
      "https://static.crates.io/crates/bandwhich/bandwhich-0.23.1.crate"
    check spec.hashHex == BandwhichCrateSha256
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("bandwhichSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "bandwhich"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain, the link driver and the vendor tools":
    let deps = registeredNativeBuildDeps("bandwhichSource")
    for tool in ["cargo", "rustc", "gcc", "tar", "gzip"]:
      check deps.anyIt(it.startsWith(tool))
    check registeredBuildDeps("bandwhichSource").len == 0

  test "compiles no C, so declares no make, cmake or perl":
    let deps = registeredNativeBuildDeps("bandwhichSource")
    for absent in ["make", "cmake", "perl", "nasm", "clang"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredRuntimeDeps("bandwhichSource").len == 0

suite "bandwhich interface":
  test "has one Linux x86_64 release slice publishing the same command":
    let slices = theInterface().tarballProvisioning
    check slices.len == 1
    check slices[0].os == "linux"
    check slices[0].cpu == "x86_64"
    check slices[0].executablePath.extractFilename == "bandwhich"
    check slices[0].sha256.len == 64
    check slices[0].lockIdentity.endsWith(
      ":linux-x86_64:sha256:" & slices[0].sha256)

  test "pins the release the source recipe builds":
    let slices = theInterface().tarballProvisioning
    check slices[0].url.contains("0.23.1")
    check slices[0].lockIdentity.startsWith("tarball:bandwhich@0.23.1:")
    check BandwhichVersion == "0.23.1"

suite "bandwhich vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's count":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 296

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
      check entry.name != "bandwhich"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)
