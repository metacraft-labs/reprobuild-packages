## The `wstunnel` from-source recipe.
##
## The workspace builds two packages and this recipe installs one, from a
## commit one past the release tag. The cases below pin the package, the
## commit and the switch that keeps AWS-LC from coming off the build host.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

proc cargoAction(subcommand: string): BuildActionDef =
  resetBuildActionRegistry()
  resetTargetExportRegistry()
  buildWstunnelSourcePackage()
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

suite "wstunnel source recipe":
  test "pins the lockfile fix after the v11.1.0 tag as a git archive":
    let spec = registeredFetchSpec("wstunnelSource")
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/erebe/wstunnel.git"
    check spec.gitRevision == "adc9e7dd99a67a817034240626d2ffdbb160397a"
    check spec.hashHex ==
      "8fa274093d92e5d2cc516aabeb971be4222eabb2f23262e0dc9b795a3a3b33ac"
    check spec.hashAlg == dshaSha256
    check spec.extractStrip == 0

    let versions = registeredVersions("wstunnelSource")
    check versions.len == 1
    check versions[0].version == WstunnelVersion
    check versions[0].sourceRevision == WstunnelCommit

  test "realizes the same version the binary package fetches":
    check WstunnelVersion == "11.1.0"

  test "publishes the single command":
    let artifacts = registeredArtifacts("wstunnelSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "wstunnel"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the C compiler cc runs":
    let deps = registeredNativeBuildDeps("wstunnelSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    # The vendor step's `tar -xzf` execs gzip.
    check deps.anyIt(it.startsWith("tar"))
    check deps.anyIt(it.startsWith("gzip"))
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))
    check registeredBuildDeps("wstunnelSource").len == 0
    # aws-lc-sys builds through `cc` with pre-generated bindings.
    for absent in ["openssl", "cmake", "nasm", "clang", "go"]:
      check not deps.anyIt(it.startsWith(absent))

  test "builds and installs only the CLI package, with default features":
    check WstunnelCargoPackage == "wstunnel-cli"
    let build = cargoAction("build")
    check build.argValues("package") == @["wstunnel-cli"]
    check build.argValues("noDefaultFeatures") != @["true"]
    check build.argValues("features").join("").len == 0
    let install = cargoAction("install")
    check install.argValues("path").join("").endsWith("wstunnel-cli")

  test "AWS-LC is always the vendored one":
    check ("AWS_LC_SYS_USE_SYSTEM", "0") in WstunnelEnv
    for subcommand in ["build", "install"]:
      check ("AWS_LC_SYS_USE_SYSTEM", "0") in cargoAction(subcommand).env

suite "wstunnel vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the generated one":
    # Cargo.lock has 474 packages; the two workspace members are not
    # vendored.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 472

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.gitUrl.len == 0
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "no workspace member is vendored, and no crate twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.name notin ["wstunnel", "wstunnel-cli"]
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates the header names are the ones vendored":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.anyIt(it.name == "aws-lc-sys" and it.version == "0.46.0")
    check plan.anyIt(it.name == "uuid" and it.version == "1.28.0")
