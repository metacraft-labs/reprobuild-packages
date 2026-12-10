## The `goat` from-source recipe.
##
## What a bump has to keep in step, and what these cases read back: the
## tag archive and its digest, the one command the module's three `main`
## packages are narrowed to, and the Go floor upstream's `go.mod` sets.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "goat source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("goatSource")
    check spec.url ==
      "https://github.com/blampe/goat/archive/refs/tags/v0.5.1.tar.gz"
    check spec.hashHex ==
      "83ba5f079c8e5464fb8838127af70f477a54eb9eaf979d04abcd5f57c7db4a1c"
    check spec.hashHex == GoatArchiveSha256
    # The archive wraps its tree in `goat-0.5.1/`; without the strip
    # `go.mod` would land a level too deep and the module would not be
    # found.
    check spec.extractStrip == 1

  test "publishes the goat command and nothing else":
    # The module also has `./cmd/goldmark` and `./cmd/tmpl-expand`, which
    # regenerate upstream's README; neither is part of this package.
    let artifacts = registeredArtifacts("goatSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "goatSource"
    check artifacts[0].artifactName == "goat"
    check artifacts[0].kind == dakExecutable

  test "declares go at upstream's floor and nothing else":
    # `cgo` is off, so the Go toolchain is the whole build. 1.25 is the
    # `go` directive of the tagged `go.mod`; an older go refuses the module.
    check registeredAuthoredNativeBuildDeps("goatSource") == @["go >=1.25"]

  test "the version, the tag and the archive agree":
    check GoatVersion == "0.5.1"
    check GoatCommit.len == 40
    check GoatArchiveUrl.endsWith("/v" & GoatVersion & ".tar.gz")
    check registeredFetchSpec("goatSource").url == GoatArchiveUrl
