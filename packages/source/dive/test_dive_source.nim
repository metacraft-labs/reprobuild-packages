## The `dive` from-source recipe and the interface it realizes.
##
## The tag archive, the main package path and the version stamp cannot be
## derived from one another, and the interface's release archives spell the
## same version again; each is read back below.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/dive/repro as diveInterface

proc recipeCode(): string =
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"):
      result.add(line & "\n")

suite "dive source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("diveSource")
    check spec.url ==
      "https://github.com/wagoodman/dive/archive/refs/tags/v0.13.1.tar.gz"
    check spec.hashHex == DiveSourceSha256
    # One `dive-0.13.1/` directory wraps the tree; the strip lands `go.mod`
    # at `src/`.
    check spec.extractStrip == 1
    check spec.url.contains("v" & DiveVersion)

  test "publishes the single command":
    let artifacts = registeredArtifacts("diveSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "diveSource"
    check artifacts[0].artifactName == "dive"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    var sawGo = false
    for dep in registeredNativeBuildDeps("diveSource"):
      if dep.startsWith("go"): sawGo = true
      check not dep.startsWith("zig")
      check not dep.startsWith("gcc")
      check not dep.startsWith("cargo")
    check sawGo

  test "builds the root package with cgo off and stamps the release":
    let code = recipeCode()
    check "mainPackage = \".\"" in code
    check "cgo = false" in code
    check "staticCgo" notin code
    # Without the stamp, `dive version` prints `dive No version provided`.
    check "-X main.version=\" & DiveVersion" in code

suite "dive interface":
  let pkg = registeredPackages().filterIt(it.packageName == "dive")

  test "is registered once, with the nixpkgs attribute":
    check pkg.len == 1
    check pkg[0].nixProvisioning.len == 1
    check pkg[0].nixProvisioning[0].selector == "nixpkgs#dive"
    check pkg[0].nixProvisioning[0].executablePath == "bin/dive"

  test "every release archive is the version the recipe builds":
    check pkg[0].tarballProvisioning.len == 6
    var seen: seq[string]
    for slice in pkg[0].tarballProvisioning:
      checkpoint(slice.url)
      let key = slice.os & "-" & slice.cpu
      check key notin seen
      seen.add(key)
      check slice.url.startsWith(
        "https://github.com/wagoodman/dive/releases/download/v" & DiveVersion & "/")
      check slice.packageId == "dive@" & DiveVersion
      check slice.detail.version == DiveVersion
      check slice.sha256.len == 64
      check slice.lockIdentity == "tarball:dive@" & DiveVersion & ":" & key &
        ":sha256:" & slice.sha256
      check slice.stripComponents == 0
      check slice.executablePath ==
        (if slice.os == "windows": "dive.exe" else: "dive")
    check "linux-x86_64" in seen
