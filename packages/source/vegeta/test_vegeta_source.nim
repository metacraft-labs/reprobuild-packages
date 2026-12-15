## The `vegeta` from-source recipe: one pure-Go command from upstream's tag
## archive.
##
## The tag archive, the commit it names and the three version stamps cannot
## be derived from one another, and a bump that edited one and not the
## others would still compile; each is read back below. The last suite runs
## a present build output.

import std/[os, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import ./repro

suite "vegeta source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("vegetaSource")
    check spec.url ==
      "https://github.com/tsenart/vegeta/archive/refs/tags/v12.13.0.tar.gz"
    check spec.url == VegetaSourceUrl
    check spec.url.contains("v" & VegetaVersion)
    check spec.hashHex ==
      "4a360c815f5a8bdcae6db184860788696bb1c63d6999cc676e47690fc8b659e5"
    # The archive's single top-level directory is stripped so `go.mod`
    # lands at the extraction root.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("vegetaSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "vegetaSource"
    check artifacts[0].artifactName == "vegeta"
    check artifacts[0].kind == dakExecutable

  test "go is new enough for go.mod and is the only driver":
    var sawGo = false
    for dep in registeredNativeBuildDeps("vegetaSource"):
      if dep.startsWith("go"):
        sawGo = true
        # go.mod declares `go 1.22`; the recipe asks for 1.26 so that the
        # provisioning modes build with the same Go release.
        check dep.contains(">=1.26")
      for other in ["cargo", "cmake", "meson", "make", "autoconf", "node"]:
        check not dep.startsWith(other)
    check sawGo

  test "stamps the released tag, its commit and the commit's time":
    # The tag commit, not the parent the Go module proxy cached as v12.13.0.
    check VegetaCommit == "507c4f028fbad80168f3b734dab9530d3aabfefa"
    check VegetaLdflags ==
      "-s -w -X main.Version=v12.13.0" &
        " -X main.Commit=507c4f028fbad80168f3b734dab9530d3aabfefa" &
        " -X main.Date=2025-10-31T11:29:56Z+0000"

suite "vegeta build output":
  test "a present build output reports its stamps and runs an attack":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "vegeta"
    if not fileExists(built):
      skip("no build output in this checkout; run `repro build packages/source/vegeta` first")
    else:
      let version = uncontrolledExecCmdEx(quoteShell(built) & " -version")
      check version.exitCode == 0
      check "Version: v" & VegetaVersion in version.output
      check "Commit: " & VegetaCommit in version.output
      check "Date: " & VegetaCommitDate in version.output
      # Five requests at a port nothing listens on: every one fails to
      # connect, and the report still counts all five.
      let attack = uncontrolledExecCmdEx("echo 'GET http://127.0.0.1:9/' | " &
        quoteShell(built) & " attack -rate=5 -duration=1s | " &
        quoteShell(built) & " report -type=json")
      check attack.exitCode == 0
      check "\"requests\":5" in attack.output
