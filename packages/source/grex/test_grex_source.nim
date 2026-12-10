## The `grex` from-source recipe and the identity it realizes.
##
## The recipe pins the crates.io release and the closure of the lockfile
## shipped in it; the identity pins upstream's Linux x86_64 archive of the
## same release. These cases hold the two to one version and the closure to
## the lockfile it was generated from. They say nothing about whether a
## digest is RIGHT: each module's header records how its digests were
## checked against the downloaded bytes.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/grex/repro as grexInterface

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

suite "grex source recipe":
  test "pins the crates.io release of the v1.4.6 tag":
    let spec = registeredFetchSpec("grexSource")
    check spec.url == "https://static.crates.io/crates/grex/grex-1.4.6.crate"
    check spec.url == GrexCrateUrl
    check spec.hashHex == GrexCrateSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("grexSource")
    check versions.len == 1
    check versions[0].version == GrexVersion
    check versions[0].sourceRevision == "v1.4.6"
    check versions[0].sourceUrl == GrexCrateUrl
    check versions[0].sourceRepository == GrexSourceRepository

  test "declares the Rust toolchain and its linker driver, nothing else":
    check registeredAuthoredNativeBuildDeps("grexSource") ==
      @GrexNativeBuildDeps
    check registeredBuildDeps("grexSource").len == 0
    check registeredRuntimeDeps("grexSource").len == 0

  test "publishes the one command":
    let artifacts = registeredArtifacts("grexSource")
    check artifacts.mapIt(it.artifactName) == @["grex"]
    check artifacts[0].kind == dakExecutable

  test "builds and installs the crate's default features, offline":
    resetBuildActionRegistry()
    buildGrexSourcePackage()
    for subcommand in ["build", "install"]:
      checkpoint("cargo " & subcommand)
      let action = cargoAction(subcommand)
      check action.argValue("features") == ""
      check action.argValue("noDefaultFeatures") notin ["true", "1"]
      check action.argValue("locked") in ["true", "1"]
      check action.argValue("offline") in ["true", "1"]

suite "grex vendored closure":
  let plan = parseVendorManifest(
    readFile(currentSourcePath.parentDir / "cargo-vendor.manifest"))

  test "the count is the shipped lockfile's":
    # 166 registry packages in the `Cargo.lock` of grex-1.4.6.crate. A
    # manifest that grew or shrank without the version moving would mean
    # the pin and the closure had come apart.
    check plan.len == 166

  test "every entry is a full crates.io pin":
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    for entry in plan:
      check entry.name != "grex"

  test "no crate appears twice":
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "no crate that compiles C or links a system library is in it":
    let names = plan.mapIt(it.name)
    for sys in ["openssl-sys", "ring", "aws-lc-sys", "libz-sys", "zstd-sys",
                "bzip2-sys", "lzma-sys", "tikv-jemalloc-sys",
                "libmimalloc-sys", "onig_sys", "pcre2-sys", "libgit2-sys"]:
      check sys notin names

suite "grex identity":
  test "pins upstream's Linux x86_64 archive of the same release":
    let pkg = packageNamed("grex")
    check pkg.tarballProvisioning.len == 1
    let slice = pkg.tarballProvisioning[0]
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.url == "https://github.com/pemistahl/grex/releases/download/v" &
      GrexVersion & "/grex-v" & GrexVersion &
      "-x86_64-unknown-linux-musl.tar.gz"
    check slice.archiveType == "tar.gz"
    check slice.executablePath == "grex"
    check slice.stripComponents == 0
    check slice.packageId == "grex@" & GrexVersion
    check slice.sha256.len == 64
    check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
    check slice.lockIdentity == "tarball:grex@" & GrexVersion &
      ":linux-x86_64:sha256:" & slice.sha256
