## ``nimlsp`` -- PMunch's Language Server Protocol server for Nim, built
## from its upstream v0.4.8 tag against the catalog's Nim fork
## (metacraft-labs/nim 2.3.1, the tree the ``nim-fork`` recipe builds).
##
## nimlsp links nimsuggest as a library (``import nimsuggest/nimsuggest``)
## and serves LSP requests from it, so the compiler's front end runs in
## process: the fork's, so its diagnostics are those of the compiler the
## catalog builds with. The alternative server, nimlangserver, runs
## nimsuggest as a child instead.
##
## Sources:
##
## * nimlsp 0.4.8 (78718d09, the commit the v0.4.8 tag names), by its
##   commit's GitHub archive;
## * its Nim dependencies, vendored by their commits' GitHub archives, so no
##   ``nimble`` runs at build time: jsonschema 0.2.1 (PMunch/jsonschema
##   7b41c03e), which needs ast_pattern_matching 1.0.0
##   (nim-lang/ast-pattern-matching eb8b99d5), and asynctools 0.1.1
##   (cheatfate/asynctools a1a17d06). None of the three has a release tag.
##   These are the three commits Nixpkgs's ``nimlsp`` pins;
## * the fork's tree and its ``dist/`` archives
##   (``../nim_tool_sources.nim``): nimsuggest and the compiler modules it
##   links.
##
## Build: ``nim c -d:release src/nimlsp.nim`` against the tree's standard
## library, with ``-d:explicitSourcePath`` naming the tree, as Nixpkgs
## builds it against its Nim's sources, and the three ``dist/`` trees the
## fork's VM tracer imports on the search path (``nimsuggest.nim.cfg`` lists
## the same three). ``nimlsp.nim.cfg`` adds the rest (threads, the
## nimsuggest defines) except its ``gc:markAndSweep``: the fork's
## trace-format library defines destructors only ARC and ORC accept, which
## is why the fork's own ``nimsuggest.nim.cfg`` selects ORC, so the build
## passes ``--mm:orc``, which the command line lets win over the project
## config. Not built: ``nimlsp_debug``, upstream's second program, which is
## the same server with request logging compiled in.
##
## Libraries: it links ``libzstd`` and PCRE1 from the catalog's ``zstd``
## and ``pcre`` recipes, with their ``lib/`` as its run path (see
## ``../nim_tool_sources.nim``).
##
## Layout: nimlsp hands nimsuggest a Nim prefix (``config/nim.cfg`` and
## ``lib/``) to analyse projects with. Upstream bakes the compile-time
## ``explicitSourcePath`` in as the default, which here would be a path in
## the build tree. The build rewrites that one default to the parent of the
## binary's directory (``getAppDir().parentDir``), and stops if the line it
## rewrites is not there. The install tree is therefore a Nim prefix laid
## out as ``nim-fork`` installs one, ``usr/nim/{bin/nimlsp,lib,config,dist}``
## with the tree's ``lib/``, ``config/`` and ``dist/``, and
## ``usr/bin/nimlsp`` is a relative symlink to the binary. A path given on
## the command line still overrides the default, as upstream documents.
##
## Digests: the fork's are the ``nim-fork`` recipe's. The other four match
## each commit's GitHub archive as downloaded.

import std/os

import repro_project_dsl
import repro_dsl_stdlib/operations/pinned_fetch

import ../nim_tool_sources
import ../source_recipe_paths

const
  NimlspVersion* = "0.4.8"
  NimlspRevision* = "78718d09e52dec0a0f98c3f99b8c66294d49d9c5"
    ## The commit the v0.4.8 tag names.
  NimlspSource* = PinnedArchive(name: "nimlsp",
    url: "https://github.com/PMunch/nimlsp/archive/" & NimlspRevision &
      ".tar.gz",
    sha256: "2eae1db8c0e4d52111b92325905936d51c3f8273b324ac36f2e82b2b9adb730b",
    kind: pakTarball, stripComponents: 1)
  NimlspDeps* = [
    ## `(archive, the directory its modules are imported from)`.
    (PinnedArchive(name: "jsonschema",
      url: "https://github.com/PMunch/jsonschema/archive/" &
        "7b41c03e3e1a487d5a8f6b940ca8e764dc2cbabf.tar.gz",
      sha256: "f934fe08e5786a885ca9cc6c1d2425ec51c6d8c3ea92c1220a443c89c1ffe1d9",
      kind: pakTarball, stripComponents: 1), "src"),
    (PinnedArchive(name: "ast_pattern_matching",
      url: "https://github.com/nim-lang/ast-pattern-matching/archive/" &
        "eb8b99d595517fd5d41ccc954edb896267f2db78.tar.gz",
      sha256: "d7a47f8b3ab82348be4ef08c9715c2d7da2e2001ca0ff6e38ca5aa2e65091e1e",
      kind: pakTarball, stripComponents: 1), "src"),
    (PinnedArchive(name: "asynctools",
      url: "https://github.com/cheatfate/asynctools/archive/" &
        "a1a17d06713727d97810cad291e29dd7c672738f.tar.gz",
      sha256: "ece236e36ab7042ae25444b3ad245f439d317f9a162861f153a31135578b668c",
      kind: pakTarball, stripComponents: 1), ""),
  ]
  NimlspFlags* = ["-d:release", "--mm:orc"]
    ## ``--mm:orc`` overrides ``nimlsp.nim.cfg``'s ``gc:markAndSweep`` (see
    ## the header).
  NimlspDefaultPathLine* = "var nimpath = explicitSourcePath"
    ## The line of `src/nimlsp.nim` that sets the default Nim prefix ...
  NimlspRelocatedPathLine* = "var nimpath = getAppDir().parentDir"
    ## ... and what the build makes of it.
  NimlspNativeBuildDeps* = @NimPrefixToolNativeBuildDeps & @["grep", "sed"]

