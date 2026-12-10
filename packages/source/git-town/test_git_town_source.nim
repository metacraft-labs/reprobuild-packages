## The git-town from-source recipe: the tag archive, the Go it requires,
## module mode, and git as its run-time dependency.

import std/[sequtils, unittest]

import repro_project_dsl
import ./repro

suite "git-town source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("gitTownSource")
    check spec.url ==
      "https://github.com/git-town/git-town/archive/refs/tags/v24.2.0.tar.gz"
    check spec.hashHex == GitTownSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "records the release it realizes":
    let versions = registeredVersions("gitTownSource")
    check versions.len == 1
    check versions[0].version == GitTownVersion
    check versions[0].sourceRevision == "v" & GitTownVersion
    check versions[0].sourceUrl == GitTownSourceUrl

  test "declares the Go go.mod requires and no C toolchain; git at run time":
    check registeredAuthoredNativeBuildDeps("gitTownSource") ==
      @["go >=1.27"]
    check registeredRuntimeDeps("gitTownSource") == @["git"]

  test "builds in module mode with upstream's release flags":
    check ("GOWORK", "off") in @GitTownBuildEnv
    check GitTownLdflags == "-s -w"

  test "publishes the git-town command":
    let artifacts = registeredArtifacts("gitTownSource")
    check artifacts.mapIt(it.artifactName) == @["git-town"]
    check artifacts[0].kind == dakExecutable
