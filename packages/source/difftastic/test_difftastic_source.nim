## The `difftastic` from-source recipe: the pinned crate, the `difft`
## command, the declared toolchain and the vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "difftastic source recipe":
  test "pins the crates.io crate":
    let spec = registeredFetchSpec("difftasticSource")
    check spec.url ==
      "https://static.crates.io/crates/difftastic/difftastic-0.72.0.crate"
    check spec.hashHex == DifftasticCrateSha256
    check spec.extractStrip == 1

  test "publishes the difft command":
    let artifacts = registeredArtifacts("difftasticSource")
    check artifacts.mapIt(it.artifactName) == @["difft"]
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain at the crate's rust-version":
    let deps = registeredNativeBuildDeps("difftasticSource")
    check "cargo >=1.85" in deps
    check "rustc >=1.85" in deps

  test "declares the C toolchain the grammars and jemalloc need":
    let deps = registeredNativeBuildDeps("difftasticSource")
    check deps.anyIt(it.startsWith("gcc"))
    check deps.anyIt(it == "make" or it.startsWith("make "))
    # The grammars are C only; no C++ compiler and no cmake.
    for absent in ["g++", "clang", "cmake", "jemalloc", "tree-sitter"]:
      check not deps.anyIt(it.startsWith(absent))

suite "difftastic vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # 174 lock entries less difftastic itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 173

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName.startsWith(entry.name & "-")

  test "the package being built is not in its own closure":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.name != "difftastic"

  test "no crate appears twice":
    var seen: seq[string] = @[]
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates that compile C are the documented ones":
    # Matched on the directory name, as the uv test explains: the version
    # of tikv-jemalloc-sys carries build metadata with a '-'.
    let dirs = parseVendorManifest(readFile(manifestPath)).mapIt(it.directoryName)
    proc vendored(name: string): bool =
      dirs.anyIt(it.startsWith(name & "-") and it.len > name.len + 1 and
        it[name.len + 1] in {'0'..'9'})
    for present in ["tikv-jemalloc-sys", "tree-sitter", "cc"]:
      check vendored(present)
    for absent in ["openssl-sys", "libmimalloc-sys", "cmake"]:
      check not vendored(absent)
