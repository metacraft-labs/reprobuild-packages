## ``nim-atlas`` -- Atlas, Nim's workspace and package cloner
## (nim-lang/atlas), built from its upstream 0.17.2 tag.
##
## Atlas clones a project's Nim dependencies into a workspace, solves their
## version constraints with a SAT solver and writes the ``nim.cfg`` paths
## and lock files a build uses; ``atlas-run`` runs a project's nimble-style
## tasks and builds. The catalog names it ``nim-atlas``: plain ``atlas`` is
## other software (MongoDB's CLI, the database-schema tool).
##
## Sources, atlas's and sat's each pinned by its commit's GitHub archive:
##
## * atlas 0.17.2 (de6445af), the latest release tag;
## * sat (nim-lang/sat 0.1.1, e63eaea8), its one Nim dependency, vendored so
##   no ``nimble`` runs at build time: the commit atlas's own
##   ``packaging/nix/nimble.lock`` pins. Nim 2.4.2's ``koch`` and Nixpkgs pin
##   9d52513b, which differs from it only in a CI workflow file;
## * the Nim 2.4.2 release (``../nim_tool_sources.nim``): atlas parses
##   ``.nimble`` files with the compiler's own parser (``import compiler /
##   [ast, idents, msgs, syntaxes, options, ...]``).
##
## Build: ``nim c -d:release`` of ``src/atlas.nim`` and ``src/atlasrun.nim``
## against the release's standard library, as atlas's ``buildRelease`` task
## does. Every compile skips parent configs (``../nim_tool_sources``), which
## also skips atlas's root ``config.nims``, so the switches it sets are
## passed on the command line instead: ``-d:ssl -d:useMalloc --mm:atomicArc
## --threads:on`` and sat on the search path. ``src/atlas.nim.cfg``'s
## ``--path:"$nim"`` names the compiler's prefix, and a build-host
## compiler's prefix need not carry compiler sources, so the release's tree
## is put first on the search path instead. atlas's own Nix flake
## (``packaging/nix``) builds the same two programs from that ``nimble.lock``
## with ``-d:release`` (and ``-d:lto``, not used here) and names the second
## one ``atlas-run``, as this recipe does. Nixpkgs packages the older 0.16.4
## with ``-d:release``.
##
## Without a ``.git`` directory atlas reports ``0.17.2 (sha: unknown)``:
## ``atlasversion.nim`` reads the commit from git at compile time.
##
## Run time: ``-d:ssl`` makes both programs load OpenSSL (``libssl`` and
## ``libcrypto``, ``.so.3`` first) when they start, and atlas drives ``git``
## for every clone and checkout, so both are runtime dependencies. Nixpkgs
## links OpenSSL at build time instead (``openssl.patch`` in its ``nim``),
## and Spack's ``nim`` adds OpenSSL's directory to the run path of the
## programs that use it; this recipe keeps upstream's loading by name, from
## the loader's search path. The install tree is
## ``usr/bin/{atlas,atlas-run}``.
##
## Digests: the Nim release's is upstream's published checksum. atlas's and
## sat's were computed here over each commit's archive reproduced from the
## commit fetched with git (``git archive --prefix=<repo>-<commit>/ | gzip
## -n``, the method that reproduces every one of the ``nim-fork`` recipe's
## six GitHub archive digests byte for byte), because GitHub archive
## downloads are refused in the sandbox this recipe was written in. Confirm
## them against a download when landing. Built in the cloud sandbox (V2).

import std/os

import repro_project_dsl
import repro_dsl_stdlib/operations/pinned_fetch

import ../nim_tool_sources

const
  NimAtlasVersion* = "0.17.2"
  NimAtlasRevision* = "de6445af666267c4b11fd64d62cd4da889763610"
    ## The commit the 0.17.2 tag names.
  NimAtlasSource* = PinnedArchive(name: "atlas",
    url: "https://github.com/nim-lang/atlas/archive/" & NimAtlasRevision &
      ".tar.gz",
    sha256: "bb45504cd917328d2c1829a1257240b659924ceb4d3fade08dcd5fc56f84e350",
    kind: pakTarball, stripComponents: 1)
  NimAtlasSat* = PinnedArchive(name: "sat",
    url: "https://github.com/nim-lang/sat/archive/" &
      "e63eaea8baf00bed8bcd5a29ffd8823abb265b39.tar.gz",
    sha256: "0846607e21cc2980ce68325fc3b4acbf2ebe4c74cbc5ee1c459fbc2abaf72856",
    kind: pakTarball, stripComponents: 1)
  NimAtlasFlags* = ["-d:release", "-d:ssl", "-d:useMalloc", "--mm:atomicArc",
    "--threads:on"]
    ## atlas's ``buildRelease`` task and root ``config.nims``.
  NimAtlasPrograms* = [("atlas", "src/atlas.nim"),
    ("atlas-run", "src/atlasrun.nim")]
  NimAtlasNativeBuildDeps* = @NimToolNativeBuildDeps & @["gzip"]
  NimAtlasRuntimeDeps* = ["openssl", "git"]

proc nimAtlasArchives*(): seq[PinnedArchive] =
  @[NimAtlasSource, NimAtlasSat, NimToolsNimSource]

proc nimAtlasBuildScript*(buildDir, sourcesDir: string): string =
  ## The build edge's program: lay atlas, sat and the Nim release out side
  ## by side, compile both programs and stage them under
  ## `<buildDir>/destdir/usr/bin`. Exposed for the tests.
  let srcRoot = buildDir / "src"
  let dest = buildDir / "destdir" / "usr" / "bin"
  result = "set -e; rm -rf " & shellQuote(buildDir) & "; "
  for archive in nimAtlasArchives():
    let dir = srcRoot / archive.name
    result.add("mkdir -p " & shellQuote(dir) & "; ")
    result.add("cp -a " & shellQuote(sourcesDir / archive.name) & "/. " &
      shellQuote(dir) & "/; ")
  var flags = @NimAtlasFlags
  flags.add("--path:" & srcRoot / NimAtlasSat.name / "src")
  flags.add("--path:" & srcRoot / NimToolsNimSource.name)
  result.add("mkdir -p " & shellQuote(dest) & "; ")
  for (program, main) in NimAtlasPrograms:
    result.add(nimToolCompile(srcRoot / NimAtlasSource.name, srcRoot,
      srcRoot / NimToolsNimSource.name, buildDir / ("nimcache-" & program),
      dest / program, main, flags))

package nimAtlasSource:
  versions:
    "0.17.2":
      sourceRevision = NimAtlasRevision
      sourceUrl = NimAtlasSource.url
      sourceRepository = "https://github.com/nim-lang/atlas"

  nativeBuildDeps:
    ## The build host's Nim compiles atlas (``../nim_tool_sources``).
    "nim >=2.3"
    "gcc >=11"
    "sh"
    "cp"
    "find"
    "mkdir"
    "rm"
    "ln"
    ## What the three pinned fetches run.
    "curl"
    "sha256sum"
    "tar"
    "xz"
    "mv"
    "gzip"

  config:
    discard

  executable atlas:
    discard

  executable `atlas-run`:
    discard

  build:
    setCurrentOwningPackageOverride("nimAtlasSource")
    try:
      emitNimToolBuild("nimAtlasSource", "nim-atlas", nimAtlasArchives(),
        nimAtlasBuildScript, "bin/atlas", ["sh", "nim", "gcc", "cp",
          "mkdir", "rm"])
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## ``-d:ssl``: OpenSSL is loaded when either program starts.
    "openssl"
    ## atlas clones and checks out with git.
    "git"
