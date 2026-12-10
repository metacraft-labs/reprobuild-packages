## The `cargo-watch` from-source recipe.
##
## Holds the recipe to the crates.io release whose upstream binary the
## interface pins, to the toolchain floor the crate's `rust-version` sets,
## and to the vendored closure: 253 crates, pure Rust for a Linux target.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import "../../interfaces/cargo-watch/repro" as cargoWatchInterface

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

suite "cargo-watch source recipe":
  test "fetches the crates.io release at the index checksum":
    let spec = registeredFetchSpec("cargoWatchSource")
    check spec.url ==
      "https://static.crates.io/crates/cargo-watch/cargo-watch-8.5.3.crate"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == CargoWatchCrateSha256
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("cargoWatchSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "cargo-watch"
    check artifacts[0].kind == dakExecutable

  test "asks for the Rust 1.75 the crate's rust-version needs":
    let deps = registeredNativeBuildDeps("cargoWatchSource")
    check "cargo >=1.75" in deps
    check "rustc >=1.75" in deps
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))

  test "needs no build tool beyond the Rust toolchain and the linker":
    let deps = registeredNativeBuildDeps("cargoWatchSource")
    for absent in ["cmake", "perl", "pkg-config", "dbus", "openssl"]:
      check not deps.anyIt(it == absent or it.startsWith(absent & " "))
    check registeredBuildDeps("cargoWatchSource").len == 0

  test "realizes the version and command the interface publishes":
    let versions = registeredVersions("cargoWatchSource")
    check versions.len == 1
    check versions[0].version == CargoWatchVersion
    check versions[0].sourceRevision == "v" & CargoWatchVersion

    let iface = canonical("cargo-watch")
    check iface.tarballProvisioning.len == 1
    for slice in iface.tarballProvisioning:
      check slice.packageId == "cargo-watch@" & CargoWatchVersion
      check slice.executablePath == "cargo-watch"
      check slice.cpu == "x86_64"
      check slice.os == "linux"
      # Pinned by the SHA-512 upstream publishes, as the only digest.
      check slice.detail.sha512.len == 128
      check slice.sha256.len == 0
      check slice.lockIdentity == "tarball:cargo-watch@" & CargoWatchVersion &
        ":linux-x86_64:sha512:" & slice.detail.sha512
    check iface.nixProvisioning.len == 1
    for slice in iface.nixProvisioning:
      check slice.executablePath == "bin/cargo-watch"

suite "cargo-watch vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # 253: every package of the crate's Cargo.lock but the crate itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 253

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
    check "cargo-watch" notin crateNames(manifestPath)

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "notifications use the pure-Rust D-Bus client, and nothing links C":
    let names = crateNames(manifestPath)
    check "zbus" in names
    check "inotify-sys" in names
    # No libdbus, TLS or system-library binding.
    for absent in ["libdbus-sys", "dbus", "openssl-sys", "ring", "rustls",
                   "libz-sys"]:
      check absent notin names
