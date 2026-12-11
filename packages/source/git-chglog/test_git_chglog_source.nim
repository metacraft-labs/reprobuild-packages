## The `git-chglog` from-source recipe: one pure-Go command from upstream's
## tag archive.
##
## The tag archive, the commit it names, the command's package path and
## the version stamp cannot be derived from one another; each is read back
## below. The last suite runs a present build output.

import std/[os, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import ./repro

suite "git-chglog source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("gitChglogSource")
    check spec.url ==
      "https://github.com/git-chglog/git-chglog/archive/refs/tags/v0.15.4.tar.gz"
    check spec.url == GitChglogSourceUrl
    check spec.url.contains("v" & GitChglogVersion)
    check spec.hashHex == GitChglogSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; the strip lands `go.mod` at `src/`.
    check spec.extractStrip == 1
    check GitChglogCommit.len == 40

  test "publishes the single command":
    let artifacts = registeredArtifacts("gitChglogSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "gitChglogSource"
    check artifacts[0].artifactName == "git-chglog"
    check artifacts[0].kind == dakExecutable

  test "go is declared and is the only driver":
    var sawGo = false
    for dep in registeredNativeBuildDeps("gitChglogSource"):
      if dep.startsWith("go"):
        sawGo = true
        # go.mod asks only for `go 1.19`, a language floor; the recipe asks
        # for 1.26 so tarball mode never picks an out-of-support Go.
        check dep == "go >=1.26"
      for other in ["cargo", "cmake", "meson", "make", "autoconf"]:
        check not dep.startsWith(other)
    check sawGo

  test "declares git for run time":
    # git-chglog reads tags and commits through `git`; nothing else at run time.
    check registeredRuntimeDeps("gitChglogSource") == @["git"]

  test "the command is under cmd/ and its version is stamped":
    # The module root is the library; `go build .` there makes no binary.
    check GitChglogMainPackage == "./cmd/git-chglog"
    # The variable is lower-case `version`; `-X main.Version` would set
    # nothing, and `--version` would then run the changelog action instead.
    check ("-X main.version=" & GitChglogVersion) in GitChglogLdflags
    check "main.Version" notin GitChglogLdflags
    check GitChglogLdflags.startsWith("-s -w ")

suite "git-chglog build output":
  test "a present build output reports the pinned version":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "git-chglog"
    if not fileExists(built):
      skip("no build output in this checkout; run `repro build packages/source/git-chglog` first")
    else:
      let version = uncontrolledExecCmdEx(quoteShell(built) & " --version")
      check version.exitCode == 0
      check ("git-chglog version " & GitChglogVersion) in version.output
