## The `sd` from-source recipe: what it fetches, what it declares and
## the closure it vendors. These check the recipe's contract, not that a
## build of it succeeds.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "sd source recipe":
  test "pins the v1.1.0 commit as a git archive":
    let spec = registeredFetchSpec("sdSource")
    check spec.kind == dfkGitArchive
    check spec.gitRevision == SdCommit
    check SdCommit == "4a7b216552d64134c0fa17a59b9d557d89019f0f"
    check spec.hashHex == SdArchiveSha256
    # A git archive has no top-level directory to strip.
    check spec.extractStrip == 0
    # The tree id is git-version independent; the archive hash is not.
    check SdTreeId.len == 40
    check SdVersion == "1.1.0"

  test "publishes the single command":
    let artifacts = registeredArtifacts("sdSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "sd"
    check artifacts[0].kind == dakExecutable

  test "builds the workspace member that owns the command":
    check SdCargoPackage == "sd-cli"

  test "declares the Rust toolchain, and the C driver where rustc links with it":
    let deps = registeredNativeBuildDeps("sdSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))

  test "declares the git the fetch runs and the tar and gzip the vendor step runs":
    let deps = registeredNativeBuildDeps("sdSource")
    for tool in ["git", "tar", "gzip"]:
      check tool in deps

  test "claims no C build tool the closure does not run":
    let deps = registeredNativeBuildDeps("sdSource")
    for absent in ["nasm", "perl", "cmake", "clang", "go"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("sdSource").len == 0

suite "sd vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the pinned lockfile's":
    # 103 is the number of crates.io entries in upstream's Cargo.lock.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 103

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package itself is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name notin ["sd", "sd-cli", "xtask"]

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the closure compiles no C":
    # Pure Rust on Linux: no build script in it runs a C compiler.
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    for cCrate in ["cc", "cmake", "bindgen", "pkg-config"]:
      check cCrate notin names
