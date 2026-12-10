## The `fblog` from-source recipe.
##
## What a bump has to keep consistent: the crate URL and its digest, the
## single command, and the one C-compiling crate in the closure (`lua-src`,
## Lua 5.4 for fblog's filters), which is why the recipe declares a C
## compiler.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "fblog source recipe":
  test "fetches the fblog crate and publishes the fblog command":
    let spec = registeredFetchSpec("fblogSource")
    check spec.url ==
      "https://static.crates.io/crates/fblog/fblog-4.17.0.crate"
    check spec.hashHex == FblogCrateSha256
    check spec.extractStrip == 1

    let artifacts = registeredArtifacts("fblogSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "fblogSource"
    check artifacts[0].artifactName == "fblog"
    check artifacts[0].kind == dakExecutable

  test "realizes the same version the release binary fetches":
    check FblogVersion == "4.17.0"
    let versions = registeredVersions("fblogSource")
    check versions.len == 1
    check versions[0].version == FblogVersion
    check versions[0].sourceUrl == FblogCrateUrl

  test "declares the edition-2024 toolchain and the C compiler Lua needs":
    let deps = registeredAuthoredNativeBuildDeps("fblogSource")
    check "cargo >=1.85" in deps
    check "rustc >=1.85" in deps
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check "gcc >=11" in deps

  test "claims no other build tool and no run-time dependency":
    let deps = registeredAuthoredNativeBuildDeps("fblogSource")
    for absent in ["cmake", "make", "perl", "nasm", "clang", "pkg-config"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredRuntimeDeps("fblogSource").len == 0

suite "fblog vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 133

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check not entry.isGit
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure and no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.name != "fblog"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "Lua 5.4 is the vendored C library, through mlua":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    for crate in ["mlua", "mlua-sys", "lua-src", "cc"]:
      check crate in names
    for other in ["openssl-sys", "ring", "zstd-sys", "libz-sys"]:
      check other notin names
