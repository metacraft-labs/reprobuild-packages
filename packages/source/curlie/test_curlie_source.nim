## The `curlie` from-source recipe and the interface it realizes.
##
## The tag archive, the version stamp, the Go toolchain, the run-time `curl`
## and the interface's release archives each say something the others
## cannot: a bump or an edit that moved one and not the rest would still
## compile. Each is read back below.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/packages/go as goInterface
import ./repro
import ../../interfaces/curlie/repro as curlieInterface

proc recipeCode(): string =
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"):
      result.add(line & "\n")

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

suite "curlie source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("curlieSource")
    check spec.url ==
      "https://github.com/rs/curlie/archive/refs/tags/v1.8.2.tar.gz"
    check spec.hashHex == CurlieSourceSha256
    # One `curlie-1.8.2/` directory wraps the tree; the strip lands `go.mod`
    # at `src/`.
    check spec.extractStrip == 1
    check spec.url.contains("v" & CurlieVersion)

  test "publishes the single command":
    let artifacts = registeredArtifacts("curlieSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "curlieSource"
    check artifacts[0].artifactName == "curlie"
    check artifacts[0].kind == dakExecutable

  test "builds with the one Go the catalog provides in both modes, no C":
    var gos: seq[string]
    for dep in registeredNativeBuildDeps("curlieSource"):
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

  test "builds the root package with cgo off and stamps version and date":
    let code = recipeCode()
    check "mainPackage = \".\"" in code
    check "cgo = false" in code
    check "staticCgo" notin code
    check "ldflags = CurlieLdflags" in code
    # `curlie version` prints `curlie <main.version> (<main.date>)`; the
    # version carries no `v`, as nixpkgs and GoReleaser stamp it, and the
    # date is the tag commit's, not a build's.
    check CurlieLdflags.splitWhitespace() == @["-s", "-w",
      "-X", "main.version=1.8.2", "-X", "main.date=2025-03-02T17:20:11Z"]

  test "runs the catalog's curl at run time":
    # Every request is curl's; without one curlie does nothing useful.
    check registeredRuntimeDeps("curlieSource") == @["curl"]
    # Compiling curlie needs Go alone. The `curl` among the registered build
    # tools is the source fetch's, which every fetched recipe registers; the
    # recipe's own block declares nothing else.
    let code = recipeCode()
    let declared = code.split("nativeBuildDeps:")[1].split("config:")[0]
    check declared.strip() == "\"go ==1.25.4\""

suite "curlie interface":
  let pkg = interfaceNamed("curlie")

  test "carries the nixpkgs attribute":
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#curlie"
    check pkg.nixProvisioning[0].executablePath == "bin/curlie"

  test "every release archive is the version the recipe builds":
    check pkg.tarballProvisioning.len == 5
    var seen: seq[string]
    for slice in pkg.tarballProvisioning:
      checkpoint(slice.url)
      let key = slice.os & "-" & slice.cpu
      check key notin seen
      seen.add(key)
      check slice.url.startsWith(
        "https://github.com/rs/curlie/releases/download/v" & CurlieVersion &
        "/curlie_" & CurlieVersion & "_")
      check slice.packageId == "curlie@" & CurlieVersion
      check slice.detail.version == CurlieVersion
      check slice.sha256.len == 64
      check slice.lockIdentity == "tarball:curlie@" & CurlieVersion & ":" &
        key & ":sha256:" & slice.sha256
      # GoReleaser puts the executable at the archive's root.
      check slice.stripComponents == 0
      check slice.executablePath ==
        (if slice.os == "windows": "curlie.exe" else: "curlie")
    check "linux-x86_64" in seen
