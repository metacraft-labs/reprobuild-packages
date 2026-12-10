## The `git-branchless` from-source recipe.
##
## The crate builds three C libraries through build scripts that would each
## rather link a copy found on the build host. The recipe pins all three to
## the copies in their crates; these tests hold the recipe and its vendored
## closure to that.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "git-branchless source recipe":
  test "fetches the crates.io crate and publishes the git-branchless command":
    let spec = registeredFetchSpec("gitBranchlessSource")
    check spec.url ==
      "https://static.crates.io/crates/git-branchless/git-branchless-0.11.1.crate"
    check spec.hashHex == GitBranchlessCrateSha256
    check spec.hashHex ==
      "9f7a4d9b71c51fa7f818c1ee97f5610355dfd70fc5b4700eaca5ffba8d113ee8"
    check spec.extractStrip == 1

    let versions = registeredVersions("gitBranchlessSource")
    check versions.len == 1
    check versions[0].version == GitBranchlessVersion
    check versions[0].sourceRevision == "v" & GitBranchlessVersion

    let artifacts = registeredArtifacts("gitBranchlessSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "git-branchless"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain, and the C toolchain only where cc uses it":
    let deps = registeredNativeBuildDeps("gitBranchlessSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check "cargo >=1.86" in registeredAuthoredNativeBuildDeps("gitBranchlessSource")
    check "rustc >=1.86" in registeredAuthoredNativeBuildDeps("gitBranchlessSource")
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))
      check deps.anyIt(it.startsWith("binutils"))

  test "links no library from the build host":
    # git2 without its https and ssh features: no OpenSSL, no libssh2.
    let deps = registeredNativeBuildDeps("gitBranchlessSource") &
      registeredBuildDeps("gitBranchlessSource")
    for absent in ["openssl", "libssh2", "libgit2", "zlib", "sqlite", "pkg-config"]:
      check not deps.anyIt(it.startsWith(absent))
    check ("LIBGIT2_NO_PKG_CONFIG", "1") in GitBranchlessEnv
    check ("LIBZ_SYS_STATIC", "1") in GitBranchlessEnv
    check registeredRuntimeDeps("gitBranchlessSource") == @["git"]

suite "git-branchless vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # 481: every crates.io package of the crate's Cargo.lock; the 482nd
    # lock entry is git-branchless itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 481

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate itself is not in its own closure, its siblings are":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    check "git-branchless" notin names
    for sibling in ["git-branchless-lib", "git-branchless-hook",
        "git-branchless-smartlog", "git-branchless-undo"]:
      check plan.anyIt(it.name == sibling and it.version == GitBranchlessVersion)

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the C libraries are the documented ones, and nothing links OpenSSL":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    check plan.anyIt(it.name == "libgit2-sys" and it.version == "0.18.3+1.9.2")
    check "libz-sys" in names
    check "libsqlite3-sys" in names
    for absent in ["openssl-sys", "openssl-src", "libssh2-sys"]:
      check absent notin names
