## The `regctl` from-source recipe, read back against the release binary the
## `regctl` interface pins.
##
## The upstream project is regclient and the package is its CLI, `regctl`:
## the tag archive is regclient's, the command is `./cmd/regctl`, and the
## other two commands the module builds (`regsync`, `regbot`) are not
## published under this name. The recipe and the interface are two
## realizations of one package, so the version each pins must agree.

import std/[os, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/regctl/repro as regctlInterface

proc interfaceSlices(): seq[TarballProvisioningDef] =
  for pkg in registeredPackages():
    if pkg.packageName == "regctl":
      result.add(pkg.tarballProvisioning)

suite "regctl source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("regctlSource")
    check spec.url ==
      "https://github.com/regclient/regclient/archive/refs/tags/v0.12.0.tar.gz"
    check spec.url == RegctlSourceUrl
    check spec.hashHex == RegctlSourceSha256
    # A GitHub tag archive wraps its tree in `regclient-0.12.0/`.
    check spec.extractStrip == 1
    check RegctlCommit.len == 40

  test "publishes the CLI and only the CLI":
    let artifacts = registeredArtifacts("regctlSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "regctlSource"
    check artifacts[0].artifactName == "regctl"
    check artifacts[0].kind == dakExecutable

  test "declares go, new enough for go.mod, and no C toolchain":
    var goDeps: seq[string] = @[]
    for dep in registeredNativeBuildDeps("regctlSource"):
      if dep.startsWith("go ") or dep == "go":
        goDeps.add(dep)
      for other in ["gcc", "clang", "cc", "zig", "cargo", "cmake", "meson"]:
        check not dep.startsWith(other)
    # go.mod says `go 1.26.0`, a minimum toolchain.
    check goDeps == @["go >=1.26"]

  test "stamps the tag the way upstream's release does":
    check RegctlMainPackage == "./cmd/regctl"
    check RegctlLdflags.startsWith("-s -w -buildid= ")
    check RegctlLdflags.endsWith("/internal/version.vcsTag=v" &
      RegctlSourceVersion)
    var code = ""
    for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
      if not line.strip().startsWith("#"): code.add(line & "\n")
    check "cgo = true" notin code
    check "staticCgo" notin code
    check "extraBinaries" notin code

suite "regctl interface":
  test "the Linux x86_64 release binary realizes the same version":
    let slices = interfaceSlices()
    check slices.len == 1
    let slice = slices[0]
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.archiveType == "raw"
    check slice.executablePath == "regctl"
    check slice.detail.version == RegctlSourceVersion
    check slice.packageId == "regctl@" & RegctlSourceVersion
    check ("/v" & RegctlSourceVersion & "/") in slice.url
    check slice.url.endsWith("/regctl-linux-amd64")
    check slice.sha256 ==
      "5d29de7d03b04b50e03d7504bf57430d0d0cb434ffa126989b09960f1b0180e4"
