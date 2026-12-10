## The git-cliff from-source recipe: the pinned crate, its vendored closure,
## the C toolchain its `-sys` crates need, and the two feature options.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "git-cliff source recipe":
  test "pins the crates.io release":
    let spec = registeredFetchSpec("gitCliffSource")
    check spec.url ==
      "https://static.crates.io/crates/git-cliff/git-cliff-2.14.2.crate"
    check spec.url == GitCliffCrateUrl
    check spec.hashHex == GitCliffCrateSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "records the release it realizes":
    let versions = registeredVersions("gitCliffSource")
    check versions.len == 1
    check versions[0].version == GitCliffVersion
    check versions[0].sourceRevision == "v" & GitCliffVersion
    check versions[0].sourceUrl == GitCliffCrateUrl

  test "declares the Rust toolchain and the C compiler the -sys crates use":
    check registeredAuthoredNativeBuildDeps("gitCliffSource") ==
      @GitCliffNativeBuildDeps
    check registeredRuntimeDeps("gitCliffSource").len == 0

  test "publishes the git-cliff command":
    let artifacts = registeredArtifacts("gitCliffSource")
    check artifacts.mapIt(it.artifactName) == @["git-cliff"]
    check artifacts[0].kind == dakExecutable

  test "both options are registered and default to upstream's features":
    check GitCliffIntegrationsConfigKey in registeredConfigKeys()
    check GitCliffUpdateInformerConfigKey in registeredConfigKeys()
    check gitCliffIntegrationsRequested()
    check gitCliffUpdateInformerRequested()
    check gitCliffCargoFeatures() == @["update-informer", "integrations"]

  test "each option removes exactly its feature":
    check gitCliffCargoFeatures(integrations = false) == @["update-informer"]
    check gitCliffCargoFeatures(updateInformer = false) == @["integrations"]
    check gitCliffCargoFeatures(false, false).len == 0

suite "git-cliff vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the pinned one":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == GitCliffCrateCount

  test "every entry is a full crates.io pin, once":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "holds the core library at the command's version, not the command":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.allIt(it.name != "git-cliff")
    let core = plan.filterIt(it.name == "git-cliff-core")
    check core.len == 1
    check core[0].version == GitCliffVersion

  test "builds libgit2 from the copy its -sys crate bundles":
    # The reason `gcc` is declared: no system libgit2 is linked.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.anyIt(it.name == "libgit2-sys")
    check plan.allIt(it.name != "openssl-sys")
