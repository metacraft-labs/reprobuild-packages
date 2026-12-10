## The `rust-analyzer` from-source recipe.
##
## Pins the release commit and its `git archive` digest, the rustc floor
## that decided which release this is, the version stamp, the server crate,
## and the vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "rust-analyzer source recipe":
  test "fetches the 2026-08-24 commit as a git archive":
    let spec = registeredFetchSpec("rustAnalyzerSource")
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/rust-lang/rust-analyzer.git"
    check spec.gitRevision == "5c156cdfb047ea171ba255dcdcd86236d98a389e"
    check spec.hashHex ==
      "7292589407290f05dfe6d0b90e8073c861449bcee072780c41b18e8dee6afd77"
    check spec.extractStrip == 0

  test "publishes the single rust-analyzer command":
    let artifacts = registeredArtifacts("rustAnalyzerSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "rust-analyzer"
    check artifacts[0].kind == dakExecutable

  test "asks for a rustc that satisfies the workspace rust-version":
    # The release was chosen because its `rust-version` is one the
    # catalog's rustc meets; the declared floor must not be below it.
    check RustAnalyzerMinimumRustc == "1.95"
    let deps = registeredNativeBuildDeps("rustAnalyzerSource")
    check "rustc >=" & RustAnalyzerMinimumRustc in deps
    check "cargo >=" & RustAnalyzerMinimumRustc in deps
    check deps.anyIt(it.startsWith("gcc"))

  test "mimalloc is off by default, as in Nixpkgs":
    check not rustAnalyzerMimalloc
    check rustAnalyzerFeatures().len == 0

suite "rust-analyzer vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # 333 registry crates; the other 44 lock entries are workspace members.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 333

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "no workspace member is vendored":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    for member in ["rust-analyzer", "ide", "hir", "base-db", "syntax"]:
      check member notin names

  test "the crates that compile C are the optional allocators":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    check "libmimalloc-sys" in names
    # Matched on the directory: its version carries semver build metadata
    # with a hyphen (`0.5.4+5.3.0-patched`), which the parsed name keeps.
    check plan.anyIt(it.directoryName.startsWith("tikv-jemalloc-sys-0.5.4"))
    check "openssl-sys" notin names
    check "ring" notin names

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)
