## The `hey` from-source recipe and the interface it realizes.
##
## The tag archive, the Go toolchain and the interface's realizations each
## say something the others cannot: a bump or an edit that moved one and not
## the rest would still compile. Each is read back below.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/packages/go as goInterface
import ./repro
import ../../interfaces/hey/repro as heyInterface

proc recipeCode(): string =
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"):
      result.add(line & "\n")

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

suite "hey source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("heySource")
    check spec.url ==
      "https://github.com/rakyll/hey/archive/refs/tags/v0.1.5.tar.gz"
    check spec.hashHex == HeySourceSha256
    # One `hey-0.1.5/` directory wraps the tree; the strip lands `go.mod` at
    # `src/`.
    check spec.extractStrip == 1
    check spec.url.contains("v" & HeyVersion)

  test "publishes the single command":
    let artifacts = registeredArtifacts("heySource")
    check artifacts.len == 1
    check artifacts[0].packageName == "heySource"
    check artifacts[0].artifactName == "hey"
    check artifacts[0].kind == dakExecutable

  test "builds with the one Go the catalog provides in both modes, no C":
    var gos: seq[string]
    for dep in registeredNativeBuildDeps("heySource"):
      if dep.startsWith("go "):
        gos.add(dep)
      check not dep.startsWith("zig")
      check not dep.startsWith("gcc")
      check not dep.startsWith("cargo")
    check gos == @["go ==1.25.4"]
    # The catalog's `go` has go.dev's 1.25.4 archive for Linux x86_64, the
    # release its Nix arm builds too; go.mod's floor is 1.24.0.
    var linuxGo: seq[string]
    for slice in interfaceNamed("go").tarballProvisioning:
      if slice.os == "linux" and slice.cpu == "x86_64":
        linuxGo.add(slice.packageId.split('@')[1])
    check "1.25.4" in linuxGo

  test "builds the root package with cgo off and nothing to stamp":
    let code = recipeCode()
    check "mainPackage = \".\"" in code
    check "cgo = false" in code
    check "staticCgo" notin code
    # hey has no version variable to stamp, and nixpkgs and upstream's
    # release target pass no other linker flags.
    check "ldflags" notin code
    check "tags =" notin code

  test "needs nothing at run time":
    check registeredRuntimeDeps("heySource").len == 0

suite "hey interface":
  let pkg = interfaceNamed("hey")

  test "carries the nixpkgs attribute":
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#hey"
    check pkg.nixProvisioning[0].executablePath == "bin/hey"

  test "pins no release archive":
    # Upstream publishes no versioned binaries (see the interface's header).
    check pkg.tarballProvisioning.len == 0
