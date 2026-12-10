## The `gh` from-source recipe.
##
## The commit, the archive digest and the version stamp cannot be derived from
## one another: a bump that moved the commit and not the stamp would still
## compile and report the wrong version. Each is read back below.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "gh source recipe":
  test "pins the tag's commit as a git archive":
    let spec = registeredFetchSpec("ghSource")
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/cli/cli.git"
    check spec.gitRevision == "9171e63e7e6028db976bd064d9f65ce62c93d2ff"
    check spec.gitRevision == GhCommit
    check spec.hashHex ==
      "7ffc28ecfad1c1ddde432fe6019b20def1517700f609c50169072a6de52b48c1"
    # A git archive has no top-level directory to strip.
    check spec.extractStrip == 0
    # The tree id is git-version independent; the archive digest is not.
    check GhTreeId.len == 40

  test "publishes the single command":
    let artifacts = registeredArtifacts("ghSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "ghSource"
    check artifacts[0].artifactName == "gh"
    check artifacts[0].kind == dakExecutable

  test "declares one Go floor and no other build driver":
    let deps = registeredNativeBuildDeps("ghSource")
    var goDeps = 0
    for dep in deps:
      if dep.startsWith("go"):
        inc goDeps
        # go.mod's `go 1.27.0` is the floor.
        check dep == "go >=1.27"
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")
    # One Go floor, not two competing ones.
    check goDeps == 1

  test "stamps the release it pins":
    check GhVersion == "2.106.1"
    check GhCommitDate == "2026-12-03"
    check registeredFetchSpec("ghSource").gitRevision == GhCommit
