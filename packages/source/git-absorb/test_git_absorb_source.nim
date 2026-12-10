## Contract test for the git-absorb source recipe and the shape of its
## vendored crate closure. It does not build git-absorb; every vendored
## crate is checked against its digest when a build fetches it.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "git-absorb source recipe":
  test "pins the crates.io release and its published checksum":
    let spec = registeredFetchSpec("gitAbsorbSource")
    check spec.packageName == "gitAbsorbSource"
    check spec.url ==
      "https://static.crates.io/crates/git-absorb/git-absorb-0.9.0.crate"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "79240767bdb4a478471988f1deb64d2202c94fa627928891a652af44246d0f85"
    check spec.extractStrip == 1
    check spec.url == GitAbsorbCrateUrl
    check spec.hashHex == GitAbsorbCrateSha256

  test "publishes the git-absorb command":
    let artifacts = registeredArtifacts("gitAbsorbSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "gitAbsorbSource"
    check artifacts[0].artifactName == "git-absorb"
    check artifacts[0].kind == dakExecutable

  test "declares the cargo convention, the C compiler and zlib":
    let native = registeredNativeBuildDeps("gitAbsorbSource")
    check native.anyIt(it.startsWith("cargo"))
    check native.anyIt(it.startsWith("rustc"))
    check native.anyIt(it.startsWith("gcc"))
    check "pkg-config" in native
    check "zlib >=1.2" in registeredBuildDeps("gitAbsorbSource")
    let runtime = registeredRuntimeDeps("gitAbsorbSource")
    check "zlib >=1.2" in runtime
    check "git" in runtime

suite "git-absorb vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "the closure is committed beside the recipe and parses":
    check fileExists(manifestPath)
    check parseVendorManifest(readFile(manifestPath)).len ==
      GitAbsorbVendoredCrates

  test "every entry is a full crates.io pin":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package is not in its own closure, and no crate repeats":
    var seen: seq[string] = @[]
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.name != "git-absorb"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "libgit2 comes from the vendored libgit2-sys, without OpenSSL":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "libgit2-sys" in names
    check "openssl-sys" notin names
    check "libssh2-sys" notin names
