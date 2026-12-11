## The `oha` from-source recipe and its interface.
##
## The recipe and `packages/interfaces/oha` are two realizations of one
## package, so they must publish the same command at the same version. The
## closure cases pin the vendored crates to the count in the lockfile.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/oha/repro as ohaInterface

proc theInterface(): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == "oha")
  doAssert hits.len == 1
  hits[0]

suite "oha source recipe":
  test "fetches the crates.io release with the index checksum":
    let spec = registeredFetchSpec("ohaSource")
    check spec.url ==
      "https://static.crates.io/crates/oha/oha-1.17.0.crate"
    check spec.hashHex == OhaCrateSha256
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("ohaSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "oha"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain, the link driver and the vendor tools":
    let deps = registeredNativeBuildDeps("ohaSource")
    for tool in ["cargo", "rustc", "gcc", "tar", "gzip"]:
      check deps.anyIt(it.startsWith(tool))
    check registeredBuildDeps("ohaSource").len == 0

  test "declares make and configure's tools for jemalloc, and no system TLS":
    let deps = registeredNativeBuildDeps("ohaSource")
    for tool in ["make", "sh", "awk", "cmp", "diff", "sed", "grep", "tr",
                 "cat", "rm", "mkdir", "mv", "uname", "binutils"]:
      check tool in deps
    for absent in ["cmake", "perl", "nasm", "openssl", "pkg-config"]:
      check not deps.anyIt(it.startsWith(absent))

  test "the options are registered and default to the upstream defaults":
    for key in [OhaHttp3ConfigKey, OhaVsockConfigKey, OhaLtoConfigKey]:
      check key in registeredConfigKeys()
      check readConfigurable[bool](key) == false
    check ohaRequestedFeatures().len == 0
    check ohaRequestedEnv() == @[("AWS_LC_SYS_USE_SYSTEM", "0")]

  test "each option maps to the upstream feature or the nixpkgs profile":
    check ohaCargoFeatures(http3 = true) == @["http3"]
    check ohaCargoFeatures(vsock = true) == @["vsock"]
    check ohaCargoFeatures(http3 = true, vsock = true) == @["http3", "vsock"]
    check ohaCargoEnv(lto = true) == @[
      ("AWS_LC_SYS_USE_SYSTEM", "0"),
      ("CARGO_PROFILE_RELEASE_LTO", "fat"),
      ("CARGO_PROFILE_RELEASE_CODEGEN_UNITS", "1")]

  test "the cargo build and install actions bundle AWS-LC":
    # aws-lc-sys looks for a system AWS-LC by itself; both cargo edges must
    # carry the opt-out, or a path-mode build could link the host's.
    var carrying = 0
    for action in registeredBuildActions():
      if ("AWS_LC_SYS_USE_SYSTEM", "0") in action.env:
        inc carrying
    check carrying >= 2

  test "overriding an option reaches the build":
    setConfigurable[bool](OhaHttp3ConfigKey, true)
    setConfigurable[bool](OhaLtoConfigKey, true)
    try:
      check ohaRequestedFeatures() == @["http3"]
      resetBuildActionRegistry()
      buildOhaSourcePackage()
      var withFeature, withLto = 0
      for action in registeredBuildActions():
        if action.call.arguments.anyIt(it.name == "features" and
            it.encodedValue == "http3"):
          inc withFeature
        if ("CARGO_PROFILE_RELEASE_LTO", "fat") in action.env:
          inc withLto
      check withFeature >= 2
      check withLto >= 2
    finally:
      resetConfigurable(OhaHttp3ConfigKey)
      resetConfigurable(OhaLtoConfigKey)
      resetBuildActionRegistry()
      buildOhaSourcePackage()
    check ohaRequestedFeatures().len == 0

suite "oha interface":
  test "has one Linux x86_64 release slice publishing the same command":
    let slices = theInterface().tarballProvisioning
    check slices.len == 1
    check slices[0].os == "linux"
    check slices[0].cpu == "x86_64"
    check slices[0].executablePath.extractFilename == "oha"
    check slices[0].sha256.len == 64
    check slices[0].lockIdentity.endsWith(
      ":linux-x86_64:sha256:" & slices[0].sha256)

  test "pins the release the source recipe builds":
    let slices = theInterface().tarballProvisioning
    check slices[0].url.contains("1.17.0")
    check slices[0].lockIdentity.startsWith("tarball:oha@1.17.0:")
    check OhaVersion == "1.17.0"

suite "oha vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's count":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 467

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure, and no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.name != "oha"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)
