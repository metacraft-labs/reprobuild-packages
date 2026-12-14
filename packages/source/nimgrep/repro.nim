## ``nimgrep`` -- Nim's grep and search-and-replace tool (PEG and Perl
## regular expressions, Nim-style identifier matching), built from the
## catalog's Nim fork (metacraft-labs/nim 2.3.1, the tree the ``nim-fork``
## recipe builds).
##
## nimgrep is one module of the Nim tree, ``tools/nimgrep.nim``, and uses
## the standard library only. ``../nim_tool_sources.nim`` names the tree and
## how every Nim tool here is compiled.
##
## Build: ``nim c -d:release tools/nimgrep.nim``, the command ``koch tools``
## runs, against the tree's standard library.
##
## PCRE: nimgrep's Perl-style patterns come from ``std/re``, whose wrapper
## by default loads PCRE1 by name (``libpcre.so.3``, ``.so.1`` or ``.so``)
## from the loader's search path when the program starts: whatever PCRE1
## the host happens to have, or none. This build links the catalog's
## ``pcre`` recipe instead (8.45; PCRE1 has been end-of-life since that
## release, its last): ``-d:usePcreHeader`` makes the wrapper bind
## ``<pcre.h>`` at compile time, and the compile links ``-lpcre`` from the
## sibling's install tree. The binary then records ``libpcre.so.1`` as a
## needed library, and the link records that tree's ``lib/`` as its run
## path (``-Wl,-rpath``), the first place the loader looks. That run path is
## the ``pcre`` sibling's install mirror, an absolute path in this checkout,
## as the install mirror's run-path patch records sibling libraries; the
## engine relocates such entries when it restores an install tree
## elsewhere. The build stops if that tree holds no ``pcre.h`` and
## ``libpcre.so``, rather than compile against a host PCRE. Upstream's own Linux binaries link PCRE statically
## for the same reason, Spack's ``nim`` adds PCRE's directory to the run
## path of the programs that use it, and Nixpkgs, which no longer carries
## PCRE1, does not build nimgrep. The install tree is the one binary,
## ``usr/bin/nimgrep``. It reports its own version (``2.0.0``), not Nim's.
##
## The standard library's ``nim`` package (2.2.10) also offers a
## ``nimgrep`` command, from its release archives: a profile that holds
## both has two, and prefix order picks one.
##
## Digests: the ``nim-fork`` recipe's (see ``../nim_tool_sources.nim``).

import std/os

import repro_project_dsl

import ../nim_tool_sources
import ../source_recipe_paths

const
  NimgrepVersion* = NimToolsNimVersion
  NimgrepNativeBuildDeps* = NimToolNativeBuildDeps
  NimgrepBuildDeps* = ["pcre"]
    ## The catalog's PCRE1 recipe, linked at build time (see the header).
  NimgrepPcreFlags* = NimToolPcreDefines
    ## Bind ``<pcre.h>`` at compile time instead of loading PCRE by name.

proc nimgrepBuildScript*(buildDir, sourcesDir, pcrePrefix: string): string =
  ## The build edge's program: assemble the fork's tree, compile nimgrep
  ## against the PCRE1 installed under `pcrePrefix` (``include/pcre.h``,
  ## ``lib/libpcre.so``, also its run path) and stage it as
  ## `<buildDir>/destdir/usr/bin/nimgrep`. Exposed for the tests.
  let srcRoot = buildDir / "src"
  let tree = srcRoot / "nim"
  let dest = buildDir / "destdir" / "usr" / "bin"
  var flags = @["-d:release"]
  flags.add(NimgrepPcreFlags)
  flags.add(nimToolLinkFlags(pcrePrefix, "pcre"))
  result = "set -e; rm -rf " & shellQuote(buildDir) & "; "
  result.add(nimTreeSetup(sourcesDir, tree))
  result.add(nimToolLibraryCheck(pcrePrefix, "pcre.h", "pcre"))
  result.add(nimToolCompile(tree, srcRoot, tree, buildDir / "nimcache",
    "bin/nimgrep", "tools/nimgrep.nim", flags))
  result.add("mkdir -p " & shellQuote(dest) & "; ")
  result.add("cp " & shellQuote(tree / "bin" / "nimgrep") & " " &
    shellQuote(dest / "nimgrep"))

package nimgrepSource:
  versions:
    "2.3.1":
      sourceRevision = NimToolsNimRevision
      sourceUrl = NimToolsNimSource.url
      sourceRepository = NimToolsNimRepository

  nativeBuildDeps:
    ## The build host's Nim compiles nimgrep (``../nim_tool_sources``).
    "nim >=2.3"
    "gcc >=11"
    "sh"
    "cp"
    "mkdir"
    "rm"
    ## What the pinned fetches of the fork's archives run.
    "curl"
    "sha256sum"
    "tar"
    "gzip"
    "mv"

  buildDeps:
    ## The catalog's PCRE1, which nimgrep links (see the header).
    "pcre"

  config:
    discard

  executable nimgrep:
    discard

  build:
    setCurrentOwningPackageOverride("nimgrepSource")
    try:
      let pcrePrefix = sourcePackageInstallPath("pcre", "usr")
      proc script(buildDir, sourcesDir: string): string =
        nimgrepBuildScript(buildDir, sourcesDir, pcrePrefix)
      emitNimToolBuild("nimgrepSource", "nimgrep", nimToolsNimArchives(),
        script, "bin/nimgrep", NimToolBuildTools)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
