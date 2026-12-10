## ``nph`` -- the opinionated Nim code formatter (arnetheduck/nph), built from
## upstream's v0.7.0 tag, its latest release.
##
## nph is built from a copy of the Nim compiler's parser and renderer, and
## imports more compiler modules, so it is tied to one Nim release line:
## ``src/nph.nim`` asserts at compile time that the compiler compiling it is
## Nim 2.2, and its ``.nimble`` asks for ``nim`` and ``compiler`` ``>= 2.2.0
## & < 2.3``. The catalog's Nim fork is 2.3.1, which that assertion refuses,
## so this recipe does NOT use the fork: it is compiled by the catalog's
## Nim 2.2 (the standard library's ``nim``, 2.2.10), against the compiler
## sources of the same release, v2.2.10.
##
## Sources, each the GitHub archive of one commit:
##
## * nph at the commit tag ``v0.7.0`` names;
## * the Nim v2.2.10 sources, for their ``compiler/`` tree;
## * the libraries nph imports, at the revisions Nixpkgs' lock file for this
##   release pins: regex and unicodedb, and toml_serialization with
##   serialization, faststreams, stew and results. The lock's other entries
##   (glob, unittest2, cligen, adix, hldiff) are required by the ``.nimble``
##   file or by tests but never imported by the program, so they are not
##   fetched.
##
## Upstream publishes no checksums. Each sha256 was computed locally over
## the archive bytes, which were reproduced from the pinned commit with
## ``git archive`` and ``gzip -cn``, GitHub's archive format, because
## GitHub's archive endpoint refused downloads from the sandbox this recipe
## was written in; the same method reproduced the published digests of four
## other GitHub archives. Built in the cloud sandbox (V2): a path-mode build
## and a smoke run (``--version``, ``--check`` and Nixpkgs' check), with
## Nim 2.2.12 compiling against these 2.2.10 sources.
##
## Two patches, both applied with ``sed`` before the compile, each followed
## by a ``grep`` that fails the build when it no longer applies (on a
## version bump, ``sed`` alone would exit 0 having changed nothing):
##
## * nph imports the compiler as ``"$nim"/compiler/...``, the ``compiler/``
##   tree of whatever installation runs; the imports become
##   ``compiler/...``, found on the search path in the pinned v2.2.10
##   sources, so the parser nph copies and the one it checks against are the
##   same release whatever installation compiles it;
## * the version is ``git describe`` at compile time, which has no
##   repository here; it becomes the release, as Nixpkgs does.
##
## ``src/nim.cfg`` (``-d:nph``) is read; upstream's root ``config.nims``
## only adds ``--stylecheck:error`` and nimble's paths. ``nph --version``
## prints ``0.7.0``. Nixpkgs runs nph over ``tests/before`` and compares it
## with ``tests/after`` as its check; Spack has no package for it.

import repro_project_dsl
import repro_dsl_stdlib/operations/pinned_fetch

import ../nim_program_source

const
  NphVersion* = "0.7.0"
  NphRevision* = "2cacf6cc28116e4046e0b67a13545af5c4e756bd"
    ## The commit tag ``v0.7.0`` names.
  NphCompilerVersion* = "2.2.10"
  NphCompilerRevision* = "bfeb3146d1638b39f69007a4ae5a23e23ae4e5ef"
    ## The commit tag ``v2.2.10`` of nim-lang/Nim names.

const
  NphImportPatch* = "sed -i 's|\"$nim\"/compiler/|compiler/|' src/*.nim && " &
    "grep -q '^import compiler/' src/phast.nim && " &
    "! grep -q '\"$nim\"/compiler' src/*.nim"
    ## Every `"$nim"/compiler/` import becomes `compiler/`, and none is left.
  NphVersionPatch* = "sed -i 's|gorge(\"git describe --long --dirty " &
    "--always --tags\")|\"" & NphVersion & "\"|' src/nph.nim && " &
    "grep -q '^  Version = \"" & NphVersion & "\"$' src/nph.nim"
    ## The version is the release, not `git describe` at compile time.

