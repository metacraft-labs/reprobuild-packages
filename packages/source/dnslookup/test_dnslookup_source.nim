## The `dnslookup` from-source recipe and the interface it realizes.
##
## The tag archive, the version stamp, the Go floor and the interface's
## release archives each spell the release again, and none can be derived
## from another: a bump that moved one and not the others would still
## compile. Each is read back below.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/packages/go as goInterface
import ./repro
import ../../interfaces/dnslookup/repro as dnslookupInterface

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

suite "dnslookup source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("dnslookupSource")
    check spec.url ==
      "https://github.com/ameshkov/dnslookup/archive/refs/tags/v1.12.0.tar.gz"
    check spec.hashHex == DnslookupSourceSha256
    # One `dnslookup-1.12.0/` directory wraps the tree; the strip lands
    # `go.mod` at `src/`.
    check spec.extractStrip == 1
    check spec.url.contains("v" & DnslookupVersion)

  test "publishes the single command":
    let artifacts = registeredArtifacts("dnslookupSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "dnslookupSource"
    check artifacts[0].artifactName == "dnslookup"
    check artifacts[0].kind == dakExecutable

  test "declares a Go floor the catalog's Linux Go satisfies, and no C":
    var floors: seq[string]
    for dep in registeredNativeBuildDeps("dnslookupSource"):
      if dep.startsWith("go "):
        floors.add(dep)
      check not dep.startsWith("zig")
      check not dep.startsWith("gcc")
      check not dep.startsWith("cargo")
    # One floor, go.mod's `go 1.26.3`.
    check floors == @["go >=1.26.3"]
    var linuxGo: seq[string]
    for slice in interfaceNamed("go").tarballProvisioning:
      if slice.os == "linux" and slice.cpu == "x86_64":
        linuxGo.add(slice.packageId.split('@')[1])
    check linuxGo.anyIt(atLeast(it, "1.26.3"))

  test "builds the root package with cgo off and stamps the release":
    let code = recipeCode()
    check "mainPackage = \".\"" in code
    check "cgo = false" in code
    check "staticCgo" notin code
    check "ldflags = DnslookupLdflags" in code
    # Upstream's Makefile stamps the tag, leading `v` included; without it
    # `dnslookup --version` reports `dnslookup master`.
    check DnslookupLdflags.splitWhitespace() ==
      @["-X", "main.VersionString=v1.12.0"]

suite "dnslookup interface":
  let pkg = interfaceNamed("dnslookup")

  test "carries the nixpkgs attribute":
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#dnslookup"
    check pkg.nixProvisioning[0].executablePath == "bin/dnslookup"

  test "every release archive is the version the recipe builds":
    check pkg.tarballProvisioning.len == 5
    var seen: seq[string]
    for slice in pkg.tarballProvisioning:
      checkpoint(slice.url)
      let key = slice.os & "-" & slice.cpu
      check key notin seen
      seen.add(key)
      check slice.url.startsWith(
        "https://github.com/ameshkov/dnslookup/releases/download/v" &
        DnslookupVersion & "/dnslookup-")
      check slice.url.contains("-v" & DnslookupVersion & ".")
      check slice.packageId == "dnslookup@" & DnslookupVersion
      check slice.detail.version == DnslookupVersion
      check slice.sha256.len == 64
      check slice.lockIdentity == "tarball:dnslookup@" & DnslookupVersion &
        ":" & key & ":sha256:" & slice.sha256
      # Each archive holds one `<os>-<arch>/` directory.
      check slice.stripComponents == 1
      check slice.executablePath ==
        (if slice.os == "windows": "dnslookup.exe" else: "dnslookup")
    check "linux-x86_64" in seen
