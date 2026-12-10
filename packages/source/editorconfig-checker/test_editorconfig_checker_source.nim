## The `editorconfig-checker` from-source recipe.
##
## The tarball comes from the GitHub tag, the command's package lives under
## `cmd/`, and the version string comes from the source itself rather than
## from the linker. Each is read back below, with the Go floor `go.mod` sets.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "editorconfig-checker source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("editorconfigCheckerSource")
    check spec.url ==
      "https://github.com/editorconfig-checker/editorconfig-checker/" &
      "archive/refs/tags/v4.0.2.tar.gz"
    check spec.hashHex ==
      "0b84c5090d3f48db1bdfab454b7cde79adb26015d1a2731bba59bc1a636276bb"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("editorconfigCheckerSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "editorconfigCheckerSource"
    check artifacts[0].artifactName == "editorconfig-checker"
    check artifacts[0].kind == dakExecutable

  test "declares go at the module's go line and nothing else":
    let deps = registeredAuthoredNativeBuildDeps("editorconfigCheckerSource")
    check deps == @["go >=1.26"]

  test "leaves the version the source sets alone":
    # `cmd/editorconfig-checker/main.go` sets `version = "v4.0.2"`; an
    # `-X main.version=` here would make `--version` disagree with the
    # release binaries.
    check not EditorconfigCheckerLdflags.contains("main.version")

  test "realizes the same version the binary package fetches":
    # `packages/interfaces/editorconfig-checker` pins the 4.0.2 archives.
    check EditorconfigCheckerVersion == "4.0.2"
    check registeredFetchSpec("editorconfigCheckerSource").url.contains(
      "/v4.0.2.")
