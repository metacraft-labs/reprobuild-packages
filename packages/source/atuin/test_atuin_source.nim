## The `atuin` from-source recipe.
##
## Pinned here: the crates.io source and its digest, the Rust version the
## crates demand, the default feature set (Nixpkgs'), the OpenSSL route,
## and two findings about the closure: the daemon's protobuf code needs no
## `protoc` (it is compiled by `protox`), and nothing comes from git.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

proc cargoAction(prefix: string): BuildActionDef =
  ## The `prefix`* edge the recipe's build block registers.
  resetBuildActionRegistry()
  buildAtuinSourcePackage()
  for action in registeredBuildActions():
    if action.id.startsWith(prefix):
      return action
  raise newException(ValueError, "no action " & prefix & "*")

proc argValue(action: BuildActionDef; name: string): string =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg.encodedValue
  ""

suite "atuin source recipe":
  test "pins the crates.io release":
    let spec = registeredFetchSpec("atuinSource")
    check spec.url == AtuinCrateUrl
    check spec.url ==
      "https://static.crates.io/crates/atuin/atuin-18.27.0.crate"
    check spec.hashHex ==
      "47cf84b918a59c0564b15acd7ef047ff4527df89b00149e2cd13be40f360fe8d"
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("atuinSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "atuinSource"
    check artifacts[0].artifactName == "atuin"
    check artifacts[0].kind == dakExecutable

  test "asks for the Rust the crates declare":
    # Every atuin-* 18.27.0 crate declares rust-version 1.95.0; a 1.94
    # toolchain refuses the build.
    let deps = registeredNativeBuildDeps("atuinSource")
    check "cargo >=1.95" in deps
    check "rustc >=1.95" in deps
    check deps.anyIt(it.startsWith("gcc"))

  test "needs no protoc":
    # atuin-daemon compiles its .proto files with protox.
    let deps = registeredNativeBuildDeps("atuinSource") &
      registeredBuildDeps("atuinSource")
    for absent in ["protobuf", "protoc", "cmake", "clang"]:
      check not deps.anyIt(it.startsWith(absent))

  test "links the catalog's OpenSSL, statically":
    check registeredBuildDeps("atuinSource").anyIt(it.startsWith("openssl"))
    let env = atuinEnv("/prefix")
    check ("OPENSSL_DIR", "/prefix") in env
    check ("OPENSSL_STATIC", "1") in env
    check ("OPENSSL_NO_VENDOR", "1") in env

  test "the build and install edges use the features and environment":
    # The helpers above are only what the build block passes: without
    # `noDefaultFeatures` cargo adds check-update, octavo and wrapped-gfx,
    # and without the environment openssl-sys looks for a system OpenSSL
    # and the version stamp reads the enclosing checkout.
    for prefix in ["cargo-build-", "cargo-install-"]:
      let action = cargoAction(prefix)
      check action.argValue("noDefaultFeatures") == "true"
      check action.argValue("features") == "client,sync,daemon,ai,pty-proxy"
      check ("OPENSSL_NO_VENDOR", "1") in action.env
      check ("OPENSSL_STATIC", "1") in action.env
      check ("GIT_DIR", AtuinNoGitDir) in action.env
      check action.env.anyIt(it[0] == "OPENSSL_DIR" and
        it[1].endsWith("packages/source/openssl/.repro/output/install/usr"))

  test "the version stamp does not read an enclosing git checkout":
    check ("GIT_DIR", AtuinNoGitDir) in atuinEnv("/prefix")
    check not dirExists(AtuinNoGitDir)

  test "the default features are Nixpkgs' set":
    check atuinConfiguredFeatures() ==
      @["client", "sync", "daemon", "ai", "pty-proxy"]

  test "every configurable is declared and maps to an upstream feature":
    let crateFeatures = ["client", "sync", "daemon", "ai", "pty-proxy",
      "check-update", "octavo", "wrapped-gfx"]
    for (key, feature) in AtuinFeatureKeys:
      check key.startsWith("package.atuinSource.")
      check feature in crateFeatures
      discard readConfigurable[bool](key)

  test "an override reaches the feature list":
    setConfigurable("package.atuinSource.checkUpdate", true)
    setConfigurable("package.atuinSource.ai", false)
    check atuinConfiguredFeatures() ==
      @["client", "sync", "daemon", "pty-proxy", "check-update"]
    setConfigurable("package.atuinSource.checkUpdate", false)
    setConfigurable("package.atuinSource.ai", true)
    check atuinConfiguredFeatures() ==
      @["client", "sync", "daemon", "ai", "pty-proxy"]

suite "atuin vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is upstream's lock":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 873

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "atuin"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the daemon's protobuf compiler is protox, and OpenSSL is linked":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    check "atuin-daemon" in names
    check "protox" in names
    check "openssl-sys" in names
    check "libsqlite3-sys" in names