proc nimlspArchives*(): seq[PinnedArchive] =
  result = @[NimlspSource]
  for (archive, _) in NimlspDeps:
    result.add(archive)
  result.add(nimToolsNimArchives())

proc nimlspBuildScript*(buildDir, sourcesDir, pcrePrefix,
                        zstdPrefix: string): string =
  ## The build edge's program: lay nimlsp, its three dependencies and the
  ## fork's tree out side by side, make the default Nim prefix relative to
  ## the binary, compile, and stage a Nim prefix under
  ## `<buildDir>/destdir/usr/nim`. Exposed for the tests.
  let srcRoot = buildDir / "src"
  let tree = srcRoot / "nim"
  let lsp = srcRoot / NimlspSource.name
  let dest = buildDir / "destdir" / "usr" / "nim"
  result = "set -e; rm -rf " & shellQuote(buildDir) & "; "
  result.add("mkdir -p " & shellQuote(lsp) & "; ")
  result.add("cp -a " & shellQuote(sourcesDir / NimlspSource.name) & "/. " &
    shellQuote(lsp) & "/; ")
  for (archive, _) in NimlspDeps:
    result.add("mkdir -p " & shellQuote(srcRoot / archive.name) & "; ")
    result.add("cp -a " & shellQuote(sourcesDir / archive.name) & "/. " &
      shellQuote(srcRoot / archive.name) & "/; ")
  result.add(nimTreeSetup(sourcesDir, tree))
  let main = lsp / "src" / "nimlsp.nim"
  result.add("grep -qxF " & shellQuote(NimlspDefaultPathLine) & " " &
    shellQuote(main) & "; ")
  result.add("sed -i " & shellQuote("s/^" & NimlspDefaultPathLine & "$/" &
    NimlspRelocatedPathLine & "/") & " " & shellQuote(main) & "; ")
  result.add("grep -qxF " & shellQuote(NimlspRelocatedPathLine) & " " &
    shellQuote(main) & "; ")
  var flags = @NimlspFlags
  flags.add("-d:explicitSourcePath=" & tree)
  flags.add("--path:" & tree)
  flags.add(nimToolVendoredPathFlags(tree))
  flags.add(NimToolPcreDefines)
  flags.add(nimToolLinkFlags(pcrePrefix, "pcre"))
  flags.add(nimToolLinkFlags(zstdPrefix, "zstd"))
  for (archive, subdir) in NimlspDeps:
    flags.add("--path:" & (if subdir.len > 0: srcRoot / archive.name / subdir
                           else: srcRoot / archive.name))
  result.add("mkdir -p " & shellQuote(dest / "bin") & " " &
    shellQuote(buildDir / "destdir" / "usr" / "bin") & "; ")
  result.add(nimToolLibraryCheck(pcrePrefix, "pcre.h", "pcre"))
  result.add(nimToolLibraryCheck(zstdPrefix, "zstd.h", "zstd"))
  result.add(nimToolCompile(lsp, srcRoot, tree, buildDir / "nimcache",
    dest / "bin" / "nimlsp", "src/nimlsp.nim", flags))
  result.add(nimRuntimeTreeStage(tree, dest))
  result.add("ln -s ../nim/bin/nimlsp " &
    shellQuote(buildDir / "destdir" / "usr" / "bin" / "nimlsp"))

package nimlspSource:
  versions:
    "0.4.8":
      sourceRevision = NimlspRevision
      sourceUrl = NimlspSource.url
      sourceRepository = "https://github.com/PMunch/nimlsp"

  nativeBuildDeps:
    ## The build host's Nim compiles nimlsp (``../nim_tool_sources``).
    "nim >=2.3"
    "gcc >=11"
    "sh"
    "cp"
    "mkdir"
    "rm"
    ## Staging the Nim prefix and its command link.
    "find"
    "ln"
    ## What the pinned fetches of the GitHub archives run.
    "curl"
    "sha256sum"
    "tar"
    "gzip"
    "mv"
    ## The default-prefix rewrite and its checks.
    "grep"
    "sed"

  buildDeps:
    ## What the fork's compiler modules link (``../nim_tool_sources``).
    "pcre"
    "zstd"

  config:
    discard

  executable nimlsp:
    discard

  build:
    setCurrentOwningPackageOverride("nimlspSource")
    try:
      let pcrePrefix = sourcePackageInstallPath("pcre", "usr")
      let zstdPrefix = sourcePackageInstallPath("zstd", "usr")
      proc script(buildDir, sourcesDir: string): string =
        nimlspBuildScript(buildDir, sourcesDir, pcrePrefix, zstdPrefix)
      emitNimToolBuild("nimlspSource", "nimlsp", nimlspArchives(),
        script, "nim/bin/nimlsp",
        @NimPrefixToolBuildTools & @["grep", "sed"])
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
