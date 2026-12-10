## The `yamlfmt` from-source recipe.
##
## Three facts cannot be derived from one another: the tarball comes from the
## GitHub tag, the command's package lives under `cmd/`, and the version and
## commit the linker writes into the binary must name that same tag. Each is
## read back below, with the Go floor the module's toolchain line sets.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "yamlfmt source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("yamlfmtSource")
    check spec.url ==
      "https://github.com/google/yamlfmt/archive/refs/tags/v0.21.0.tar.gz"
    check spec.hashHex ==
      "9ec915d70e527a94171eaaf6b785d1423222b5b82e7633f80dcc6b66e6a655aa"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("yamlfmtSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "yamlfmtSource"
    check artifacts[0].artifactName == "yamlfmt"
    check artifacts[0].kind == dakExecutable

  test "declares go at the module's toolchain line and nothing else":
    # `go.mod` names `toolchain go1.24.8`; an older Go would download that
    # release itself rather than build with the one the catalog provides.
    let deps = registeredAuthoredNativeBuildDeps("yamlfmtSource")
    check deps == @["go >=1.24.8"]

  test "stamps the tag's version and short commit":
    check YamlfmtLdflags.contains("-X main.version=0.21.0")
    check YamlfmtLdflags.contains("-X main.commit=21ca532")
    check YamlfmtCommit.startsWith("21ca532")

  test "realizes the same version the binary package fetches":
    # `packages/interfaces/yamlfmt` pins the 0.21.0 release archives.
    check YamlfmtVersion == "0.21.0"
    check registeredFetchSpec("yamlfmtSource").url.contains("/v0.21.0.")
