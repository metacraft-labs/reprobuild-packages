## The `hexyl` from-source recipe and the interface it realizes.
##
## A pure-Rust closure; the cases pin the crate, the closure, and that the
## recipe and the interface's release archive name the same release and the
## same command.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ../../interfaces/hexyl/repro as hexylInterface
import ./repro

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name
  hits[0]

suite "hexyl source recipe":
  test "pins the crates.io release":
    let spec = registeredFetchSpec("hexylSource")
    check spec.url ==
      "https://static.crates.io/crates/hexyl/hexyl-0.17.0.crate"
    check spec.hashHex == HexylCrateSha256
    check spec.extractStrip == 1

  test "publishes the hexyl command":
    let artifacts = registeredArtifacts("hexylSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "hexyl"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the linker driver, nothing else":
    let deps = registeredAuthoredNativeBuildDeps("hexylSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))
    for absent in ["python3", "pkg-config", "openssl", "cmake", "clang"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("hexylSource").len == 0

suite "hexyl vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's registry crates":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 67

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "hexyl"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

suite "hexyl interface":
  test "the release archive is the same release, for Linux x86_64":
    let slices = interfaceNamed("hexyl").tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.url == "https://github.com/sharkdp/hexyl/releases/download/v" &
      HexylVersion & "/hexyl-v" & HexylVersion &
      "-x86_64-unknown-linux-musl.tar.gz"
    check slice.detail.version == HexylVersion
    check slice.packageId == "hexyl@" & HexylVersion
    check slice.lockIdentity == "tarball:hexyl@" & HexylVersion &
      ":linux-x86_64:sha256:" & slice.sha256
    check slice.sha256.len == 64

  test "the archive publishes the command the recipe builds":
    let slice = interfaceNamed("hexyl").tarballProvisioning[0]
    check slice.archiveType == "tar.gz"
    # The binary sits under `hexyl-v0.17.0-x86_64-unknown-linux-musl/`.
    check slice.stripComponents == 1
    check slice.executablePath ==
      registeredArtifacts("hexylSource")[0].artifactName
