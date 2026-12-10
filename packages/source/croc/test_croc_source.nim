## The `croc` from-source recipe.
##
## The source tarball, the Go floor and the release interface's version are
## three facts a version bump has to move together; each is read back here.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "croc source recipe":
  test "pins upstream's source tarball by its published checksum":
    let spec = registeredFetchSpec("crocSource")
    check spec.url == "https://github.com/schollz/croc/releases/download/" &
      "v11.2.2/croc_v11.2.2_src.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "698bdccf2aaeff3142371407f8f1b1f07a0065ccc50676ce06ff4cbc330eda2d"
    # One `croc-v11.2.2/` directory wraps the tree.
    check spec.extractStrip == 1

  test "publishes the single croc command":
    let artifacts = registeredArtifacts("crocSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "crocSource"
    check artifacts[0].artifactName == "croc"
    check artifacts[0].kind == dakExecutable

  test "declares a Go that satisfies go.mod and nothing else":
    let deps = registeredNativeBuildDeps("crocSource")
    var goDep = ""
    for dep in deps:
      if dep.startsWith("go"):
        goDep = dep
      # A competing driver would make the from-source-go convention decline
      # the recipe; a C compiler would mean cgo crept in.
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("gcc")
      # The source tarball holds an empty `.git` skeleton; with `git` on
      # PATH, `go build`'s default VCS stamping fails on it.
      check not dep.startsWith("git")
    # `go.mod` of 11.2.2 says `go 1.26.0`; a lower floor would let a Go
    # that refuses the module (GOTOOLCHAIN=local) satisfy the declaration.
    check goDep == "go >=1.26"

  test "builds with upstream's release tags and ldflags":
    check CrocBuildTags == @["netgo", "osusergo"]
    check CrocLdflags == "-s -w"

  test "realizes the same version the release archives carry":
    check CrocVersion == "11.2.2"
    check registeredFetchSpec("crocSource").url.contains("v" & CrocVersion)
