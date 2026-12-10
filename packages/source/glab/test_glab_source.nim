## The `glab` from-source recipe.
##
## The source archive, its digest and the version stamp cannot be derived from
## one another: a bump that edited the archive and not the stamp would still
## compile and report the wrong version. Each is read back below.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "glab source recipe":
  test "pins upstream's checksummed source archive":
    let spec = registeredFetchSpec("glabSource")
    check spec.kind == dfkTarball
    check spec.url == "https://gitlab.com/gitlab-org/cli/-/releases/" &
      "v1.138.0/downloads/glab_1.138.0_source.tar.gz"
    # Upstream's own checksum, from the release's `checksums.txt`.
    check spec.hashHex ==
      "9d94035b8f2e40c7a43bedc31db30ca35f3e7b46d59e19969c82ffc0716b8fda"
    # The archive has no top-level directory.
    check spec.extractStrip == 0

  test "publishes the single command":
    let artifacts = registeredArtifacts("glabSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "glabSource"
    check artifacts[0].artifactName == "glab"
    check artifacts[0].kind == dakExecutable

  test "declares one Go floor and no other build driver":
    let deps = registeredNativeBuildDeps("glabSource")
    var goDeps = 0
    for dep in deps:
      if dep.startsWith("go"):
        inc goDeps
        # go.mod's `go 1.27.0` is the floor.
        check dep == "go >=1.27"
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")
    # One Go floor, not two competing ones.
    check goDeps == 1

  test "realizes the same version the binary package fetches":
    # `packages/interfaces/glab` pins the 1.138.0 release archives.
    check GlabVersion == "1.138.0"
    check GlabCommit.len == 40
