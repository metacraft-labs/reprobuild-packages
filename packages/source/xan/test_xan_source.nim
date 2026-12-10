## The `xan` from-source recipe and the release archive its interface pins.
##
## The recipe and the interface realize one package at one version, from
## two different upstream artifacts, so a bump that moved one and not the
## other would still compile. The checks below read both back and hold them
## to the same version, and hold the recipe to the toolchain its closure
## needs: `zstd-sys` compiles C, and nothing in the closure needs a C library
## from the catalog.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/xan/repro as xanInterface

const ClosureCrates = 386

suite "xan source recipe":
  test "pins the crates.io release by its registry checksum":
    let spec = registeredFetchSpec("xanSource")
    check spec.url == "https://static.crates.io/crates/xan/xan-0.61.0.crate"
    check spec.hashHex ==
      "1f71be74b1d2dc1c5a1ab0a60b593692b371470e8b50e67cd2ba1396efe30dec"
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("xanSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "xan"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the C compiler zstd-sys needs":
    let deps = registeredNativeBuildDeps("xanSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))
    # The bundled zstd is compiled, not linked from the catalog.
    for absent in ["pkg-config", "pkgconf", "zstd", "cmake", "clang", "nasm"]:
      check not deps.anyIt(it.startsWith(absent))

  test "the parquet option is off by default and maps to the cargo feature":
    check not xanParquetRequested()
    check xanCargoFeatures(false).len == 0
    check xanCargoFeatures(true) == @["parquet"]

suite "xan release archive":
  test "pins upstream's static Linux x86_64 build of the same version":
    let interfaces = registeredPackages().filterIt(it.packageName == "xan")
    check interfaces.len == 1
    let slices = interfaces[0].tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.url == "https://github.com/medialab/xan/releases/download/" &
      XanVersion & "/xan-x86_64-unknown-linux-musl.tar.gz"
    check slice.sha256 ==
      "04e4bb7da4345a9e39cd64b1c91c5b48eab9986b0e53981d425fe0ddd6019dae"
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.archiveType == "tar.gz"
    # The archive holds `xan` at its root.
    check slice.stripComponents == 0
    check slice.executablePath == "xan"
    check slice.packageId == "xan@" & XanVersion
    check slice.detail.version == XanVersion
    check slice.lockIdentity == "tarball:xan@" & XanVersion &
      ":linux-x86_64:sha256:" & slice.sha256

suite "xan vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # The crates the `.crate`'s own `Cargo.lock` locks, less xan itself.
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
      check entry.url.split('/')[^2] != "xan"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crate that compiles C is the one documented":
    # Crate names come from the crates.io URL (`.../crates/<name>/...`): the
    # manifest reader recovers `name` by splitting the directory name at its
    # last `-`, which mis-splits a version whose build metadata carries one
    # (`lz4-sys-1.11.1+lz4-1.10.0`, `jemalloc-sys-0.5.4+5.3.0-patched`).
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(
      it.url.split('/')[^2])
    check "zstd-sys" in names
    # Locked for musl targets only; not built for a glibc host.
    check "jemalloc-sys" in names
    # The `parquet` option's crates are locked even though it is off.
    check "parquet" in names
