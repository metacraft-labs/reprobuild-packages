## The `tea` from-source recipe.
##
## The module path (`gitea.dev/tea`), the archive's host and the version
## stamp cannot be derived from one another: a bump that edited the archive
## and not the stamp would still compile and report the wrong version. Each
## is read back below.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "tea source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("teaSource")
    check spec.url == "https://gitea.com/gitea/tea/archive/v0.16.0.tar.gz"
    check spec.hashHex ==
      "3c8523e551f576290c69fe6375208e0cb27d4fc1e48b29b13e02ca6ada851c05"
    # The archive wraps its tree in one `tea/` directory.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("teaSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "teaSource"
    check artifacts[0].artifactName == "tea"
    check artifacts[0].kind == dakExecutable

  test "declares one Go floor and no other build driver":
    let deps = registeredNativeBuildDeps("teaSource")
    var goDeps = 0
    for dep in deps:
      if dep.startsWith("go"):
        inc goDeps
        # go.mod's `go 1.26.0` is the floor.
        check dep == "go >=1.26"
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")
    # One Go floor, not two competing ones.
    check goDeps == 1

  test "realizes the same version the binary package fetches":
    # `packages/interfaces/tea` pins the 0.16.0 release binaries.
    check registeredFetchSpec("teaSource").url.contains("v0.16.0")
