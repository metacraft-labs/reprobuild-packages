## The `mdcat` from-source recipe, and the release-archive interface it is
## the other realization of.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/mdcat/repro as mdcatInterface

suite "mdcat source recipe":
  test "pins the crates.io release by the registry's checksum":
    let spec = registeredFetchSpec("mdcatSource")
    check spec.url ==
      "https://static.crates.io/crates/mdcat/mdcat-2.20.2.crate"
    check spec.url == MdcatCrateUrl
    check spec.hashHex == MdcatCrateSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # A crate archive wraps its tree in one `mdcat-<version>/` directory.
    check spec.extractStrip == 1

    let versions = registeredVersions("mdcatSource")
    check versions.len == 1
    check versions[0].version == MdcatVersion
    check versions[0].sourceRevision == "mdcat-" & MdcatVersion
    check versions[0].sourceUrl == MdcatCrateUrl
    check versions[0].sourceRepository == MdcatSourceRepository

  test "publishes the single command":
    let artifacts = registeredArtifacts("mdcatSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "mdcatSource"
    check artifacts[0].artifactName == "mdcat"
    check artifacts[0].kind == dakExecutable

  test "declares the libraries the -sys crates link":
    check registeredAuthoredNativeBuildDeps("mdcatSource") ==
      @MdcatNativeBuildDeps
    check registeredBuildDeps("mdcatSource") == @MdcatBuildDeps
    check registeredRuntimeDeps("mdcatSource") == @MdcatBuildDeps

  test "builds through cargo":
    resetBuildActionRegistry()
    buildMdcatSourcePackage()
    let actions = registeredBuildActions()
    check actions.anyIt(it.call.packageName == "cargo")
    for action in actions:
      check action.call.packageName notin ["make", "meson", "cmake", "go"]

suite "mdcat release-archive interface":
  proc interfaceDef(): PackageDef =
    let hits = registeredPackages().filterIt(it.packageName == "mdcat")
    doAssert hits.len == 1, "expected one interface named mdcat"
    hits[0]

  test "realizes the version the source recipe builds":
    let pkg = interfaceDef()
    check pkg.tarballProvisioning.len == 3
    for slice in pkg.tarballProvisioning:
      checkpoint(slice.os & "-" & slice.cpu & ": " & slice.url)
      check slice.packageId == "mdcat@" & MdcatVersion
      check slice.detail.version == MdcatVersion
      check slice.url.startsWith(
        "https://github.com/BIRSAx2/mdcat/releases/download/mdcat-" &
        MdcatVersion & "/mdcat-" & MdcatVersion & "-")
      check slice.lockIdentity == "tarball:mdcat@" & MdcatVersion & ":" &
        slice.os & "-" & slice.cpu & ":sha256:" & slice.sha256
      check slice.sha256.len == 64
      check slice.sha256.allIt(it in HexDigits)

  test "finds the command inside each archive":
    for slice in interfaceDef().tarballProvisioning:
      if slice.os == "windows":
        check slice.archiveType == "zip"
        check slice.executablePath == "mdcat.exe"
        check slice.stripComponents == 0
      else:
        # `mdcat-<version>-<target>/mdcat`.
        check slice.archiveType == "tar.gz"
        check slice.executablePath == "mdcat"
        check slice.stripComponents == 1

  test "covers exactly the platforms upstream builds for":
    var keys: seq[string] = @[]
    for slice in interfaceDef().tarballProvisioning:
      keys.add(slice.os & "-" & slice.cpu)
    check keys.len == 3
    check "linux-x86_64" in keys
    check "linux-aarch64" in keys
    check "windows-x86_64" in keys

  test "has no Nix arm while the pinned nixpkgs carries another version":
    check interfaceDef().nixProvisioning.len == 0

suite "mdcat vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # 480: every crates.io package in the crate's Cargo.lock.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 480

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "mdcat"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the native crates are the ones the declared libraries serve":
    # Names come from the registry URL: a version with build metadata
    # (`curl-sys-0.4.91+curl-8.22.0`) does not split back into name and
    # version at a hyphen.
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(
      it.url.split('/')[^2])
    # Linked against the declared curl, OpenSSL and zlib.
    for native in ["curl-sys", "openssl-sys", "libz-sys"]:
      check native in names
    # A vendored OpenSSL or a second TLS stack would need a toolchain this
    # recipe does not declare.
    for absent in ["openssl-src", "ring", "aws-lc-sys", "cmake"]:
      check absent notin names
