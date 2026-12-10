## The `csview` from-source recipe and the release archive its interface
## pins.
##
## The recipe and the interface realize one package at one version, from
## two different upstream artifacts, so a bump that moved one and not the
## other would still compile. The checks below read both back and hold them
## to the same version. The closure is pure Rust; the C compiler is there
## only as rustc's linker.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/csview/repro as csviewInterface

const ClosureCrates = 56

suite "csview source recipe":
  test "pins the crates.io release by its registry checksum":
    let spec = registeredFetchSpec("csviewSource")
    check spec.url ==
      "https://static.crates.io/crates/csview/csview-1.3.4.crate"
    check spec.hashHex ==
      "cf443116c3a82a4bd4097b89c22c27e0511cad75b6fe3c785a1f123e0a57de69"
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("csviewSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "csview"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the linker, and no C library":
    let deps = registeredNativeBuildDeps("csviewSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))
    # The rest are the fetch step's own tools (`curl`, `tar`, ...).
    for absent in ["pkg-config", "pkgconf", "cmake", "clang", "nasm"]:
      check not deps.anyIt(it.startsWith(absent))

  test "the pager option is on by default and drops the defaults when off":
    check csviewPagerRequested()
    check not csviewNoDefaultFeatures(true)
    check csviewNoDefaultFeatures(false)

suite "csview release archive":
  test "pins upstream's static Linux x86_64 build of the same version":
    let interfaces = registeredPackages().filterIt(it.packageName == "csview")
    check interfaces.len == 1
    let slices = interfaces[0].tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.url == "https://github.com/wfxr/csview/releases/download/v" &
      CsviewVersion & "/csview-v" & CsviewVersion &
      "-x86_64-unknown-linux-musl.tar.gz"
    check slice.sha256 ==
      "f5e0cd5b54f1002b570d0b2ad832ac8cd95b6ec822560ad0914812660a5f76a9"
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.archiveType == "tar.gz"
    # The archive wraps its payload in `csview-v<version>-<target>/`.
    check slice.stripComponents == 1
    check slice.executablePath == "csview"
    check slice.packageId == "csview@" & CsviewVersion
    check slice.detail.version == CsviewVersion
    check slice.lockIdentity == "tarball:csview@" & CsviewVersion &
      ":linux-x86_64:sha256:" & slice.sha256

suite "csview vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # The crates the `.crate`'s own `Cargo.lock` locks, less csview itself.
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
      check entry.url.split('/')[^2] != "csview"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the pager crate is locked":
    # Crate names come from the crates.io URL (`.../crates/<name>/...`): the
    # manifest reader recovers `name` by splitting the directory name at its
    # last `-`, which mis-splits a version whose build metadata carries one
    # (`lz4-sys-1.11.1+lz4-1.10.0`, `jemalloc-sys-0.5.4+5.3.0-patched`).
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(
      it.url.split('/')[^2])
    check "pager" in names
