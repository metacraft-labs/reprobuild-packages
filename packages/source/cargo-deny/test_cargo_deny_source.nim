## The `cargo-deny` from-source recipe.
##
## Holds the recipe to the crates.io release whose upstream binary the
## interface pins, to the toolchain floor the crate's `rust-version` sets,
## and to the vendored closure: 187 crates, of which only `ring` and
## `zstd-sys` compile C, with no git library and no C TLS library.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import "../../interfaces/cargo-deny/repro" as cargoDenyInterface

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

suite "cargo-deny source recipe":
  test "fetches the crates.io release at the index checksum":
    let spec = registeredFetchSpec("cargoDenySource")
    check spec.url ==
      "https://static.crates.io/crates/cargo-deny/cargo-deny-0.22.3.crate"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == CargoDenyCrateSha256
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("cargoDenySource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "cargo-deny"
    check artifacts[0].kind == dakExecutable

  test "asks for the Rust 1.95 the crate's rust-version needs":
    let deps = registeredNativeBuildDeps("cargoDenySource")
    check "cargo >=1.95" in deps
    check "rustc >=1.95" in deps
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))

  test "needs no build tool beyond the Rust and C toolchains":
    let deps = registeredNativeBuildDeps("cargoDenySource")
    for absent in ["cmake", "perl", "nasm", "clang", "pkg-config", "zstd",
                   "openssl"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("cargoDenySource").len == 0

  test "realizes the version and command the interface publishes":
    let versions = registeredVersions("cargoDenySource")
    check versions.len == 1
    check versions[0].version == CargoDenyVersion

    let iface = canonical("cargo-deny")
    check iface.tarballProvisioning.len == 1
    for slice in iface.tarballProvisioning:
      check slice.packageId == "cargo-deny@" & CargoDenyVersion
      check slice.executablePath == "cargo-deny"
      check slice.cpu == "x86_64"
      check slice.os == "linux"
    check iface.nixProvisioning.len == 1
    for slice in iface.nixProvisioning:
      check slice.executablePath == "bin/cargo-deny"

suite "cargo-deny vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # 187: every package of the crate's Cargo.lock but the crate itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 187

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
    check "cargo-deny" notin crateNames(manifestPath)

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the C-compiling crates are the documented two":
    let names = crateNames(manifestPath)
    check "ring" in names
    check "zstd-sys" in names
    # No git library, no C TLS library and no system-library binding (the
    # lock's `rustls` and `ureq` are test-only dependencies).
    for absent in ["gix", "git2", "libgit2-sys", "openssl-sys", "aws-lc-sys",
                   "libz-sys", "libz-ng-sys", "curl-sys"]:
      check absent notin names
