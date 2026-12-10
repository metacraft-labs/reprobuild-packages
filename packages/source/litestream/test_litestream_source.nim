## The `litestream` from-source recipe: the pinned commit, a pure-Go build of
## the one command, and upstream's version stamp.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "litestream source recipe":
  test "pins the release commit as a git archive":
    let spec = registeredFetchSpec("litestreamSource")
    check spec.url == "https://github.com/benbjohnson/litestream"
    check spec.gitRevision == LitestreamCommit
    check spec.gitRevision.len == 40
    check spec.hashHex == LitestreamArchiveSha256
    check spec.extractStrip == 0

  test "publishes the single command":
    let artifacts = registeredArtifacts("litestreamSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "litestream"
    check artifacts[0].kind == dakExecutable

  test "declares go and git, and no C compiler":
    # modernc.org/sqlite is pure Go; a C compiler here would be an
    # undeclared cgo dependency creeping in.
    let deps = registeredNativeBuildDeps("litestreamSource")
    check "go >=1.26" in deps
    check "git" in deps
    for dep in deps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("zig")
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")

  test "stamps the release version the way upstream's build does":
    check "-X main.Version=0.5.20" in LitestreamLdflags
