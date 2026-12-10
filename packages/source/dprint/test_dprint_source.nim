## The `dprint` from-source recipe.
##
## dprint is built from the crate crates.io publishes, whose closure is pinned
## by the committed vendor manifest. The cases below read back the facts a
## version bump has to keep in step: the crate and its digest, the toolchain
## floor wasmtime sets, the C toolchain the `cc` crates use, and the closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "dprint source recipe":
  test "fetches the dprint crate and publishes the dprint command":
    let spec = registeredFetchSpec("dprintSource")
    check spec.url ==
      "https://static.crates.io/crates/dprint/dprint-0.66.3.crate"
    check spec.hashHex == DprintCrateSha256
    # A `.crate` wraps its tree in one `<name>-<version>` directory.
    check spec.extractStrip == 1

    let artifacts = registeredArtifacts("dprintSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "dprintSource"
    check artifacts[0].artifactName == "dprint"
    check artifacts[0].kind == dakExecutable

  test "realizes the same version the binary package fetches":
    # `packages/interfaces/dprint` pins the 0.66.3 release archives.
    check DprintVersion == "0.66.3"

  test "asks for the Rust release wasmtime needs":
    # wasmtime 50 declares `rust-version = "1.97.0"`; an older floor would
    # let the solver pick the catalog's 1.94 and fail mid-build.
    let deps = registeredNativeBuildDeps("dprintSource")
    check "cargo >=1.97" in deps
    check "rustc >=1.97" in deps

  test "declares the C toolchain only where cc would use it":
    let deps = registeredNativeBuildDeps("dprintSource")
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))
    for absent in ["nasm", "perl", "cmake", "clang", "pkg-config", "pkgconf"]:
      check not deps.anyIt(it.startsWith(absent))

  test "keeps the bundled bzip2 and xz sources":
    # Without these, `bzip2-sys` and `lzma-sys` link whatever system library
    # `pkg-config` finds on the build host.
    check ("BZIP2_NO_PKG_CONFIG", "1") in DprintBuildEnv
    check ("LZMA_API_STATIC", "1") in DprintBuildEnv

suite "dprint vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # The crate's Cargo.lock lists 444 packages: dprint itself and 443
    # crates from crates.io.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 443

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.gitSource.len == 0
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "dprint"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates that need a C compiler are the ones documented":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    for crate in ["ring", "zstd-sys", "bzip2-sys", "lzma-sys", "wasmtime"]:
      check crate in names
    # dprint's TLS is rustls on ring; nothing links OpenSSL.
    check "openssl-sys" notin names
