## The `gitoxide` from-source recipe: `gix` and `ein`, built with
## upstream's `max-pure` feature set, so that neither curl nor OpenSSL nor
## SQLite is needed.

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

suite "gitoxide source recipe":
  test "fetches the 0.62.0 crate from crates.io":
    let spec = registeredFetchSpec("gitoxideSource")
    check spec.url ==
      "https://static.crates.io/crates/gitoxide/gitoxide-0.62.0.crate"
    check spec.hashHex == GitoxideCrateSha256
    check spec.extractStrip == 1
    let versions = registeredVersions("gitoxideSource")
    check versions.len == 1
    check versions[0].version == GitoxideVersion
    check versions[0].sourceRevision == "v" & GitoxideVersion

  test "realizes the version the release-archive arm fetches":
    # Two realizations of one package: the interface's Linux archive and
    # this build must not drift apart.
    let iface = readFile(currentSourcePath.parentDir.parentDir.parentDir /
      "interfaces" / "gitoxide" / "repro.nim")
    check ("GitoxideVersion = \"" & GitoxideVersion & "\"") in iface

  test "publishes gix and ein":
    let artifacts = registeredArtifacts("gitoxideSource")
    check artifacts.len == 2
    check artifacts.allIt(it.kind == dakExecutable)
    check artifacts.mapIt(it.artifactName).toHashSet == ["gix", "ein"].toHashSet

  test "builds max-pure alone, so curl, OpenSSL and SQLite are not needed":
    check GitoxideFeatures == @["max-pure"]
    check GitoxideNoDefaultFeatures
    # A library the executables linked would be a `buildDeps:` entry. (The
    # `curl` among the native tools is the one the fetch step downloads the
    # crate with.)
    check registeredBuildDeps("gitoxideSource").len == 0
    let deps = registeredNativeBuildDeps("gitoxideSource")
    for absent in ["openssl", "sqlite", "zlib", "pkg-config", "perl", "cmake",
                   "nasm"]:
      check not deps.anyIt(it.startsWith(absent))

  test "declares Rust 1.95 and, off Windows, the C compiler AWS-LC needs":
    let deps = registeredNativeBuildDeps("gitoxideSource")
    check "cargo >=1.95" in deps
    check "rustc >=1.95" in deps
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))

  test "the version stamp never comes from an enclosing git repository":
    # build.rs stamps `git describe` of whatever repository encloses the
    # build; with GIT_DIR naming no repository it finds none.
    check ("GIT_DIR", "/dev/null") in GitoxideEnv

  test "AWS-LC is always the vendored source, never a host install":
    check ("AWS_LC_SYS_USE_SYSTEM", "0") in GitoxideEnv

  test "needs no git executable at run time":
    check registeredRuntimeDeps("gitoxideSource").len == 0

suite "gitoxide vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # The crate's Cargo.lock has 474 crates.io entries besides gitoxide.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 474

  test "every entry is a full crates.io pin":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check not entry.isGit
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.url.endsWith("/" & entry.directoryName & ".crate")
      check entry.directoryName.startsWith(crateName(entry.url) & "-")
      check crateName(entry.url) != "gitoxide"

  test "no crate appears twice":
    var seen = initHashSet[string]()
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.directoryName notin seen
      seen.incl(entry.directoryName)

  test "the TLS stack max-pure compiles is vendored":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(crateName(it.url))
    for name in ["reqwest", "rustls", "aws-lc-rs", "aws-lc-sys", "gix",
                 "gitoxide-core"]:
      check name in names

  test "the C crates of max are vendored, not built":
    # Cargo resolves the whole lock, so they must be present; with the
    # default features off nothing depends on them.
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(crateName(it.url))
    for name in ["curl-sys", "openssl-sys", "libsqlite3-sys"]:
      check name in names
