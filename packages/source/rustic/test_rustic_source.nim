## The `rustic` from-source recipe, its vendored closure, and the interface
## it realizes.
##
## Pins what a version bump has to keep consistent: the crate and its
## digest, the one command, the C toolchain the bundled C libraries need,
## the `mount` option, the vendored closure, and agreement with
## `packages/interfaces/rustic` on the command's name and version.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ../../interfaces/rustic/repro as rusticInterface
import ./repro as rusticRecipe

proc interfaceDef(): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == "rustic")
  doAssert hits.len == 1, "expected one rustic interface, found " &
    $hits.len
  hits[0]

suite "rustic source recipe":
  test "fetches the rustic-rs crate":
    let spec = registeredFetchSpec("rusticSource")
    check spec.kind == dfkTarball
    check spec.url ==
      "https://static.crates.io/crates/rustic-rs/rustic-rs-0.12.0.crate"
    check spec.hashAlg == dshaSha256
    # The checksum the crates.io index publishes for rustic-rs 0.12.0.
    check spec.hashHex ==
      "fd1de9078911ec8d61b3fb2c3c6b4e91cdeed37c05b645aa41cb90557c835d15"
    check spec.extractStrip == 1

  test "records the tag and the repository for update-source":
    let versions = registeredVersions("rusticSource")
    check versions.len == 1
    check versions[0].version == RusticVersion
    check versions[0].sourceRevision == "v0.12.0"
    check versions[0].sourceUrl == registeredFetchSpec("rusticSource").url
    check versions[0].sourceRepository ==
      "https://github.com/rustic-rs/rustic.git"

  test "publishes the rustic command, not the crate name":
    let artifacts = registeredArtifacts("rusticSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "rusticSource"
    check artifacts[0].artifactName == "rustic"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust floor and the C compiler where cc uses it":
    let deps = registeredNativeBuildDeps("rusticSource")
    check "cargo >=1.91" in deps
    check "rustc >=1.91" in deps
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check "gcc >=11" in deps
    # aws-lc-sys builds with its cc builder and pregenerated bindings.
    for absent in ["cmake", "nasm", "perl", "go", "clang"]:
      check not deps.anyIt(it.startsWith(absent & " ") or it == absent)

  test "builds the bundled AWS-LC rather than one found on the machine":
    check ("AWS_LC_SYS_USE_SYSTEM", "0") in RusticBuildEnv

  test "the mount option is registered and on by default":
    check RusticMountConfigKey in registeredConfigKeys()
    check rusticMountRequested()

  test "mount adds the feature on Linux only":
    check rusticFeatures(mount = true, linux = true) == @["mount"]
    check rusticFeatures(mount = true, linux = false).len == 0
    check rusticFeatures(mount = false, linux = true).len == 0

  test "an override of mount reaches the features":
    setConfigurable[bool](RusticMountConfigKey, false)
    try:
      check not rusticMountRequested()
      check rusticFeatures(rusticMountRequested(), linux = true).len == 0
    finally:
      resetConfigurable(RusticMountConfigKey)
    check rusticMountRequested()

suite "rustic vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # 735 registry packages in the crate's Cargo.lock, no git sources.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 735

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate itself is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "rustic-rs"

  test "the crates that need a C compiler are the ones documented":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    for cCrate in ["zstd-sys", "ring", "aws-lc-sys"]:
      check cCrate in names
    # `mount` links no libfuse: fuser speaks the protocol itself.
    check "fuser" in names
    check "openssl-sys" notin names

suite "rustic interface":
  test "publishes the command the recipe builds":
    let iface = interfaceDef()
    var commands: seq[string]
    for slice in iface.nixProvisioning:
      commands.add(slice.executablePath.extractFilename)
    for slice in iface.tarballProvisioning:
      commands.add(slice.executablePath.extractFilename)
    check commands.deduplicate() == @["rustic"]
    check registeredArtifacts("rusticSource")[0].artifactName == commands[0]

  test "the Linux x86_64 archive is upstream's static build of the version":
    let slices = interfaceDef().tarballProvisioning.filterIt(
      it.os == "linux" and it.cpu == "x86_64")
    check slices.len == 1
    let slice = slices[0]
    check slice.detail.version == RusticVersion
    check slice.url == "https://github.com/rustic-rs/rustic/releases/" &
      "download/v0.12.0/rustic-v0.12.0-x86_64-unknown-linux-musl.tar.gz"
    check slice.sha256 ==
      "c7dc0772bb6e81f9acdcd7c2642c076c99455b20e3a57b2dfc1b7caee0035184"
    check slice.archiveType == "tar.gz"
    # `rustic` sits at the archive root, beside `config/` and `docs/`.
    check slice.stripComponents == 0
    check slice.executablePath == "rustic"
    check slice.lockIdentity.endsWith(slice.sha256)
