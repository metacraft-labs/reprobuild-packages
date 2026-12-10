## The `pueue` from-source recipe: one crate, two commands -- the client and
## the daemon it needs -- and the shape of the vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "pueue source recipe":
  test "pins the crates.io release by its published checksum":
    let spec = registeredFetchSpec("pueueSource")
    check spec.url == "https://static.crates.io/crates/pueue/pueue-4.0.5.crate"
    check spec.url == PueueCrateUrl
    check spec.hashHex == PueueCrateSha256
    check spec.hashHex.len == 64
    check spec.extractStrip == 1

  test "publishes the client and the daemon":
    # A realization with only one of the two is not pueue: the client has
    # nothing to talk to without `pueued`.
    let artifacts = registeredArtifacts("pueueSource")
    check artifacts.len == 2
    let names = artifacts.mapIt(it.artifactName)
    check "pueue" in names
    check "pueued" in names
    for artifact in artifacts:
      check artifact.packageName == "pueueSource"
      check artifact.kind == dakExecutable

  test "declares the Rust toolchain and the C compiler ring needs":
    let deps = registeredNativeBuildDeps("pueueSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))

  test "claims nothing a Linux build does not run":
    # bindgen (through `libproc`) is macOS-only, and ring needs no perl or
    # cmake on x86_64 Linux.
    let deps = registeredNativeBuildDeps("pueueSource")
    for absent in ["libclang", "clang", "cmake", "perl", "nasm"]:
      check not deps.anyIt(it.startsWith(absent))

suite "pueue vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 328

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate being built is not in its own closure, its library is":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "pueue" notin names
    # The shared protocol and settings crate, published separately.
    check "pueue-lib" in names

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crate that needs a C compiler is the one documented":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "ring" in names
    check "cc" in names
