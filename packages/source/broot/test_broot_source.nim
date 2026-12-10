## The `broot` from-source recipe: the crates.io pin, the feature set it
## mirrors from nixpkgs, the toolchain it declares and the vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "broot source recipe":
  test "pins the crates.io release by the registry's checksum":
    let spec = registeredFetchSpec("brootSource")
    check spec.url ==
      "https://static.crates.io/crates/broot/broot-1.62.0.crate"
    check spec.hashHex == BrootCrateSha256
    check spec.hashHex ==
      "48de10bb88c65ff7292e3a8c76aa5e3cf8f7125cbf0481809213b5863152171d"
    check spec.extractStrip == 1
    check BrootVersion == "1.62.0"

  test "publishes the single command":
    let artifacts = registeredArtifacts("brootSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "brootSource"
    check artifacts[0].artifactName == "broot"
    check artifacts[0].kind == dakExecutable

  test "builds the feature set it documents":
    check BrootFeatures == @["clipboard"]

  test "declares the Rust toolchain its manifest requires":
    let deps = registeredNativeBuildDeps("brootSource")
    check "cargo >=1.85" in deps
    check "rustc >=1.85" in deps
    # rustc links through `cc` from PATH.
    check deps.anyIt(it.startsWith("gcc"))
    # The from-source-cargo convention declines a recipe that also names a
    # competing driver.
    for absent in ["go", "cmake", "meson", "protobuf", "protoc", "nasm"]:
      check not deps.anyIt(it == absent or it.startsWith(absent & " "))

  test "declares none of the libraries nixpkgs still lists":
    check registeredBuildDeps("brootSource").len == 0
    for absent in ["libgit2", "pkg-config", "oniguruma", "zlib"]:
      check not registeredNativeBuildDeps("brootSource").anyIt(
        it.startsWith(absent))

suite "broot vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # Every crates.io package of the `Cargo.lock` inside the `.crate`.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 497

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "broot"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "git is read in Rust, not through libgit2":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "gix" in names
    check "libgit2-sys" notin names
    check "onig_sys" notin names
