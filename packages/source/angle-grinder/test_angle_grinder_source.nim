## The `angle-grinder` from-source recipe and the identity it realizes.
##
## The recipe pins the crates.io release, the closure of the lockfile
## shipped in it and the one release-profile override; the identity pins
## upstream's Linux x86_64 archive of the same release. These cases hold
## the two to one version and the closure to the lockfile it was generated
## from. They say nothing about whether a digest is RIGHT: each module's
## header records how its digests were checked against the downloaded
## bytes.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import "../../interfaces/angle-grinder/repro" as angleGrinderInterface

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

proc crateEntries[T](plan: seq[T]; crate: string): seq[T] =
  ## The entries of `crate`, matched on the directory name. The manifest
  ## reader recovers `name` and `version` by splitting the directory name
  ## at its last `-`, so a version that itself holds a `-` (the bundled
  ## jemalloc's `0.5.4+5.3.0-patched`) reads back with part of the version
  ## in the name. The directory name is what the fetch step and cargo use.
  plan.filterIt(it.directoryName.startsWith(crate & "-") and
    it.directoryName.len > crate.len + 1 and
    it.directoryName[crate.len + 1] in {'0' .. '9'})

suite "angle-grinder source recipe":
  test "pins the ag crate the v0.19.6 release was built from":
    let spec = registeredFetchSpec("angleGrinderSource")
    check spec.url == "https://static.crates.io/crates/ag/ag-0.19.5.crate"
    check spec.url == AngleGrinderCrateUrl
    check spec.hashHex == AngleGrinderCrateSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("angleGrinderSource")
    check versions.len == 1
    check versions[0].version == AngleGrinderVersion
    check versions[0].version == "0.19.6"
    check versions[0].sourceRevision == "v0.19.6"
    check versions[0].sourceUrl == AngleGrinderCrateUrl
    check versions[0].sourceRepository == AngleGrinderSourceRepository
    check AngleGrinderCrateVersion == "0.19.5"

  test "declares the toolchain and jemalloc's build tools, nothing else":
    check registeredAuthoredNativeBuildDeps("angleGrinderSource") ==
      @AngleGrinderNativeBuildDeps
    when not defined(windows):
      for tool in ["gcc >=11", "make", "sh", "awk", "sed", "grep", "cat",
                   "rm", "mkdir", "mv", "cp", "ln", "chmod", "tr", "sort"]:
        check tool in AngleGrinderNativeBuildDeps
    check registeredBuildDeps("angleGrinderSource").len == 0
    check registeredRuntimeDeps("angleGrinderSource").len == 0

  test "publishes the one command, agrind":
    let artifacts = registeredArtifacts("angleGrinderSource")
    check artifacts.mapIt(it.artifactName) == @["agrind"]
    check artifacts[0].kind == dakExecutable

  test "builds the default features without debug info, offline":
    resetBuildActionRegistry()
    buildAngleGrinderSourcePackage()
    for subcommand in ["build", "install"]:
      checkpoint("cargo " & subcommand)
      let action = cargoAction(subcommand)
      check ("CARGO_PROFILE_RELEASE_DEBUG", "0") in action.env
      check action.argValue("features") == ""
      check action.argValue("noDefaultFeatures") notin ["true", "1"]
      check action.argValue("locked") in ["true", "1"]
      check action.argValue("offline") in ["true", "1"]
    check AngleGrinderReleaseProfileEnv.len == 1

suite "angle-grinder vendored closure":
  let plan = parseVendorManifest(
    readFile(currentSourcePath.parentDir / "cargo-vendor.manifest"))

  test "the count is the shipped lockfile's":
    # 293 registry packages in the `Cargo.lock` of ag-0.19.5.crate. A
    # manifest that grew or shrank without the version moving would mean
    # the pin and the closure had come apart.
    check plan.len == 293

  test "every entry is a full crates.io pin":
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    for entry in plan:
      check entry.name != "ag"

  test "no crate appears twice":
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates that compile C are the documented ones":
    let names = plan.mapIt(it.name)
    # jemalloc, built for the default build; `ring` only for the
    # `self-update` feature.
    for documented in ["cc", "tikv-jemalloc-sys", "tikv-jemallocator",
                       "ring"]:
      checkpoint(documented)
      check plan.crateEntries(documented).len == 1
    for sys in ["openssl-sys", "aws-lc-sys", "libz-sys", "zstd-sys",
                "bzip2-sys", "lzma-sys", "libmimalloc-sys", "onig_sys",
                "pcre2-sys", "libgit2-sys", "cmake", "pkg-config",
                "bindgen"]:
      check sys notin names

  test "the bundled jemalloc is the one the header describes":
    let hits = plan.crateEntries("tikv-jemalloc-sys")
    check hits.len == 1
    if hits.len == 1:
      check hits[0].directoryName == "tikv-jemalloc-sys-0.5.4+5.3.0-patched"
      check hits[0].url == "https://static.crates.io/crates/" &
        "tikv-jemalloc-sys/tikv-jemalloc-sys-0.5.4+5.3.0-patched.crate"

suite "angle-grinder identity":
  test "pins upstream's Linux x86_64 archive of the same release":
    let pkg = packageNamed("angle-grinder")
    check pkg.tarballProvisioning.len == 1
    let slice = pkg.tarballProvisioning[0]
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.url ==
      "https://github.com/rcoh/angle-grinder/releases/download/v" &
      AngleGrinderVersion & "/agrind-x86_64-unknown-linux-musl.tar.gz"
    check slice.archiveType == "tar.gz"
    check slice.executablePath == "agrind"
    check slice.stripComponents == 0
    check slice.packageId == "angle-grinder@" & AngleGrinderVersion
    check slice.sha256.len == 64
    check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
    check slice.lockIdentity == "tarball:angle-grinder@" &
      AngleGrinderVersion & ":linux-x86_64:sha256:" & slice.sha256
