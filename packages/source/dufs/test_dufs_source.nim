## The `dufs` from-source recipe and its vendored closure.
##
## The recipe's own declarations (version, digest, features) are read back
## so a bump that edits one and not another fails here. The vendored
## closure is checked for shape and internal consistency: every line
## parses, every crate is a full crates.io pin, the package is not in its
## own closure and no crate appears twice. A wrong digest fails the first
## build, where each entry is checked as it is fetched.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/dufs/repro as dufsInterface

suite "dufs source recipe":
  test "pins the crates.io release by its published checksum":
    let spec = registeredFetchSpec("dufsSource")
    check spec.url ==
      "https://static.crates.io/crates/dufs/dufs-0.47.0.crate"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "9b018685b1843d30d6fa75be02062e3356d7821b1cd65ca0bc45a6c5f71c463b"
    # A `.crate` wraps its tree in one `<name>-<version>` directory.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("dufsSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "dufsSource"
    check artifacts[0].artifactName == "dufs"
    check artifacts[0].kind == dakExecutable

  test "declares cargo, rustc and the C compiler `ring` needs":
    let deps = registeredNativeBuildDeps("dufsSource")
    var sawCargo, sawRustc, sawCc = false
    for dep in deps:
      if dep.startsWith("cargo"): sawCargo = true
      if dep.startsWith("rustc"): sawRustc = true
      if dep.startsWith("gcc"): sawCc = true
      # The from-source-cargo convention declines a recipe that also names
      # a competing driver.
      check not dep.startsWith("go ")
      check not dep.startsWith("cmake")
    check sawCargo
    check sawRustc
    check sawCc

  test "links no OpenSSL: TLS is rustls":
    check "openssl" notin registeredBuildDeps("dufsSource")
    check "openssl" notin registeredRuntimeDeps("dufsSource")

  test "tls defaults on, upstream's default feature":
    check readConfigurable[bool](DufsTlsConfigKey)
    check dufsTlsRequested()
    setConfigurable[bool](DufsTlsConfigKey, false)
    try:
      check not dufsTlsRequested()
    finally:
      resetConfigurable(DufsTlsConfigKey)
    check dufsTlsRequested()

  test "realizes the version the release-archive interface pins":
    # Compared with the interface's registered archive arms, not with a
    # literal, so a bump of either side alone fails here.
    let iface = registeredPackages().filterIt(it.packageName == "dufs")
    check iface.len == 1
    check iface[0].tarballProvisioning.len > 0
    for slice in iface[0].tarballProvisioning:
      checkpoint(slice.url)
      check slice.packageId == "dufs@" & DufsVersion
      check registeredFetchSpec("dufsSource").url.endsWith(
        "/dufs-" & slice.packageId.split('@')[1] & ".crate")

suite "dufs recipe header":
  test "tells users of access rules about the unreleased fixes":
    let header = readFile(currentSourcePath.parentDir / "repro.nim")
    check "access-control fixes made after 0.47.0" in header
    check "`-a`" in header

suite "dufs vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "the closure is committed beside the recipe":
    check fileExists(manifestPath)

  test "every line parses, one per locked crates.io package":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 311

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.name != "dufs"

  test "no crate appears twice":
    var seen: seq[string] = @[]
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the closure carries no OpenSSL binding":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.name notin ["openssl", "openssl-sys", "native-tls"]
