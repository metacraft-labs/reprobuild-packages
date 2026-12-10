## The `oras` from-source recipe, read back against the release archive the
## `oras` interface pins.
##
## The recipe and the interface are two realizations of one package, so the
## version each pins must agree, and the recipe stamps the version and the
## commit the way upstream's release does, so `oras version` cannot tell
## them apart. The commit stamped is the one the tag names; a bump that
## moved the tag and not the commit would report the wrong commit.

import std/[os, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/oras/repro as orasInterface

proc interfaceSlices(): seq[TarballProvisioningDef] =
  for pkg in registeredPackages():
    if pkg.packageName == "oras":
      result.add(pkg.tarballProvisioning)

suite "oras source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("orasSource")
    check spec.url ==
      "https://github.com/oras-project/oras/archive/refs/tags/v1.4.0.tar.gz"
    check spec.url == OrasSourceUrl
    check spec.hashHex == OrasSourceSha256
    # A GitHub tag archive wraps its tree in `oras-1.4.0/`.
    check spec.extractStrip == 1
    check OrasCommit.len == 40

  test "publishes the single command":
    let artifacts = registeredArtifacts("orasSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "orasSource"
    check artifacts[0].artifactName == "oras"
    check artifacts[0].kind == dakExecutable

  test "declares go, new enough for go.mod, and no C toolchain":
    var goDeps: seq[string] = @[]
    for dep in registeredNativeBuildDeps("orasSource"):
      if dep.startsWith("go ") or dep == "go":
        goDeps.add(dep)
      for other in ["gcc", "clang", "cc", "zig", "cargo", "cmake", "meson"]:
        check not dep.startsWith(other)
    # go.mod says `go 1.26.7`, a minimum toolchain.
    check goDeps == @["go >=1.26.7"]

  test "stamps the version and the commit the way upstream's release does":
    check OrasMainPackage == "./cmd/oras"
    check OrasLdflags.startsWith("-w -s -buildid= ")
    check ("internal/version.Version=" & OrasSourceVersion) in OrasLdflags
    check ("internal/version.GitCommit=" & OrasCommit) in OrasLdflags
    check "internal/version.GitTreeState=clean" in OrasLdflags
    check "internal/version.BuildMetadata= " in OrasLdflags
    var code = ""
    for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
      if not line.strip().startsWith("#"): code.add(line & "\n")
    check "cgo = true" notin code
    check "staticCgo" notin code

suite "oras interface":
  test "the Linux x86_64 release archive realizes the same version":
    let slices = interfaceSlices()
    check slices.len == 1
    let slice = slices[0]
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.archiveType == "tar.gz"
    check slice.executablePath == "oras"
    check slice.stripComponents == 0
    check slice.detail.version == OrasSourceVersion
    check slice.packageId == "oras@" & OrasSourceVersion
    check ("/v" & OrasSourceVersion & "/") in slice.url
    check slice.url.endsWith("/oras_" & OrasSourceVersion &
      "_linux_amd64.tar.gz")
    check slice.sha256 ==
      "d8e1dce2fd8ce996f1d901845b688eb0cf505a6082897606f053825bb47935d1"
