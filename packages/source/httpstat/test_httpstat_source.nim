## The `httpstat` from-source recipe and the interface it realizes.
##
## The tag archive, the version stamp and the Go floor each spell the release
## again, and none can be derived from another: a bump that moved one and not
## the others would still compile. The interface's lack of a Nix arm is a
## decision about a name, not an omission. Each is read back below.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/packages/go as goInterface
import ./repro
import ../../interfaces/httpstat/repro as httpstatInterface

proc recipeCode(): string =
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"):
      result.add(line & "\n")

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

proc atLeast(version, floor: string): bool =
  let a = version.split('.').mapIt(parseInt(it))
  let b = floor.split('.').mapIt(parseInt(it))
  for i in 0 ..< max(a.len, b.len):
    let x = if i < a.len: a[i] else: 0
    let y = if i < b.len: b[i] else: 0
    if x != y: return x > y
  true

suite "httpstat source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("httpstatSource")
    check spec.url ==
      "https://github.com/davecheney/httpstat/archive/refs/tags/v1.3.0.tar.gz"
    check spec.hashHex == HttpstatSourceSha256
    # One `httpstat-1.3.0/` directory wraps the tree; the strip lands
    # `go.mod` at `src/`.
    check spec.extractStrip == 1
    check spec.url.contains("v" & HttpstatVersion)

  test "publishes the single command":
    let artifacts = registeredArtifacts("httpstatSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "httpstatSource"
    check artifacts[0].artifactName == "httpstat"
    check artifacts[0].kind == dakExecutable

  test "declares a Go floor the catalog's Linux Go satisfies, and no C":
    var floors: seq[string]
    for dep in registeredNativeBuildDeps("httpstatSource"):
      if dep.startsWith("go "):
        floors.add(dep)
      check not dep.startsWith("zig")
      check not dep.startsWith("gcc")
      check not dep.startsWith("cargo")
    # One floor, go.mod's `go 1.26.0`.
    check floors == @["go >=1.26.0"]
    var linuxGo: seq[string]
    for slice in interfaceNamed("go").tarballProvisioning:
      if slice.os == "linux" and slice.cpu == "x86_64":
        linuxGo.add(slice.packageId.split('@')[1])
    check linuxGo.anyIt(atLeast(it, "1.26.0"))

  test "builds the root package with cgo off and stamps the release":
    let code = recipeCode()
    check "mainPackage = \".\"" in code
    check "cgo = false" in code
    check "staticCgo" notin code
    check "ldflags = HttpstatLdflags" in code
    # Upstream's Makefile stamps the version without its `v`; unstamped,
    # `httpstat -v` reports `devel`.
    check HttpstatLdflags.splitWhitespace() == @["-X", "main.version=1.3.0"]

  test "needs nothing at run time":
    # httpstat makes its requests itself, with net/http; unlike the
    # same-named Python program it does not run curl.
    check registeredRuntimeDeps("httpstatSource").len == 0

suite "httpstat interface":
  let pkg = interfaceNamed("httpstat")

  test "maps no nixpkgs attribute and pins no release archive":
    # Nixpkgs' `httpstat` is reorx/httpstat, a different program; upstream
    # publishes no binaries after v1.0.0 (see the interface's header).
    check pkg.nixProvisioning.len == 0
    check pkg.tarballProvisioning.len == 0
