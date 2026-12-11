## The `ghq` from-source recipe: one pure-Go command from upstream's tag
## archive.
##
## The tag archive, the commit it names and the revision stamp cannot be
## derived from one another, and a bump that edited one and not the others
## would still compile; each is read back below. The last suite runs a
## present build output.

import std/[os, strutils, tempfiles, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import ./repro

suite "ghq source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("ghqSource")
    check spec.url ==
      "https://github.com/x-motemen/ghq/archive/refs/tags/v1.11.2.tar.gz"
    check spec.url == GhqSourceUrl
    check spec.url.contains("v" & GhqVersion)
    check spec.hashHex == GhqSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; the strip lands `go.mod` at `src/`.
    check spec.extractStrip == 1
    check GhqCommit.len == 40

  test "publishes the single command":
    let artifacts = registeredArtifacts("ghqSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "ghqSource"
    check artifacts[0].artifactName == "ghq"
    check artifacts[0].kind == dakExecutable

  test "go is new enough for go.mod and is the only driver":
    var sawGo = false
    for dep in registeredNativeBuildDeps("ghqSource"):
      if dep.startsWith("go"):
        sawGo = true
        # `go 1.26.0` in go.mod: an older Go would fetch 1.26 itself
        # instead of building with the declared toolchain.
        check dep.contains(">=1.26")
      # The from-source-go convention declines a recipe that also names a
      # competing driver.
      for other in ["cargo", "cmake", "meson", "make", "autoconf"]:
        check not dep.startsWith(other)
    check sawGo

  test "declares git for run time":
    # `ghq get` clones through `git`; other VCSs are left to `PATH`.
    check registeredRuntimeDeps("ghqSource") == @["git"]

  test "the revision stamp is the tag's short commit":
    # The version is a constant in main.go; `make build` stamps only
    # `main.revision`, and `ghq --version` prints both.
    check GhqLdflags == "-s -w -X main.revision=b9273dd"
    check GhqCommit.startsWith("b9273dd")

suite "ghq build output":
  test "a present build output reports the pinned version and lists an empty root":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "ghq"
    if not fileExists(built):
      skip("no build output in this checkout; run `repro build packages/source/ghq` first")
    else:
      let version = uncontrolledExecCmdEx(quoteShell(built) & " --version")
      check version.exitCode == 0
      check ("ghq version " & GhqVersion & " (rev:" & GhqCommit[0 ..< 7] &
        ")") in version.output
      let root = createTempDir("ghq-root-", "")
      try:
        let listed = uncontrolledExecCmdEx("GHQ_ROOT=" & quoteShell(root) &
          " " & quoteShell(built) & " list")
        check listed.exitCode == 0
        check listed.output.strip() == ""
      finally:
        removeDir(root)
