## The `navi` from-source recipe.
##
## Pinned here: the crates.io source and its digest, the single command,
## that the run-time finder is not a build dependency, the closure, and
## the two configurables that map to upstream's opt-out features. The
## default build must be upstream's (no features), because that is what
## Nixpkgs and upstream's releases are.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "navi source recipe":
  test "pins the crates.io release":
    let spec = registeredFetchSpec("naviSource")
    check spec.url == NaviCrateUrl
    check spec.url == "https://static.crates.io/crates/navi/navi-2.24.0.crate"
    check spec.hashHex ==
      "f34c1bb044007957e74ab225c01efa9de45a73329968626efa0c48b5395a1da9"
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("naviSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "naviSource"
    check artifacts[0].artifactName == "navi"
    check artifacts[0].kind == dakExecutable

  test "declares cargo, rustc and the linker driver":
    let deps = registeredNativeBuildDeps("naviSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))

  test "the finder is not a dependency the build has to resolve":
    # fzf is run at run time only; the catalog's fzf has no Linux
    # realization, so declaring it would make navi unbuildable.
    check not registeredRuntimeDeps("naviSource").anyIt(
      it.startsWith("fzf"))

  test "the default build enables no feature":
    check readConfigurable[bool](NaviCommandExecutionKey)
    check readConfigurable[bool](NaviRepoManagementKey)
    check naviConfiguredFeatures().len == 0

  test "each configurable maps to its upstream opt-out feature":
    check naviFeatures(true, true).len == 0
    check naviFeatures(false, true) == @["disable-command-execution"]
    check naviFeatures(true, false) == @["disable-repo-management"]
    check naviFeatures(false, false) ==
      @["disable-command-execution", "disable-repo-management"]

suite "navi vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is upstream's lock":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 132

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "navi"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "no crate binds a C library":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    for absent in ["openssl-sys", "libgit2-sys", "libsqlite3-sys", "libz-sys"]:
      check absent notin names
