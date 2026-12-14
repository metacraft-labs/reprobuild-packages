import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

proc cargoArg(action: BuildActionDef; name: string): string =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg.encodedValue
  ""

suite "srgn source recipe":
  test "fetches the srgn crate and publishes the srgn command":
    let spec = registeredFetchSpec("srgnSource")
    check spec.url == "https://static.crates.io/crates/srgn/srgn-0.14.2.crate"
    check spec.url == SrgnCrateUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex == SrgnCrateSha256
    check spec.hashHex.len == 64
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let artifacts = registeredArtifacts("srgnSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "srgn"
    check artifacts[0].kind == dakExecutable

  test "versions block records the release tag":
    let vs = registeredVersions("srgnSource")
    check vs.len == 1
    check vs[0].version == SrgnVersion
    check vs[0].sourceRevision == "srgn-v0.14.2"
    check vs[0].sourceRepository == "https://github.com/alexpovel/srgn.git"

  test "the Rust toolchain floor is the crate's rust-version":
    let deps = registeredNativeBuildDeps("srgnSource")
    check "cargo >=1.85" in deps
    check "rustc >=1.85" in deps

  test "declares the C compiler only where cc would use it":
    let deps = registeredNativeBuildDeps("srgnSource")
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check "gcc >=11" in deps
    for absent in ["clang", "cmake", "perl", "nasm", "g++"]:
      check not deps.anyIt(it.startsWith(absent))

  test "links no system library":
    check registeredBuildDeps("srgnSource").len == 0
    check registeredRuntimeDeps("srgnSource").len == 0

  test "the build is an offline, locked release cargo build of the crate":
    resetBuildActionRegistry()
    buildSrgnSourcePackage()
    var build, install = 0
    for action in registeredBuildActions():
      if action.id.startsWith("cargo-build-"):
        inc build
        check action.cargoArg("locked") == "true"
        check action.cargoArg("offline") == "true"
        check action.cargoArg("release") == "true"
        check action.cargoArg("manifestPath") == "src/Cargo.toml"
        # Default features, as in Nixpkgs.
        check action.cargoArg("features") == ""
        check action.cargoArg("noDefaultFeatures") in ["", "false"]
      elif action.id.startsWith("cargo-install-"):
        inc install
        check action.cargoArg("locked") == "true"
        check action.cargoArg("offline") == "true"
        check action.cargoArg("path") == "src"
    check build == 1
    check install == 1

suite "srgn vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every registry crate of the release lockfile is pinned":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 194

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate itself is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "srgn"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the grammars that need a C compiler are in the closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    check "cc" in names
    check "tree-sitter" in names
    check "tree-sitter-rust" in names
