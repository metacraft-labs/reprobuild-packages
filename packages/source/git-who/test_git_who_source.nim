## The `git-who` from-source recipe.
##
## Three facts about this package cannot be derived from one another, and a
## bump that edited one and not the others would still compile: the archive
## comes from the GitHub tag, the main package is the module root, and the
## version upstream stamps at link time has to be passed by the recipe or
## the command reports `unknown unknown`. Each is read back below.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "git-who source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("gitWhoSource")
    check spec.url ==
      "https://github.com/sinclairtarget/git-who/archive/refs/tags/v1.3.tar.gz"
    check spec.hashHex ==
      "7af9950b8786a52e71e80457986f8b961064dc39923de1e330bc9fede42feef4"
    check spec.hashAlg == dshaSha256
    # A GitHub tag archive wraps its tree in one `git-who-1.3` directory;
    # without the strip `go.mod` would land a level too deep.
    check spec.extractStrip == 1

    let versions = registeredVersions("gitWhoSource")
    check versions.len == 1
    check versions[0].version == GitWhoVersion
    check versions[0].sourceRevision == "v" & GitWhoVersion

  test "publishes the single command":
    let artifacts = registeredArtifacts("gitWhoSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "gitWhoSource"
    check artifacts[0].artifactName == "git-who"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else to build, and git to run":
    # cgo is off in the constructor, so the Go toolchain is the whole build.
    let deps = registeredNativeBuildDeps("gitWhoSource")
    var sawGo = false
    for dep in deps:
      if dep.startsWith("go"):
        sawGo = true
      # The from-source-go convention declines a recipe that also names a
      # competing driver.
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")
      check not dep.startsWith("gcc")
    check sawGo
    check "go >=1.23" in registeredAuthoredNativeBuildDeps("gitWhoSource")
    check registeredRuntimeDeps("gitWhoSource") == @["git"]

  test "stamps the release's version and commit":
    # Upstream's Rakefile sets both from git, which a tarball does not
    # carry; `git-who --version` prints them as "<Version> <Commit>".
    check GitWhoLdflags == "-X main.Version=v1.3 -X main.Commit=aa656b0"
    check GitWhoLdflags.contains("main.Version=v" & GitWhoVersion)
    check registeredFetchSpec("gitWhoSource").url.contains(
      "/v" & GitWhoVersion & ".tar.gz")
