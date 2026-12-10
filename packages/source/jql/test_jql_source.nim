## The `jql` from-source recipe and the identity it realizes.
##
## The recipe pins the crates.io release, the closure of the lockfile
## shipped in it and upstream's release profile; the identity pins
## upstream's Linux x86_64 archive of the same release. These cases hold the
## two to one version and the closure to the lockfile it was generated
## from. They say nothing about whether a digest is RIGHT: each module's
## header records how its digests were checked against the downloaded
## bytes.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/jql/repro as jqlInterface

proc packageNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

proc cargoAction(subcommand: string): BuildActionDef =
  for action in registeredBuildActions():
    if action.call.packageName == "cargo" and
        action.call.subcommand == subcommand:
      return action
  raise newException(ValueError, "no cargo " & subcommand & " action")

proc argValue(action: BuildActionDef; name: string): string =
  ## The encoded value of the named argument, empty when it is absent.
  for arg in action.call.arguments:
    if arg.name == name:
      return arg.encodedValue
  ""

suite "jql source recipe":
  test "pins the crates.io release of the jql-v9.0.6 tag":
    let spec = registeredFetchSpec("jqlSource")
    check spec.url == "https://static.crates.io/crates/jql/jql-9.0.6.crate"
    check spec.url == JqlCrateUrl
    check spec.hashHex == JqlCrateSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("jqlSource")
    check versions.len == 1
    check versions[0].version == JqlVersion
    check versions[0].sourceRevision == "jql-v9.0.6"
    check versions[0].sourceUrl == JqlCrateUrl
    check versions[0].sourceRepository == JqlSourceRepository

  test "declares the Rust toolchain and the C compiler, nothing else":
    check registeredAuthoredNativeBuildDeps("jqlSource") == @JqlNativeBuildDeps
    check registeredBuildDeps("jqlSource").len == 0
    check registeredRuntimeDeps("jqlSource").len == 0

  test "publishes the one command":
    let artifacts = registeredArtifacts("jqlSource")
    check artifacts.mapIt(it.artifactName) == @["jql"]
    check artifacts[0].kind == dakExecutable

  test "builds and installs with upstream's release profile, offline":
    resetBuildActionRegistry()
    buildJqlSourcePackage()
    for subcommand in ["build", "install"]:
      checkpoint("cargo " & subcommand)
      let action = cargoAction(subcommand)
      for binding in JqlReleaseProfileEnv:
        check binding in action.env
      check action.argValue("features") == ""
      check action.argValue("noDefaultFeatures") notin ["true", "1"]
      check action.argValue("locked") in ["true", "1"]
      check action.argValue("offline") in ["true", "1"]
    check ("CARGO_PROFILE_RELEASE_LTO", "true") in JqlReleaseProfileEnv
    check ("CARGO_PROFILE_RELEASE_CODEGEN_UNITS", "1") in JqlReleaseProfileEnv
    check ("CARGO_PROFILE_RELEASE_PANIC", "abort") in JqlReleaseProfileEnv

suite "jql vendored closure":
  let plan = parseVendorManifest(
    readFile(currentSourcePath.parentDir / "cargo-vendor.manifest"))

  test "the count is the shipped lockfile's":
    # 70 registry packages in the `Cargo.lock` of jql-9.0.6.crate. A
    # manifest that grew or shrank without the version moving would mean
    # the pin and the closure had come apart.
    check plan.len == 70

  test "every entry is a full crates.io pin":
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    for entry in plan:
      check entry.name != "jql"

  test "the libraries come from the registry at the same version":
    for lib in ["jql-runner", "jql-parser"]:
      let hits = plan.filterIt(it.name == lib)
      check hits.len == 1
      if hits.len == 1:
        check hits[0].version == JqlVersion

  test "no crate appears twice":
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates that compile non-Rust code are the documented ones":
    let names = plan.mapIt(it.name)
    for documented in ["cc", "libmimalloc-sys", "psm"]:
      check documented in names
    for sys in ["openssl-sys", "ring", "aws-lc-sys", "libz-sys", "zstd-sys",
                "bzip2-sys", "lzma-sys", "tikv-jemalloc-sys", "onig_sys",
                "pcre2-sys", "libgit2-sys", "cmake", "pkg-config", "bindgen"]:
      check sys notin names

suite "jql identity":
  test "pins upstream's Linux x86_64 archive of the same release":
    let pkg = packageNamed("jql")
    check pkg.tarballProvisioning.len == 1
    let slice = pkg.tarballProvisioning[0]
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.url ==
      "https://github.com/yamafaktory/jql/releases/download/jql-v" &
      JqlVersion & "/jql-v" & JqlVersion & "-x86_64-unknown-linux-musl.tar.gz"
    check slice.archiveType == "tar.gz"
    check slice.executablePath == "jql"
    check slice.stripComponents == 0
    check slice.packageId == "jql@" & JqlVersion
    check slice.sha256.len == 64
    check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
    check slice.lockIdentity == "tarball:jql@" & JqlVersion &
      ":linux-x86_64:sha256:" & slice.sha256
