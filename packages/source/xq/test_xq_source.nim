## The `xq` from-source recipe, and its agreement with the release-archive
## interface.
##
## Three facts about this package cannot be derived from one another: the
## tarball comes from the GitHub tag, the minimum toolchain comes from
## `go.mod` (`go 1.26.1`), and the main package is the module root. And the
## recipe is a second realization of `packages/interfaces/xq`, so the two
## must publish the same command at the same version.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/xq/repro as xqInterface

proc commandLines(): seq[string] =
  ## Every argument value the registered build actions carry.
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      if arg.encodedValue.len > 0:
        for value in arg.encodedValue.split('\x1f'):
          result.add(value)

suite "xq source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("xqSource")
    check spec.kind == dfkTarball
    check spec.url ==
      "https://github.com/sibprogrammer/xq/archive/refs/tags/v1.5.1.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "d57579a6c2009f3bd0f6b6f66f12744eb895575b767e7a02a099003c6bdcda3d"
    # `xq-1.5.1/` wraps the tree; without the strip `go.mod` would land a
    # level too deep and the module would not be found.
    check spec.extractStrip == 1

    let versions = registeredVersions("xqSource")
    check versions.len == 1
    check versions[0].version == "1.5.1"
    check versions[0].sourceRevision == "v1.5.1"

  test "publishes the single command":
    let artifacts = registeredArtifacts("xqSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "xqSource"
    check artifacts[0].artifactName == "xq"
    check artifacts[0].kind == dakExecutable

  test "asks for the toolchain go.mod requires, and nothing else":
    # What the recipe's own `nativeBuildDeps:` block says: cgo is off, so
    # the Go toolchain is the whole of it.
    check registeredAuthoredNativeBuildDeps("xqSource") == @["go >=1.26.1"]
    # The complete tool set adds what reprobuild's fetch and install-mirror
    # scripts run; it must still carry the toolchain, and no C compiler or
    # competing build driver.
    let deps = registeredNativeBuildDeps("xqSource")
    check "go >=1.26.1" in deps
    for absent in ["gcc", "clang", "cc ", "cargo", "cmake", "meson"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("xqSource").len == 0

  test "builds the module root, stripped, with no stamped build date":
    let lines = commandLines()
    check lines.anyIt(it.contains("go build") and it.contains("-s -w"))
    # A build date would make two builds of the same source differ.
    check not lines.anyIt(it.contains("main.date"))
    check XqLdflags == "-s -w"

suite "xq's two realizations agree":
  proc interfaceDef(): PackageDef =
    let hits = registeredPackages().filterIt(it.packageName == "xq")
    doAssert hits.len == 1
    hits[0]

  test "every archive arm pins the version the recipe builds":
    let pkg = interfaceDef()
    check pkg.tarballProvisioning.len == 5
    for slice in pkg.tarballProvisioning:
      check slice.packageId == "xq@" & XqVersion
      check slice.url.contains("/v" & XqVersion & "/xq_" & XqVersion & "_")
      check slice.sha256.len == 64

  test "every archive arm publishes the command the recipe builds":
    for slice in interfaceDef().tarballProvisioning:
      check slice.executablePath in ["xq", "xq.exe"]

  test "the interface has no nixpkgs realization":
    # `nixpkgs#xq` is a different program; see the interface's header.
    check interfaceDef().nixProvisioning.len == 0
