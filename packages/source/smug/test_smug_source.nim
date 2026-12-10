## The `smug` from-source recipe: the tag archive, the Go toolchain floor
## its `go.mod` sets, and the one command it publishes.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "smug source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("smugSource")
    check spec.url ==
      "https://github.com/ivaaaan/smug/archive/refs/tags/v0.3.19.tar.gz"
    check spec.hashHex == SmugSourceSha256
    check spec.hashHex ==
      "d1c43d84b5293cff1982437937367813f34cc1508d44da723b28649999147e3e"
    check spec.kind == dfkTarball
    # One `smug-0.3.19/` wrapper around the module root.
    check spec.extractStrip == 1
    let versions = registeredVersions("smugSource")
    check versions.len == 1
    check versions[0].version == SmugVersion
    check versions[0].sourceRevision == "v" & SmugVersion
    check spec.url.contains("v" & SmugVersion)

  test "publishes the single command":
    let artifacts = registeredArtifacts("smugSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "smugSource"
    check artifacts[0].artifactName == "smug"
    check artifacts[0].kind == dakExecutable

  test "declares go at the floor go.mod sets, and nothing else":
    check registeredAuthoredNativeBuildDeps("smugSource") == @["go >=1.26"]
    for dep in registeredNativeBuildDeps("smugSource"):
      check not dep.startsWith("gcc")
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")

  test "names the programs it drives at run time":
    let runtime = registeredRuntimeDeps("smugSource")
    check "tmux" in runtime
    check "git" in runtime
