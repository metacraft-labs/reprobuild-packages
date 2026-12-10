## The dnsproxy from-source recipe.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "dnsproxy source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("dnsproxySource")
    check spec.url ==
      "https://github.com/AdguardTeam/dnsproxy/archive/refs/tags/v0.86.0.tar.gz"
    check spec.url == DnsproxySourceUrl
    check spec.hashHex ==
      "74f7826938e4ebacb271a1adbbea00826863c62e4e2a8fe21c0c97e27f869537"
    check spec.hashHex == DnsproxySourceHash
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("dnsproxySource")
    check artifacts.len == 1
    check artifacts[0].packageName == "dnsproxySource"
    check artifacts[0].artifactName == "dnsproxy"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    let deps = registeredNativeBuildDeps("dnsproxySource")
    var sawGo = false
    for dep in deps:
      if dep.startsWith("go"):
        sawGo = true
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")
    check sawGo
    check registeredBuildDeps("dnsproxySource").len == 0
    check registeredRuntimeDeps("dnsproxySource").len == 0

  test "stamps the version package --version reads":
    # Upstream's `--version` prints `golibs/version`; a stamp anywhere else
    # leaves it empty.
    check "-X github.com/AdguardTeam/golibs/version.version=v0.86.0" in
      DnsproxyLdflags
    check "-X github.com/AdguardTeam/golibs/version.revision=" &
      DnsproxyCommit in DnsproxyLdflags
    check "-X github.com/AdguardTeam/golibs/version.committime=1790864581" in
      DnsproxyLdflags
    check "internal/version" notin DnsproxyLdflags

  test "realizes the same version the binary package fetches":
    # `packages/interfaces/dnsproxy` pins 0.86.0 for its release archives.
    let versions = registeredVersions("dnsproxySource")
    check versions.len == 1
    check versions[0].version == "0.86.0"
    check versions[0].sourceRevision == "v0.86.0"
