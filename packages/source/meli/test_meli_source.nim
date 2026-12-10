## Interface and graph-shape tests for the meli source recipe, its vendored
## closure, and a version check of a present build output.

import std/[os, sequtils, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import repro_project_dsl/cargo_vendor

import ./repro

proc cargoActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "cargo":
      result.add(action)

proc argValue(action: BuildActionDef; name: string): string =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg.encodedValue
  ""

suite "meli source recipe":
  test "fetches the meli crate and publishes the meli command":
    let spec = registeredFetchSpec("meliSource")
    check spec.url == MeliCrateUrl
    check spec.url == "https://static.crates.io/crates/meli/meli-0.9.0.crate"
    check spec.hashHex == MeliCrateSha256
    check spec.hashAlg == dshaSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("meliSource")
    check versions.len == 1
    check versions[0].version == MeliVersion
    check versions[0].sourceRevision == "v0.9.0"
    check versions[0].sourceRepository == MeliSourceRepository

    let artifacts = registeredArtifacts("meliSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "meli"
    check artifacts[0].packageName == "meliSource"
    check artifacts[0].kind == dakExecutable

  test "links the catalog's OpenSSL and SQLite":
    check registeredAuthoredNativeBuildDeps("meliSource") ==
      @MeliNativeBuildDeps
    check registeredBuildDeps("meliSource") == @MeliBuildDeps
    check registeredRuntimeDeps("meliSource") == @MeliBuildDeps
    let env = meliBuildEnv("/o/usr", "/s/usr/lib")
    check ("OPENSSL_NO_VENDOR", "1") in env
    check ("OPENSSL_DIR", "/o/usr") in env
    check ("LIBSQLITE3_SYS_USE_PKG_CONFIG", "1") in env
    check ("SQLITE3_LIB_DIR", "/s/usr/lib") in env

  test "no feature asks for a library the recipe does not declare":
    let features = meliCargoFeatures()
    # `tls-static` and `sqlite3-static` alone would vendor OpenSSL and
    # SQLite; `static` turns both on.
    for vendored in ["static", "tls-static", "sqlite3-static"]:
      check vendored notin features
    # capnproto, libclang and mandoc are not in the catalog.
    for absent in ["sequoia", "cli-docs"]:
      check absent notin features

  test "the notmuch configurable defaults to on, as nixpkgs' withNotmuch":
    check MeliNotmuchConfigKey in registeredConfigKeys()
    check readConfigurable[bool](MeliNotmuchConfigKey)
    check "notmuch" in meliCargoFeatures()
    check "notmuch" notin meliCargoFeatures(notmuch = false)

  test "cargo builds without the default features, with the listed ones":
    resetBuildActionRegistry()
    buildMeliSourcePackage()
    let actions = cargoActions()
    check actions.len >= 2
    for action in actions:
      check action.argValue("features") == meliCargoFeatures().join(",")
      check action.argValue("noDefaultFeatures") in ["true", "1"]

  test "turning notmuch off drops the backend":
    setConfigurable[bool](MeliNotmuchConfigKey, false)
    try:
      resetBuildActionRegistry()
      buildMeliSourcePackage()
      for action in cargoActions():
        check action.argValue("features") ==
          meliCargoFeatures(notmuch = false).join(",")
    finally:
      resetConfigurable(MeliNotmuchConfigKey)

suite "meli vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock file's":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 443

  test "every entry is a full crates.io pin":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check not entry.isGit
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "melib comes from crates.io, and meli is not in its own closure":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "melib" in names
    check "meli" notin names

  test "no crate appears twice":
    var seen: seq[string] = @[]
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

suite "meli build output":
  test "a present build output reports the pinned version":
    let meli = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "meli"
    if not fileExists(meli):
      skip("no build output in this checkout; run `repro build " &
        "packages/source/meli` first")
    else:
      let version = uncontrolledExecCmdEx(quoteShell(meli) & " --version")
      check version.exitCode == 0
      check version.output.strip == "meli " & MeliVersion