proc library(name, repository, commit, sha256, dest, searchPath: string):
    NimSourceArchive =
  NimSourceArchive(archive: githubCommitArchive(name, repository, commit,
    sha256), dest: dest, searchPath: searchPath)

const NphProgram* = NimProgram(
  package: "nphSource",
  sourcesId: "nph",
  archives: @[
    NimSourceArchive(archive: githubCommitArchive("nph", "arnetheduck/nph",
      NphRevision,
      "cd27dda4b58d861305edcc0e0991914e38af8d60ac3b428bb6cb83718d0de173")),
    library("nim-compiler", "nim-lang/Nim", NphCompilerRevision,
      "bd125f83b48e7dd6df6b3631fc55f6ae811570a236fc0b698d8241956f5c2581",
      "deps/nim", "deps/nim"),
    library("regex", "nitely/nim-regex",
      "4593305ed1e49731fc75af1dc572dd2559aad19c",
      "3f8b2ef3892bb2d8cc1c44943c31b942e707b77401d24c992ab1b87d38baea9f",
      "deps/regex", "deps/regex/src"),
    library("unicodedb", "nitely/nim-unicodedb",
      "66f2458710dc641dd4640368f9483c8a0ec70561",
      "e44f6f8732b7254c24a99d45d8806f7195ba51c0db7314b382f9d66b1422b78a",
      "deps/unicodedb", "deps/unicodedb/src"),
    library("toml_serialization", "status-im/nim-toml-serialization",
      "b5b387e6fb2a7cc75d54a269b07cc6218361bd46",
      "992afe9fd71cb5ee75ac6ab7dcdeadb60101c359f0f368095915109941979258",
      "deps/toml_serialization", "deps/toml_serialization"),
    library("serialization", "status-im/nim-serialization",
      "b0f2fa32960ea532a184394b0f27be37bd80248b",
      "12f7d3de71ff10bfc2e46d07a0322cf7b772e29ccc7756fcf0d3ba7498a96271",
      "deps/serialization", "deps/serialization"),
    library("faststreams", "status-im/nim-faststreams",
      "ce27581a3e881f782f482cb66dc5b07a02bd615e",
      "a19206a79817d1e061052cdab0512f58f2037c57021983be216bc1109e439097",
      "deps/faststreams", "deps/faststreams"),
    library("stew", "status-im/nim-stew",
      "b66168735d6f3841c5239c3169d3fe5fe98b1257",
      "5c3bbe7052fa92d39970884b9a1495107a50501d88930e5fa943eeba8becb203",
      "deps/stew", "deps/stew"),
    library("results", "arnetheduck/nim-results",
      "df8113dda4c2d74d460a8fa98252b0b771bf1f27",
      "52d47bd4b63d5181d6934330774af1fa75f1607d98cc67cb6f4b882a37dcf187",
      "deps/results", "deps/results"),
  ],
  entries: @[NimEntryPoint(source: "src/nph.nim", binary: "nph")],
  prepare: @[NphImportPatch, NphVersionPatch])

package nphSource:
  versions:
    "0.7.0":
      sourceRevision = NphRevision
      sourceUrl = NphProgram.archives[0].archive.url
      sourceRepository = "https://github.com/arnetheduck/nph"

  nativeBuildDeps:
    ## Nim 2.2, not the 2.3 fork: nph refuses any other release line.
    "nim >=2.2 <2.3"
    "gcc >=11"
    ## The fetch and compile edges are `sh -c` programs.
    "sh"
    "sed"
    "grep"
    "cp"
    "mkdir"
    "rm"
    ## What the pinned fetches run (`operations/pinned_fetch`).
    "curl"
    "sha256sum"
    "tar"
    "gzip"
    "mv"

  config:
    discard

  executable nph:
    discard

  build:
    setCurrentOwningPackageOverride("nphSource")
    try:
      emitNimProgramBuild(NphProgram, ["sed", "grep"])
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
