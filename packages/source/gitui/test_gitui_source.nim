## Contract test for the gitui source recipe and the shape of its vendored
## crate closure. It does not build gitui; every vendored crate is checked
## against its digest when a build fetches it.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import repro_dsl_stdlib/adapters/cross_zig
import repro_dsl_stdlib/adapters/native_cross_target
import ./repro

suite "gitui source recipe":
  test "pins the crates.io release and its published checksum":
    let spec = registeredFetchSpec("gituiSource")
    check spec.packageName == "gituiSource"
    check spec.url == "https://static.crates.io/crates/gitui/gitui-0.28.1.crate"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "d954a5965af855ddf318556fd654c9a5a0f7901f21edc52ede4698aa6765e7b9"
    check spec.extractStrip == 1
    check spec.url == GituiCrateUrl
    check spec.hashHex == GituiCrateSha256

  test "publishes the gitui command":
    let artifacts = registeredArtifacts("gituiSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "gituiSource"
    check artifacts[0].artifactName == "gitui"
    check artifacts[0].kind == dakExecutable

  test "declares the cargo convention, the C compiler, OpenSSL and zlib":
    let native = registeredNativeBuildDeps("gituiSource")
    check native.anyIt(it.startsWith("cargo"))
    check native.anyIt(it.startsWith("rustc"))
    check native.anyIt(it.startsWith("gcc"))
    check "pkg-config" in native
    let build = registeredBuildDeps("gituiSource")
    check "openssl >=3.0" in build
    check "zlib >=1.2" in build
    check "git" in registeredRuntimeDeps("gituiSource")

  test "links the catalog's OpenSSL, not the bundled one":
    let native = gituiEnv(nativeCrossTarget(), "/p/usr")
    check ("OPENSSL_NO_VENDOR", "1") in native
    check ("OPENSSL_DIR", "/p/usr") in native
    let cross = gituiEnv(crossZigTarget("x86_64-unknown-linux-musl"), "/p/usr")
    check ("OPENSSL_NO_VENDOR", "1") in cross
    check ("X86_64_UNKNOWN_LINUX_MUSL_OPENSSL_DIR", "/p/usr") in cross
    check ("X86_64_UNKNOWN_LINUX_MUSL_OPENSSL_STATIC", "1") in cross

  test "the version stamp comes from the release, not git or the clock":
    let env = gituiEnv(nativeCrossTarget(), "/p/usr")
    check ("GITUI_RELEASE", "1") in env
    check ("BUILD_GIT_COMMIT_ID", GituiReleaseCommit) in env
    check ("SOURCE_DATE_EPOCH", GituiReleaseEpoch) in env
    # build.rs slices the first seven characters of the commit id.
    check GituiReleaseCommit.len == 40

suite "gitui vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "the closure is committed beside the recipe and parses":
    check fileExists(manifestPath)
    check parseVendorManifest(readFile(manifestPath)).len ==
      GituiVendoredCrates

  test "every entry is a full crates.io pin":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package is not in its own closure, and no crate repeats":
    var seen: seq[string] = @[]
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.name != "gitui"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the bundled C libraries the recipe header names are in the closure":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    for crate in ["libgit2-sys", "libssh2-sys", "openssl-sys", "libz-sys"]:
      check crate in names
