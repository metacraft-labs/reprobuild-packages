## The `skopeo` from-source recipe.
##
## What has to hold, and what a careless bump could break while the recipe
## still compiles: the tag archive moved with the repository to
## `podman-container-tools`; the build stays cgo-free, which is what lets
## the recipe declare `go` and nothing else, and that rests on the three
## build tags that keep gpgme, btrfs and devicemapper out; and the command
## the recipe publishes is the one the `skopeo` interface names.

import std/[os, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/skopeo/repro as skopeoInterface

suite "skopeo source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("skopeoSource")
    check spec.url == "https://github.com/podman-container-tools/skopeo/" &
      "archive/refs/tags/v1.25.2.tar.gz"
    check spec.url == SkopeoSourceUrl
    check spec.hashHex == SkopeoSourceSha256
    # A GitHub tag archive wraps its tree in `skopeo-1.25.2/`.
    check spec.extractStrip == 1
    check SkopeoCommit.len == 40

  test "publishes the single command":
    let artifacts = registeredArtifacts("skopeoSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "skopeoSource"
    check artifacts[0].artifactName == "skopeo"
    check artifacts[0].kind == dakExecutable

  test "declares go, new enough for go.mod, and no C toolchain":
    var goDeps: seq[string] = @[]
    for dep in registeredNativeBuildDeps("skopeoSource"):
      if dep.startsWith("go ") or dep == "go":
        goDeps.add(dep)
      for other in ["gcc", "clang", "cc", "zig", "cargo", "cmake", "meson",
                    "gpgme", "lvm2", "btrfs"]:
        check not dep.startsWith(other)
    # go.mod says `go 1.26.0`, a minimum toolchain.
    check goDeps == @["go >=1.26"]

  test "the build is cgo-free, with the tags that keep the C libraries out":
    check SkopeoMainPackage == "./cmd/skopeo"
    # Without these, a cgo-free build of the vendored image and storage
    # libraries either fails or needs gpgme, btrfs or devicemapper headers.
    check "containers_image_openpgp" in SkopeoBuildTags
    check "exclude_graphdriver_btrfs" in SkopeoBuildTags
    check "exclude_graphdriver_devicemapper" in SkopeoBuildTags
    check SkopeoBuildTags.len == 3
    var code = ""
    for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
      if not line.strip().startsWith("#"): code.add(line & "\n")
    check "tags = SkopeoBuildTags" in code
    check "cgo = true" notin code
    check "staticCgo" notin code

suite "skopeo interface":
  test "names the command the recipe publishes":
    # Upstream publishes no binaries, so the interface has no archive to
    # pin; it names the command, and the recipe is what realizes it.
    let artifacts = registeredArtifacts("skopeo")
    check artifacts.len == 1
    check artifacts[0].artifactName == "skopeo"
    check artifacts[0].kind == dakExecutable
    for pkg in registeredPackages():
      if pkg.packageName == "skopeo":
        check pkg.tarballProvisioning.len == 0
