## Contract test for the `typescript` from-source recipe (TypeScript 7, the
## Go compiler). It checks the recipe's declarations, not a build.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "typescript source recipe":
  test "pins upstream's v7.0.2 tag archive":
    let spec = registeredFetchSpec("typescriptSource")
    check spec.url ==
      "https://github.com/microsoft/TypeScript/archive/refs/tags/v7.0.2.tar.gz"
    check spec.hashHex ==
      "8472f284b1465f5c4826a64c88853eccba667446f31a435ed1d0b28d373dbc0b"
    check spec.url.contains("v" & TypescriptVersion)

  test "extracts the tsc/ Go module at the source root":
    # `TypeScript-<ver>/tsc/go.mod` has to land at `src/go.mod`, where
    # go_package runs; one component would leave the JavaScript tree there.
    check registeredFetchSpec("typescriptSource").extractStrip == 2

  test "publishes the single tsc command":
    let artifacts = registeredArtifacts("typescriptSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "typescriptSource"
    check artifacts[0].artifactName == "tsc"
    check artifacts[0].kind == dakExecutable

  test "builds with Go 1.26 and no npm":
    var sawGo = false
    for dep in registeredNativeBuildDeps("typescriptSource"):
      if dep.startsWith("go "):
        sawGo = true
        check dep == "go >=1.26"
      check not dep.startsWith("node")
      check not dep.startsWith("npm")
      check not dep.startsWith("zig")
    check sawGo
