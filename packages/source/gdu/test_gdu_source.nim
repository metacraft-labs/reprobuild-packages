## The `gdu` from-source recipe and the interface it realizes.
##
## The tag archive, the command path and the version stamp cannot be
## derived from one another, and the interface's release archives spell the
## same version again; each is read back below.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/gdu/repro as gduInterface

proc recipeCode(): string =
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"):
      result.add(line & "\n")

suite "gdu source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("gduSource")
    check spec.url ==
      "https://github.com/dundee/gdu/archive/refs/tags/v6.0.0.tar.gz"
    check spec.hashHex == GduSourceSha256
    # One `gdu-6.0.0/` directory wraps the tree; the strip lands `go.mod`
    # at `src/`.
    check spec.extractStrip == 1
    check spec.url.contains("v" & GduVersion)

  test "publishes the single command":
    let artifacts = registeredArtifacts("gduSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "gduSource"
    check artifacts[0].artifactName == "gdu"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    var sawGo = false
    for dep in registeredNativeBuildDeps("gduSource"):
      if dep.startsWith("go"): sawGo = true
      check not dep.startsWith("zig")
      check not dep.startsWith("gcc")
      check not dep.startsWith("cargo")
    check sawGo

  test "builds ./cmd/gdu with cgo off and stamps the release":
    let code = recipeCode()
    check "mainPackage = \"./cmd/gdu\"" in code
    check "cgo = false" in code
    check "staticCgo" notin code
    # Without the stamp, `gdu --version` reports `development`. The `v`
    # matches what upstream's release binary reports.
    check "\".Version=v\" & GduVersion" in code
    check "github.com/dundee/gdu/v6/build" in code
    # A store path must never replace itself.
    check "SelfUpdate" notin code
    check "\"go >=1.26\"" in code

suite "gdu interface":
  let pkg = registeredPackages().filterIt(it.packageName == "gdu")

  test "is registered once, with the nixpkgs attribute":
    check pkg.len == 1
    check pkg[0].nixProvisioning.len == 1
    check pkg[0].nixProvisioning[0].selector == "nixpkgs#gdu"
    check pkg[0].nixProvisioning[0].executablePath == "bin/gdu"

  test "every release archive is the version the recipe builds":
    check pkg[0].tarballProvisioning.len == 4
    var seen: seq[string]
    for slice in pkg[0].tarballProvisioning:
      checkpoint(slice.url)
      let key = slice.os & "-" & slice.cpu
      check key notin seen
      seen.add(key)
      check slice.url.startsWith(
        "https://github.com/dundee/gdu/releases/download/v" & GduVersion & "/")
      check slice.packageId == "gdu@" & GduVersion
      check slice.detail.version == GduVersion
      check slice.sha256.len == 64
      check slice.lockIdentity == "tarball:gdu@" & GduVersion & ":" & key &
        ":sha256:" & slice.sha256
      check slice.stripComponents == 0
      # Each archive names its one executable after the asset; the alias is
      # what puts `gdu` on PATH.
      check slice.os != "windows"
      check slice.executablePath.startsWith("gdu_")
      check slice.url.endsWith("/" & slice.executablePath & ".tgz")
      check slice.executableAlias == "gdu"
      if slice.os == "linux" and slice.cpu == "x86_64":
        # The plain linux_amd64 build names a glibc interpreter.
        check slice.executablePath == "gdu_linux_amd64_static"
    check "linux-x86_64" in seen
