## The `carapace` from-source recipe.
##
## Three things are pinned here. The source: a `git archive` of the tag's
## commit, its digest and its tree. The generator step: the command does
## not compile from the tag without `go generate ./cmd/carapace`, so the
## build edge must run it, offline, in a copy of the fetched tree, and only
## for `./cmd/carapace`. And upstream's build flags: `-tags release`, no
## cgo, and the version stamped into `main.version`.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import ./repro

suite "carapace source recipe":
  test "pins a git archive of the release commit":
    let spec = registeredFetchSpec("carapaceSource")
    check spec.kind == dfkGitArchive
    check spec.url == CarapaceGitUrl
    check spec.gitRevision == CarapaceCommit
    check spec.gitRevision == "bfd5302756ca0291dcff7a8cf1bcf5430e5f5e67"
    check spec.hashHex ==
      "268171f12555628256bee2655b947a2927ff01b48438ec6b1187205f5daeb16a"
    # `git archive` has no top-level directory.
    check spec.extractStrip == 0
    check CarapaceTreeId == "22c0c31852586f08691129e0a4379e54a2b907b8"

  test "publishes the single command":
    let artifacts = registeredArtifacts("carapaceSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "carapaceSource"
    check artifacts[0].artifactName == "carapace"
    check artifacts[0].kind == dakExecutable

  test "declares the Go that go.mod asks for, and no C compiler":
    let deps = registeredNativeBuildDeps("carapaceSource")
    check "go >=1.26.2" in deps
    check "git" in deps
    for absent in ["gcc", "clang", "zig", "cargo", "make", "cmake", "meson"]:
      check not deps.anyIt(it.startsWith(absent))

  test "the build generates before it builds, offline, in a copy":
    let script = carapaceBuildScript("/p/src", "/p/work", "/p/mod",
      "/p/cache", "/p/wrap", "/p/out/usr/bin/carapace")
    let copy = script.find("cp -R \"/p/src\" \"/p/work\"")
    let generate = script.find("go generate \"./cmd/carapace\"")
    let build = script.find("go build ")
    check copy >= 0
    check generate > copy
    check build > generate
    # Only the command's directives: `./...` would also run the Windows
    # shim cross-builds.
    check "go generate \"./...\"" notin script
    check script.count("GOPROXY=off") == 2
    check script.count("GOTOOLCHAIN=local") == 2
    check script.count("CGO_ENABLED=0") == 2

  test "builds with upstream's release flags":
    let script = carapaceBuildScript("/p/src", "/p/work", "/p/mod",
      "/p/cache", "/p/wrap", "/p/out/usr/bin/carapace")
    check "-trimpath" in script
    check "-tags \"release\"" in script
    # The scratch copy has no .git: without this Go stamps the vcs.*
    # settings of the checkout that encloses the build directory.
    check "go build -trimpath -buildvcs=false " in script
    check "-ldflags \"-s -w -X main.version=1.8.6\"" in script
    check script.endsWith("-o \"/p/out/usr/bin/carapace\" \"./cmd/carapace\"")
