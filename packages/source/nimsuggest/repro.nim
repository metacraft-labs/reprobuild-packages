## ``nimsuggest`` -- Nim's IDE query server (definitions, completions,
## diagnostics over a socket or stdin), built from the catalog's Nim fork
## (metacraft-labs/nim 2.3.1, the tree the ``nim-fork`` recipe builds).
##
## Why it is here: nimlangserver, the Nim language server, starts a
## ``nimsuggest`` per project and talks to it. nimsuggest is the compiler's
## own front end run as a service, so it is built from the compiler sources
## the catalog's compiler is built from: its diagnostics are those of the
## fork that compiles the project. ``../nim_tool_sources.nim`` names the
## tree and how every Nim tool here is compiled.
##
## Build: ``nim c -d:danger nimsuggest/nimsuggest.nim``, the command ``koch
## tools`` runs (``bundleNimsuggest``). ``nimsuggest.nim.cfg`` and
## ``config.nims`` beside it add the rest (ORC, threads, the defines that
## select the compiler's IDE paths, the vendored ``dist/`` trees the fork's
## VM tracer imports). nimsuggest imports ``compiler/...`` through
## ``--path:"$nim"``, the COMPILER's prefix, and a build-host compiler's
## prefix need not carry compiler sources, so the build puts the tree first
## on the search path.
##
## Layout: nimsuggest finds the standard library it analyses with through
## ``getPrefixDir()``, the parent of the directory its binary is in. It reads
## ``<prefix>/config/nim.cfg`` and ``<prefix>/lib``. So the install tree is
## a Nim prefix laid out as ``nim-fork`` installs one,
## ``usr/nim/{bin/nimsuggest,lib,config,dist}``, holding the tree's own
## ``lib/``, ``config/`` and ``dist/``. ``usr/bin/nimsuggest`` is a
## relative symlink to the binary; the prefix is found through
## ``/proc/self/exe``, which resolves the link. Nixpkgs ships nimsuggest
## inside its ``nim`` package for the same reason.
##
## The standard library's ``nim`` package (2.2.10) also offers a
## ``nimsuggest`` command, from its release archives. The two are different
## packages with different compilers behind them: a profile that holds both
## has two ``nimsuggest`` commands, and prefix order picks one. Pair this
## one with the fork compiler, not with the standard library's ``nim``.
##
## Libraries: it links ``libzstd`` and PCRE1 from the catalog's ``zstd``
## and ``pcre`` recipes, with their ``lib/`` as its run path (see
## ``../nim_tool_sources.nim``).
##
## Digests: the ``nim-fork`` recipe's (see ``../nim_tool_sources.nim``).

import std/os

import repro_project_dsl

import ../nim_tool_sources
import ../source_recipe_paths

const
  NimsuggestVersion* = NimToolsNimVersion
  NimsuggestNativeBuildDeps* = NimPrefixToolNativeBuildDeps
  NimsuggestDanger* = "-d:danger"
    ## koch's flag for nimsuggest (``bundleNimsuggest``): a release build
    ## without runtime checks, as upstream ships it.

proc nimsuggestBuildScript*(buildDir, sourcesDir, pcrePrefix,
                            zstdPrefix: string): string =
  ## The build edge's program: assemble the fork's tree, compile nimsuggest
  ## against the PCRE1 and zstd installed under `pcrePrefix` and
  ## `zstdPrefix`, and stage a Nim prefix under `<buildDir>/destdir/usr/nim`.
  ## Exposed for the tests.
  let srcRoot = buildDir / "src"
  let tree = srcRoot / "nim"
  let prefix = buildDir / "destdir" / "usr" / "nim"
  result = "set -e; rm -rf " & shellQuote(buildDir) & "; "
  result.add(nimTreeSetup(sourcesDir, tree))
  result.add(nimToolLibraryCheck(pcrePrefix, "pcre.h", "pcre"))
  result.add(nimToolLibraryCheck(zstdPrefix, "zstd.h", "zstd"))
  result.add(nimToolCompile(tree, srcRoot, tree, buildDir / "nimcache",
    "bin/nimsuggest", "nimsuggest/nimsuggest.nim",
    @[NimsuggestDanger, "--path:" & tree] & @NimToolPcreDefines &
      nimToolLinkFlags(pcrePrefix, "pcre") &
      nimToolLinkFlags(zstdPrefix, "zstd")))
  result.add("mkdir -p " & shellQuote(prefix / "bin") & " " &
    shellQuote(buildDir / "destdir" / "usr" / "bin") & "; ")
  result.add("cp " & shellQuote(tree / "bin" / "nimsuggest") & " " &
    shellQuote(prefix / "bin" / "nimsuggest") & "; ")
  result.add(nimRuntimeTreeStage(tree, prefix))
  result.add("ln -s ../nim/bin/nimsuggest " &
    shellQuote(buildDir / "destdir" / "usr" / "bin" / "nimsuggest"))

package nimsuggestSource:
  versions:
    "2.3.1":
      sourceRevision = NimToolsNimRevision
      sourceUrl = NimToolsNimSource.url
      sourceRepository = NimToolsNimRepository

  nativeBuildDeps:
    ## The build host's Nim compiles nimsuggest (``../nim_tool_sources``).
    "nim >=2.3"
    "gcc >=11"
    "sh"
    "cp"
    "mkdir"
    "rm"
    ## Staging the Nim prefix and its command link.
    "find"
    "ln"
    ## What the pinned fetches of the fork's archives run.
    "curl"
    "sha256sum"
    "tar"
    "gzip"
    "mv"

  buildDeps:
    ## What the fork's compiler modules link (``../nim_tool_sources``).
    "pcre"
    "zstd"

  config:
    discard

  executable nimsuggest:
    discard

  build:
    setCurrentOwningPackageOverride("nimsuggestSource")
    try:
      let pcrePrefix = sourcePackageInstallPath("pcre", "usr")
      let zstdPrefix = sourcePackageInstallPath("zstd", "usr")
      proc script(buildDir, sourcesDir: string): string =
        nimsuggestBuildScript(buildDir, sourcesDir, pcrePrefix, zstdPrefix)
      emitNimToolBuild("nimsuggestSource", "nimsuggest", nimToolsNimArchives(),
        script, "nim/bin/nimsuggest", NimPrefixToolBuildTools)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
