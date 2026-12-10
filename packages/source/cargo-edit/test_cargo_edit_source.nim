## The `cargo-edit` from-source recipe.
##
## Holds the recipe to the latest crates.io release, to the toolchain floor
## its `rust-version` sets, to the two commands that work (the default
## features would also install the always-failing `cargo-add` and `cargo-rm`
## stubs), and to its vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import "../../interfaces/cargo-edit/repro" as cargoEditInterface

proc canonical(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one interface named " & name &
    ", found " & $hits.len
  hits[0]

proc argvOf(act: BuildActionDef): seq[string] =
  ## The argv the engine renders from a recorded call.
  for arg in act.call.arguments:
    var values = @[arg.encodedValue]
    if arg.nimType == "seq[string]":
      values = arg.encodedValue.split('\x1f')
      if values.len == 1 and values[0].len == 0:
        values = @[]
    for value in values:
      case arg.format
      of cafConcat:
        result.add(arg.alias & value)
      else:
        if arg.alias.len == 0:
          result.add(value)
        elif arg.nimType == "bool":
          result.add(arg.alias)
        else:
          result.add(arg.alias)
          result.add(value)

proc containsPair(argv: seq[string]; flag, value: string): bool =
  for i in 0 ..< argv.len - 1:
    if argv[i] == flag and argv[i + 1] == value:
      return true

proc cargoSteps(): seq[BuildActionDef] =
  ## The recipe's `cargo build` and `cargo install` actions, in that order,
  ## from a fresh run of its build block.
  resetBuildActionRegistry()
  resetTargetExportRegistry()
  buildCargoEditSourcePackage()
  for subcommand in ["build", "install"]:
    for action in registeredBuildActions():
      if action.call.subcommand == subcommand:
        result.add(action)

proc crateNames(manifestPath: string): seq[string] =
  ## Each vendored crate's name, read from its crates.io download URL
  ## (`.../crates/<name>/<name>-<version>.crate`). The parsed `name` is
  ## split off the directory name at its last hyphen, which a version with
  ## hyphenated build metadata (`toml-1.1.8+spec-1.1.0`) defeats.
  for entry in parseVendorManifest(readFile(manifestPath)):
    result.add(entry.url.split("/crates/")[1].split('/')[0])

suite "cargo-edit source recipe":
  test "fetches the crates.io release at the index checksum":
    let spec = registeredFetchSpec("cargoEditSource")
    check spec.url ==
      "https://static.crates.io/crates/cargo-edit/cargo-edit-0.13.14.crate"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == CargoEditCrateSha256
    check spec.extractStrip == 1
    let versions = registeredVersions("cargoEditSource")
    check versions.len == 1
    check versions[0].version == CargoEditVersion

  test "publishes the two working commands and not the stubs":
    let names = registeredArtifacts("cargoEditSource").mapIt(it.artifactName)
    check names.len == 2
    check "cargo-upgrade" in names
    check "cargo-set-version" in names
    check "cargo-add" notin names
    check "cargo-rm" notin names
    for artifact in registeredArtifacts("cargoEditSource"):
      check artifact.kind == dakExecutable

  test "selects exactly the features of those two commands":
    check CargoEditFeatures == @["upgrade", "set-version"]
    let steps = cargoSteps()
    check steps.len == 2
    for step in steps:
      let argv = argvOf(step)
      check "--no-default-features" in argv
      check containsPair(argv, "--features", "upgrade,set-version")

  test "asks for the Rust 1.97 the crate's rust-version needs":
    let deps = registeredNativeBuildDeps("cargoEditSource")
    check "cargo >=1.97" in deps
    check "rustc >=1.97" in deps
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))

  test "declares no OpenSSL, zlib or pkg-config":
    # Nixpkgs lists them, but only the test closure (git2) would use them.
    let deps = registeredNativeBuildDeps("cargoEditSource")
    for absent in ["pkg-config", "openssl", "zlib", "cmake", "perl", "nasm"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("cargoEditSource").len == 0

  test "the interface's Nix realization declares one of the same commands":
    let iface = canonical("cargo-edit")
    # Upstream publishes no binaries, so there is no archive slice.
    check iface.tarballProvisioning.len == 0
    check iface.nixProvisioning.len == 1
    for slice in iface.nixProvisioning:
      check slice.executablePath == "bin/cargo-upgrade"

suite "cargo-edit vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # 275: every package of the crate's Cargo.lock but the crate itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 275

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
    check "cargo-edit" notin crateNames(manifestPath)

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "TLS is rustls on ring; the -sys crates are the test closure's":
    let names = crateNames(manifestPath)
    check "ring" in names
    check "rustls" in names
    check "ureq" in names
    check "aws-lc-sys" notin names
    # Present only through the `cargo-test-support` dev-dependency.
    check "openssl-sys" in names
    check "libgit2-sys" in names
