## The `xplr` from-source recipe and its vendored closure.
##
## The crate name, the package name and the command are all `xplr`. What a
## bump could break silently is the closure (a manifest regenerated from
## the wrong lock) and the C half of the build: the vendored LuaJIT is the
## one crate that runs `make`, `ar` and `strip`, so those three stay
## declared for as long as it is in the closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor

import ../../interfaces/xplr/repro as xplrInterface
import ./repro

suite "xplr source recipe":
  test "fetches the xplr crate at the pinned registry checksum":
    let spec = registeredFetchSpec("xplrSource")
    check spec.url == "https://static.crates.io/crates/xplr/xplr-1.2.2.crate"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == XplrCrateSha256
    check spec.hashHex ==
      "c6ea57e23fb75ac982df9c660a088d2dd0ee12577d53960ac22cb1eb2ff3e0c4"
    check spec.extractStrip == 1

  test "publishes the xplr command":
    let artifacts = registeredArtifacts("xplrSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "xplrSource"
    check artifacts[0].artifactName == "xplr"
    check artifacts[0].kind == dakExecutable

  test "states the version it fetches":
    let versions = registeredVersions("xplrSource")
    check versions.len == 1
    check versions[0].version == XplrVersion
    check registeredPackages().anyIt(it.packageName == "xplr")

  test "declares the Rust toolchain and what the LuaJIT build runs":
    let deps = registeredAuthoredNativeBuildDeps("xplrSource")
    check "cargo >=1.91" in deps
    check "rustc >=1.91" in deps
    check deps.anyIt(it.startsWith("gcc"))
    for tool in ["make", "ar", "strip"]:
      check tool in deps
    for absent in ["cmake", "meson", "nasm", "perl", "go"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("xplrSource").len == 0
    check registeredRuntimeDeps("xplrSource").len == 0

suite "xplr vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # 430: every package of the crate's Cargo.lock except xplr itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 430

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
      check entry.name != "xplr"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates that compile C are the ones documented":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    for crate in ["luajit-src", "mlua-sys", "libmimalloc-sys", "psm",
                  "stacker"]:
      check crate in names
    check plan.anyIt(it.directoryName == "luajit-src-210.7.4+c6ffc14")
