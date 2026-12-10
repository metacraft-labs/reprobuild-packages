## The `yazi` from-source recipe: a `git archive` of the v26.9.1 commit, the
## `yazi-fm` workspace member, and the vendored crate closure of the tag's
## lock.

import std/[os, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "yazi source recipe":
  test "pins the v26.9.1 commit as a git archive":
    let spec = registeredFetchSpec("yaziSource")
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/sxyazi/yazi"
    check spec.gitRevision == "8dd895c695a5950330c2623eb43debf323b60654"
    check spec.hashHex ==
      "6b37883de148f9f9415eee01857350cdc6d70740a202892757ca898f99491a8e"
    check spec.hashAlg == dshaSha256
    check spec.extractStrip == 0
    let versions = registeredVersions("yaziSource")
    check versions.len == 1
    check versions[0].version == "26.9.1"
    check versions[0].sourceRevision == YaziCommit

  test "publishes yazi, from one cargo_package call":
    # One call per package: each emits the package's single fetch action, so
    # a second call (for `ya`) would duplicate that graph node.
    let artifacts = registeredArtifacts("yaziSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "yazi"
    check readFile(currentSourcePath().parentDir / "repro.nim").count(
      "cargo_package(") == 1
    for artifact in artifacts:
      check artifact.packageName == "yaziSource"
      check artifact.kind == dakExecutable

  test "declares the MSRV and the C toolchain the vendored libraries need":
    let deps = registeredNativeBuildDeps("yaziSource")
    check "cargo >=1.95" in deps
    check "rustc >=1.95" in deps
    check "gcc >=11" in deps
    # jemalloc runs its configure under sh and builds with make.
    check "make" in deps
    check "sh" in deps
    # No cmake, perl or OpenSSL in the closure.
    for dep in deps:
      check not dep.startsWith("cmake")
      check not dep.startsWith("perl")
      check not dep.startsWith("openssl")
    check registeredRuntimeDeps("yaziSource") == @["file"]

  test "carries upstream's jemalloc settings and a version stamp":
    let env = yaziBuildEnv()
    check ("JEMALLOC_SYS_WITH_LG_PAGE", "16") in env
    check ("JEMALLOC_SYS_WITH_MALLOC_CONF", "narenas:1") in env
    # yazi prints the first 8 characters; a shorter value would panic.
    for (k, v) in env:
      if k == "VERGEN_GIT_SHA":
        check v == YaziCommit
        check v.len >= 8
    check ("VERGEN_BUILD_DATE", "2026-09-01") in env

suite "yazi vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # The tag's Cargo.lock: 557 packages, 31 of them workspace members, so
    # 526 to vendor (525 from crates.io and one git source).
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 526

  test "no workspace member is in its own closure":
    # Every `yazi-*` package of the lock is a workspace member except
    # `yazi-prebuilt`, upstream's crates.io crate of prebuilt assets.
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      if entry.name.startsWith("yazi-"):
        check entry.name == "yazi-prebuilt"

  test "the one git source is the patched ratatui-core":
    let text = readFile(manifestPath)
    var gitLines: seq[string] = @[]
    for line in text.splitLines():
      if line.startsWith("git\t"):
        gitLines.add(line)
    check gitLines.len == 1
    check "yazi-rs/ratatui" in gitLines[0]
    check "dde5e05eccfe5b7cb7712b4bdf76edd0c2cd1f25" in gitLines[0]
    check gitLines[0].endsWith("ratatui-core-0.1.2")
