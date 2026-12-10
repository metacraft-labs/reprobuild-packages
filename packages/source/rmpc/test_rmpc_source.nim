## The `rmpc` from-source recipe.
##
## Pins the crate and its digest, the Rust floor its `rust-version` sets,
## the version stamp that must not come from the enclosing checkout, and the
## vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/rmpc/repro as rmpcInterface

suite "rmpc source recipe":
  test "fetches the rmpc 0.12.0 crate at the crates.io digest":
    let spec = registeredFetchSpec("rmpcSource")
    check spec.url == "https://static.crates.io/crates/rmpc/rmpc-0.12.0.crate"
    check spec.hashHex == RmpcCrateSha256
    check spec.hashHex ==
      "e25129a412ad37771f9ff0bc9cba0616d3f0c559816edfda828e43f926fdfbb6"
    check spec.extractStrip == 1

  test "publishes the rmpc command":
    let artifacts = registeredArtifacts("rmpcSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "rmpc"
    check artifacts[0].kind == dakExecutable

  test "requires the Rust release the crate declares":
    # `rust-version = "1.97.1"`: the catalog's 1.94 release cannot build it.
    let deps = registeredNativeBuildDeps("rmpcSource")
    check "cargo >=1.97.1" in deps
    check "rustc >=1.97.1" in deps
    check deps.anyIt(it.startsWith("gcc"))
    for absent in ["pkg-config", "cmake", "nasm", "perl"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("rmpcSource").len == 0

  test "the version stamp is the upstream tag, never the enclosing checkout":
    check rmpcEnv() == @[("VERGEN_GIT_DESCRIBE", "v0.12.0")]

suite "rmpc vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the generated one":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 389

  test "every entry is a crates.io archive with a digest":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check not entry.isGit
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version
      check entry.name != "rmpc"

  test "no crate appears twice":
    var seen: seq[string] = @[]
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the companion crates and the stamp generator are vendored":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "rmpc-mpd" in names
    check "rmpc-shared" in names
    check "vergen-gitcl" in names
    # The one crate that compiles C, through `stacker`.
    check "psm" in names

suite "rmpc interface":
  test "the release archive is the version and the command this recipe builds":
    let hits = registeredPackages().filterIt(it.packageName == "rmpc")
    check hits.len == 1
    if hits.len == 1:
      let slices = hits[0].tarballProvisioning
      # Linux x86_64 only, the one platform pinned.
      check slices.len == 1
      if slices.len == 1:
        check slices[0].os == "linux"
        check slices[0].cpu == "x86_64"
        check slices[0].archiveType == "tar.gz"
        check slices[0].executablePath == "rmpc"
        check slices[0].detail.version == RmpcVersion
        check slices[0].sha256.len == 64
        check ("/v" & RmpcVersion & "/") in slices[0].url
    let artifacts = registeredArtifacts("rmpcSource")
    check artifacts.len == 1
    if artifacts.len == 1:
      check artifacts[0].artifactName == "rmpc"
