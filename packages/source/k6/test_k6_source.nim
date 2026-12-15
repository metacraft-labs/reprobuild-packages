## The `k6` from-source recipe: one pure-Go command from upstream's tag
## archive.
##
## The tag archive and the version it carries are independent facts: a bump
## that moved the URL and not the digest would still compile. Each is read
## back below. The last suite runs a present build output.

import std/[os, strutils, tempfiles, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import ./repro

suite "k6 source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("k6Source")
    check spec.url ==
      "https://github.com/grafana/k6/archive/refs/tags/v2.4.0.tar.gz"
    check spec.url == K6SourceUrl
    check spec.url.contains("v" & K6Version)
    check spec.hashHex ==
      "0eb3c64b3debee94d46a19ae895c10de6385b5f4b2a2c24956d49aabc1808bd1"
    # The archive's single top-level directory is stripped so `go.mod`
    # lands at the extraction root.
    check spec.extractStrip == 1
    check K6Commit == "dd9395906d48437a8d7ab53e309afa47ad8d67e0"

  test "publishes the single command":
    let artifacts = registeredArtifacts("k6Source")
    check artifacts.len == 1
    check artifacts[0].packageName == "k6Source"
    check artifacts[0].artifactName == "k6"
    check artifacts[0].kind == dakExecutable

  test "go is new enough for go.mod and is the only driver":
    var sawGo = false
    for dep in registeredNativeBuildDeps("k6Source"):
      if dep.startsWith("go"):
        sawGo = true
        # go.mod declares `go 1.26.0`; an older toolchain refuses it.
        check dep.contains(">=1.26")
      # k6's JavaScript runtime is Go; there is no npm step.
      for other in ["cargo", "cmake", "meson", "make", "autoconf", "node"]:
        check not dep.startsWith(other)
    check sawGo

suite "k6 build output":
  test "a present build output reports the pinned version and runs a script":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "k6"
    if not fileExists(built):
      skip("no build output in this checkout; run `repro build packages/source/k6` first")
    else:
      let version = uncontrolledExecCmdEx(quoteShell(built) & " version")
      check version.exitCode == 0
      check ("k6 v" & K6Version & " ") in version.output
      # One iteration of a script that makes no request; the usage report
      # is off, so nothing leaves the machine.
      let dir = createTempDir("k6-run-", "")
      try:
        let script = dir / "script.js"
        writeFile(script,
          "export default function () { console.log('k6-script-ran'); }\n")
        let run = uncontrolledExecCmdEx("K6_NO_USAGE_REPORT=true " &
          quoteShell(built) & " run --quiet --iterations 1 --vus 1 " &
          quoteShell(script))
        check run.exitCode == 0
        check "k6-script-ran" in run.output
      finally:
        removeDir(dir)
