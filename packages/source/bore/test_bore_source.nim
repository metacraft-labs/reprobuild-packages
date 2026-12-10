## The `bore` from-source recipe.
##
## The crate name and the package name differ — crates.io publishes
## `bore-cli`, the command is `bore`, and the package this realizes is
## `bore`. The first case pins that so a rename on either side cannot pass
## silently.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import repro_dsl_stdlib/nixpkgs_pin
import ./repro
import ../../interfaces/bore/repro as boreInterface

suite "bore interface":
  test "the release archive is the version the recipe builds":
    let hits = registeredPackages().filterIt(it.packageName == "bore")
    check hits.len == 1
    let slices = hits[0].tarballProvisioning
    check slices.len == 1
    for slice in slices:
      check slice.os == "linux"
      check slice.cpu == "x86_64"
      check slice.url == "https://github.com/ekzhang/bore/releases/download/" &
        "v" & BoreVersion & "/bore-v" & BoreVersion &
        "-x86_64-unknown-linux-musl.tar.gz"
      check slice.executablePath == "bore"
      check slice.stripComponents == 0
      check slice.packageId == "bore@" & BoreVersion
      check slice.detail.version == BoreVersion
      check slice.sha256.len == 64
      check slice.lockIdentity == "tarball:bore@" & BoreVersion &
        ":linux-x86_64:sha256:" & slice.sha256

  test "the Nix route is bore-cli, not nixpkgs's unrelated bore":
    let hits = registeredPackages().filterIt(it.packageName == "bore")
    check hits.len == 1
    check hits[0].nixProvisioning.len == 1
    check hits[0].nixProvisioning[0].selector == "nixpkgs#bore-cli"
    check hits[0].nixProvisioning[0].executablePath == "bin/bore"
    check hits[0].nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

suite "bore source recipe":
  test "fetches the bore-cli crate and publishes the bore command":
    let spec = registeredFetchSpec("boreSource")
    check spec.url ==
      "https://static.crates.io/crates/bore-cli/bore-cli-0.6.0.crate"
    check spec.hashHex == BoreCrateSha256
    check spec.hashHex.len == 64
    check spec.extractStrip == 1

    let artifacts = registeredArtifacts("boreSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "bore"
    check artifacts[0].kind == dakExecutable

  test "pins upstream's latest release":
    check BoreVersion == "0.6.0"

  test "declares the Rust toolchain and, off Windows, the linker driver":
    let deps = registeredNativeBuildDeps("boreSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))

  test "links no library: pure Rust, nothing in buildDeps":
    check registeredBuildDeps("boreSource").len == 0
    let deps = registeredNativeBuildDeps("boreSource")
    for absent in ["pkg-config", "openssl", "cmake", "clang", "nasm"]:
      check not deps.anyIt(it.startsWith(absent))

suite "bore vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock file's":
    # 125 crates.io packages in the Cargo.lock bore-cli 0.6.0 ships; the
    # lock's 126th entry is the crate itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 125

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "bore-cli"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "no crate that builds or links a C library":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    for absent in ["openssl-sys", "ring", "aws-lc-sys", "libz-sys"]:
      check absent notin names
