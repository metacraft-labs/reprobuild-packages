## The `umoci` from-source recipe, read back against the release binary the
## `umoci` interface pins.
##
## The recipe and the interface are two realizations of one package, so the
## version each pins must agree; the source must be upstream's signed
## release tarball; and the build must stay the cgo-free one upstream ships,
## which is what lets the recipe declare `go` and nothing else.

import std/[os, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/umoci/repro as umociInterface

proc interfaceSlices(): seq[TarballProvisioningDef] =
  for pkg in registeredPackages():
    if pkg.packageName == "umoci":
      result.add(pkg.tarballProvisioning)

suite "umoci source recipe":
  test "pins upstream's signed release tarball":
    let spec = registeredFetchSpec("umociSource")
    check spec.url ==
      "https://github.com/opencontainers/umoci/releases/download/v0.6.0/umoci.tar.xz"
    check spec.url == UmociSourceUrl
    check spec.hashHex == UmociSourceSha256
    # `git archive --prefix=umoci-0.6.0/`: one directory to strip.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("umociSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "umociSource"
    check artifacts[0].artifactName == "umoci"
    check artifacts[0].kind == dakExecutable

  test "declares go, new enough for go.mod, and no C toolchain":
    # The fetch step adds the tools it runs (curl, sha256sum, tar, and xz
    # for this `.tar.xz`); the recipe itself names only the Go toolchain.
    var goDeps: seq[string] = @[]
    for dep in registeredNativeBuildDeps("umociSource"):
      if dep.startsWith("go ") or dep == "go":
        goDeps.add(dep)
      for other in ["gcc", "clang", "cc", "zig", "cargo", "cmake", "meson"]:
        check not dep.startsWith(other)
    # go.mod says `go 1.24.0`, a minimum toolchain.
    check goDeps == @["go >=1.24"]
    check "xz" in registeredNativeBuildDeps("umociSource")

  test "builds the upstream main package the way the release does":
    check UmociMainPackage == "./cmd/umoci"
    check UmociLdflags == "-s -w"
    var code = ""
    for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
      if not line.strip().startsWith("#"): code.add(line & "\n")
    # Upstream's release build is `CGO_ENABLED=0`; a cgo build would need a
    # C toolchain the recipe does not declare.
    check "cgo = true" notin code
    check "staticCgo" notin code

suite "umoci interface":
  test "the Linux x86_64 release binary realizes the same version":
    let slices = interfaceSlices()
    check slices.len == 1
    let slice = slices[0]
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.archiveType == "raw"
    check slice.executablePath == "umoci"
    check slice.detail.version == UmociSourceVersion
    check slice.packageId == "umoci@" & UmociSourceVersion
    check ("/v" & UmociSourceVersion & "/") in slice.url
    check slice.url.endsWith("/umoci.linux.amd64")
    check slice.sha256 ==
      "b51c267ec394499e42c6fde47f240b7b7dba57ea49df0b5acd304378b82a3b71"
