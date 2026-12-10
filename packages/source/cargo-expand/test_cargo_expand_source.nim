## The `cargo-expand` from-source recipe.
##
## Holds the recipe to the latest crates.io release, to the toolchain floor
## the crate's `rust-version` sets, and to the vendored closure: 170 crates,
## none of which compiles C.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import "../../interfaces/cargo-expand/repro" as cargoExpandInterface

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

suite "cargo-expand source recipe":
  test "fetches the crates.io release at the index checksum":
    let spec = registeredFetchSpec("cargoExpandSource")
    check spec.url ==
      "https://static.crates.io/crates/cargo-expand/cargo-expand-1.0.130.crate"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == CargoExpandCrateSha256
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("cargoExpandSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "cargo-expand"
    check artifacts[0].kind == dakExecutable

  test "asks for the Rust 1.96 the crate's rust-version needs":
    let deps = registeredNativeBuildDeps("cargoExpandSource")
    check "cargo >=1.96" in deps
    check "rustc >=1.96" in deps
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))

  test "needs no build tool beyond the Rust toolchain and the linker":
    let deps = registeredNativeBuildDeps("cargoExpandSource")
    for absent in ["cmake", "perl", "pkg-config", "oniguruma", "rustfmt"]:
      check not deps.anyIt(it == absent or it.startsWith(absent & " "))
    check registeredBuildDeps("cargoExpandSource").len == 0

  test "realizes the version the interface's command names":
    let versions = registeredVersions("cargoExpandSource")
    check versions.len == 1
    check versions[0].version == CargoExpandVersion
    check versions[0].sourceRevision == CargoExpandVersion

    # Upstream publishes no binaries: Nix is the interface's only arm.
    let iface = canonical("cargo-expand")
    check iface.tarballProvisioning.len == 0
    check iface.nixProvisioning.len == 1
    for slice in iface.nixProvisioning:
      check slice.executablePath == "bin/cargo-expand"

suite "cargo-expand vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # 170: every package of the crate's Cargo.lock but the crate itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 170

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
    check "cargo-expand" notin crateNames(manifestPath)

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "highlighting is pure Rust, and nothing compiles C":
    let names = crateNames(manifestPath)
    check "bat" in names
    check "fancy-regex" in names
    # No Oniguruma, no `cc` at all, and no system-library binding.
    for absent in ["onig", "onig_sys", "cc", "openssl-sys", "libgit2-sys",
                   "libz-sys"]:
      check absent notin names
