## The `choose` from-source recipe and the interface it realizes.
##
## The smallest closure in its family and a pure-Rust one; the cases pin
## the crate, the closure, and that the recipe and the interface's release
## binary name the same release and the same command.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ../../interfaces/choose/repro as chooseInterface
import ./repro

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name
  hits[0]

suite "choose source recipe":
  test "pins the crates.io release":
    let spec = registeredFetchSpec("chooseSource")
    check spec.url ==
      "https://static.crates.io/crates/choose/choose-1.3.7.crate"
    check spec.hashHex == ChooseCrateSha256
    check spec.extractStrip == 1

  test "publishes the choose command":
    let artifacts = registeredArtifacts("chooseSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "choose"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the linker driver, nothing else":
    let deps = registeredAuthoredNativeBuildDeps("chooseSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))
    for absent in ["python3", "pkg-config", "openssl", "cmake", "clang"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("chooseSource").len == 0

suite "choose vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's registry crates":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 31

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "choose"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

suite "choose interface":
  test "the release binary is the same release, for Linux x86_64":
    let slices = interfaceNamed("choose").tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.url ==
      "https://github.com/theryangeary/choose/releases/download/v" &
      ChooseVersion & "/choose-x86_64-unknown-linux-musl"
    check slice.detail.version == ChooseVersion
    check slice.packageId == "choose@" & ChooseVersion
    check slice.lockIdentity == "tarball:choose@" & ChooseVersion &
      ":linux-x86_64:sha256:" & slice.sha256
    check slice.sha256.len == 64

  test "the bare binary is renamed to the command the recipe builds":
    let slice = interfaceNamed("choose").tarballProvisioning[0]
    check slice.archiveType == "raw"
    check slice.stripComponents == 0
    check slice.executablePath ==
      registeredArtifacts("chooseSource")[0].artifactName
