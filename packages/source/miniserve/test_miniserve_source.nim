## The `miniserve` from-source recipe and its vendored closure.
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
import ../../interfaces/miniserve/repro as miniserveInterface

suite "miniserve source recipe":
  test "pins the crates.io release by its published checksum":
    let spec = registeredFetchSpec("miniserveSource")
    check spec.url ==
      "https://static.crates.io/crates/miniserve/miniserve-0.35.0.crate"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "f1b4d21e72ebf1a464a623a73e3be821bd29a52e5a99a235401b67f19b20702e"
    # A `.crate` wraps its tree in one `<name>-<version>` directory.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("miniserveSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "miniserveSource"
    check artifacts[0].artifactName == "miniserve"
    check artifacts[0].kind == dakExecutable

  test "declares cargo, rustc and the C compiler `ring` needs":
    let deps = registeredNativeBuildDeps("miniserveSource")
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
    check "openssl" notin registeredBuildDeps("miniserveSource")
    check "openssl" notin registeredRuntimeDeps("miniserveSource")

  test "tls defaults on, upstream's default feature":
    check readConfigurable[bool](MiniserveTlsConfigKey)
    check miniserveTlsRequested()
    setConfigurable[bool](MiniserveTlsConfigKey, false)
    try:
      check not miniserveTlsRequested()
    finally:
      resetConfigurable(MiniserveTlsConfigKey)
    check miniserveTlsRequested()

  test "realizes the version the release-archive interface pins":
    # Compared with the interface's registered archive arms, not with a
    # literal, so a bump of either side alone fails here.
    let iface = registeredPackages().filterIt(it.packageName == "miniserve")
    check iface.len == 1
    check iface[0].tarballProvisioning.len > 0
    for slice in iface[0].tarballProvisioning:
      checkpoint(slice.url)
      check slice.packageId == "miniserve@" & MiniserveVersion
      check registeredFetchSpec("miniserveSource").url.endsWith(
        "/miniserve-" & slice.packageId.split('@')[1] & ".crate")

suite "miniserve recipe header":
  let header = readFile(currentSourcePath.parentDir / "repro.nim")

  test "says ZIP downloads ignore --no-symlinks in this release":
    # The exposure is `--no-symlinks` together with `--enable-zip`; without
    # `--no-symlinks` miniserve follows links everywhere by design.
    check "--no-symlinks" in header
    check "--enable-zip" in header
    check "TAR downloads honour the flag" in header

suite "miniserve vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "the closure is committed beside the recipe":
    check fileExists(manifestPath)

  test "every line parses, one per locked crates.io package":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 456

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.name != "miniserve"

  test "no crate appears twice":
    var seen: seq[string] = @[]
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the closure carries no OpenSSL binding":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.name notin ["openssl", "openssl-sys", "native-tls"]
