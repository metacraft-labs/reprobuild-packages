## The `git-interactive-rebase-tool` from-source recipe: the
## `interactive-rebase-tool` command, with libgit2 and zlib compiled from
## the copies their crates bundle.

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

const Pkg = "gitInteractiveRebaseToolSource"

suite "git-interactive-rebase-tool source recipe":
  test "fetches the 2.4.1 crate from crates.io":
    let spec = registeredFetchSpec(Pkg)
    check spec.url == "https://static.crates.io/crates/" &
      "git-interactive-rebase-tool/git-interactive-rebase-tool-2.4.1.crate"
    check spec.hashHex == GitInteractiveRebaseToolCrateSha256
    check spec.extractStrip == 1
    let versions = registeredVersions(Pkg)
    check versions.len == 1
    check versions[0].version == GitInteractiveRebaseToolVersion
    # Upstream's release tags carry no `v`.
    check versions[0].sourceRevision == GitInteractiveRebaseToolVersion

  test "realizes the version the release-executable arm fetches":
    # Two realizations of one package: the interface's Linux executable and
    # this build must not drift apart.
    let iface = readFile(currentSourcePath.parentDir.parentDir.parentDir /
      "interfaces" / "git-interactive-rebase-tool" / "repro.nim")
    check ("GitInteractiveRebaseToolVersion = \"" &
      GitInteractiveRebaseToolVersion & "\"") in iface

  test "publishes the interactive-rebase-tool command":
    let artifacts = registeredArtifacts(Pkg)
    check artifacts.len == 1
    check artifacts[0].artifactName == "interactive-rebase-tool"
    check artifacts[0].kind == dakExecutable

  test "compiles the bundled libgit2 and zlib rather than probing the host":
    check ("LIBGIT2_NO_PKG_CONFIG", "1") in GitInteractiveRebaseToolEnv
    check ("LIBZ_SYS_STATIC", "1") in GitInteractiveRebaseToolEnv
    let deps = registeredNativeBuildDeps(Pkg) & registeredBuildDeps(Pkg)
    for absent in ["libgit2", "zlib", "pkg-config", "openssl", "libssh2",
                   "cmake", "perl"]:
      check not deps.anyIt(it.startsWith(absent))

  test "declares the Rust toolchain and, off Windows, the C compiler":
    let deps = registeredNativeBuildDeps(Pkg)
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))

  test "the version stamp never comes from an enclosing git repository":
    # build.rs embeds `git rev-parse HEAD` of whatever repository encloses
    # the build; with GIT_DIR naming no repository it finds none.
    check ("GIT_DIR", "/dev/null") in GitInteractiveRebaseToolEnv

  test "the stamped date is the release's, as an integer epoch":
    # build.rs parses SOURCE_DATE_EPOCH as an i64 and panics otherwise;
    # unset, it stamps the day of the build.
    check ("SOURCE_DATE_EPOCH", GitInteractiveRebaseToolSourceDateEpoch) in
      GitInteractiveRebaseToolEnv
    check GitInteractiveRebaseToolSourceDateEpoch.allCharsInSet(Digits)
    check parseInt(GitInteractiveRebaseToolSourceDateEpoch) == 1719451120

  test "git calls it; it does not call git":
    check registeredRuntimeDeps(Pkg).len == 0

suite "git-interactive-rebase-tool vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # The crate's Cargo.lock has 140 crates.io entries besides the tool.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 140

  test "every entry is a full crates.io pin":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check not entry.isGit
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.url.endsWith("/" & entry.directoryName & ".crate")
      check entry.directoryName.startsWith(crateName(entry.url) & "-")
      check crateName(entry.url) != "git-interactive-rebase-tool"

  test "no crate appears twice":
    var seen = initHashSet[string]()
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.directoryName notin seen
      seen.incl(entry.directoryName)

  test "the release's libgit2 binding is the one vendored":
    let dirs = parseVendorManifest(readFile(manifestPath)).mapIt(it.directoryName)
    check "git2-0.18.3" in dirs
    check "libgit2-sys-0.16.2+1.7.2" in dirs
    check dirs.anyIt(it.startsWith("libz-sys-"))
