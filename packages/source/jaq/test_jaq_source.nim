## The `jaq` from-source recipe and the release binary its interface pins.
##
## The recipe and the interface realize one package at one version, from
## two different upstream artifacts, so a bump that moved one and not the
## other would still compile. The checks below read both back and hold them
## to the same version, and hold the recipe to the C compiler mimalloc
## needs.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/jaq/repro as jaqInterface

const ClosureCrates = 89

suite "jaq source recipe":
  test "pins the crates.io release by its registry checksum":
    let spec = registeredFetchSpec("jaqSource")
    check spec.url == "https://static.crates.io/crates/jaq/jaq-3.2.0.crate"
    check spec.hashHex ==
      "6524de4a0df440def57d2dc0719d36922b3852c5455b6040daa90e2b2e67189a"
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("jaqSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "jaq"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the C compiler mimalloc needs":
    let deps = registeredNativeBuildDeps("jaqSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))
    for absent in ["pkg-config", "pkgconf", "cmake", "clang", "nasm"]:
      check not deps.anyIt(it.startsWith(absent))

  test "the mimalloc option is on by default and drops the defaults when off":
    check jaqMimallocRequested()
    check not jaqNoDefaultFeatures(true)
    check jaqNoDefaultFeatures(false)

suite "jaq release binary":
  test "pins upstream's static Linux x86_64 build of the same version":
    let interfaces = registeredPackages().filterIt(it.packageName == "jaq")
    check interfaces.len == 1
    let slices = interfaces[0].tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.url == "https://github.com/01mf02/jaq/releases/download/v" &
      JaqVersion & "/jaq-x86_64-unknown-linux-musl"
    check slice.sha256 ==
      "3ae029d4af2f7392aa48fa87670651efc960250c9421acda8933c3661945925f"
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    # A bare executable, renamed to the command on realize.
    check slice.archiveType == "raw"
    check slice.executablePath == "jaq"
    check slice.packageId == "jaq@" & JaqVersion
    check slice.detail.version == JaqVersion
    check slice.lockIdentity == "tarball:jaq@" & JaqVersion &
      ":linux-x86_64:sha256:" & slice.sha256

suite "jaq vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # The crates the `.crate`'s own `Cargo.lock` locks, less jaq itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == ClosureCrates

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.split('/')[^2] != "jaq"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the workspace's library crates come from crates.io":
    # Crate names come from the crates.io URL (`.../crates/<name>/...`): the
    # manifest reader recovers `name` by splitting the directory name at its
    # last `-`, which mis-splits a version whose build metadata carries one
    # (`lz4-sys-1.11.1+lz4-1.10.0`, `jemalloc-sys-0.5.4+5.3.0-patched`).
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(
      it.url.split('/')[^2])
    for library in ["jaq-core", "jaq-std", "jaq-json", "jaq-all"]:
      check library in names
    check "libmimalloc-sys" in names
