## The `mdq` from-source recipe, and the release-archive interface it is the
## other realization of.
##
## The interface is imported beside the recipe so the two can be held to one
## version: a bump that moved only one of them would still compile, and the
## realization a consumer happened to get would show in `mdq --version`.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/mdq/repro as mdqInterface

suite "mdq source recipe":
  test "pins the crates.io release by the registry's checksum":
    let spec = registeredFetchSpec("mdqSource")
    check spec.url == "https://static.crates.io/crates/mdq/mdq-0.10.0.crate"
    check spec.url == MdqCrateUrl
    check spec.hashHex ==
      "677a1ef35d6cd33f762610bbcabe7baed2cc9bc540340c66b819438e68b92287"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # A crate archive wraps its tree in one `mdq-<version>/` directory.
    check spec.extractStrip == 1

    let versions = registeredVersions("mdqSource")
    check versions.len == 1
    check versions[0].version == MdqVersion
    check versions[0].sourceRevision == "v" & MdqVersion
    check versions[0].sourceUrl == MdqCrateUrl
    check versions[0].sourceRepository == MdqSourceRepository

  test "publishes the single command":
    let artifacts = registeredArtifacts("mdqSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "mdqSource"
    check artifacts[0].artifactName == "mdq"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the linker driver, nothing else":
    # The closure compiles no C, so gcc is here only as the driver rustc
    # links through. A library dependency appearing would mean the closure
    # had grown a `-sys` crate this recipe does not account for.
    check registeredAuthoredNativeBuildDeps("mdqSource") == @MdqNativeBuildDeps
    check registeredBuildDeps("mdqSource").len == 0
    check registeredRuntimeDeps("mdqSource").len == 0

  test "builds the default (empty) feature set through cargo":
    resetBuildActionRegistry()
    buildMdqSourcePackage()
    let actions = registeredBuildActions()
    check actions.anyIt(it.call.packageName == "cargo")
    for action in actions:
      check action.call.packageName notin ["make", "meson", "cmake", "go"]

suite "mdq release-archive interface":
  proc interfaceDef(): PackageDef =
    let hits = registeredPackages().filterIt(it.packageName == "mdq")
    doAssert hits.len == 1, "expected one interface named mdq"
    hits[0]

  test "realizes the version the source recipe builds":
    let pkg = interfaceDef()
    check pkg.tarballProvisioning.len == 3
    for slice in pkg.tarballProvisioning:
      checkpoint(slice.os & "-" & slice.cpu & ": " & slice.url)
      check slice.packageId == "mdq@" & MdqVersion
      check slice.detail.version == MdqVersion
      check slice.url.startsWith(
        "https://github.com/yshavit/mdq/releases/download/v" & MdqVersion &
        "/mdq-")
      check slice.lockIdentity == "tarball:mdq@" & MdqVersion & ":" &
        slice.os & "-" & slice.cpu & ":sha256:" & slice.sha256
      check slice.sha256.len == 64
      check slice.sha256.allIt(it in HexDigits)

  test "publishes the same command as the recipe":
    for slice in interfaceDef().tarballProvisioning:
      let expected = (if slice.os == "windows": "mdq.exe" else: "mdq")
      check slice.executablePath == expected
      # Every archive holds the executable alone at its root.
      check slice.stripComponents == 0

  test "covers exactly the platforms upstream builds for":
    var keys: seq[string] = @[]
    for slice in interfaceDef().tarballProvisioning:
      keys.add(slice.os & "-" & slice.cpu)
    check keys.len == 3
    check "linux-x86_64" in keys
    check "macos-aarch64" in keys
    check "windows-x86_64" in keys
    for slice in interfaceDef().tarballProvisioning:
      if slice.os == "linux":
        # The static musl build, not the glibc-linked one.
        check slice.url.endsWith("linux-x64-musl.tar.gz")

  test "has no Nix arm while the pinned nixpkgs carries another version":
    check interfaceDef().nixProvisioning.len == 0

suite "mdq vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # 72: every crates.io package in the release's Cargo.lock.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 72

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "mdq"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "no crate compiles C or binds a native library":
    # What lets `nativeBuildDeps:` name no C library: a crate below
    # appearing would need a toolchain or a library this recipe does not
    # declare.
    # Names come from the registry URL: a version with build metadata
    # (`curl-sys-0.4.91+curl-8.22.0`) does not split back into name and
    # version at a hyphen.
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(
      it.url.split('/')[^2])
    for native in ["cc", "cmake", "pkg-config", "bindgen", "ring",
                   "openssl-sys", "aws-lc-sys", "libgit2-sys", "onig_sys",
                   "zstd-sys", "libz-sys"]:
      check native notin names
