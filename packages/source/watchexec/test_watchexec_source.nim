## The `watchexec` from-source recipe: the pinned crate, the command, the
## declared toolchain, the `pid1` option and the vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "watchexec source recipe":
  test "pins the crates.io crate":
    let spec = registeredFetchSpec("watchexecSource")
    check spec.url ==
      "https://static.crates.io/crates/watchexec-cli/watchexec-cli-2.9.0.crate"
    check spec.hashHex == WatchexecCrateSha256
    check spec.extractStrip == 1

  test "publishes the watchexec command":
    let artifacts = registeredArtifacts("watchexecSource")
    check artifacts.mapIt(it.artifactName) == @["watchexec"]
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain the lock needs":
    let deps = registeredNativeBuildDeps("watchexecSource")
    check "cargo >=1.95" in deps
    check "rustc >=1.95" in deps
    check deps.anyIt(it.startsWith("gcc"))
    for absent in ["openssl", "cmake", "make", "dbus"]:
      check not deps.anyIt(it.startsWith(absent))

suite "watchexec options":
  test "pid1 is registered and on by default, as upstream":
    check WatchexecPid1ConfigKey in registeredConfigKeys()
    check readConfigurable[bool](WatchexecPid1ConfigKey) == true
    check watchexecFeaturesRequested() == @["pid1"]

  test "turning pid1 off builds no optional feature":
    check watchexecCargoFeatures(pid1 = false) == newSeq[string]()
    setConfigurable[bool](WatchexecPid1ConfigKey, false)
    try:
      check watchexecFeaturesRequested() == newSeq[string]()
    finally:
      resetConfigurable(WatchexecPid1ConfigKey)

suite "watchexec vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # 441 lock entries less watchexec-cli itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 440

  test "every entry is a full crates.io pin":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName.startsWith(entry.name & "-")
      check entry.name != "watchexec-cli"

  test "no crate appears twice":
    var seen: seq[string] = @[]
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the library crates come from crates.io, not the workspace":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "watchexec" in names
    check "blake3" in names
    check "openssl-sys" notin names
