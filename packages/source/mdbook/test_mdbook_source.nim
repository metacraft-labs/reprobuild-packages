## The `mdbook` from-source recipe: the crate, its feature set as
## configuration values, and the vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "mdbook source recipe":
  test "fetches the mdbook crate and publishes the mdbook command":
    let spec = registeredFetchSpec("mdbookSource")
    check spec.url ==
      "https://static.crates.io/crates/mdbook/mdbook-0.5.4.crate"
    check spec.hashHex == MdbookCrateSha256
    check spec.extractStrip == 1

    let artifacts = registeredArtifacts("mdbookSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "mdbookSource"
    check artifacts[0].artifactName == "mdbook"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the linker, and nothing else":
    let native = registeredNativeBuildDeps("mdbookSource")
    check native.anyIt(it.startsWith("cargo"))
    check native.anyIt(it.startsWith("rustc"))
    check native.anyIt(it.startsWith("gcc"))
    # The list also carries the commands the generated fetch script runs
    # (`sh`, `curl`, `tar`, ...); what must not be in it is a competing
    # build driver or a C library's build tool.
    for absent in ["go", "cmake", "meson", "nasm", "perl", "pkg-config"]:
      check not native.anyIt(it.startsWith(absent & " ") or it == absent)
    check registeredBuildDeps("mdbookSource").len == 0

  test "the default features are upstream's defaults":
    check readConfigurable[bool](SearchConfigKey)
    check readConfigurable[bool](ServeConfigKey)
    check readConfigurable[bool](WatchConfigKey)
    check mdbookFeatures(true, true, true) == @["search", "serve", "watch"]

  test "each configuration value removes exactly its feature":
    check mdbookFeatures(false, true, true) == @["serve", "watch"]
    check mdbookFeatures(true, false, true) == @["search", "watch"]
    check mdbookFeatures(true, true, false) == @["search", "serve"]
    check mdbookFeatures(false, false, false).len == 0

suite "mdbook vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    # 256: every registry package of the crate's Cargo.lock.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 256

  test "every entry is a full crates.io pin, once":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version
      check entry.name != "mdbook"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the closure compiles no C":
    # The reason `gcc` is declared only as the linker.
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    for cBearing in ["cc", "cmake", "openssl-sys", "ring", "zstd-sys"]:
      check cBearing notin names
