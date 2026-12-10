## Contract test for the `oha` from-source recipe.

import std/[os, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

const Pkg = "ohaSource"

proc hasDep(deps: seq[string]; name: string): bool =
  for dep in deps:
    if dep == name or dep.startsWith(name & " "):
      return true

suite "oha source recipe":
  test "pins the crates.io release by crates.io's checksum":
    let spec = registeredFetchSpec(Pkg)
    check spec.url == "https://static.crates.io/crates/oha/oha-1.17.0.crate"
    check spec.hashHex ==
      "1834b53cbc3892b98ecbe97ac0cfe4ed3f9d22285341f846f86002d76fdc2aa8"
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts(Pkg)
    check artifacts.len == 1
    check artifacts[0].artifactName == "oha"
    check artifacts[0].kind == dakExecutable

  test "rustls by default, and each option adds only its own feature":
    check readConfigurable[bool](OhaHttp3ConfigKey) == false
    check readConfigurable[bool](OhaVsockConfigKey) == false
    check ohaRequestedFeatures() == @["rustls"]
    check ohaFeatures(http3 = true) == @["rustls", "http3"]
    check ohaFeatures(vsock = true) == @["rustls", "vsock"]
    for features in [ohaFeatures(), ohaFeatures(true, true)]:
      check "native-tls" notin features

  test "builds the vendored AWS-LC, never a host one":
    check ("AWS_LC_SYS_USE_SYSTEM", "0") in OhaBuildEnv

  test "declares the C toolchain the vendored C crates compile with":
    let deps = registeredNativeBuildDeps(Pkg)
    for name in ["cargo", "rustc", "gcc", "make", "sed", "grep", "awk",
                 "tar", "gzip"]:
      check deps.hasDep(name)
    # Every C library is vendored and compiled in: nothing to link against.
    check registeredBuildDeps(Pkg).len == 0
    check not deps.hasDep("openssl")

suite "oha vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # 467 registry crates in the `Cargo.lock` the 1.17.0 crate ships.
    check parseVendorManifest(readFile(manifestPath)).len == 467

  test "every entry is a full crates.io pin":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package is not in its own closure and nothing repeats":
    var seen: seq[string] = @[]
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.name != "oha"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the C crates the recipe accounts for are the ones locked":
    # Matched by the crates.io path, which names the crate exactly:
    # `tikv-jemalloc-sys` carries build metadata with dashes in its version
    # (`0.7.1+5.3.1-0-g81034ce...`), which the directory name cannot split.
    let plan = parseVendorManifest(readFile(manifestPath))
    for name in ["aws-lc-sys", "ring", "libsqlite3-sys", "tikv-jemalloc-sys"]:
      var found = 0
      for entry in plan:
        if entry.url.startsWith("https://static.crates.io/crates/" & name &
                                "/"):
          inc found
      check found == 1
