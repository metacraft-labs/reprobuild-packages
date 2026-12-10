## Contract test for the `gping` from-source recipe.

import std/[os, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

const Pkg = "gpingSource"

suite "gping source recipe":
  test "pins the crates.io release by crates.io's checksum":
    let spec = registeredFetchSpec(Pkg)
    check spec.url ==
      "https://static.crates.io/crates/gping/gping-1.21.0.crate"
    check spec.hashHex ==
      "3a071a9e80395b23b514e19dd87cbbc0d37d1a5468ab35ee789fed6f5853ca59"
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts(Pkg)
    check artifacts.len == 1
    check artifacts[0].artifactName == "gping"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain, a linker driver and the crate unpackers":
    let deps = registeredNativeBuildDeps(Pkg)
    for name in ["cargo", "rustc", "gcc", "tar", "gzip"]:
      var found = false
      for dep in deps:
        if dep == name or dep.startsWith(name & " "):
          found = true
      check found
    # No crate compiles C on Linux: nothing links a C library.
    check registeredBuildDeps(Pkg).len == 0

  test "restores upstream's release profile":
    check ("CARGO_PROFILE_RELEASE_LTO", "true") in GpingReleaseProfileEnv
    check ("CARGO_PROFILE_RELEASE_CODEGEN_UNITS", "1") in
      GpingReleaseProfileEnv

  test "declares no runtime dependency it cannot resolve":
    # iputils' `ping` is a run-time need the catalog cannot express yet: its
    # `iputils` is a source recipe without an interface.
    check registeredRuntimeDeps(Pkg).len == 0

suite "gping vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # 168 registry crates in the `Cargo.lock` the 1.21.0 crate ships.
    check parseVendorManifest(readFile(manifestPath)).len == 168

  test "every entry is a full crates.io pin":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package is not in its own closure and nothing repeats":
    var seen: seq[string] = @[]
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.name != "gping"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the closure compiles no TLS or C library":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.name notin ["ring", "openssl-sys", "aws-lc-sys", "libz-sys",
        "zstd-sys"]
