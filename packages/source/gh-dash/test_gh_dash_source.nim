## The `gh-dash` from-source recipe: one pure-Go command from upstream's
## tag archive.
##
## The tag archive, the commit it names, the Go floor and the module path
## the version stamp needs cannot be derived from one another; each is read
## back below. The last suite runs a present build output.

import std/[os, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import ./repro

suite "gh-dash source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("ghDashSource")
    check spec.url ==
      "https://github.com/dlvhdr/gh-dash/archive/refs/tags/v4.25.2.tar.gz"
    check spec.url == GhDashSourceUrl
    check spec.url.contains("v" & GhDashVersion)
    check spec.hashHex == GhDashSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; the strip lands `go.mod` at `src/`.
    check spec.extractStrip == 1
    check GhDashCommit.len == 40

  test "publishes the single command":
    let artifacts = registeredArtifacts("ghDashSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "ghDashSource"
    check artifacts[0].artifactName == "gh-dash"
    check artifacts[0].kind == dakExecutable

  test "go is new enough for go.mod and is the only driver":
    var sawGo = false
    for dep in registeredNativeBuildDeps("ghDashSource"):
      if dep.startsWith("go"):
        sawGo = true
        # `go 1.25.8` in go.mod; the catalog's Go 1.25.4 is too old for it.
        check dep.contains(">=1.25.8")
      for other in ["cargo", "cmake", "meson", "make", "autoconf"]:
        check not dep.startsWith(other)
    check sawGo

  test "the version stamp names the v4 module path":
    # The module is `github.com/dlvhdr/gh-dash/v4`. `-X` with a path that
    # lacks `/v4` sets nothing, and the binary would report `dev`.
    check GhDashVersionVar == "github.com/dlvhdr/gh-dash/v4/cmd.Version"
    check ("-X " & GhDashVersionVar & "=" & GhDashVersion) in GhDashLdflags
    check GhDashLdflags.startsWith("-s -w ")

suite "gh-dash build output":
  test "a present build output reports the pinned version":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "gh-dash"
    if not fileExists(built):
      skip("no build output in this checkout; run `repro build packages/source/gh-dash` first")
    else:
      let version = uncontrolledExecCmdEx(quoteShell(built) & " --version")
      check version.exitCode == 0
      check ("version " & GhDashVersion) in version.output
