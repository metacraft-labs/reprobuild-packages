## Interface tests for the greed source recipe and its vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor

import ./repro

suite "greedSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("greedSource")
    check spec.url == GreedSourceUrl
    check spec.url.endsWith("/greed/greed-5.2.tar.gz")
    check spec.hashHex == GreedSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("greedSource")
    check versions.len == 1
    check versions[0].version == GreedVersion
    check versions[0].sourceUrl == GreedSourceUrl
    check versions[0].sourceRepository == GreedSourceRepository

  test "needs a Rust toolchain and a C linker driver, and no curses":
    check registeredAuthoredNativeBuildDeps("greedSource") ==
      @GreedNativeBuildDeps
    check registeredBuildDeps("greedSource").len == 0
    check registeredRuntimeDeps("greedSource").len == 0
    for dep in registeredAuthoredNativeBuildDeps("greedSource"):
      check not dep.startsWith("ncurses")

  test "stamps the release and the shared score path as upstream's Makefile does":
    check GreedBuildEnv == [
      ("RELEASE", "5.2"),
      ("SCOREFILE", "/var/games/greed.hs"),
    ]

  test "publishes the game":
    let artifacts = registeredArtifacts("greedSource")
    check artifacts.mapIt(it.artifactName) == @["greed"]
    check artifacts[0].packageName == "greedSource"
    check artifacts[0].kind == dakExecutable

suite "greed vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the release lockfile's":
    # The 5.2 `Cargo.lock` pins 37 registry crates besides greed itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 37

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the closure holds crossterm and not the package itself":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.anyIt(it.name == "crossterm" and it.version == "0.29.0")
    check not plan.anyIt(it.name == "greed")

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)
