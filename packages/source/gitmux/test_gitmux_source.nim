## The `gitmux` from-source recipe: one pure-Go command from upstream's tag
## archive.
##
## The tag archive, the commit it names, the Go floor that go.mod's
## `toolchain` line sets and the version stamp cannot be derived from one
## another; each is read back below. The last suite runs a present build
## output.

import std/[os, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import ./repro

suite "gitmux source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("gitmuxSource")
    check spec.url ==
      "https://github.com/arl/gitmux/archive/refs/tags/v0.11.5.tar.gz"
    check spec.url == GitmuxSourceUrl
    check spec.url.contains("v" & GitmuxVersion)
    check spec.hashHex == GitmuxSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; the strip lands `go.mod` at `src/`.
    check spec.extractStrip == 1
    check GitmuxCommit.len == 40

  test "publishes the single command":
    let artifacts = registeredArtifacts("gitmuxSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "gitmuxSource"
    check artifacts[0].artifactName == "gitmux"
    check artifacts[0].kind == dakExecutable

  test "go is new enough for go.mod's toolchain line and is the only driver":
    var sawGo = false
    for dep in registeredNativeBuildDeps("gitmuxSource"):
      if dep.startsWith("go"):
        sawGo = true
        # `toolchain go1.24.5`: an older Go would download that toolchain
        # instead of building with the declared one.
        check dep.contains(">=1.24.5")
      for other in ["cargo", "cmake", "meson", "make", "autoconf"]:
        check not dep.startsWith(other)
    check sawGo

  test "declares git for run time":
    # gitmux reads the repository's status through `git`.
    check registeredRuntimeDeps("gitmuxSource") == @["git"]

  test "the version is stamped":
    # Unstamped, `gitmux -V` prints `<<development version>>`.
    check GitmuxLdflags == "-s -w -X main.version=" & GitmuxVersion

suite "gitmux build output":
  test "a present build output reports the pinned version":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "gitmux"
    if not fileExists(built):
      skip("no build output in this checkout; run `repro build packages/source/gitmux` first")
    else:
      let version = uncontrolledExecCmdEx(quoteShell(built) & " -V")
      check version.exitCode == 0
      check version.output.strip() == GitmuxVersion
