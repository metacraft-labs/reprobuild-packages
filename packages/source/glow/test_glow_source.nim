## The `glow` from-source recipe: the release source archive, the command,
## the Go toolchain and upstream's version stamping.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import ./repro

suite "glow source recipe":
  test "pins upstream's release source archive":
    let spec = registeredFetchSpec("glowSource")
    check spec.url ==
      "https://github.com/charmbracelet/glow/releases/download/v3.1.0/glow-3.1.0.tar.gz"
    check spec.hashHex ==
      "9a4156091df22c97655713d9d1215b4a106cea51740e72afac759330b7d485f2"
    # The archive has no wrapping directory; a strip would drop `go.mod`.
    check spec.extractStrip == 0

  test "publishes the glow command":
    let artifacts = registeredArtifacts("glowSource")
    check artifacts.mapIt(it.artifactName) == @["glow"]
    check artifacts[0].kind == dakExecutable

  test "declares go at go.mod's version and nothing else":
    let deps = registeredNativeBuildDeps("glowSource")
    check "go >=1.27.4" in deps
    for dep in deps:
      check not dep.startsWith("cargo")
      check not dep.startsWith("gcc")
      check not dep.startsWith("cmake")

  test "stamps the version the way upstream's release does":
    check GlowLdflags.contains("-X main.Version=" & GlowVersion)
    check GlowLdflags.contains("-X main.CommitSHA=" & GlowCommit)
    check GlowCommit.len == 40
