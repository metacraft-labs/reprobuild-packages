## The `act` from-source recipe.
##
## The commit, the archive digest and the version stamp cannot be derived from
## one another: a bump that moved the commit and not the stamp would still
## compile and report the `VERSION` file's stale number. Each is read back
## below.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "act source recipe":
  test "pins the tag's commit as a git archive":
    let spec = registeredFetchSpec("actSource")
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/nektos/act.git"
    check spec.gitRevision == "9ae6f10002ba61c3af7112d2a2df1458e22d872a"
    check spec.gitRevision == ActCommit
    check spec.hashHex ==
      "11d6da07df5b9283c10a5b9f77384eeac8846bc4635b2c7bcc65e73fabdc8d7f"
    # A git archive has no top-level directory to strip.
    check spec.extractStrip == 0
    # The tree id is git-version independent; the archive digest is not.
    check ActTreeId.len == 40

  test "publishes the single command":
    let artifacts = registeredArtifacts("actSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "actSource"
    check artifacts[0].artifactName == "act"
    check artifacts[0].kind == dakExecutable

  test "declares one Go floor and no other build driver":
    let deps = registeredNativeBuildDeps("actSource")
    var goDeps = 0
    for dep in deps:
      if dep.startsWith("go"):
        inc goDeps
        # go.mod's `go 1.26.11` is the floor; it has no toolchain line.
        check dep == "go >=1.26.11"
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")
    # One Go floor, not two competing ones.
    check goDeps == 1

  test "realizes the same version the binary package fetches":
    # `packages/interfaces/act` pins the 0.2.99 release archives.
    check ActVersion == "0.2.99"
