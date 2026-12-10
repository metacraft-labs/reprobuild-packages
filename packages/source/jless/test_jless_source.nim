## The `jless` from-source recipe: what it fetches, what it declares and
## the closure it vendors. These check the recipe's contract, not that a
## build of it succeeds.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "jless source recipe":
  test "pins the crates.io release by the checksum crates.io publishes":
    let spec = registeredFetchSpec("jlessSource")
    check spec.url == JlessCrateUrl
    check spec.url.endsWith("/crates/jless/jless-0.9.0.crate")
    check spec.hashHex == JlessCrateSha256
    check spec.extractStrip == 1
    check JlessVersion == "0.9.0"

  test "publishes the single command":
    let artifacts = registeredArtifacts("jlessSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "jless"
    check artifacts[0].kind == dakExecutable

  test "declares the toolchain, the C driver and the generator's python3":
    let deps = registeredNativeBuildDeps("jlessSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))
    check deps.anyIt(it.startsWith("python3"))
    for absent in ["nasm", "perl", "cmake", "clang"]:
      check not deps.anyIt(it.startsWith(absent))

  test "links the catalog's libxcb and names what libxcb links":
    let deps = registeredBuildDeps("jlessSource")
    for lib in ["libxcb", "libxau", "libxdmcp"]:
      check lib in deps
    check "libxcb" in registeredRuntimeDeps("jlessSource")

  test "points -lxcb at the libxcb prefix and resolves its own needs":
    let flags = jlessRustflags("/p/xcb", "/p/xau", "/p/xdmcp")
    check flags.contains("-L native=/p/xcb/lib")
    check flags.contains("-Wl,-rpath-link,/p/xau/lib")
    check flags.contains("-Wl,-rpath-link,/p/xdmcp/lib")
    check flags.contains("-Wl,-rpath,/usr/lib")

suite "jless vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the pinned lockfile's":
    # 81 is the number of crates.io entries in upstream's Cargo.lock.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 81

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package itself is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name notin ["jless"]

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the clipboard chain that needs libxcb is the one documented":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    for crate in ["clipboard", "x11-clipboard", "xcb", "libc-stdhandle"]:
      check crate in names
