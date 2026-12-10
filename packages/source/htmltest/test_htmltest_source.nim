## The `htmltest` from-source recipe, and its agreement with the
## release-archive interface.
##
## The tarball comes from the GitHub tag, the version reaches the binary
## only through the `-X main.version` stamp, and the recipe is a second
## realization of `packages/interfaces/htmltest`, so the two must publish
## the same command at the same version.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/htmltest/repro as htmltestInterface

proc commandLines(): seq[string] =
  ## Every argument value the registered build actions carry.
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      if arg.encodedValue.len > 0:
        for value in arg.encodedValue.split('\x1f'):
          result.add(value)

suite "htmltest source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("htmltestSource")
    check spec.kind == dfkTarball
    check spec.url ==
      "https://github.com/wjdp/htmltest/archive/refs/tags/v0.17.0.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "2c89e56c837f4d715db9816942e007c973ba58de53d249abc80430c4b7e72f88"
    check spec.extractStrip == 1

    let versions = registeredVersions("htmltestSource")
    check versions.len == 1
    check versions[0].version == "0.17.0"
    check versions[0].sourceRevision == "v0.17.0"

  test "publishes the single command":
    let artifacts = registeredArtifacts("htmltestSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "htmltestSource"
    check artifacts[0].artifactName == "htmltest"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    # What the recipe's own `nativeBuildDeps:` block says: cgo is off, so
    # the Go toolchain is the whole of it.
    let authored = registeredAuthoredNativeBuildDeps("htmltestSource")
    check authored.len == 1
    check authored[0].startsWith("go ")
    # The complete tool set adds what reprobuild's fetch and install-mirror
    # scripts run; it must still carry the toolchain, and no C compiler or
    # competing build driver.
    let deps = registeredNativeBuildDeps("htmltestSource")
    check authored[0] in deps
    for absent in ["gcc", "clang", "cc ", "cargo", "cmake", "meson"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("htmltestSource").len == 0

  test "stamps the version upstream's release stamps, and no build date":
    # Without the stamp `htmltest --version` prints an empty version; a
    # build date would make two builds of the same source differ.
    check HtmltestLdflags == "-s -w -X main.version=0.17.0"
    let lines = commandLines()
    check lines.anyIt(it.contains("go build") and
                      it.contains("-X main.version=0.17.0"))
    check not lines.anyIt(it.contains("main.date"))

suite "htmltest's two realizations agree":
  proc interfaceDef(): PackageDef =
    let hits = registeredPackages().filterIt(it.packageName == "htmltest")
    doAssert hits.len == 1
    hits[0]

  test "every archive arm pins the version the recipe builds":
    let pkg = interfaceDef()
    check pkg.tarballProvisioning.len == 6
    for slice in pkg.tarballProvisioning:
      check slice.packageId == "htmltest@" & HtmltestVersion
      check slice.url.contains("/v" & HtmltestVersion & "/htmltest_" &
                               HtmltestVersion & "_")
      check slice.sha256.len == 64

  test "every archive arm publishes the command the recipe builds":
    for slice in interfaceDef().tarballProvisioning:
      check slice.executablePath in ["htmltest", "htmltest.exe"]

  test "upstream's Linux x86_64 archive is among the arms":
    check interfaceDef().tarballProvisioning.anyIt(
      it.cpu == "x86_64" and it.os == "linux" and it.archiveType == "tar.gz")
