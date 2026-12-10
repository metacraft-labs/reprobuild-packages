## The `lf` from-source recipe: a `git archive` of the r42 commit, the Go
## shape with cgo off, and upstream's release ldflags.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "lf source recipe":
  test "pins the r42 commit as a git archive":
    let spec = registeredFetchSpec("lfSource")
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/gokcehan/lf"
    check spec.gitRevision == "5b6c393d547970a264bd4f0a78fd6513227f8e10"
    check spec.hashHex ==
      "245f2ebf3bbf8d924763d0090c7110bc7a63298e187abe83295d4d083b8ea482"
    check spec.hashAlg == dshaSha256
    # A `git archive` stream has no top-level directory.
    check spec.extractStrip == 0
    let versions = registeredVersions("lfSource")
    check versions.len == 1
    check versions[0].version == "r42"
    check versions[0].sourceRevision == LfCommit

  test "publishes the single command":
    let artifacts = registeredArtifacts("lfSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "lfSource"
    check artifacts[0].artifactName == "lf"
    check artifacts[0].kind == dakExecutable

  test "declares a Go new enough for go.mod and no C toolchain":
    let deps = registeredNativeBuildDeps("lfSource")
    check "go >=1.25" in deps
    for dep in deps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")

  test "stamps the release the way upstream's build does":
    check LfLdflags == "-s -w -X main.gVersion=r42"
    check LfLdflags.endsWith(LfVersion)
