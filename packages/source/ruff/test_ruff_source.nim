## The `ruff` from-source recipe: the pinned release commit, the one command, the
## declared toolchain and the vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "ruff source recipe":
  test "pins the commit of upstream's release tag":
    # Not the PyPI sdist: it drops workspace members its Cargo.lock still
    # lists, which `cargo build --locked` refuses.
    let spec = registeredFetchSpec("ruffSource")
    check spec.kind == dfkGitArchive
    check spec.gitRevision == RuffCommit
    check RuffCommit.len == 40
    check spec.hashHex == RuffArchiveSha256
    check spec.extractStrip == 0
    check RuffGitUrl == "https://github.com/astral-sh/ruff.git"

  test "the fetch edge has the git it runs":
    check "git" in registeredNativeBuildDeps("ruffSource")

  test "the vendor step has the tar and gzip it runs":
    # A git fetch brings no decompressor, and the vendor step's PATH holds
    # only what the recipe declares: without these the build stopped at
    # `tar (child): gzip: Cannot exec`.
    let deps = registeredNativeBuildDeps("ruffSource")
    check "tar" in deps
    check "gzip" in deps

  test "publishes the single command":
    let artifacts = registeredArtifacts("ruffSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "ruff"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain at the workspace's rust-version":
    let deps = registeredNativeBuildDeps("ruffSource")
    check "cargo >=1.98" in deps
    check "rustc >=1.98" in deps

  test "declares the C toolchain jemalloc's own build needs":
    let deps = registeredNativeBuildDeps("ruffSource")
    check deps.anyIt(it.startsWith("gcc"))
    check deps.anyIt(it == "make" or it.startsWith("make "))

  test "ruff is a Rust build, not a Python one":
    # Upstream ships ruff as a maturin project, but the binary is a plain cargo
    # build: neither Python nor maturin is needed to produce it.
    let deps = registeredNativeBuildDeps("ruffSource") &
      registeredBuildDeps("ruffSource")
    for absent in ["python", "maturin", "cmake", "zstd", "jemalloc"]:
      check not deps.anyIt(it.startsWith(absent))

suite "ruff vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # 547 lock entries less the 55 path entries of the workspace.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 492

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64

  test "no workspace member is vendored":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "ruff"
      check not entry.name.startsWith("ruff_")
      check not entry.name.startsWith("ty_")

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates that compile C are the documented ones":
    let dirs = parseVendorManifest(readFile(manifestPath)).mapIt(it.directoryName)
    proc vendored(name: string): bool =
      dirs.anyIt(it.startsWith(name & "-") and it.len > name.len + 1 and
        it[name.len + 1] in {'0'..'9'})
    # zstd-sys is locked (through `zip`) though a Linux build of `ruff`
    # does not compile it; the vendor step unpacks the whole lock.
    for present in ["tikv-jemalloc-sys", "zstd-sys", "psm"]:
      check vendored(present)
    # No TLS stack at all: ruff makes no network requests.
    for absent in ["openssl-sys", "aws-lc-sys", "ring"]:
      check not vendored(absent)
