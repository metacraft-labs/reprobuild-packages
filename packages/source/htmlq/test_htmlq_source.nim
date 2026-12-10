## The `htmlq` from-source recipe and the identity it realizes.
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
import ../../interfaces/htmlq/repro as htmlqInterface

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

suite "htmlq source recipe":
  test "pins the crates.io release of the v0.4.0 tag":
    let spec = registeredFetchSpec("htmlqSource")
    check spec.url == "https://static.crates.io/crates/htmlq/htmlq-0.4.0.crate"
    check spec.url == HtmlqCrateUrl
    check spec.hashHex == HtmlqCrateSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("htmlqSource")
    check versions.len == 1
    check versions[0].version == HtmlqVersion
    check versions[0].sourceRevision == "v0.4.0"
    check versions[0].sourceUrl == HtmlqCrateUrl
    check versions[0].sourceRepository == HtmlqSourceRepository

  test "declares the Rust toolchain and its linker driver, nothing else":
    check registeredAuthoredNativeBuildDeps("htmlqSource") ==
      @HtmlqNativeBuildDeps
    check registeredBuildDeps("htmlqSource").len == 0
    check registeredRuntimeDeps("htmlqSource").len == 0

  test "publishes the one command":
    let artifacts = registeredArtifacts("htmlqSource")
    check artifacts.mapIt(it.artifactName) == @["htmlq"]
    check artifacts[0].kind == dakExecutable

  test "builds and installs the crate as it is, offline":
    resetBuildActionRegistry()
    buildHtmlqSourcePackage()
    for subcommand in ["build", "install"]:
      checkpoint("cargo " & subcommand)
      let action = cargoAction(subcommand)
      check action.argValue("features") == ""
      check action.argValue("noDefaultFeatures") notin ["true", "1"]
      check action.argValue("locked") in ["true", "1"]
      check action.argValue("offline") in ["true", "1"]

suite "htmlq vendored closure":
  let plan = parseVendorManifest(
    readFile(currentSourcePath.parentDir / "cargo-vendor.manifest"))

  test "the count is the shipped lockfile's":
    # 76 registry packages in the `Cargo.lock` of htmlq-0.4.0.crate. A
    # manifest that grew or shrank without the version moving would mean
    # the pin and the closure had come apart.
    check plan.len == 76

  test "every entry is a full crates.io pin":
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    for entry in plan:
      check entry.name != "htmlq"

  test "no crate appears twice":
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the closure compiles no C":
    let names = plan.mapIt(it.name)
    for sys in ["cc", "cmake", "pkg-config", "bindgen", "openssl-sys",
                "ring", "aws-lc-sys", "libz-sys", "zstd-sys", "bzip2-sys",
                "lzma-sys", "tikv-jemalloc-sys", "libmimalloc-sys",
                "onig_sys", "pcre2-sys", "libgit2-sys"]:
      check sys notin names

  test "the proc-macro2 is the one the header describes":
    let hits = plan.filterIt(it.name == "proc-macro2")
    check hits.len == 1
    if hits.len == 1:
      check hits[0].version == "1.0.29"

suite "htmlq identity":
  test "pins upstream's Linux x86_64 archive of the same release":
    let pkg = packageNamed("htmlq")
    check pkg.tarballProvisioning.len == 1
    let slice = pkg.tarballProvisioning[0]
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.url ==
      "https://github.com/mgdm/htmlq/releases/download/v" & HtmlqVersion &
      "/htmlq-x86_64-linux.tar.gz"
    check slice.archiveType == "tar.gz"
    check slice.executablePath == "htmlq"
    check slice.stripComponents == 0
    check slice.packageId == "htmlq@" & HtmlqVersion
    check slice.sha256.len == 64
    check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
    check slice.lockIdentity == "tarball:htmlq@" & HtmlqVersion &
      ":linux-x86_64:sha256:" & slice.sha256
