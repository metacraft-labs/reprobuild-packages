## The `duf` from-source recipe and the interface it realizes.
##
## The tag archive, the main package path and the version stamp cannot be
## derived from one another, and the interface's release archives spell the
## same version again; each is read back below.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/duf/repro as dufInterface

proc recipeCode(): string =
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"):
      result.add(line & "\n")

suite "duf source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("dufSource")
    check spec.url ==
      "https://github.com/muesli/duf/archive/refs/tags/v0.9.1.tar.gz"
    check spec.hashHex == DufSourceSha256
    # One `duf-0.9.1/` directory wraps the tree; the strip lands `go.mod`
    # at `src/`.
    check spec.extractStrip == 1
    check spec.url.contains("v" & DufVersion)

  test "publishes the single command":
    let artifacts = registeredArtifacts("dufSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "dufSource"
    check artifacts[0].artifactName == "duf"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    var sawGo = false
    for dep in registeredNativeBuildDeps("dufSource"):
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
    # Without the stamp, `duf --version` reports `duf (built from source)`.
    check "-X main.Version=\" & DufVersion" in code

suite "duf interface":
  let pkg = registeredPackages().filterIt(it.packageName == "duf")

  test "is registered once, with the nixpkgs attribute":
    check pkg.len == 1
    check pkg[0].nixProvisioning.len == 1
    check pkg[0].nixProvisioning[0].selector == "nixpkgs#duf"
    check pkg[0].nixProvisioning[0].executablePath == "bin/duf"

  test "every release archive is the version the recipe builds":
    check pkg[0].tarballProvisioning.len == 5
    var seen: seq[string]
    for slice in pkg[0].tarballProvisioning:
      checkpoint(slice.url)
      let key = slice.os & "-" & slice.cpu
      check key notin seen
      seen.add(key)
      check slice.url.startsWith(
        "https://github.com/muesli/duf/releases/download/v" & DufVersion & "/")
      check slice.packageId == "duf@" & DufVersion
      check slice.detail.version == DufVersion
      check slice.sha256.len == 64
      check slice.lockIdentity == "tarball:duf@" & DufVersion & ":" & key &
        ":sha256:" & slice.sha256
      check slice.stripComponents == 0
      check slice.executablePath ==
        (if slice.os == "windows": "duf.exe" else: "duf")
    check "linux-x86_64" in seen
