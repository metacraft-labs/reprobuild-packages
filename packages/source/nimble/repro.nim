## ``nimble`` -- the Nim package manager (nim-lang/nimble), built from
## upstream's v0.28.1 tag, its latest release. A source realization of the
## standard library's ``nimble`` interface, which this catalog does not
## redefine.
##
## Sources, each the GitHub archive of one commit:
##
## * nimble at the commit tag ``v0.28.1`` names;
## * its eight git submodules under ``vendor/`` (zippy, sat, checksums,
##   chronos, results, stew, httputils, bearssl), each at the commit the tag
##   records for it, and BearSSL's C sources, nim-bearssl's own submodule,
##   at ``vendor/bearssl/bearssl/csources``: GitHub's archives leave
##   submodules out, so each is pinned on its own (Nixpkgs fetches the
##   same tree with ``fetchSubmodules``);
## * the compiler sources of the catalog's Nim fork, the archive the
##   ``nim-fork`` recipe pins: nimble reads ``.nimble`` files with the
##   compiler's own parser, which upstream's ``nimble.nim.cfg`` finds at
##   ``$nim/compiler``, and the compiler it is built with installs no
##   ``compiler/`` tree; with the two ``dist/`` trees of the fork that
##   compiler modules import by relative path, nimony and checksums, at the
##   commits the ``nim-fork`` recipe pins.
##
## Upstream publishes no checksums. Each sha256 was computed locally over
## the archive bytes, which were reproduced from the pinned commit with
## ``git archive`` and ``gzip -cn``, GitHub's archive format, because
## GitHub's archive endpoint refused downloads from the sandbox this recipe
## was written in; the same method reproduced the published digests of four
## other GitHub archives, three of them (stew, checksums and the fork)
## pinned here too. Built in the cloud sandbox (V2): a path-mode build and a
## smoke run.
##
## Patches, applied with ``sed`` before the compile, each followed by a
## ``grep -q`` that fails the build when it no longer applies:
##
## * ``nimblepkg/tools`` imports ``"$nim" / compiler/nimblecmd``, the
##   ``compiler/`` tree of whatever installation runs; it becomes
##   ``compiler/nimblecmd``, found in the pinned fork sources on the search
##   path;
## * with the ``useSystemNim`` configurable (on by default), nimble's
##   options start with ``useSystemNim: true``, the behaviour of its
##   ``--useSystemNim`` flag: it builds with the ``nim`` the profile puts on
##   PATH and never resolves, downloads or vendors a Nim of its own from a
##   lock file or a ``requires "nim"``. Nixpkgs has the same option
##   (``useSystemNim ? true``) and passes the flag from a wrapper; a
##   compiled-in default needs no wrapper script.
##
## The compile reads upstream's ``src/nimble.nim.cfg`` (the vendored paths,
## the in-tree ``pubgrub``, ``-d:nimcore``, ``-d:zippyNoSimd``) and adds
## ``-d:git_revision_override=v0.28.1``, which Nixpkgs passes too, so
## ``nimble --version`` names the tag instead of running ``git rev-parse``
## in whatever repository encloses the build tree. TLS is chronos over the
## bundled BearSSL, compiled in; no OpenSSL is linked (upstream's static
## release binaries show none), so this recipe declares none, where Nixpkgs
## still passes ``openssl``. nim-bearssl patches its C sources into the
## nimcache with ``git apply`` while compiling, hence ``git``. Nixpkgs wraps
## the binary to find its ``nim``; that is the profile's PATH here. Spack
## builds nimble only inside its ``nim`` package (``koch tools``).

import repro_project_dsl
import repro_dsl_stdlib/operations/pinned_fetch

import ../nim_program_source

const
  NimbleVersion* = "0.28.1"
  NimbleRevision* = "9d01187fd7f350e91e108b5e4ad9373dfe3c8f6e"
    ## The commit tag ``v0.28.1`` names.
  NimbleCompilerRevision* = "10fef47b85dc02d4b09b5ae023a0f6dd84b5b93a"
    ## The Nim fork's revision, the one the ``nim-fork`` recipe builds.

proc vendored(name, repository, commit, sha256, dest, searchPath: string):
    NimSourceArchive =
  NimSourceArchive(archive: githubCommitArchive(name, repository, commit,
    sha256), dest: dest, searchPath: searchPath)

