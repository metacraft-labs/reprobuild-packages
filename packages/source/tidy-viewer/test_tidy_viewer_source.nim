## The `tidy-viewer` from-source recipe.
##
## The package's only realization: its interface pins no release binary,
## because upstream's only Linux build is glibc-linked. So the identity the
## recipe publishes is checked against the interface's name, and the
## toolchain against the two `-sys` crates that compile C.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import "../../interfaces/tidy-viewer/repro" as tidyViewerInterface

const ClosureCrates = 186

suite "tidy-viewer source recipe":
  test "pins the crates.io release by its registry checksum":
    let spec = registeredFetchSpec("tidyViewerSource")
    check spec.url ==
      "https://static.crates.io/crates/tidy-viewer/tidy-viewer-1.8.93.crate"
    check spec.hashHex ==
      "af5d250ea8268c54ab57b2aa3f55df6de510f19ac3be9f284f7a914e217bf9b5"
    check spec.extractStrip == 1

  test "publishes the single command under the hyphenated name":
    let artifacts = registeredArtifacts("tidyViewerSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "tidy-viewer"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the C compiler the codecs need":
    let deps = registeredNativeBuildDeps("tidyViewerSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))
    # The bundled zstd and LZ4 are compiled, not linked from the catalog.
    for absent in ["pkg-config", "pkgconf", "zstd", "lz4", "cmake", "clang"]:
      check not deps.anyIt(it.startsWith(absent))

suite "tidy-viewer interface":
  test "names the package and pins no release binary":
    let interfaces =
      registeredPackages().filterIt(it.packageName == "tidy-viewer")
    check interfaces.len == 1
    check interfaces[0].tarballProvisioning.len == 0

suite "tidy-viewer vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # The crates the `.crate`'s own `Cargo.lock` locks, less tidy-viewer.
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
      check entry.url.split('/')[^2] != "tidy-viewer"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates that compile C are the documented ones":
    # Crate names come from the crates.io URL (`.../crates/<name>/...`): the
    # manifest reader recovers `name` by splitting the directory name at its
    # last `-`, which mis-splits a version whose build metadata carries one
    # (`lz4-sys-1.11.1+lz4-1.10.0`, `jemalloc-sys-0.5.4+5.3.0-patched`).
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(
      it.url.split('/')[^2])
    check "zstd-sys" in names
    check "lz4-sys" in names
