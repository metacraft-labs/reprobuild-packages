## The `texlab` from-source recipe.
##
## Pins the tag's commit and its `git archive` digest, the one binary crate
## of the workspace, and the vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "texlab source recipe":
  test "fetches the v5.26.0 commit as a git archive":
    let spec = registeredFetchSpec("texlabSource")
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/latex-lsp/texlab.git"
    check spec.gitRevision == "45c3ced6790b508a12a2aab1938e58023173017e"
    check spec.hashHex ==
      "4392604ba7cc20a23901d7d7b8920136d91a069c89604eb3273afcb3f07d2165"
    # `git archive` has no top-level directory to strip.
    check spec.extractStrip == 0

  test "publishes the single texlab command":
    let artifacts = registeredArtifacts("texlabSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "texlab"
    check artifacts[0].kind == dakExecutable

  test "realizes the version the release-archive interface carries":
    check TexlabVersion == "5.26.0"

  test "declares the Rust toolchain and the C compiler cc drives":
    let deps = registeredNativeBuildDeps("texlabSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))
    for absent in ["cmake", "nasm", "perl", "help2man"]:
      check not deps.anyIt(it.startsWith(absent))

suite "texlab vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # 239 registry crates; the other 24 lock entries are workspace members.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 239

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "no workspace member is vendored":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    for member in ["texlab", "base-db", "parser", "syntax", "citeproc"]:
      check member notin names

  test "the crate that compiles C is the one documented":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    check "cc" in names
    check "alloca" in names

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)
