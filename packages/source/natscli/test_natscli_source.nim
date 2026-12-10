## The `natscli` from-source recipe.
##
## The repository is `natscli`, the command is `nats` and it lives under
## `./nats`: three names a bump has to keep apart. Each is read back below.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "natscli source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("natscliSource")
    check spec.url ==
      "https://github.com/nats-io/natscli/archive/refs/tags/v0.5.2.tar.gz"
    check spec.hashHex ==
      "6a735b879a19a7abaa4b45e512f23ddb7df6e8f1cd14b32091cd8568e4e94f63"
    check spec.extractStrip == 1

  test "publishes the nats command":
    let artifacts = registeredArtifacts("natscliSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "natscliSource"
    check artifacts[0].artifactName == "nats"
    check artifacts[0].kind == dakExecutable

  test "declares a Go 1.26 toolchain and no other driver":
    var sawGo = false
    for dep in registeredNativeBuildDeps("natscliSource"):
      if dep.startsWith("go"):
        sawGo = true
        check dep.contains("1.26")
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("node")
    check sawGo

  test "stamps the version nats --version prints":
    # Without it a build from a tag archive reports `(devel)`.
    check NatscliLdflags == "-X main.version=0.5.2"
