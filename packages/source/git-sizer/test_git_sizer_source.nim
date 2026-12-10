## The git-sizer from-source recipe: the tag archive, the release-version
## stamp, and git as its run-time dependency.

import std/[sequtils, unittest]

import repro_project_dsl
import ./repro

suite "git-sizer source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("gitSizerSource")
    check spec.url ==
      "https://github.com/github/git-sizer/archive/refs/tags/v1.6.0.tar.gz"
    check spec.hashHex == GitSizerSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "records the release it realizes":
    let versions = registeredVersions("gitSizerSource")
    check versions.len == 1
    check versions[0].version == GitSizerVersion
    check versions[0].sourceRevision == "v" & GitSizerVersion
    check versions[0].sourceUrl == GitSizerSourceUrl

  test "declares Go and no C toolchain; git at run time":
    check registeredAuthoredNativeBuildDeps("gitSizerSource") ==
      @["go >=1.17"]
    check registeredRuntimeDeps("gitSizerSource") == @["git"]

  test "stamps the release version the release archive's binary reports":
    check GitSizerLdflags == "-s -w -X main.ReleaseVersion=1.6.0"

  test "publishes the git-sizer command":
    let artifacts = registeredArtifacts("gitSizerSource")
    check artifacts.mapIt(it.artifactName) == @["git-sizer"]
    check artifacts[0].kind == dakExecutable
