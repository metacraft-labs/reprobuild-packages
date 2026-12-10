## ``c2nim`` -- the C/C++ header to Nim translator (nim-lang/c2nim), built
## from upstream's 0.9.19 tag, its latest release.
##
## Source: the GitHub archive of the tag's commit. Upstream publishes no
## checksums. The sha256 was computed locally over the archive bytes, which
## were reproduced from the tagged commit with ``git archive`` and
## ``gzip -cn``, GitHub's archive format, because GitHub's archive endpoint
## refused downloads from the sandbox this recipe was written in; the same
## method reproduced the published digests of four other GitHub archives.
## Built in the cloud sandbox (V2): a path-mode build and a smoke run.
##
## No dependencies: c2nim carries the few compiler modules it imports (the
## lexer, AST and renderer) in its own ``compiler/`` directory, and Nim
## resolves an import from the importing module's directory first. Its
## ``c2nim.nims`` beside the entry point is read by the compile and sets
## ``-d:nimOldCaseObjects`` and ``--deepcopy:on``. Nixpkgs builds the same tag
## with its plain ``buildNimPackage`` defaults (``-d:release``, no
## dependencies); Spack has no package for it.

import repro_project_dsl
import repro_dsl_stdlib/operations/pinned_fetch

import ../nim_program_source

const
  C2nimVersion* = "0.9.19"
  C2nimRevision* = "5753fa7658ed50432ea6c2df84f0a45e36bcb2ea"
    ## The commit tag ``0.9.19`` names.
  C2nimProgram* = NimProgram(
    package: "c2nimSource",
    sourcesId: "c2nim",
    archives: @[
      NimSourceArchive(archive: githubCommitArchive("c2nim", "nim-lang/c2nim",
        C2nimRevision,
        "a3f45754ca2dfd4152db9d8d98eb38a574dc9b4fa291c390686cc416140471b0")),
    ],
    entries: @[NimEntryPoint(source: "c2nim.nim", binary: "c2nim")],
    forkCompiler: true)

package c2nimSource:
  versions:
    "0.9.19":
      sourceRevision = C2nimRevision
      sourceUrl = C2nimProgram.archives[0].archive.url
      sourceRepository = "https://github.com/nim-lang/c2nim"

  nativeBuildDeps:
    ## The catalog's Nim fork compiles it; upstream asks for Nim 1.2 or
    ## newer.
    "nim >=2.3"
    "gcc >=11"
    ## The fetch and compile edges are `sh -c` programs.
    "sh"
    "cp"
    "mkdir"
    "rm"
    ## What the pinned fetch runs (`operations/pinned_fetch`).
    "curl"
    "sha256sum"
    "tar"
    "gzip"
    "mv"

  config:
    discard

  executable c2nim:
    discard

  build:
    setCurrentOwningPackageOverride("c2nimSource")
    try:
      emitNimProgramBuild(C2nimProgram, [])
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
