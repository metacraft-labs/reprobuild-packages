## The `cargo-machete` from-source recipe.
##
## Holds the recipe to the crates.io release whose upstream binary the
## interface pins, to the toolchain floor the closure's `rust-version`s
## set, and to the vendored closure: 79 crates, pure Rust for every target
## but 64-bit musl, where upstream selects jemalloc.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import "../../interfaces/cargo-machete/repro" as cargoMacheteInterface

proc canonical(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one interface named " & name &
    ", found " & $hits.len
  hits[0]

proc crateNames(manifestPath: string): seq[string] =
  ## Each vendored crate's name, read from its crates.io download URL
  ## (`.../crates/<name>/<name>-<version>.crate`). The parsed `name` is
  ## split off the directory name at its last hyphen, which a version with
  ## hyphenated build metadata (`toml-1.1.8+spec-1.1.0`) defeats.
  for entry in parseVendorManifest(readFile(manifestPath)):
    result.add(entry.url.split("/crates/")[1].split('/')[0])

suite "cargo-machete source recipe":
  test "fetches the crates.io release at the index checksum":
    let spec = registeredFetchSpec("cargoMacheteSource")
    check spec.url ==
      "https://static.crates.io/crates/cargo-machete/cargo-machete-0.10.1.crate"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == CargoMacheteCrateSha256
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("cargoMacheteSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "cargo-machete"
    check artifacts[0].kind == dakExecutable

  test "asks for the Rust 1.98 whose `Path::is_empty` the crate calls":
    let deps = registeredNativeBuildDeps("cargoMacheteSource")
    check "cargo >=1.98" in deps
    check "rustc >=1.98" in deps
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))

  test "needs no build tool beyond the Rust toolchain and the linker":
    let deps = registeredNativeBuildDeps("cargoMacheteSource")
    for absent in ["cmake", "perl", "make", "autoconf", "pkg-config",
                   "openssl"]:
      check not deps.anyIt(it == absent or it.startsWith(absent & " "))
    check registeredBuildDeps("cargoMacheteSource").len == 0

  test "realizes the version and command the interface publishes":
    let versions = registeredVersions("cargoMacheteSource")
    check versions.len == 1
    check versions[0].version == CargoMacheteVersion
    check versions[0].sourceRevision == "v" & CargoMacheteVersion

    let iface = canonical("cargo-machete")
    check iface.tarballProvisioning.len == 1
    for slice in iface.tarballProvisioning:
      check slice.packageId == "cargo-machete@" & CargoMacheteVersion
      check slice.executablePath == "cargo-machete"
      check slice.cpu == "x86_64"
      check slice.os == "linux"
    check iface.nixProvisioning.len == 1
    for slice in iface.nixProvisioning:
      check slice.executablePath == "bin/cargo-machete"

suite "cargo-machete vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # 79: every package of the crate's Cargo.lock but the crate itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 79

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      let name = entry.url.split("/crates/")[1].split('/')[0]
      check entry.url == "https://static.crates.io/crates/" & name & "/" &
        entry.directoryName & ".crate"
      check entry.directoryName.startsWith(name & "-")
      check entry.sha256.len == 64

  test "the package being built is not in its own closure":
    check "cargo-machete" notin crateNames(manifestPath)

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "jemalloc is pinned for upstream's musl build, and no TLS or C library":
    let names = crateNames(manifestPath)
    # Selected by upstream's manifest for 64-bit musl targets only; `cc` is
    # in the lock as jemalloc's build dependency, for the same targets.
    check "tikv-jemallocator" in names
    check "tikv-jemalloc-sys" in names
    # No TLS, network or system-library binding at all.
    for absent in ["ring", "rustls", "openssl-sys", "libgit2-sys",
                   "libz-sys", "curl-sys"]:
      check absent notin names
