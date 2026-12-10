## The `nats-server` from-source recipe.
##
## The tag archive, the module's main package and the version stamp are
## independent facts: a bump that moved one and not the others would still
## compile. Each is read back below.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "nats-server source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("natsServerSource")
    check spec.url ==
      "https://github.com/nats-io/nats-server/archive/refs/tags/v2.15.3.tar.gz"
    check spec.hashHex ==
      "034a2a7535d67ae6f28962976a530dad1bd912dd2d9af05a3990f3b7e674008e"
    # The archive's single top-level directory is stripped so `go.mod`
    # lands at the extraction root.
    check spec.extractStrip == 1

  test "publishes the server command":
    let artifacts = registeredArtifacts("natsServerSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "natsServerSource"
    check artifacts[0].artifactName == "nats-server"
    check artifacts[0].kind == dakExecutable

  test "declares a Go 1.26 toolchain and no other driver":
    var sawGo = false
    for dep in registeredNativeBuildDeps("natsServerSource"):
      if dep.startsWith("go"):
        sawGo = true
        # go.mod declares `go 1.26.0`; an older toolchain refuses it.
        check dep.contains("1.26")
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("node")
    check sawGo

  test "stamps the release version and commit":
    check NatsServerLdflags.contains("server.serverVersion=v2.15.3")
    check NatsServerLdflags.contains("server.gitCommit=2a9066e")
    check NatsServerSourceUrl.contains("v" & NatsServerVersion)
