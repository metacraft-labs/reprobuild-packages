## The `gleam` from-source recipe.
##
## The recipe's own declarations (the commit, the digest, the workspace
## member it installs) are read back so a bump that edits one and not
## another fails here. The vendored closure is checked for shape and
## internal consistency, as for the other cargo recipes: every entry is
## also checked against its digest when the build fetches it.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor

import ./repro

suite "gleam source recipe":
  test "pins the v1.19.2 commit as a git archive":
    let versions = registeredVersions("gleamSource")
    check versions.len == 1
    check versions[0].version == "1.19.2"
    check versions[0].sourceRevision == "v1.19.2"

    let spec = registeredFetchSpec("gleamSource")
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/gleam-lang/gleam.git"
    check spec.gitRevision == "ed41eace2dd89054eb2d744c33925261d1eff32e"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "1ecb839ae597b96627a4b3ecf2c71beaa3639f337307e0ee0298697211754338"
    check spec.extractStrip == 0

  test "publishes the single command":
    let artifacts = registeredArtifacts("gleamSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "gleam"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the C compiler it links with":
    let deps = registeredNativeBuildDeps("gleamSource")
    check "cargo >=1.88" in deps
    check "rustc >=1.88" in deps
    check deps.anyIt(it.startsWith("gcc"))
    check deps.anyIt(it.startsWith("git"))

  test "links no system TLS library":
    # rustls with the vendored aws-lc; nothing for a build host's OpenSSL
    # or aws-lc to be picked up from.
    let deps = registeredBuildDeps("gleamSource") &
      registeredRuntimeDeps("gleamSource")
    for absent in ["openssl", "aws-lc", "cmake"]:
      check not deps.anyIt(it.startsWith(absent))
    check not registeredNativeBuildDeps("gleamSource").anyIt(
      it.startsWith("cmake"))

suite "gleam vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "the closure is committed beside the recipe":
    check fileExists(manifestPath)

  test "every line parses, one per crates.io crate of the lock":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == GleamCrateCount

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "no workspace member is in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name notin ["gleam", "gleam-cli", "gleam-core",
                              "gleam-language-server"]

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)
