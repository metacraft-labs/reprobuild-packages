## The `ijq` from-source recipe.
##
## Three facts a bump has to move together: the Codeberg tag archive and its
## digest, the version the link stamps into `main.Version` (what `ijq -V`
## prints), and the run-time `jq` the command executes. Each is read back
## below.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "ijq source recipe":
  test "pins the Codeberg tag archive":
    let spec = registeredFetchSpec("ijqSource")
    check spec.url ==
      "https://codeberg.org/gpanders/ijq/archive/v1.4.2.tar.gz"
    check spec.hashHex ==
      "1c19df50facbf5374fbd6fc04edb20437e2605c712b592a8fb5dfed033fead5c"
    # The archive wraps its tree in one `ijq/` directory; without the strip
    # `go.mod` would land a level too deep.
    check spec.extractStrip == 1
    check IjqCommit.len == 40

  test "publishes the single command":
    let artifacts = registeredArtifacts("ijqSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "ijqSource"
    check artifacts[0].artifactName == "ijq"
    check artifacts[0].kind == dakExecutable

  test "realizes the same version the release archive fetches":
    check IjqVersion == "1.4.2"
    let versions = registeredVersions("ijqSource")
    check versions.len == 1
    check versions[0].version == IjqVersion
    check versions[0].sourceUrl == IjqSourceUrl

  test "declares go 1.26 and nothing else":
    let deps = registeredAuthoredNativeBuildDeps("ijqSource")
    check deps == @["go >=1.26"]
    # The from-source-go convention declines a recipe that also names a
    # competing driver, and cgo is off, so no C compiler either.
    for dep in deps:
      check not dep.startsWith("cargo")
      check not dep.startsWith("gcc")
      check not dep.startsWith("scdoc")

  test "runs jq at run time":
    check registeredRuntimeDeps("ijqSource") == @["jq"]
