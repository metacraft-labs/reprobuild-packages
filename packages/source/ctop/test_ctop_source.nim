## The `ctop` from-source recipe and the interface it realizes.
##
## The tag archive, the main package path and the version stamp cannot be
## derived from one another, and the interface's release archives spell the
## same version again; each is read back below.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/ctop/repro as ctopInterface

proc recipeCode(): string =
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"):
      result.add(line & "\n")

suite "ctop source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("ctopSource")
    check spec.url ==
      "https://github.com/bcicen/ctop/archive/refs/tags/v0.7.7.tar.gz"
    check spec.hashHex == CtopSourceSha256
    # One `ctop-0.7.7/` directory wraps the tree; the strip lands `go.mod`
    # at `src/`.
    check spec.extractStrip == 1
    check spec.url.contains("v" & CtopVersion)

  test "publishes the single command":
    let artifacts = registeredArtifacts("ctopSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "ctopSource"
    check artifacts[0].artifactName == "ctop"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    var sawGo = false
    for dep in registeredNativeBuildDeps("ctopSource"):
      if dep.startsWith("go"): sawGo = true
      check not dep.startsWith("zig")
      check not dep.startsWith("gcc")
      check not dep.startsWith("cargo")
    check sawGo

  test "builds the root package as upstream's release does":
    let code = recipeCode()
    check "mainPackage = \".\"" in code
    check "cgo = false" in code
    check "staticCgo" notin code
    # Without the stamps, `ctop -v` reports `dev-build, build none`.
    check "-X main.version=\" & CtopVersion" in code
    check "-X main.build=\" & CtopCommit[0 ..< 7]" in code
    check CtopCommit.len == 40
    # The `release` tag leaves the development-only mock connector out.
    check "tags = @[\"release\"]" in code

suite "ctop interface":
  let pkg = registeredPackages().filterIt(it.packageName == "ctop")

  test "is registered once, with the nixpkgs attribute":
    check pkg.len == 1
    check pkg[0].nixProvisioning.len == 1
    check pkg[0].nixProvisioning[0].selector == "nixpkgs#ctop"
    check pkg[0].nixProvisioning[0].executablePath == "bin/ctop"

  test "every release archive is the version the recipe builds":
    check pkg[0].tarballProvisioning.len == 4
    var seen: seq[string]
    for slice in pkg[0].tarballProvisioning:
      checkpoint(slice.url)
      let key = slice.os & "-" & slice.cpu
      check key notin seen
      seen.add(key)
      check slice.url.startsWith(
        "https://github.com/bcicen/ctop/releases/download/v" & CtopVersion & "/")
      check slice.packageId == "ctop@" & CtopVersion
      check slice.detail.version == CtopVersion
      check slice.sha256.len == 64
      check slice.lockIdentity == "tarball:ctop@" & CtopVersion & ":" & key &
        ":sha256:" & slice.sha256
      check slice.stripComponents == 0
      check slice.archiveType == "raw"
      check slice.executablePath ==
        (if slice.os == "windows": "ctop.exe" else: "ctop")
    check "linux-x86_64" in seen
