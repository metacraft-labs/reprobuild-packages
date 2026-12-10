## The `crane` from-source recipe, read back against the release archive the
## `crane` interface pins.
##
## The recipe and the interface are two realizations of one package, so the
## version each pins must agree. The source is the release's goreleaser
## source archive, which has no wrapper directory (a GitHub tag archive
## would need one component stripped). And `go.mod`'s `toolchain` line is
## why the recipe asks for Go 1.26.6 or newer rather than the `go 1.25.0`
## language version: an older Go would try to download that toolchain.

import std/[os, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/crane/repro as craneInterface

proc interfaceSlices(): seq[TarballProvisioningDef] =
  for pkg in registeredPackages():
    if pkg.packageName == "crane":
      result.add(pkg.tarballProvisioning)

suite "crane source recipe":
  test "pins the release's source archive":
    let spec = registeredFetchSpec("craneSource")
    check spec.url == "https://github.com/google/go-containerregistry/" &
      "releases/download/v0.22.1/go-containerregistry-0.22.1.tar.gz"
    check spec.url == CraneSourceUrl
    check spec.hashHex == CraneSourceSha256
    # goreleaser's source archive keeps `go.mod` at its top level.
    check spec.extractStrip == 0

  test "publishes the single command":
    let artifacts = registeredArtifacts("craneSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "craneSource"
    check artifacts[0].artifactName == "crane"
    check artifacts[0].kind == dakExecutable

  test "asks for the Go go.mod's toolchain line names, and no C toolchain":
    var goDeps: seq[string] = @[]
    for dep in registeredNativeBuildDeps("craneSource"):
      if dep.startsWith("go ") or dep == "go":
        goDeps.add(dep)
      for other in ["gcc", "clang", "cc", "zig", "cargo", "cmake", "meson"]:
        check not dep.startsWith(other)
    check goDeps == @["go >=1.26.6"]

  test "stamps the version the way upstream's release does":
    check CraneMainPackage == "./cmd/crane"
    check CraneLdflags.startsWith("-s -w ")
    check ("/cmd/crane/cmd.Version=" & CraneSourceVersion) in CraneLdflags
    check ("/pkg/v1/remote/transport.Version=" & CraneSourceVersion) in
      CraneLdflags
    # Upstream's release prints the version without a leading `v`.
    check ("Version=v" & CraneSourceVersion) notin CraneLdflags
    var code = ""
    for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
      if not line.strip().startsWith("#"): code.add(line & "\n")
    check "cgo = true" notin code
    check "staticCgo" notin code

suite "crane interface":
  test "the Linux x86_64 release archive realizes the same version":
    let slices = interfaceSlices()
    check slices.len == 1
    let slice = slices[0]
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.archiveType == "tar.gz"
    check slice.executablePath == "crane"
    check slice.stripComponents == 0
    # The archive also carries gcrane and krane; this package is crane.
    check slice.prunePaths == @["gcrane", "krane"]
    check slice.detail.version == CraneSourceVersion
    check slice.packageId == "crane@" & CraneSourceVersion
    check ("/v" & CraneSourceVersion & "/") in slice.url
    check slice.url.endsWith("/go-containerregistry_Linux_x86_64.tar.gz")
    check slice.sha256 ==
      "0ab7a1d6932a213aed964ce97666c3077fe691c8606413674a8b3e0b9ec4cda0"
