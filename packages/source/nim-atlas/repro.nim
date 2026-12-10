## ``nim-atlas`` -- Atlas, the Nim workspace and package cloner
## (nim-lang/atlas), built from upstream's 0.17.2 tag, its latest release.
## It installs ``atlas`` and ``atlas-run``, the two programs of upstream's
## nimble ``bin``.
##
## Sources, each the GitHub archive of one commit:
##
## * atlas at the commit tag ``0.17.2`` names;
## * nim-lang/sat, its only dependency (unversioned ``requires "sat"``), at
##   ``9d52513``, sat's newest commit, ``SatStableCommit`` in the devel
##   branch's ``koch.nim`` and the commit Nixpkgs places at ``deps/sat``.
##   Nim v2.2.10 and the fork pin ``e63eaea``; the two differ only in sat's
##   CI workflow, not in its Nim sources;
## * the compiler sources of the catalog's Nim fork, the archive the
##   ``nim-fork`` recipe pins: Atlas parses ``.nimble`` files with the
##   compiler's own parser (``compiler/ast``, ``syntaxes``, ...), and the
##   compiler it is built with installs no ``compiler/`` tree; with the
##   two ``dist/`` trees of the fork that compiler modules import by
##   relative path, nimony and checksums, at the commits the ``nim-fork``
##   recipe pins.
##
## Upstream publishes no checksums. Each sha256 was computed locally over
## the archive bytes, which were reproduced from the pinned commit with
## ``git archive`` and ``gzip -cn``, GitHub's archive format, because
## GitHub's archive endpoint refused downloads from the sandbox this recipe
## was written in; the same method reproduced the published digests of four
## other GitHub archives, the fork's among them. Built in the cloud sandbox
## (V2): a path-mode build and a smoke run.
##
## The compile repeats what upstream's root ``config.nims`` sets, because
## the catalog's configuration above the tree is skipped: ``-d:ssl``,
## ``-d:useMalloc``, ``--mm:atomicArc`` and ``--threads:on``. ``-d:ssl``
## (package search and ``nimenv`` fetch over HTTPS) makes the program load
## libssl and libcrypto with ``dlopen`` when it STARTS, before it parses its
## arguments: without them even ``atlas --version`` aborts with ``could not
## load: libcrypto.so``. Hence the runtime dependency on ``openssl``, and a
## RUNPATH of ``$ORIGIN/../lib``, so the libraries the runtime dependency
## installs into the prefix's ``lib/``, beside ``bin/``, are found without
## ``LD_LIBRARY_PATH``. Nixpkgs passes ``openssl`` as a build input for the
## same reason. Upstream's flake also passes ``--opt:speed -d:lto``; this
## recipe keeps Nim's release defaults, as Nixpkgs does. ``atlas --version``
## prints ``version: 0.17.2 (sha: unknown)`` outside a git checkout. Spack
## has no package for it (its ``atlas`` is the ATLAS linear-algebra
## library, which is also why this identity is ``nim-atlas``, the Nixpkgs
## attribute).

import repro_project_dsl
import repro_dsl_stdlib/operations/pinned_fetch

import ../nim_program_source

const
  NimAtlasVersion* = "0.17.2"
  NimAtlasRevision* = "de6445af666267c4b11fd64d62cd4da889763610"
    ## The commit tag ``0.17.2`` names.
  NimAtlasSatRevision* = "9d52513b3c68bfb929dbd687d4fb2836cfee6936"
  NimAtlasCompilerRevision* = "10fef47b85dc02d4b09b5ae023a0f6dd84b5b93a"
    ## The Nim fork's revision, the one the ``nim-fork`` recipe builds.
  NimAtlasRunpath* = "--passL:-Wl,-rpath,'$ORIGIN/../lib'"
    ## The prefix's `lib/`, where the `openssl` runtime dependency puts the
    ## libraries `-d:ssl` loads at start-up. Nim runs the linker through a
    ## shell, so `$ORIGIN` is quoted for it.
  NimAtlasProgram* = NimProgram(
    package: "nimAtlasSource",
    sourcesId: "nim-atlas",
    archives: @[
      NimSourceArchive(archive: githubCommitArchive("atlas", "nim-lang/atlas",
        NimAtlasRevision,
        "bb45504cd917328d2c1829a1257240b659924ceb4d3fade08dcd5fc56f84e350")),
      NimSourceArchive(archive: githubCommitArchive("sat", "nim-lang/sat",
        NimAtlasSatRevision,
        "7fe4873cbf33997193b0b738c2c7b9f6cfd2a5f26ab24a58c5a41e9a4cef4970"),
        dest: "deps/sat", searchPath: "deps/sat/src"),
      NimSourceArchive(archive: githubCommitArchive("nim-compiler",
        "metacraft-labs/nim", NimAtlasCompilerRevision,
        "def2d4854b79aa892a6b8c24afb5055d1926dbf3a582a5a9558a6e2997c7517f"),
        dest: "deps/nim", searchPath: "deps/nim"),
      NimSourceArchive(archive: githubCommitArchive("nimony", "nim-lang/nimony",
        "bbfb21529845567c55b67d176354daef0e7d6c29",
        "300e6a5dc2c967016f0d6b8ea51e8010183226d4317f7e47b8b9f2eda08b5aba"),
        dest: "deps/nim/dist/nimony"),
      NimSourceArchive(archive: githubCommitArchive("nim-checksums",
        "nim-lang/checksums", "0b8e46379c5bc1bf73d8b3011908389c60fb9b98",
        "d40e093bd5e3a10a2ea597f4a23f39cad4ce384f1098b8439b4fd4d5fce1e132"),
        dest: "deps/nim/dist/checksums"),
    ],
    entries: @[
      NimEntryPoint(source: "src/atlas.nim", binary: "atlas"),
      NimEntryPoint(source: "src/atlasrun.nim", binary: "atlas-run"),
    ],
    flags: @["-d:ssl", "-d:useMalloc", "--mm:atomicArc", "--threads:on",
      NimAtlasRunpath],
    forkCompiler: true)

package nimAtlasSource:
  versions:
    "0.17.2":
      sourceRevision = NimAtlasRevision
      sourceUrl = NimAtlasProgram.archives[0].archive.url
      sourceRepository = "https://github.com/nim-lang/atlas"

  nativeBuildDeps:
    ## The catalog's Nim fork compiles it, against the fork's own compiler
    ## sources; upstream asks for Nim 2.0 or newer.
    "nim >=2.3"
    "gcc >=11"
    ## The fetch and compile edges are `sh -c` programs.
    "sh"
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

  executable atlas:
    discard

  executable `atlas-run`:
    discard

  build:
    setCurrentOwningPackageOverride("nimAtlasSource")
    try:
      emitNimProgramBuild(NimAtlasProgram, [])
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## `-d:ssl`: libssl and libcrypto are loaded when the program starts.
    "openssl"
