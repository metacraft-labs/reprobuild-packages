## The `sesh` from-source recipe: the tag archive, the Go toolchain floor
## its `go.mod` sets, and the one command it publishes.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "sesh source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("seshSource")
    check spec.url ==
      "https://github.com/joshmedeski/sesh/archive/refs/tags/v2.36.0.tar.gz"
    check spec.hashHex == SeshSourceSha256
    check spec.hashHex ==
      "ac614cd0ea6c73b984c06524c2c75add0e60dd9700a76b7b50c20ab0a5eee32a"
    check spec.kind == dfkTarball
    # One `sesh-2.36.0/` wrapper; without the strip `go.mod` would land a
    # level too deep and the module would not be found.
    check spec.extractStrip == 1
    let versions = registeredVersions("seshSource")
    check versions.len == 1
    check versions[0].version == SeshVersion
    check versions[0].sourceRevision == "v" & SeshVersion
    check spec.url.contains("v" & SeshVersion)

  test "publishes the single command":
    let artifacts = registeredArtifacts("seshSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "seshSource"
    check artifacts[0].artifactName == "sesh"
    check artifacts[0].kind == dakExecutable

  test "declares go at the floor go.mod sets, and nothing else":
    # `go 1.26.0` in go.mod: an older toolchain refuses the module, so the
    # range must not admit one. cgo is off, so no C compiler appears.
    check registeredAuthoredNativeBuildDeps("seshSource") == @["go >=1.26"]
    for dep in registeredNativeBuildDeps("seshSource"):
      check not dep.startsWith("gcc")
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")

  test "names the programs it drives at run time":
    let runtime = registeredRuntimeDeps("seshSource")
    check "tmux" in runtime
    check "zoxide" in runtime
