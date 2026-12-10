## The `kalker` from-source recipe.
##
## Pins the crate, the switch that links the catalog's GMP, MPFR and MPC
## instead of copies a crate's build script compiles, the environment that
## lets that build script find them, the vendored closure, and agreement
## with the `kalker` interface on the version and the command.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ../../interfaces/kalker/repro as kalkerInterface
import ../source_recipe_paths
import ./repro

proc cargoActions(): seq[BuildActionDef] =
  ## The cargo invocations the recipe's build registers.
  for action in registeredBuildActions():
    if action.call.packageName == "cargo":
      result.add(action)

proc argValue(call: PublicCliCall; name: string): string =
  for arg in call.arguments:
    if arg.name == name:
      return arg.encodedValue
  ""

proc envValue(action: BuildActionDef; key: string): string =
  for (k, v) in action.env:
    if k == key:
      return v
  ""

suite "kalker source recipe":
  test "fetches the kalker 2.2.3 crate by its crates.io digest":
    let versions = registeredVersions("kalkerSource")
    check versions.len == 1
    check versions[0].version == "2.2.3"
    check versions[0].sourceRevision == "v2.2.3"
    check versions[0].sourceUrl == KalkerCrateUrl
    check versions[0].sourceRepository == KalkerSourceRepository

    let spec = registeredFetchSpec("kalkerSource")
    check spec.kind == dfkTarball
    check spec.url == "https://static.crates.io/crates/kalker/kalker-2.2.3.crate"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "b61611a29ed9fe8f1889439d531d39bbb10d96b82756c89e77d4808fd541cd91"
    check spec.extractStrip == 1

  test "builds against the catalog's GMP, MPFR and MPC and runs on GMP and MPFR":
    check registeredAuthoredNativeBuildDeps("kalkerSource") ==
      @["cargo >=1.92", "rustc >=1.92", "gcc >=11"]
    check registeredBuildDeps("kalkerSource") == @["gmp", "mpfr", "mpc"]
    # The executable names libmpfr.so.6 (which loads libgmp.so.10); the
    # linker drops libmpc.so.3, which only the build script's probe uses.
    check registeredRuntimeDeps("kalkerSource") == @["gmp", "mpfr"]
    check @KalkerLibraryRecipes == @["gmp", "mpfr", "mpc"]

  test "turns on use-system-libs for both the compile and the install":
    resetBuildActionRegistry()
    buildKalkerSourcePackage()
    let actions = cargoActions()
    check actions.len == 2
    for action in actions:
      check action.call.argValue("features") == "use-system-libs"
      check action.call.argValue("noDefaultFeatures") in ["", "false"]

  test "points the build script's probes at the sibling install trees":
    resetBuildActionRegistry()
    buildKalkerSourcePackage()
    for action in cargoActions():
      let cpath = action.envValue("CPATH").split(':')
      let libraryPath = action.envValue("LIBRARY_PATH").split(':')
      let loaderPath = action.envValue("LD_LIBRARY_PATH").split(':')
      check cpath.len == 3
      check libraryPath.len == 3
      # The probes run what they link, so the loader sees what the linker
      # saw.
      check loaderPath == libraryPath
      for i, recipe in KalkerLibraryRecipes:
        check cpath[i] == sourcePackageInstallPath(recipe, "usr", "include")
        check libraryPath[i] == sourcePackageInstallPath(recipe, "usr", "lib")

  test "publishes the kalker command":
    let artifacts = registeredArtifacts("kalkerSource")
    check artifacts.mapIt(it.artifactName) == @["kalker"]
    check artifacts[0].kind == dakExecutable
    check artifacts[0].packageName == "kalkerSource"

suite "kalker interface and source recipe agree":
  proc kalkerInterfaceDef(): PackageDef =
    let hits = registeredPackages().filterIt(it.packageName == "kalker")
    doAssert hits.len == 1
    hits[0]

  test "the interface pins the Linux x86_64 release executable of the same version":
    let slices = kalkerInterfaceDef().tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.url ==
      "https://github.com/PaddiM8/kalker/releases/download/v2.2.3/kalker-linux"
    check slice.sha256 ==
      "5a8b6b9eb7f3f507675680846035bfb59f864e92f869f2db07467d3bf16c0bb3"
    check slice.archiveType == "raw"
    check slice.cpu == "x86_64"
    check slice.os == "linux"
    check slice.packageId == "kalker@" & KalkerVersion
    check slice.lockIdentity == "tarball:kalker@" & KalkerVersion &
      ":linux-x86_64:sha256:" & slice.sha256

  test "both realizations publish the same command":
    let slice = kalkerInterfaceDef().tarballProvisioning[0]
    check slice.executablePath == "kalker"
    check registeredArtifacts("kalkerSource")[0].artifactName ==
      slice.executablePath

suite "kalker vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    # 69: every package of the Cargo.lock the 2.2.3 crate ships, less the
    # crate itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 69

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure, and the library is":
    let plan = parseVendorManifest(readFile(manifestPath))
    check not plan.anyIt(it.name == "kalker")
    check plan.anyIt(it.name == "kalk" and it.version == "3.2.3")

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crate that compiles C is the one the feature redirects":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "gmp-mpfr-sys" in names
    for absent in ["openssl-sys", "ring", "cmake"]:
      check absent notin names
