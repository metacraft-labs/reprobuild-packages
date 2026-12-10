## The gitleaks from-source recipe: the tag archive, the module path the
## version is stamped through (which is not the repository's), and the RE2
## option.

import std/[sequtils, unittest]

import repro_project_dsl
import ./repro

suite "gitleaks source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("gitleaksSource")
    check spec.url ==
      "https://github.com/gitleaks/gitleaks/archive/refs/tags/v8.30.1.tar.gz"
    check spec.hashHex == GitleaksSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "records the release it realizes":
    let versions = registeredVersions("gitleaksSource")
    check versions.len == 1
    check versions[0].version == GitleaksVersion
    check versions[0].sourceRevision == "v" & GitleaksVersion
    check versions[0].sourceUrl == GitleaksSourceUrl

  test "declares Go and no C toolchain; git at run time":
    let deps = registeredAuthoredNativeBuildDeps("gitleaksSource")
    check deps == @["go >=1.24.11"]
    check registeredRuntimeDeps("gitleaksSource") == @["git"]

  test "stamps the version through the module path go.mod declares":
    # The repository is gitleaks/gitleaks, the module is still
    # zricethezav/gitleaks/v8; an -X against the repository path would be
    # silently ignored by the linker and `gitleaks version` would print the
    # placeholder.
    check GitleaksLdflags ==
      "-s -w -X=github.com/zricethezav/gitleaks/v8/version.Version=8.30.1"

  test "publishes the gitleaks command":
    let artifacts = registeredArtifacts("gitleaksSource")
    check artifacts.mapIt(it.artifactName) == @["gitleaks"]
    check artifacts[0].kind == dakExecutable

  test "the re2Regex option is registered, off by default, and selects the tag":
    check GitleaksRe2RegexConfigKey in registeredConfigKeys()
    check not gitleaksRe2RegexRequested()
    check gitleaksBuildTags().len == 0
    check gitleaksBuildTags(true) == @["gore2regex"]
