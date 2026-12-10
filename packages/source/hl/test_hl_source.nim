## The `hl` from-source recipe.
##
## hl is not on crates.io, so its source is a `git archive` of the commit the
## `v0.36.5` tag names, and its closure carries one git source with a
## committed manifest override. A bump has to move the commit, the archive
## digest and the tree id together, and regenerate the manifest and the
## override; each is read back below.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "hl source recipe":
  test "fetches a git archive of the tagged commit":
    let spec = registeredFetchSpec("hlSource")
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/pamburus/hl.git"
    check spec.gitRevision == HlCommit
    check HlCommit.len == 40
    check spec.hashHex == HlArchiveSha256
    check HlTreeId.len == 40
    # `git archive` writes no top-level directory.
    check spec.extractStrip == 0

  test "publishes the single command":
    let artifacts = registeredArtifacts("hlSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "hlSource"
    check artifacts[0].artifactName == "hl"
    check artifacts[0].kind == dakExecutable

  test "realizes the same version the release archive fetches":
    check HlVersion == "0.36.5"
    let versions = registeredVersions("hlSource")
    check versions.len == 1
    check versions[0].version == HlVersion
    check versions[0].sourceRevision == HlCommit

  test "declares upstream's pinned toolchain, the C compiler and the vendor tools":
    let deps = registeredAuthoredNativeBuildDeps("hlSource")
    check "cargo >=1.95" in deps
    check "rustc >=1.95" in deps
    for tool in ["tar", "gzip", "git"]:
      check tool in deps
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check "gcc >=11" in deps

  test "claims no capnp, pkg-config or system zstd, and no run-time dependency":
    # build.rs regenerates the Cap'n Proto code only when its recorded hashes
    # do not match, and they match at this tag; the zstd and xz libraries are
    # the ones the crates bundle.
    let deps = registeredAuthoredNativeBuildDeps("hlSource")
    for absent in ["capnp", "pkg-config", "zstd", "xz", "cmake", "perl"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredRuntimeDeps("hlSource").len == 0

suite "hl vendored closure":
  let here = currentSourcePath.parentDir
  let manifestPath = here / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 371
    check plan.countIt(it.isGit) == 1

  test "every crates.io entry is a full pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      if entry.isGit:
        continue
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the git source is upstream's clap_mangen fork at the locked revision":
    let plan = parseVendorManifest(readFile(manifestPath))
    let git = plan.filterIt(it.isGit)
    check git.len == 1
    check git[0].name == "clap_mangen"
    check git[0].version == "0.2.31"
    check git[0].gitSource.contains("github.com/pamburus/rust-clap.git")
    check git[0].gitCommit == "20f0ffd737581a5ebf7479d2174f2c197f25c94d"
    # It inherits workspace fields, so the vendor step needs the
    # de-inherited manifest committed beside this file.
    let override = here / "cargo-vendor-overrides" / "clap_mangen-0.2.31" /
      "Cargo.toml"
    check fileExists(override)
    check "workspace = true" notin readFile(override)

  test "neither hl nor a workspace member is vendored, and no crate twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.name != "hl"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the C-compiling crates are the documented ones":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    for crate in ["liblzma-sys", "zstd-sys", "psm", "ring", "cc"]:
      check crate in names
