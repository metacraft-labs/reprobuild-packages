## The `tea` from-source recipe.
##
## The module path (`gitea.dev/tea`), the archive, the version stamp and the
## version of the `tea` interface cannot be derived from one another: a bump
## that edited one and not the others would still compile. Each is read back
## below -- the stamp from the ldflags the build passes, the version from the
## interface's own archive arms, and the Go floor against the Go toolchains
## the catalog can provide.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/packages/go as goInterface
import ../../interfaces/tea/repro as teaInterface
import ./repro

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

proc versionParts(v: string): seq[int] =
  for part in v.split('.'):
    result.add(parseInt(part))

proc atLeast(version, floor: string): bool =
  let a = versionParts(version)
  let b = versionParts(floor)
  for i in 0 ..< max(a.len, b.len):
    let x = if i < a.len: a[i] else: 0
    let y = if i < b.len: b[i] else: 0
    if x != y: return x > y
  true

suite "tea source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("teaSource")
    check spec.url == "https://gitea.com/gitea/tea/archive/v0.16.0.tar.gz"
    check spec.url.endsWith("/v" & TeaVersion & ".tar.gz")
    check spec.hashHex ==
      "3c8523e551f576290c69fe6375208e0cb27d4fc1e48b29b13e02ca6ada851c05"
    # The archive wraps its tree in one `tea/` directory.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("teaSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "teaSource"
    check artifacts[0].artifactName == "tea"
    check artifacts[0].kind == dakExecutable

  test "realizes the version the tea interface's archives pin":
    # An alternative REALIZATION of one package, not a second package.
    let pkg = interfaceNamed("tea")
    check pkg.tarballProvisioning.len > 0
    for slice in pkg.tarballProvisioning:
      check slice.packageId == "tea@" & TeaVersion
    let declared = registeredVersions("teaSource")
    check declared.len == 1
    check declared[0].version == TeaVersion

  test "stamps the version and SDK where upstream does":
    # upstream's Makefile and release configuration set these
    # `modules/version` variables; a wrong package path links silently and
    # leaves `tea --version` at `development`.
    check TeaLdflags.splitWhitespace() == @[
      "-X", "gitea.dev/tea/modules/version.Version=" & TeaVersion,
      "-X", "gitea.dev/tea/modules/version.SDK=" & TeaSdkVersion]
    # `go.mod` requires `gitea.dev/sdk v1.2.0`, which the stamp reports.
    check TeaSdkVersion == "v1.2.0"

  test "declares a Go floor the catalog's Go satisfies":
    let deps = registeredNativeBuildDeps("teaSource")
    var floors: seq[string] = @[]
    for dep in deps:
      if dep.startsWith("go "):
        floors.add(dep)
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")
    # One Go floor, not two competing ones: go.mod's `go 1.26.0`.
    check floors == @["go >=1.26"]
    let floor = floors[0].split(">=")[1].strip()
    var linuxGo: seq[string] = @[]
    for slice in interfaceNamed("go").tarballProvisioning:
      let parts = slice.packageId.split('@')
      if "linux-amd64" in slice.url and parts.len == 2:
        linuxGo.add(parts[1])
    check linuxGo.len > 0
    check linuxGo.anyIt(atLeast(it, floor))
