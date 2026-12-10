## The `stern` from-source recipe: the pins a version bump has to move
## together, read back.
##
## The tag archive's URL and digest, the version stamped through `-ldflags`
## and the version `packages/interfaces/stern` fetches as a binary are
## separate literals; a bump that edited one and not the others would still
## compile. Each is checked below.

import std/[os, strutils, unittest]

import repro_project_dsl
import ./repro

suite "stern source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("sternSource")
    check spec.url ==
      "https://github.com/stern/stern/archive/refs/tags/v1.34.0.tar.gz"
    check spec.hashHex ==
      "1cfec22cef9705e68fc46060ba85164af12bd07ede9264bafb67d11400996e71"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("sternSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "sternSource"
    check artifacts[0].artifactName == "stern"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    # `go.mod` declares `go 1.26.2`, a minimum toolchain. `cgo` is off, so no C compiler is involved; a competing
    # driver here would make the from-source-go convention decline it.
    # The list also carries the tools the fetch step runs (curl, tar,
    # sha256sum, ...), which the constructor adds.
    let deps = registeredNativeBuildDeps("sternSource")
    check "go >=1.26.2" in deps
    for dep in deps:
      for other in ["cargo", "cmake", "meson", "gcc", "clang", "zig"]:
        check not dep.startsWith(other)

  test "stamps the release the way upstream's build does":
    # without the stamps `stern --version` prints `version: dev`; the date is the commit's, so two builds agree.
    check SternLdflags.contains("-X github.com/stern/stern/cmd.version=1.34.0")
    check SternLdflags.contains("-X github.com/stern/stern/cmd.commit=" & SternCommit)
    check SternLdflags.contains("-X github.com/stern/stern/cmd.date=" & SternCommitDate)

  test "realizes the same version the binary package fetches":
    # An alternative realization of one package, not a second package.
    let iface = readFile(currentSourcePath().parentDir /
      ".." / ".." / "interfaces" / "stern" / "repro.nim")
    check iface.contains("Version = \"" & SternVersion & "\"")
    check registeredFetchSpec("sternSource").url.contains("v" & SternVersion)
