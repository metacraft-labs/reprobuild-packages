## The `cargo-audit` from-source recipe.
##
## Holds the recipe to the crates.io release whose upstream binary the
## interface pins, to the toolchain floor the crate's `rust-version` sets,
## to its two options and the cargo features they select, and to the
## vendored closure: 362 crates, gix in pure Rust for the advisory database,
## and `aws-lc-sys` as the one crate that compiles C, built by its `cc`
## builder.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import "../../interfaces/cargo-audit/repro" as cargoAuditInterface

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

proc envValue(act: BuildActionDef; name: string): string =
  for (k, v) in act.env:
    if k == name: return v
  ""

proc cargoSteps(): seq[BuildActionDef] =
  ## The recipe's `cargo build` and `cargo install` actions, in that order,
  ## from a fresh run of its build block.
  resetBuildActionRegistry()
  resetTargetExportRegistry()
  buildCargoAuditSourcePackage()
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

suite "cargo-audit source recipe":
  test "fetches the crates.io release at the index checksum":
    let spec = registeredFetchSpec("cargoAuditSource")
    check spec.url ==
      "https://static.crates.io/crates/cargo-audit/cargo-audit-0.23.0.crate"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == CargoAuditCrateSha256
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("cargoAuditSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "cargo-audit"
    check artifacts[0].kind == dakExecutable

  test "asks for the Rust 1.88 the crate's rust-version needs":
    let deps = registeredNativeBuildDeps("cargoAuditSource")
    check "cargo >=1.88" in deps
    check "rustc >=1.88" in deps
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))

  test "needs no build tool beyond the Rust and C toolchains":
    # aws-lc-sys's `cc` builder compiles from pregenerated sources and
    # bindings: no cmake, perl, nasm, Go or clang (bindgen).
    let deps = registeredNativeBuildDeps("cargoAuditSource")
    for absent in ["cmake", "perl", "nasm", "go", "clang", "pkg-config",
                   "openssl", "zlib"]:
      check not deps.anyIt(it == absent or it.startsWith(absent & " "))
    check registeredBuildDeps("cargoAuditSource").len == 0

  test "realizes the version and command the interface publishes":
    let versions = registeredVersions("cargoAuditSource")
    check versions.len == 1
    check versions[0].version == CargoAuditVersion
    check versions[0].sourceRevision == "cargo-audit/v" & CargoAuditVersion

    let iface = canonical("cargo-audit")
    check iface.tarballProvisioning.len == 1
    for slice in iface.tarballProvisioning:
      check slice.packageId == "cargo-audit@" & CargoAuditVersion
      check slice.executablePath == "cargo-audit"
      check slice.cpu == "x86_64"
      check slice.os == "linux"
    check iface.nixProvisioning.len == 1
    for slice in iface.nixProvisioning:
      check slice.executablePath == "bin/cargo-audit"

suite "cargo-audit options":
  test "both options are registered and on by default":
    let keys = registeredConfigKeys()
    check CargoAuditBinaryScanningConfigKey in keys
    check CargoAuditFixConfigKey in keys
    check readConfigurable[bool](CargoAuditBinaryScanningConfigKey)
    check readConfigurable[bool](CargoAuditFixConfigKey)
    check cargoAuditRequestedFeatures() == @["binary-scanning", "fix"]

  test "each option maps to its cargo feature":
    check cargoAuditFeatures(true, true) == @["binary-scanning", "fix"]
    check cargoAuditFeatures(true, false) == @["binary-scanning"]
    check cargoAuditFeatures(false, true) == @["fix"]
    check cargoAuditFeatures(false, false).len == 0

  test "turning fix off leaves upstream's default feature set":
    setConfigurable[bool](CargoAuditFixConfigKey, false)
    try:
      check cargoAuditRequestedFeatures() == @["binary-scanning"]
    finally:
      resetConfigurable(CargoAuditFixConfigKey)
    check cargoAuditRequestedFeatures() == @["binary-scanning", "fix"]

  test "turning binary scanning off drops its feature":
    setConfigurable[bool](CargoAuditBinaryScanningConfigKey, false)
    try:
      check cargoAuditRequestedFeatures() == @["fix"]
    finally:
      resetConfigurable(CargoAuditBinaryScanningConfigKey)
    check cargoAuditRequestedFeatures() == @["binary-scanning", "fix"]

suite "cargo-audit build steps":
  test "build and install name exactly the selected features":
    let steps = cargoSteps()
    require steps.len == 2
    check steps[0].call.executableName == "cargo"
    check steps[1].call.executableName == "cargo"
    for step in steps:
      let argv = argvOf(step)
      check "--no-default-features" in argv
      check containsPair(argv, "--features", "binary-scanning,fix")
      check "--offline" in argv

  test "an option reaches the build's argv":
    setConfigurable[bool](CargoAuditFixConfigKey, false)
    try:
      let steps = cargoSteps()
      check steps.len == 2
      for step in steps:
        let argv = argvOf(step)
        check "--no-default-features" in argv
        check containsPair(argv, "--features", "binary-scanning")
    finally:
      resetConfigurable(CargoAuditFixConfigKey)

  test "aws-lc-sys is pinned to its cc builder and its own sources":
    let steps = cargoSteps()
    check steps.len == 2
    for step in steps:
      check step.envValue("AWS_LC_SYS_CMAKE_BUILDER") == "0"
      check step.envValue("AWS_LC_SYS_USE_SYSTEM") == "0"

suite "cargo-audit vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # 362: every package of the crate's Cargo.lock but the crate itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 362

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
    check "cargo-audit" notin crateNames(manifestPath)

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "git is gix and TLS is rustls on aws-lc":
    let names = crateNames(manifestPath)
    for present in ["gix", "zlib-rs", "rustls", "aws-lc-rs", "aws-lc-sys",
                    "rustsec"]:
      check present in names
    # No libgit2, no OpenSSL, no C zlib.
    for absent in ["git2", "libgit2-sys", "openssl", "openssl-sys",
                   "libz-sys", "libz-ng-sys", "curl-sys"]:
      check absent notin names
