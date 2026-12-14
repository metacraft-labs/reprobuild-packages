## ``nimsuggest`` -- Nim's IDE query server (definitions, completions,
## diagnostics over a socket or stdin), built from upstream's Nim 2.4.2
## source release.
##
## Why it is here: nimlangserver, the Nim language server, starts a
## ``nimsuggest`` per project and talks to it. nimsuggest is the compiler's
## own front end run as a service, so it is built from the compiler sources
## of one Nim release. ``../nim_tool_sources.nim`` names the release and how
## every Nim tool here is compiled.
##
## Build: ``nim c -d:danger nimsuggest/nimsuggest.nim``, the command ``koch
## tools`` runs (``bundleNimsuggest``). ``nimsuggest.nim.cfg`` and
## ``config.nims`` beside it add the rest (threads, the defines that select
## the compiler's IDE paths). nimsuggest imports ``compiler/...`` through
## ``--path:"$nim"``, the COMPILER's prefix, and a build-host compiler's
## prefix need not carry compiler sources, so the build puts the release's
## tree first on the search path.
##
## Layout: nimsuggest finds the standard library it analyses with through
## ``getPrefixDir()``, the parent of the directory its binary is in. It reads
## ``<prefix>/config/nim.cfg`` and ``<prefix>/lib``. So the install tree is
## a Nim prefix, ``usr/nim/{bin/nimsuggest,lib,config}``, holding the
## release's own ``lib/`` and ``config/``. ``usr/bin/nimsuggest`` is a
## relative symlink to the binary; the prefix is found through
## ``/proc/self/exe``, which resolves the link. Nixpkgs ships nimsuggest
## inside its ``nim`` package for the same reason.
##
## Digest: upstream's published checksum (see ``../nim_tool_sources.nim``).
## Built in the cloud sandbox (V2).

import std/os

import repro_project_dsl

import ../nim_tool_sources

const
  NimsuggestVersion* = NimToolsNimVersion
  NimsuggestNativeBuildDeps* = NimToolNativeBuildDeps
  NimsuggestDanger* = "-d:danger"
    ## koch's flag for nimsuggest (``bundleNimsuggest``): a release build
    ## without runtime checks, as upstream ships it.

proc nimsuggestBuildScript*(buildDir, sourcesDir: string): string =
  ## The build edge's program: copy the Nim release, compile nimsuggest,
  ## and stage a Nim prefix under `<buildDir>/destdir/usr/nim`. Exposed for
  ## the tests.
  let srcRoot = buildDir / "src"
  let tree = srcRoot / "nim"
  let prefix = buildDir / "destdir" / "usr" / "nim"
  result = "set -e; rm -rf " & shellQuote(buildDir) & "; "
  result.add(nimTreeSetup(sourcesDir, tree))
  result.add(nimToolCompile(tree, srcRoot, tree, buildDir / "nimcache",
    "bin/nimsuggest", "nimsuggest/nimsuggest.nim",
    [NimsuggestDanger, "--path:" & tree]))
  result.add("mkdir -p " & shellQuote(prefix / "bin") & " " &
    shellQuote(buildDir / "destdir" / "usr" / "bin") & "; ")
  result.add("cp " & shellQuote(tree / "bin" / "nimsuggest") & " " &
    shellQuote(prefix / "bin" / "nimsuggest") & "; ")
  result.add(nimRuntimeTreeStage(tree, prefix))
  result.add("ln -s ../nim/bin/nimsuggest " &
    shellQuote(buildDir / "destdir" / "usr" / "bin" / "nimsuggest"))

package nimsuggestSource:
  versions:
    "2.4.2":
      sourceRevision = NimToolsNimTag
      sourceUrl = NimToolsNimSource.url
      sourceRepository = NimToolsNimRepository

  nativeBuildDeps:
    ## The build host's Nim compiles nimsuggest (``../nim_tool_sources``).
    "nim >=2.3"
    "gcc >=11"
    "sh"
    "cp"
    "find"
    "mkdir"
    "rm"
    "ln"
    ## What the pinned fetch of the Nim release runs.
    "curl"
    "sha256sum"
    "tar"
    "xz"
    "mv"

  config:
    discard

  executable nimsuggest:
    discard

  build:
    setCurrentOwningPackageOverride("nimsuggestSource")
    try:
      emitNimToolBuild("nimsuggestSource", "nimsuggest", [NimToolsNimSource],
        nimsuggestBuildScript, "nim/bin/nimsuggest", ["sh", "nim", "gcc",
          "cp", "find", "mkdir", "rm", "ln"])
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
