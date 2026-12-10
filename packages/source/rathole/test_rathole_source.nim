## The `rathole` from-source recipe.
##
## It pins a main-branch commit rather than the v0.5.0 tag, and builds with
## the rustls features rather than upstream's native-tls defaults. The
## cases below pin both choices, so a change to either has to be made on
## purpose.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

proc cargoAction(subcommand: string): BuildActionDef =
  resetBuildActionRegistry()
  resetTargetExportRegistry()
  buildRatholeSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "cargo" and
        action.call.subcommand == subcommand:
      return action
  raise newException(ValueError, "no cargo " & subcommand & " action")

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg.encodedValue.split('\x1f')
  @[]

suite "rathole source recipe":
  test "pins the main-branch commit as a git archive":
    let spec = registeredFetchSpec("ratholeSource")
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/rathole-org/rathole.git"
    check spec.gitRevision == "a292f7ed5402f840415fc6a53827da2f34337856"
    check spec.hashHex ==
      "3e5ff98257c4f4aa1c11e07824af1a7e117489f1a748e4499d718ca932d84d4f"
    check spec.hashAlg == dshaSha256
    check spec.extractStrip == 0

    let versions = registeredVersions("ratholeSource")
    check versions.len == 1
    # The commit's Cargo.toml version, which `rathole --version` reports.
    check versions[0].version == RatholeVersion
    check versions[0].version == "0.5.0"
    check versions[0].sourceRevision == RatholeCommit

  test "publishes the single command":
    let artifacts = registeredArtifacts("ratholeSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "rathole"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the C compiler cc runs":
    let deps = registeredNativeBuildDeps("ratholeSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    # The vendor step's `tar -xzf` execs gzip.
    check deps.anyIt(it.startsWith("tar"))
    check deps.anyIt(it.startsWith("gzip"))
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))
    # rustls needs no TLS library from the catalog.
    check registeredBuildDeps("ratholeSource").len == 0
    for absent in ["openssl", "cmake", "nasm", "perl", "clang"]:
      check not deps.anyIt(it.startsWith(absent))

  test "builds the rustls twins of upstream's default features":
    check RatholeFeatures == @["server", "client", "rustls", "noise",
      "websocket-rustls", "hot-reload"]
    for feature in RatholeFeatures:
      check not feature.contains("native-tls")
    for subcommand in ["build", "install"]:
      let action = cargoAction(subcommand)
      check action.argValues("noDefaultFeatures") == @["true"]
      let features = action.argValues("features").join(",").split(',')
      for feature in RatholeFeatures:
        check feature in features
      check "native-tls" notin features

  test "fixes vergen's build time to the commit's":
    check ("SOURCE_DATE_EPOCH", RatholeSourceDateEpoch) in
      cargoAction("build").env
    check RatholeSourceDateEpoch == "1787499523"

suite "rathole vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the generated one":
    # Cargo.lock has 278 packages; rathole itself is not vendored.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 277

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.gitUrl.len == 0
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "rathole is not in its own closure, and no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.name != "rathole"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates the header names are the ones vendored":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "ring" in names
    check "vergen" in names
    check "libgit2-sys" in names
    # Listed for the native-tls defaults; the features above never build it.
    check "openssl-sys" in names
