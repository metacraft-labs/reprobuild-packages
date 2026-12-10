## The `stgit` from-source recipe: Stacked Git's `stg`, built without the
## default `import-url` feature, so that the closure it compiles is pure
## Rust.

import std/[os, sequtils, sets, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

proc crateName(url: string): string =
  ## The crate's name, from its download URL
  ## (`.../crates/<name>/<name>-<version>.crate`). The directory name cannot
  ## give it back when the version itself contains a dash, as
  ## `curl-sys-0.4.91+curl-8.22.0` does.
  url.split('/')[^2]

suite "stgit source recipe":
  test "fetches the 2.7.0 crate from crates.io":
    let spec = registeredFetchSpec("stgitSource")
    check spec.url == "https://static.crates.io/crates/stgit/stgit-2.7.0.crate"
    check spec.hashHex == StgitCrateSha256
    check spec.extractStrip == 1
    let versions = registeredVersions("stgitSource")
    check versions.len == 1
    check versions[0].version == StgitVersion
    check versions[0].sourceRevision == "v" & StgitVersion

  test "publishes the stg command":
    let artifacts = registeredArtifacts("stgitSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "stg"
    check artifacts[0].kind == dakExecutable

  test "builds without import-url, so neither libcurl nor OpenSSL is needed":
    check StgitNoDefaultFeatures
    # A library the executable linked would be a `buildDeps:` entry. (The
    # `curl` among the native tools is the one the fetch step downloads the
    # crate with.)
    check registeredBuildDeps("stgitSource").len == 0
    let deps = registeredNativeBuildDeps("stgitSource")
    for absent in ["openssl", "zlib", "pkg-config", "perl", "cmake"]:
      check not deps.anyIt(it.startsWith(absent))

  test "declares the Rust toolchain and, off Windows, the linker driver":
    let deps = registeredNativeBuildDeps("stgitSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))

  test "the version stamp never comes from an enclosing git repository":
    # build.rs embeds `git describe` of whatever repository encloses the
    # build; with GIT_DIR naming no repository it finds none.
    check ("GIT_DIR", "/dev/null") in StgitEnv

  test "runs git at run time":
    check registeredRuntimeDeps("stgitSource").anyIt(it.startsWith("git"))

suite "stgit vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # The crate's Cargo.lock has 178 crates.io entries besides stgit itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 178

  test "every entry is a full crates.io pin":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check not entry.isGit
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.url.endsWith("/" & entry.directoryName & ".crate")
      check entry.directoryName.startsWith(crateName(entry.url) & "-")
      check crateName(entry.url) != "stgit"

  test "no crate appears twice":
    var seen = initHashSet[string]()
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.directoryName notin seen
      seen.incl(entry.directoryName)

  test "the C crates import-url would compile are vendored, not built":
    # Cargo resolves the whole lock, so they must be present; with the
    # default features off nothing depends on them.
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(crateName(it.url))
    for name in ["curl", "curl-sys", "openssl-sys", "libz-sys"]:
      check name in names
    # The library stg reads repositories with.
    check "gix" in names
