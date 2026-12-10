## The `gping` from-source recipe and its interface.
##
## The recipe and `packages/interfaces/gping` are two realizations of one
## package, so they must publish the same command at the same version. The
## closure cases pin the vendored crates to the count in the lockfile.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/gping/repro as gpingInterface

proc theInterface(): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == "gping")
  doAssert hits.len == 1
  hits[0]

suite "gping source recipe":
  test "fetches the crates.io release with the index checksum":
    let spec = registeredFetchSpec("gpingSource")
    check spec.url ==
      "https://static.crates.io/crates/gping/gping-1.21.0.crate"
    check spec.hashHex == GpingCrateSha256
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("gpingSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "gping"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain, the link driver and the vendor tools":
    let deps = registeredNativeBuildDeps("gpingSource")
    for tool in ["cargo", "rustc", "gcc", "tar", "gzip"]:
      check deps.anyIt(it.startsWith(tool))
    check registeredBuildDeps("gpingSource").len == 0

  test "declares no runtime dependency a path-mode build cannot resolve":
    # `iputils` has no interface yet, so naming it here fails tool
    # resolution under `--tool-provisioning=path`.
    check registeredRuntimeDeps("gpingSource").len == 0

  test "compiles no C, so declares no make, cmake or perl":
    let deps = registeredNativeBuildDeps("gpingSource")
    for absent in ["make", "cmake", "perl", "nasm", "clang"]:
      check not deps.anyIt(it.startsWith(absent))

suite "gping interface":
  test "has one Linux x86_64 release slice publishing the same command":
    let slices = theInterface().tarballProvisioning
    check slices.len == 1
    check slices[0].os == "linux"
    check slices[0].cpu == "x86_64"
    check slices[0].executablePath.extractFilename == "gping"
    check slices[0].sha256.len == 64
    check slices[0].lockIdentity.endsWith(
      ":linux-x86_64:sha256:" & slices[0].sha256)

  test "pins the release the source recipe builds":
    let slices = theInterface().tarballProvisioning
    check slices[0].url.contains("1.21.0")
    check slices[0].lockIdentity.startsWith("tarball:gping@1.21.0:")
    check GpingVersion == "1.21.0"

suite "gping vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's count":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 168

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
      check entry.name != "gping"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)
