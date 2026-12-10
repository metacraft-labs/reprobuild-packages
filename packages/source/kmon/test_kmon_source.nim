## The `kmon` from-source recipe, and its agreement with the interface.
##
## The recipe builds the crates.io crate; `packages/interfaces/kmon`
## realizes the same package from upstream's release archive. These cases
## pin the crate, the command both realizations publish, the toolchain the
## recipe declares and the vendored closure, so that a version bump on one
## side alone, or a closure that starts compiling C, cannot pass silently.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/kmon/repro as kmonInterface

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one interface named " & name &
    ", found " & $hits.len
  hits[0]

suite "kmon source recipe":
  test "fetches the kmon crate by the digest crates.io publishes":
    let spec = registeredFetchSpec("kmonSource")
    check spec.url == "https://static.crates.io/crates/kmon/kmon-1.7.1.crate"
    check spec.hashHex == KmonCrateSha256
    check spec.extractStrip == 1

  test "publishes the kmon command and nothing else":
    let artifacts = registeredArtifacts("kmonSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "kmon"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the linker driver, nothing else":
    # What the recipe declares; the complete set adds the commands of the
    # generated fetch script.
    let deps = registeredAuthoredNativeBuildDeps("kmonSource")
    let all = registeredNativeBuildDeps("kmonSource")
    check deps.len == 3
    check deps.anyIt(it.startsWith("cargo "))
    check deps.anyIt(it.startsWith("rustc "))
    check deps.anyIt(it.startsWith("gcc "))
    for absent in ["pkg-config", "cmake", "clang", "perl", "nasm"]:
      check not all.anyIt(it.startsWith(absent))

suite "kmon interface":
  test "the release archive is the same version and the same command":
    let slices = interfaceNamed("kmon").tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.url == "https://github.com/orhun/kmon/releases/download/v" &
      KmonVersion & "/kmon-" & KmonVersion &
      "-x86_64-unknown-linux-musl.tar.gz"
    check slice.packageId == "kmon@" & KmonVersion
    # A slice without a version is offered only to a `uses` that names no
    # version range.
    check slice.detail.version == KmonVersion
    check slice.sha256.len == 64
    check slice.lockIdentity == "tarball:kmon@" & KmonVersion &
      ":linux-x86_64:sha256:" & slice.sha256
    # The archive wraps its payload in `kmon-<version>/`.
    check slice.archiveType == "tar.gz"
    check slice.stripComponents == 1
    check slice.executablePath == "kmon"

suite "kmon vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # 125 crates.io packages in the crate's Cargo.lock, besides kmon itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 125

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure, and none appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.name != "kmon"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "no crate in the closure compiles C":
    # `cc` is what a build script compiles C with; `pkg-config` is present
    # but its two build scripts return early under the `dlopen` feature.
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "cc" notin names
    check "pkg-config" in names
