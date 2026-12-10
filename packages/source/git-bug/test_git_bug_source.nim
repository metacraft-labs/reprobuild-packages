## The `git-bug` from-source recipe: one pure-Go command from upstream's
## tag archive, without the web UI.
##
## The tag archive, the commit it names, the version stamp and the absent
## `webui` build tag cannot be derived from one another; each is read back
## below. The last suite runs a present build output.

import std/[os, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import ./repro

suite "git-bug source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("gitBugSource")
    check spec.url ==
      "https://github.com/git-bug/git-bug/archive/refs/tags/v0.12.0.tar.gz"
    check spec.url == GitBugSourceUrl
    check spec.url.contains("v" & GitBugVersion)
    check spec.hashHex == GitBugSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; the strip lands `go.mod` at `src/`.
    check spec.extractStrip == 1
    check GitBugCommit.len == 40

  test "publishes the single command":
    let artifacts = registeredArtifacts("gitBugSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "gitBugSource"
    check artifacts[0].artifactName == "git-bug"
    check artifacts[0].kind == dakExecutable

  test "go is new enough for go.mod and is the only driver":
    var sawGo = false
    for dep in registeredNativeBuildDeps("gitBugSource"):
      if dep.startsWith("go"):
        sawGo = true
        # `go 1.26.0` in go.mod.
        check dep.contains(">=1.26")
      # No pnpm or node: the web UI is not built (see the recipe).
      for other in ["cargo", "cmake", "meson", "make", "autoconf", "node",
                    "pnpm", "npm"]:
        check not dep.startsWith(other)
    check sawGo

  test "the build stamps the version and leaves the web UI out":
    # `git-bug version` prints `main.version`; without it the binary
    # reports `undefined`.
    check ("-X main.version=v" & GitBugVersion) in GitBugLdflags
    check GitBugLdflags.startsWith("-s -w ")
    # The `webui` tag embeds `webui/dist`, which the tag archive does not
    # hold; building with it would fail at compile time.
    check "webui" notin GitBugTags
    check GitBugTags.len == 0

suite "git-bug build output":
  test "a present build output reports the pinned version":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "git-bug"
    if not fileExists(built):
      skip("no build output in this checkout; run `repro build packages/source/git-bug` first")
    else:
      let version = uncontrolledExecCmdEx(quoteShell(built) & " version")
      check version.exitCode == 0
      check ("git-bug v" & GitBugVersion & " ") in version.output
