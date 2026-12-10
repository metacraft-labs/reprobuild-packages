## The `fx` from-source recipe and the interface it realizes.
##
## The tag archive, the main package path and the Go floor cannot be
## derived from one another, and the interface's release archives spell the
## same version again; each is read back below.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/fx/repro as fxInterface

proc recipeCode(): string =
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"):
      result.add(line & "\n")

suite "fx source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("fxSource")
    check spec.url ==
      "https://github.com/antonmedv/fx/archive/refs/tags/40.0.2.tar.gz"
    check spec.hashHex == FxSourceSha256
    # One `fx-40.0.2/` directory wraps the tree; the strip lands `go.mod`
    # at `src/`.
    check spec.extractStrip == 1
    # Upstream tags carry no leading `v`.
    check spec.url.endsWith("/" & FxVersion & ".tar.gz")

  test "publishes the single command":
    let artifacts = registeredArtifacts("fxSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "fxSource"
    check artifacts[0].artifactName == "fx"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    var sawGo = false
    for dep in registeredNativeBuildDeps("fxSource"):
      if dep.startsWith("go"): sawGo = true
      check not dep.startsWith("zig")
      check not dep.startsWith("gcc")
      check not dep.startsWith("cargo")
    check sawGo

  test "builds the root package with cgo off":
    let code = recipeCode()
    check "mainPackage = \".\"" in code
    check "cgo = false" in code
    check "staticCgo" notin code
    # The version is a constant in upstream's `version.go`, not a stamp.
    check "-X " notin code
    check "\"go >=1.26\"" in code

suite "fx interface":
  let pkg = registeredPackages().filterIt(it.packageName == "fx")

  test "is registered once, with the nixpkgs attribute":
    check pkg.len == 1
    check pkg[0].nixProvisioning.len == 1
    check pkg[0].nixProvisioning[0].selector == "nixpkgs#fx"
    check pkg[0].nixProvisioning[0].executablePath == "bin/fx"

  test "every release archive is the version the recipe builds":
    check pkg[0].tarballProvisioning.len == 6
    var seen: seq[string]
    for slice in pkg[0].tarballProvisioning:
      checkpoint(slice.url)
      let key = slice.os & "-" & slice.cpu
      check key notin seen
      seen.add(key)
      check slice.url.startsWith(
        "https://github.com/antonmedv/fx/releases/download/" & FxVersion & "/fx_")
      check slice.packageId == "fx@" & FxVersion
      check slice.detail.version == FxVersion
      check slice.sha256.len == 64
      check slice.lockIdentity == "tarball:fx@" & FxVersion & ":" & key &
        ":sha256:" & slice.sha256
      check slice.stripComponents == 0
      check slice.archiveType == "raw"
      check slice.executablePath ==
        (if slice.os == "windows": "fx.exe" else: "fx")
    check "linux-x86_64" in seen
