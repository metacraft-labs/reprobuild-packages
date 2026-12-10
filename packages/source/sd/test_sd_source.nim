## The `sd` from-source recipe and the interface it realizes.
##
## sd 1.1.0 is not on crates.io, so this is the one recipe in its family
## that fetches a `git archive` of the tagged commit, and the one that
## builds a single member of a workspace. The cases pin both, and that the
## recipe and the interface's release archive name the same release and
## the same command.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ../../interfaces/sd/repro as sdInterface
import ./repro

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name
  hits[0]

suite "sd source recipe":
  test "fetches the v1.1.0 commit as a git archive":
    let spec = registeredFetchSpec("sdSource")
    check spec.kind == dfkGitArchive
    check spec.gitRevision == SdCommit
    check spec.gitRevision.len == 40
    check spec.hashHex == SdArchiveSha256
    # `git archive` has no top-level directory to strip.
    check spec.extractStrip == 0

  test "publishes the sd command":
    let artifacts = registeredArtifacts("sdSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "sd"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the linker driver, and no C library":
    let deps = registeredAuthoredNativeBuildDeps("sdSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))
    for absent in ["python3", "pkg-config", "openssl", "cmake", "clang"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("sdSource").len == 0

  test "names the tools that unpack the vendored crates":
    # A crates.io fetch brings tar and gzip in with it; a `git archive`
    # source does not, and the vendor step runs `tar -xzf` on every crate.
    let deps = registeredAuthoredNativeBuildDeps("sdSource")
    check "tar" in deps
    check "gzip" in deps

suite "sd vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's registry crates":
    # 103: the workspace's Cargo.lock less its three path members.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 103

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the workspace members are not in their own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name notin ["sd", "sd-cli", "xtask"]

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

suite "sd interface":
  test "the release archive is the same release, for Linux x86_64":
    let slices = interfaceNamed("sd").tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.url == "https://github.com/chmln/sd/releases/download/v" &
      SdVersion & "/sd-v" & SdVersion & "-x86_64-unknown-linux-musl.tar.gz"
    check slice.detail.version == SdVersion
    check slice.packageId == "sd@" & SdVersion
    check slice.lockIdentity == "tarball:sd@" & SdVersion &
      ":linux-x86_64:sha256:" & slice.sha256
    check slice.sha256.len == 64

  test "the archive publishes the command the recipe builds":
    let slice = interfaceNamed("sd").tarballProvisioning[0]
    check slice.archiveType == "tar.gz"
    # The binary sits under `sd-v1.1.0-x86_64-unknown-linux-musl/`.
    check slice.stripComponents == 1
    check slice.executablePath ==
      registeredArtifacts("sdSource")[0].artifactName
