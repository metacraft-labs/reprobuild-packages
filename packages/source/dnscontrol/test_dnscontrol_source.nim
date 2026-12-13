## The DNSControl from-source recipe.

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

suite "dnscontrol source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("dnscontrolSource")
    check spec.url ==
      "https://github.com/DNSControl/dnscontrol/archive/refs/tags/v4.46.0.tar.gz"
    check spec.url == DnscontrolSourceUrl
    check spec.hashHex ==
      "8267bb9285291b06efa1d1aab872acb139e93d5a8186baac3e725847c6275250"
    check spec.hashHex == DnscontrolSourceHash
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("dnscontrolSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "dnscontrolSource"
    check artifacts[0].artifactName == "dnscontrol"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    let deps = registeredNativeBuildDeps("dnscontrolSource")
    var sawGo = false
    for dep in deps:
      if dep.startsWith("go"):
        sawGo = true
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")
    check sawGo
    check registeredBuildDeps("dnscontrolSource").len == 0
    check registeredRuntimeDeps("dnscontrolSource").len == 0

  test "stamps the version under the module's major-version path":
    # The module is `.../dnscontrol/v4`; a stamp on the path without `/v4`
    # names a package that does not exist and is silently dropped.
    check "-X github.com/DNSControl/dnscontrol/v4/pkg/version.version=4.46.0" in
      DnscontrolLdflags

  test "the build hands the stamps to go build":
    resetBuildActionRegistry()
    buildDnscontrolSourcePackage()
    let script = goBuildScript()
    checkpoint script
    check script.len > 0
    check ("-ldflags \"" & DnscontrolLdflags & "\"") in script

  test "realizes the same version the binary package fetches":
    # `packages/interfaces/dnscontrol` pins 4.46.0 for its release archives.
    let versions = registeredVersions("dnscontrolSource")
    check versions.len == 1
    check versions[0].version == "4.46.0"
    check versions[0].sourceRevision == "v4.46.0"
