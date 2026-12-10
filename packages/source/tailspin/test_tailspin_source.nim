## The `tailspin` from-source recipe and the identity it realizes.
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
import ../../interfaces/tailspin/repro as tailspinInterface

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

suite "tailspin source recipe":
  test "pins the crates.io release of the 7.0.0 tag":
    let spec = registeredFetchSpec("tailspinSource")
    check spec.url ==
      "https://static.crates.io/crates/tailspin/tailspin-7.0.0.crate"
    check spec.url == TailspinCrateUrl
    check spec.hashHex == TailspinCrateSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("tailspinSource")
    check versions.len == 1
    check versions[0].version == TailspinVersion
    check versions[0].sourceRevision == "7.0.0"
    check versions[0].sourceUrl == TailspinCrateUrl
    check versions[0].sourceRepository == TailspinSourceRepository

  test "declares the crate's toolchain floor and its linker driver":
    check registeredAuthoredNativeBuildDeps("tailspinSource") ==
      @TailspinNativeBuildDeps
    check "cargo >=1.93" in TailspinNativeBuildDeps
    check "rustc >=1.93" in TailspinNativeBuildDeps
    check registeredBuildDeps("tailspinSource").len == 0
    check registeredRuntimeDeps("tailspinSource").len == 0

  test "publishes the one command, tspin":
    let artifacts = registeredArtifacts("tailspinSource")
    check artifacts.mapIt(it.artifactName) == @["tspin"]
    check artifacts[0].kind == dakExecutable

  test "builds and installs the crate's default features, offline":
    # The default feature `cli` is what `tspin` requires; turning the
    # defaults off would build the library alone.
    resetBuildActionRegistry()
    buildTailspinSourcePackage()
    for subcommand in ["build", "install"]:
      checkpoint("cargo " & subcommand)
      let action = cargoAction(subcommand)
      check action.argValue("features") == ""
      check action.argValue("noDefaultFeatures") notin ["true", "1"]
      check action.argValue("locked") in ["true", "1"]
      check action.argValue("offline") in ["true", "1"]

suite "tailspin vendored closure":
  let plan = parseVendorManifest(
    readFile(currentSourcePath.parentDir / "cargo-vendor.manifest"))

  test "the count is the shipped lockfile's":
    # 160 registry packages in the `Cargo.lock` of tailspin-7.0.0.crate. A
    # manifest that grew or shrank without the version moving would mean
    # the pin and the closure had come apart.
    check plan.len == 160

  test "every entry is a full crates.io pin":
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    for entry in plan:
      check entry.name != "tailspin"

  test "no crate appears twice":
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "no crate links a system C library":
    # `cc` is in the lockfile for a benchmark dev-dependency only.
    let names = plan.mapIt(it.name)
    for sys in ["openssl-sys", "ring", "aws-lc-sys", "libz-sys", "zstd-sys",
                "bzip2-sys", "lzma-sys", "tikv-jemalloc-sys",
                "libmimalloc-sys", "onig_sys", "pcre2-sys", "libgit2-sys",
                "cmake", "pkg-config", "bindgen"]:
      check sys notin names

suite "tailspin identity":
  test "pins upstream's Linux x86_64 archive of the same release":
    let pkg = packageNamed("tailspin")
    check pkg.tarballProvisioning.len == 1
    let slice = pkg.tarballProvisioning[0]
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.url ==
      "https://github.com/bensadeh/tailspin/releases/download/" &
      TailspinVersion & "/tailspin-x86_64-unknown-linux-musl.tar.gz"
    check slice.archiveType == "tar.gz"
    check slice.executablePath == "tspin"
    check slice.stripComponents == 0
    check slice.packageId == "tailspin@" & TailspinVersion
    check slice.sha256.len == 64
    check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
    check slice.lockIdentity == "tarball:tailspin@" & TailspinVersion &
      ":linux-x86_64:sha256:" & slice.sha256