const NimbleProgramBase* = NimProgram(
  package: "nimbleSource",
  sourcesId: "nimble",
  archives: @[
    NimSourceArchive(archive: githubCommitArchive("nimble", "nim-lang/nimble",
      NimbleRevision,
      "21329500bcbea90ebb28fa403ad7b5c32138d0bf3c1d66ceb5538e6f39eb3624")),
    vendored("zippy", "guzba/zippy",
      "bcb8c1e1be6abb0a0e35a3c6040cdd9391cc993f",
      "d2283a8de48af729d46e78ec240449e26e32f49b566988fb6e8969fe53e0e135",
      "vendor/zippy", "vendor/zippy/src"),
    vendored("sat", "nim-lang/sat",
      "e63eaea8baf00bed8bcd5a29ffd8823abb265b39",
      "0846607e21cc2980ce68325fc3b4acbf2ebe4c74cbc5ee1c459fbc2abaf72856",
      "vendor/sat", "vendor/sat/src"),
    vendored("checksums", "nim-lang/checksums",
      "f8f6bd34bfa3fe12c64b919059ad856a96efcba0",
      "9cd0625ae8860ed1d6a20cff3dab81325a923c27789fc2bed82625a7c5763975",
      "vendor/checksums", "vendor/checksums/src"),
    vendored("chronos", "status-im/nim-chronos",
      "dcd20011df38c0cb603382f3d626471de71d19df",
      "611a96339ffb791b27e21e1ba83f6b38c0b8edf468e60871501581db985d224c",
      "vendor/chronos", "vendor/chronos"),
    vendored("results", "arnetheduck/nim-results",
      "b319652e98a198fa881ca70a76754c2dd6f09804",
      "1e2569e47d3916cd6ffc67f5da1c36c3fd928bb38e215fb2a8a1695453c28820",
      "vendor/results", "vendor/results"),
    vendored("stew", "status-im/nim-stew",
      "83eb1157963b7f49351dbdd858355fa990bbe23c",
      "bd4c60b25f7e99497a59e8f4bf14178229d3597002fee85a4e15336a063819bf",
      "vendor/stew", "vendor/stew"),
    vendored("httputils", "status-im/nim-http-utils",
      "f142cb2e8bd812dd002a6493b6082827bb248592",
      "cb097e61678f2366116d4743b8d26691d09c02b569eb131aa7b4dafc26c4c8c2",
      "vendor/httputils", "vendor/httputils"),
    vendored("bearssl", "status-im/nim-bearssl",
      "38a5622be728fb083f6fe55c124502995b2f4e3d",
      "53a7c0b942d360f0d5b6f92d9a344f63ca99346160e546723453ff99d796e7fd",
      "vendor/bearssl", "vendor/bearssl"),
    vendored("bearssl-csources", "status-im/BearSSL",
      "7bea48e5e850ab4cafbe68d3765cdaba13a86d6f",
      "8f02ff853b88477a760df9c963a3feea8fa057328f50ebdb94a7be6886b862cd",
      "vendor/bearssl/bearssl/csources", ""),
    vendored("nim-compiler", "metacraft-labs/nim", NimbleCompilerRevision,
      "def2d4854b79aa892a6b8c24afb5055d1926dbf3a582a5a9558a6e2997c7517f",
      "deps/nim", "deps/nim"),
    vendored("nimony", "nim-lang/nimony",
      "bbfb21529845567c55b67d176354daef0e7d6c29",
      "300e6a5dc2c967016f0d6b8ea51e8010183226d4317f7e47b8b9f2eda08b5aba",
      "deps/nim/dist/nimony", ""),
    vendored("nim-checksums", "nim-lang/checksums",
      "0b8e46379c5bc1bf73d8b3011908389c60fb9b98",
      "d40e093bd5e3a10a2ea597f4a23f39cad4ce384f1098b8439b4fd4d5fce1e132",
      "deps/nim/dist/checksums", ""),
  ],
  entries: @[NimEntryPoint(source: "src/nimble.nim", binary: "nimble")],
  flags: @["-d:git_revision_override=v" & NimbleVersion],
  forkCompiler: true)
  ## Everything but the patches, which depend on the configuration.

const
  NimbleUseSystemNimConfigKey* = "package.nimbleSource.useSystemNim"
    ## The key of the ``useSystemNim`` configurable of the ``config:`` block.
  NimbleImportPatch* = "sed -i 's|from \"$nim\" / compiler/nimblecmd|" &
    "from compiler/nimblecmd|' src/nimblepkg/tools.nim && " &
    "grep -q '^from compiler/nimblecmd import' src/nimblepkg/tools.nim"
  NimbleUseSystemNimPatch* = "sed -i 's|^    solver: skPubGrub$|" &
    "    solver: skPubGrub, useSystemNim: true|' " &
    "src/nimblepkg/options.nim && grep -q " &
    "'^    solver: skPubGrub, useSystemNim: true$' src/nimblepkg/options.nim"

proc nimbleProgram*(useSystemNim: bool): NimProgram =
  ## The build of nimble, with or without the compiled-in `useSystemNim`.
  result = NimbleProgramBase
  result.prepare = @[NimbleImportPatch]
  if useSystemNim:
    result.prepare.add(NimbleUseSystemNimPatch)

const NimbleProgram* = nimbleProgram(useSystemNim = true)
  ## The default build.

package nimbleSource:
  versions:
    "0.28.1":
      sourceRevision = NimbleRevision
      sourceUrl = NimbleProgram.archives[0].archive.url
      sourceRepository = "https://github.com/nim-lang/nimble"

  nativeBuildDeps:
    ## The catalog's Nim fork compiles it, against the fork's own compiler
    ## sources; the vendored libraries ask for Nim 2.0 or newer.
    "nim >=2.3"
    "gcc >=11"
    ## The fetch and compile edges are `sh -c` programs.
    "sh"
    ## nim-bearssl applies its C-source patch with `git apply`.
    "git"
    ## The patches before the compile, and their checks.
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
    ## Build with the profile's `nim` and never fetch one (on by default,
    ## as in Nixpkgs); off builds upstream's default, which may resolve and
    ## download a Nim of its own.
    useSystemNim: bool = true

  executable nimble:
    discard

  build:
    setCurrentOwningPackageOverride("nimbleSource")
    try:
      emitNimProgramBuild(
        nimbleProgram(readConfigurable[bool](NimbleUseSystemNimConfigKey)),
        ["git", "sed", "grep"])
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## Nimble runs the compiler it builds packages with.
    "nim"
