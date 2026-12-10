## Contract tests for the `ox` source recipe: the pinned upstream commit, the
## toolchain it declares, and the vendored crate closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "ox source recipe":
  test "pins the commit of the 0.7.7 tag, as a git archive":
    let spec = registeredFetchSpec("oxSource")
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/curlpipe/ox.git"
    check spec.gitRevision == "6cb11e7dbb0817d3590e4db8098b4b42c366b278"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "37056153bdbb6983ea1b2e8f6f290994848c60743b43fdcf11df5ea69358039e"
    # A git archive has no top-level directory to strip.
    check spec.extractStrip == 0
    # The tree id is git-version independent; the archive hash is not.
    check OxTreeId.len == 40

    let versions = registeredVersions("oxSource")
    check versions.len == 1
    check versions[0].version == OxVersion
    check versions[0].sourceRevision == OxCommit

  test "publishes the ox command":
    let artifacts = registeredArtifacts("oxSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "ox"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the C compiler lua-src runs":
    let deps = registeredNativeBuildDeps("oxSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))
    # The vendor step's crate unpacking.
    check "tar" in deps
    check "gzip" in deps
    for absent in ["cmake", "perl", "clang", "lua"]:
      check not deps.anyIt(it.startsWith(absent))

suite "ox vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is upstream's lock":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == OxVendoredCrates

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "neither workspace member is in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "ox"
      check entry.name != "kaolinite"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates that compile C are the documented ones":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "lua-src" in names
    check "cc" in names
    check "mlua-sys" in names
