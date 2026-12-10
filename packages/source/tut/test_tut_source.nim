## The `tut` from-source recipe.
##
## Three facts a bump has to move together, none derivable from the others:
## the tag (`2.0.1`, no `v`), the archive digest, and the version constant
## in upstream's `main.go` that `tut --version` prints. The first two are
## pinned here; the third is why no `-X` stamp appears in the recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import ./repro

suite "tut source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("tutSource")
    check spec.url ==
      "https://github.com/RasmusLindroth/tut/archive/refs/tags/2.0.1.tar.gz"
    check spec.url == TutSourceUrl
    check spec.hashHex ==
      "afa8c49036461a36c091d83ef51f9a3bbd938ee78f817c6467175699a989b863"
    check spec.hashHex == TutSourceSha256
    # One `tut-2.0.1/` directory wraps the tree; without the strip `go.mod`
    # lands a level too deep and the module is not found.
    check spec.extractStrip == 1

  test "tags the release without a v":
    # Upstream's tags are bare versions; a `v` here would name a tag that
    # does not exist.
    check "/refs/tags/v" notin registeredFetchSpec("tutSource").url
    check "/refs/tags/2.0.1." in registeredFetchSpec("tutSource").url

  test "publishes the single command":
    let artifacts = registeredArtifacts("tutSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "tutSource"
    check artifacts[0].artifactName == "tut"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    let deps = registeredNativeBuildDeps("tutSource")
    check deps.anyIt(it.startsWith("go"))
    # cgo is off, so a C compiler here would be a dependency the build
    # never uses; a competing driver would make the convention decline it.
    for absent in ["gcc", "clang", "cargo", "cmake", "meson", "make"]:
      check not deps.anyIt(it.startsWith(absent))

  test "realizes the version the interface's other arms provide":
    check TutVersion == "2.0.1"
    check registeredFetchSpec("tutSource").url.contains("/" & TutVersion &
      ".tar.gz")
