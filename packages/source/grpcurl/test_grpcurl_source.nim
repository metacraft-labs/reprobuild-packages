## The `grpcurl` from-source recipe and the interface it realizes.
##
## The tag archive, the command's package path, the version stamp, the Go
## toolchain and the interface's release archives cannot be derived from one
## another: a bump that moved one and not the rest would still compile. Each
## is read back below.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/packages/go as goInterface
import ./repro
import ../../interfaces/grpcurl/repro as grpcurlInterface

proc recipeCode(): string =
  for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
    if not line.strip().startsWith("#"):
      result.add(line & "\n")

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name &
    ", found " & $hits.len
  hits[0]

suite "grpcurl source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("grpcurlSource")
    check spec.url ==
      "https://github.com/fullstorydev/grpcurl/archive/refs/tags/v1.9.4.tar.gz"
    check spec.hashHex == GrpcurlSourceSha256
    # One `grpcurl-1.9.4/` directory wraps the tree; the strip lands
    # `go.mod` at `src/`.
    check spec.extractStrip == 1
    check spec.url.contains("v" & GrpcurlVersion)

  test "publishes the single command":
    let artifacts = registeredArtifacts("grpcurlSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "grpcurlSource"
    check artifacts[0].artifactName == "grpcurl"
    check artifacts[0].kind == dakExecutable

  test "builds with the one Go the catalog provides in both modes, no C":
    var gos: seq[string]
    for dep in registeredNativeBuildDeps("grpcurlSource"):
      if dep.startsWith("go "):
        gos.add(dep)
      check not dep.startsWith("zig")
      check not dep.startsWith("gcc")
      check not dep.startsWith("cargo")
    # go.mod's floor is 1.25.0; Go 1.27 would need upstream's later fix.
    check gos == @["go ==1.25.4"]
    var linuxGo: seq[string]
    for slice in interfaceNamed("go").tarballProvisioning:
      if slice.os == "linux" and slice.cpu == "x86_64":
        linuxGo.add(slice.packageId.split('@')[1])
    check "1.25.4" in linuxGo

  test "builds cmd/grpcurl with cgo off and stamps the tag":
    let code = recipeCode()
    # The module root is the library; a build of "." makes no command.
    check "mainPackage = \"./cmd/grpcurl\"" in code
    check "cgo = false" in code
    check "staticCgo" notin code
    check "ldflags = GrpcurlLdflags" in code
    # `grpcurl -version` prints `grpcurl v1.9.4`, as the release does.
    check GrpcurlLdflags.splitWhitespace() ==
      @["-s", "-w", "-X", "main.version=v1.9.4"]

suite "grpcurl interface":
  let pkg = interfaceNamed("grpcurl")

  test "carries the nixpkgs attribute":
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#grpcurl"
    check pkg.nixProvisioning[0].executablePath == "bin/grpcurl"

  test "every release archive is the version the recipe builds":
    check pkg.tarballProvisioning.len == 5
    var seen: seq[string]
    for slice in pkg.tarballProvisioning:
      checkpoint(slice.url)
      let key = slice.os & "-" & slice.cpu
      check key notin seen
      seen.add(key)
      check slice.url.startsWith(
        "https://github.com/fullstorydev/grpcurl/releases/download/v" &
        GrpcurlVersion & "/grpcurl_" & GrpcurlVersion & "_")
      check slice.packageId == "grpcurl@" & GrpcurlVersion
      check slice.detail.version == GrpcurlVersion
      check slice.sha256.len == 64
      check slice.lockIdentity == "tarball:grpcurl@" & GrpcurlVersion & ":" &
        key & ":sha256:" & slice.sha256
      # GoReleaser puts the executable at the archive's root.
      check slice.stripComponents == 0
      check slice.executablePath ==
        (if slice.os == "windows": "grpcurl.exe" else: "grpcurl")
    check "linux-x86_64" in seen
