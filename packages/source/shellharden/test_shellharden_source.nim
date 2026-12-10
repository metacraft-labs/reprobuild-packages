## The `shellharden` from-source recipe.
##
## Its crate has no dependencies, so the committed vendor manifest is the
## header alone. The closure suite pins that: a release that grows a
## dependency has to bring the manifest with it, and the count here moves
## in the same change.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/shellharden/repro as shellhardenInterface

suite "shellharden source recipe":
  test "fetches the crates.io release":
    let spec = registeredFetchSpec("shellhardenSource")
    check spec.url ==
      "https://static.crates.io/crates/shellharden/shellharden-4.3.2.crate"
    check spec.hashHex == ShellhardenCrateSha256
    check spec.hashHex.len == 64
    check spec.extractStrip == 1

  test "records the release tag beside the crate":
    let versions = registeredVersions("shellhardenSource")
    check versions.len == 1
    check versions[0].version == ShellhardenVersion
    check versions[0].sourceRevision == "v4.3.2"
    check versions[0].sourceUrl == ShellhardenCrateUrl
    check versions[0].sourceRepository ==
      "https://github.com/anordal/shellharden.git"

  test "publishes the single command":
    let artifacts = registeredArtifacts("shellhardenSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "shellharden"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the linker driver":
    let deps = registeredNativeBuildDeps("shellhardenSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))
    for absent in ["nasm", "perl", "cmake", "clang", "pkgconf"]:
      check not deps.anyIt(it.startsWith(absent))

  test "has no runtime dependencies":
    check registeredRuntimeDeps("shellhardenSource").len == 0

suite "shellharden interface and recipe agree":
  # The interface realizes the package from upstream's musl release archive;
  # this recipe realizes it by building the crate. Selecting either has to
  # publish the same command at the same version.
  proc interfaceDef(): PackageDef =
    let hits = registeredPackages().filterIt(it.packageName == "shellharden")
    doAssert hits.len == 1
    hits[0]

  test "the archive slice's identity agrees with its URL and digest":
    let slices = interfaceDef().tarballProvisioning
    check slices.len == 1
    for slice in slices:
      check slice.url == "https://github.com/anordal/shellharden/releases/" &
        "download/v4.3.2/shellharden-x86_64-unknown-linux-musl.tar.gz"
      check slice.os == "linux"
      check slice.cpu == "x86_64"
      check slice.archiveType == "tar.gz"
      check slice.stripComponents == 0
      check slice.sha256.len == 64
      check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
      check slice.packageId == "shellharden@" & ShellhardenVersion
      check slice.lockIdentity == "tarball:shellharden@" &
        ShellhardenVersion & ":linux-x86_64:sha256:" & slice.sha256
      check slice.detail.version == ShellhardenVersion

  test "both publish the shellharden command":
    for slice in interfaceDef().tarballProvisioning:
      check slice.executablePath == "shellharden"
    check registeredArtifacts("shellhardenSource").mapIt(it.artifactName) ==
      @["shellharden"]

suite "shellharden vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "the manifest parses and is empty":
    # Upstream's Cargo.lock for 4.3.2 lists only the package itself.
    let text = readFile(manifestPath)
    check text.startsWith("# repro cargo vendor manifest v")
    check parseVendorManifest(text).len == 0
