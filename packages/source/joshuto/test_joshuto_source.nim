## The `joshuto` from-source recipe and its vendored closure.
##
## Besides the pins, what is checked is the build environment that keeps
## the result independent of the build host: the bundled libgit2 and zlib
## instead of whatever `pkg-config` would find, and a fixed build time in
## `--version`. The source side is checked against the release-archive arm
## so the two realizations cannot drift apart.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor

import ../../interfaces/joshuto/repro as joshutoInterface
import ./repro

proc canonical(): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == "joshuto")
  doAssert hits.len == 1
  hits[0]

suite "joshuto source recipe":
  test "fetches the joshuto crate at the pinned registry checksum":
    let spec = registeredFetchSpec("joshutoSource")
    check spec.url ==
      "https://static.crates.io/crates/joshuto/joshuto-0.9.9.crate"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "4d8df7759cd3a52792284eb9e00a68064f4b5a8197162ba46da02c84025efffe"
    check spec.extractStrip == 1

  test "publishes the joshuto command":
    let artifacts = registeredArtifacts("joshutoSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "joshutoSource"
    check artifacts[0].artifactName == "joshuto"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the C compiler cc runs":
    let deps = registeredAuthoredNativeBuildDeps("joshutoSource")
    check "cargo >=1.82" in deps
    check "rustc >=1.82" in deps
    check deps.anyIt(it.startsWith("gcc"))
    check "ar" in deps
    for absent in ["pkg-config", "cmake", "perl", "nasm"]:
      check not deps.anyIt(it.startsWith(absent))
    # No system libgit2 or zlib: the bundled sources are built.
    check registeredBuildDeps("joshutoSource").len == 0
    check registeredRuntimeDeps("joshutoSource").len == 0

  test "the build does not depend on what pkg-config finds":
    check ("LIBGIT2_NO_PKG_CONFIG", "1") in JoshutoBuildEnv
    check ("LIBZ_SYS_STATIC", "1") in JoshutoBuildEnv

  test "the build time in --version is the release commit's":
    check ("SOURCE_DATE_EPOCH", JoshutoSourceDateEpoch) in JoshutoBuildEnv
    # 2025-05-20T15:43:38Z, the commit `v0.9.9` names.
    check JoshutoSourceDateEpoch == "1747755818"

suite "joshuto realizations agree":
  test "the release-archive arm publishes the same command":
    let pkg = canonical()
    check pkg.tarballProvisioning.len == 1
    check pkg.tarballProvisioning[0].executablePath == "joshuto"
    check pkg.tarballProvisioning[0].stripComponents == 1
    check pkg.tarballProvisioning[0].url.endsWith(
      "-x86_64-unknown-linux-musl.tar.gz")

  test "the source recipe realizes the version the arm pins":
    let pkg = canonical()
    check pkg.tarballProvisioning[0].packageId == "joshuto@" & JoshutoVersion
    let versions = registeredVersions("joshutoSource")
    check versions.len == 1
    check versions[0].version == JoshutoVersion

suite "joshuto vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # 351: every package of the crate's Cargo.lock except joshuto itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 351

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.sha256.allIt(it in HexDigits)
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "joshuto"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates that compile C are the ones documented":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.anyIt(it.directoryName == "libgit2-sys-0.16.2+1.7.2")
    check plan.anyIt(it.name == "libz-sys")
    check plan.anyIt(it.directoryName == "shadow-rs-0.26.1")
