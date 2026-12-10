## The blocky from-source recipe.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "blocky source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("blockySource")
    check spec.url ==
      "https://github.com/0xERR0R/blocky/archive/refs/tags/v0.36.0.tar.gz"
    check spec.url == BlockySourceUrl
    check spec.hashHex ==
      "98b613b88c2b960b091ebfa7c3622a325e47528da6c636d313efdf183a8bd254"
    check spec.hashHex == BlockySourceHash
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("blockySource")
    check artifacts.len == 1
    check artifacts[0].packageName == "blockySource"
    check artifacts[0].artifactName == "blocky"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    let deps = registeredNativeBuildDeps("blockySource")
    var sawGo = false
    for dep in deps:
      if dep.startsWith("go"):
        sawGo = true
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")
    check sawGo
    check registeredBuildDeps("blockySource").len == 0
    check registeredRuntimeDeps("blockySource").len == 0

  test "stamps the release and a fixed build time":
    # `blocky version` prints these; unstamped they read `undefined`.
    check "-X github.com/0xERR0R/blocky/util.Version=v0.36.0" in BlockyLdflags
    check "-X github.com/0xERR0R/blocky/util.BuildTime=20261109-201212" in
      BlockyLdflags

  test "realizes the same version the binary package fetches":
    # `packages/interfaces/blocky` pins 0.36.0 for its release archives.
    let versions = registeredVersions("blockySource")
    check versions.len == 1
    check versions[0].version == "0.36.0"
    check versions[0].sourceRevision == "v0.36.0"
