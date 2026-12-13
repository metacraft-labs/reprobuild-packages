## The `q-dns` from-source recipe: the package is `q-dns`, the command `q`.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

proc goBuildScript(): string =
  ## The shell text of the recipe's `go build` action.
  for action in registeredBuildActions():
    if action.id.startsWith("go-build-"):
      for arg in action.call.arguments:
        if "go build " in arg.encodedValue:
          return arg.encodedValue
  ""

suite "q-dns source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("qDnsSource")
    check spec.url ==
      "https://github.com/natesales/q/archive/refs/tags/v0.19.12.tar.gz"
    check spec.url == QDnsSourceUrl
    check spec.hashHex ==
      "1f56ebfb93fd380dee734cca9227149de2491c49db7b2c0f21019fd463081e4c"
    check spec.hashHex == QDnsSourceHash
    check spec.extractStrip == 1

  test "publishes the command as q":
    let artifacts = registeredArtifacts("qDnsSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "qDnsSource"
    check artifacts[0].artifactName == "q"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    let deps = registeredNativeBuildDeps("qDnsSource")
    var sawGo = false
    for dep in deps:
      if dep.startsWith("go"):
        sawGo = true
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")
    check sawGo
    check registeredBuildDeps("qDnsSource").len == 0
    check registeredRuntimeDeps("qDnsSource").len == 0

  test "stamps the release, its commit and the commit date":
    # Without these `q --version` reports the module's zero values.
    check "-X main.version=0.19.12" in QDnsLdflags
    check "-X main.commit=" & QDnsCommit in QDnsLdflags
    check "-X main.date=2026-02-27T04:43:52Z" in QDnsLdflags

  test "the build hands the stamps to go build":
    resetBuildActionRegistry()
    buildQDnsSourcePackage()
    let script = goBuildScript()
    checkpoint script
    check script.len > 0
    check ("-ldflags \"" & QDnsLdflags & "\"") in script

  test "realizes the same version the binary package fetches":
    # `packages/interfaces/q-dns` pins 0.19.12 for its release archives.
    let versions = registeredVersions("qDnsSource")
    check versions.len == 1
    check versions[0].version == "0.19.12"
    check versions[0].sourceRevision == "v0.19.12"
