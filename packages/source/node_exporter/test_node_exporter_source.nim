## The `node_exporter` from-source recipe: one pure-Go command from
## upstream's tag archive.
##
## The tag archive, the commit it names and the version stamps cannot be
## derived from one another, and a bump that edited one and not the others
## would still compile; each is read back below. The last suite runs a
## present build output.

import std/[httpclient, os, osproc, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import ./repro

suite "node_exporter source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("nodeExporterSource")
    check spec.url ==
      "https://github.com/prometheus/node_exporter/archive/refs/tags/v1.13.1.tar.gz"
    check spec.url == NodeExporterSourceUrl
    check spec.url.contains("v" & NodeExporterVersion)
    check spec.hashHex ==
      "329f02a71a0bb007e7e700f12ff724b019415730fb60bdf724bf2b28f3d5f223"
    # The archive's single top-level directory is stripped so `go.mod`
    # lands at the extraction root.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("nodeExporterSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "nodeExporterSource"
    check artifacts[0].artifactName == "node_exporter"
    check artifacts[0].kind == dakExecutable

  test "go is new enough for go.mod and is the only driver":
    var sawGo = false
    for dep in registeredNativeBuildDeps("nodeExporterSource"):
      if dep.startsWith("go"):
        sawGo = true
        # go.mod declares `go 1.26.0`; an older toolchain refuses it.
        check dep.contains(">=1.26")
      for other in ["cargo", "cmake", "meson", "make", "autoconf", "node"]:
        check not dep.startsWith(other)
    check sawGo

  test "stamps the release, its commit and the commit's time":
    check NodeExporterCommit == "0192dd896337e6eeb5935024cd5d8aec431caf3a"
    check NodeExporterLdflags.startsWith("-s -w ")
    for stamp in [
        "github.com/prometheus/common/version.Version=1.13.1",
        "github.com/prometheus/common/version.Revision=" & NodeExporterCommit,
        "github.com/prometheus/common/version.Branch=HEAD",
        "github.com/prometheus/common/version.BuildUser=reprobuild",
        "github.com/prometheus/common/version.BuildDate=20261119-17:31:41"]:
      check ("-X " & stamp) in NodeExporterLdflags

  test "is declared for Linux only":
    # Upstream builds its macOS releases with cgo; with cgo off, as
    # `go_package` builds it, the tree does not compile for darwin.
    let declared = declaredPackagePlatforms("nodeExporterSource")
    check declared.declared
    check declared.platforms.len == 1
    for p in declared.platforms:
      check p.os == "linux"
      check p.cpu in ["", "any"]
    check "Linux" in declared.message

suite "node_exporter build output":
  test "a present build output reports its stamps and serves metrics":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "node_exporter"
    if not fileExists(built):
      skip("no build output in this checkout; run `repro build packages/source/node_exporter` first")
    else:
      let version = uncontrolledExecCmdEx(quoteShell(built) & " --version")
      check version.exitCode == 0
      check ("node_exporter, version " & NodeExporterVersion &
        " (branch: HEAD, revision: " & NodeExporterCommit & ")") in
        version.output
      check ("build date:       " & NodeExporterBuildDate) in version.output
      # Serve on a loopback port, read one scrape, then stop the server.
      let server = startProcess(built,
        args = ["--web.listen-address=127.0.0.1:19111"],
        options = {poStdErrToStdOut})
      try:
        var scrape = ""
        for attempt in 0 ..< 50:
          let client = newHttpClient(timeout = 2000)
          try:
            scrape = client.getContent("http://127.0.0.1:19111/metrics")
            break
          except CatchableError:
            sleep(100)
          finally:
            client.close()
        check "node_exporter_build_info{" in scrape
        check "node_cpu_seconds_total{" in scrape
      finally:
        server.terminate()
        discard server.waitForExit()
        server.close()
