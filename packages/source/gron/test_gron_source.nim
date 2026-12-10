## The `gron` from-source recipe and the interface it realizes.
##
## The tag archive, the main package path and the version stamp cannot be
## derived from one another, and the interface's release archives spell the
## same version again; each is read back below.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/gron/repro as gronInterface

proc recipeCode(): string =
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"):
      result.add(line & "\n")

suite "gron source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("gronSource")
    check spec.url ==
      "https://github.com/tomnomnom/gron/archive/refs/tags/v0.7.1.tar.gz"
    check spec.hashHex == GronSourceSha256
    # One `gron-0.7.1/` directory wraps the tree; the strip lands `go.mod`
    # at `src/`.
    check spec.extractStrip == 1
    check spec.url.contains("v" & GronVersion)

  test "publishes the single command":
    let artifacts = registeredArtifacts("gronSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "gronSource"
    check artifacts[0].artifactName == "gron"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    var sawGo = false
    for dep in registeredNativeBuildDeps("gronSource"):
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
    # Without the stamp, `gron --version` reports `gron version dev`.
    check "-X main.gronVersion=\" & GronVersion" in code

suite "gron interface":
  let pkg = registeredPackages().filterIt(it.packageName == "gron")

  test "is registered once, with the nixpkgs attribute":
    check pkg.len == 1
    check pkg[0].nixProvisioning.len == 1
    check pkg[0].nixProvisioning[0].selector == "nixpkgs#gron"
    check pkg[0].nixProvisioning[0].executablePath == "bin/gron"

  test "every release archive is the version the recipe builds":
    check pkg[0].tarballProvisioning.len == 5
    var seen: seq[string]
    for slice in pkg[0].tarballProvisioning:
      checkpoint(slice.url)
      let key = slice.os & "-" & slice.cpu
      check key notin seen
      seen.add(key)
      check slice.url.startsWith(
        "https://github.com/tomnomnom/gron/releases/download/v" & GronVersion & "/")
      check slice.packageId == "gron@" & GronVersion
      check slice.detail.version == GronVersion
      check slice.sha256.len == 64
      check slice.lockIdentity == "tarball:gron@" & GronVersion & ":" & key &
        ":sha256:" & slice.sha256
      check slice.stripComponents == 0
      check slice.executablePath ==
        (if slice.os == "windows": "gron.exe" else: "gron")
    check "linux-x86_64" in seen
