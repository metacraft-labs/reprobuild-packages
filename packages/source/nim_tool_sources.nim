## What the catalog's Nim developer tools (``nimsuggest``, ``nimpretty``,
## ``nimgrep``, ``nimlsp``) share: the Nim source tree they build from, and
## the edges that fetch, compile and stage one of them.
##
## The tree is the catalog's Nim fork, metacraft-labs/nim 2.3.1 at the
## revision the ``nim-fork`` recipe builds (``NimForkRevision``), with the
## five ``dist/`` trees that recipe vendors beside it. The pins are repeated
## here rather than imported, because importing ``nim-fork/repro.nim`` would
## make the fork's package part of every tool's provider compile;
## ``test_nim_tool_sources.nim`` fails while the two differ. ``nimsuggest``,
## ``nimpretty`` and ``nimgrep`` are programs of that tree (``nimsuggest/``,
## ``nimpretty/`` and ``tools/``), built with the defines ``koch tools``
## uses, and nimlsp links the tree's nimsuggest. So every tool analyses,
## formats or links the compiler front end and standard library the
## catalog's fork compiler has, not those of another Nim release.
##
## The build host's Nim compiles every tool against the TREE's standard
## library (``--lib:<tree>/lib``). That host compiler is the fork itself
## (``nim >=2.3``): the tree's ``lib/`` and compiler modules are 2.3.1's,
## and ``--typeHashPathMap`` exists only in the fork. No Nix, tarball or
## Scoop arm of the standard library's ``nim`` provides 2.3 (they are all
## 2.2.10), so, like the ``nim-fork`` recipe, these recipes build where the
## fork is provisioned: ``--tool-provisioning=path`` with the fork first on
## PATH, or ``REPRO_NIM_COMPILER`` naming it. The fork hashes a type by the
## absolute path of the file that defines it (metacraft-labs/nim 9a49ee3c),
## so the build root is mapped to ``/src/`` (``--typeHashPathMap``), and the
## compiled code does not depend on where the build tree is. A tool that
## links ``pcre`` or ``zstd`` (below) still records one checkout path: its
## run path names those siblings' install-mirror ``lib/`` directories as
## absolute paths in this checkout, as the install mirror's own run-path
## patch does for sibling libraries; the engine relocates such
## sibling-mirror entries when it restores an install tree elsewhere.
##
## Every compile passes ``--skipParentCfg``, because the build tree lies
## inside this checkout and its ``config.nims`` (the DSL search paths, the
## worktree-local nimcache) is not the tool's. ``--skipUserCfg`` and
## ``--noNimblePath`` keep a builder's own configuration and nimble packages
## out.
##
## Libraries: the fork's compiler modules link ``libzstd`` (the CodeTracer
## trace writer under ``dist/``) and use ``std/re``, which by default loads
## PCRE1 by name when the program starts. A tool that links them would
## then take whichever ``libzstd`` the build host's linker finds and
## whichever ``libpcre`` the run host's loader finds. So such a tool links
## both from the catalog's ``zstd`` and ``pcre`` recipes, declared as build
## dependencies: ``NimToolPcreDefines`` binds PCRE1 at compile time, and
## ``nimToolLinkFlags`` links each library from its sibling's install tree
## and records that tree's ``lib/`` as the run path. The build program
## first checks that each sibling's header and library are there
## (``nimToolLibraryCheck``) and stops otherwise, so a missing sibling
## build cannot fall through to a host ``libpcre`` or ``libzstd`` that the
## C compiler finds on its default paths.
##
## Layout: a tool that reads the standard library at run time (nimsuggest,
## nimlsp) installs as a Nim prefix ``usr/nim/{bin/<tool>,lib,config,dist}``,
## the layout the ``nim-fork`` recipe installs, with the same tree's
## ``lib/``, ``config/`` and ``dist/``. Where several of these install trees
## are combined into one prefix, the paths they share hold the same bytes.
##
## Native builds only: under ``repro build --target`` a tool recipe refuses
## (``requireCrossTargetConsulted``) instead of filing a host binary under
## the target's install mirror. An editor's language tools run on the
## machine they are built for.

import std/[os, sequtils, strutils]

import repro_project_dsl
import repro_dsl_stdlib/active_context
import repro_dsl_stdlib/operations/pinned_fetch
import repro_dsl_stdlib/operations/zig_c
import repro_dsl_stdlib/types/package_result

const
  NimToolsNimVersion* = "2.3.1"
    ## The fork's version, as the ``nim-fork`` recipe declares it.
  NimToolsNimRevision* = "10fef47b85dc02d4b09b5ae023a0f6dd84b5b93a"
    ## ``NimForkRevision``: reprobuild ``flake.lock``, input ``nim-fork-src``.
  NimToolsNimRepository* = "https://github.com/metacraft-labs/nim"
  NimToolsNimSource* = PinnedArchive(name: "nim",
    url: "https://github.com/metacraft-labs/nim/archive/" &
      NimToolsNimRevision & ".tar.gz",
    sha256: "def2d4854b79aa892a6b8c24afb5055d1926dbf3a582a5a9558a6e2997c7517f",
    kind: pakTarball, stripComponents: 1)
  NimToolsNimDist* = [
    ## ``NimForkDist``: `(dist/<directory>, archive)`, the trees the fork's
    ## compiler modules import, where its configs expect them.
    ("codetracer-trace-format-nim", PinnedArchive(
      name: "codetracer-trace-format-nim",
      url: "https://github.com/metacraft-labs/codetracer-trace-format-nim/" &
        "archive/4c67a4507b1fe64752f71f287e62e8c4a3953b61.tar.gz",
      sha256: "014eff369af363f4ac9e2e83c99efaf2ac42ff1dabc66f2e65c2c9612273d596",
      kind: pakTarball, stripComponents: 1)),
    ("nim-stew", PinnedArchive(name: "nim-stew",
      url: "https://github.com/status-im/nim-stew/archive/" &
        "83eb1157963b7f49351dbdd858355fa990bbe23c.tar.gz",
      sha256: "bd4c60b25f7e99497a59e8f4bf14178229d3597002fee85a4e15336a063819bf",
      kind: pakTarball, stripComponents: 1)),
    ("nim-results", PinnedArchive(name: "nim-results",
      url: "https://github.com/metacraft-labs/nim-result/archive/" &
        "df8113dda4c2d74d460a8fa98252b0b771bf1f27.tar.gz",
      sha256: "1ab32c75a64ec6322306cf9288cadaa05c36a9819313ef132c032cad69d335ba",
      kind: pakTarball, stripComponents: 1)),
    ("checksums", PinnedArchive(name: "checksums",
      url: "https://github.com/nim-lang/checksums/archive/" &
        "0b8e46379c5bc1bf73d8b3011908389c60fb9b98.tar.gz",
      sha256: "d40e093bd5e3a10a2ea597f4a23f39cad4ce384f1098b8439b4fd4d5fce1e132",
      kind: pakTarball, stripComponents: 1)),
    ("nimony", PinnedArchive(name: "nimony",
      url: "https://github.com/nim-lang/nimony/archive/" &
        "bbfb21529845567c55b67d176354daef0e7d6c29.tar.gz",
      sha256: "300e6a5dc2c967016f0d6b8ea51e8010183226d4317f7e47b8b9f2eda08b5aba",
      kind: pakTarball, stripComponents: 1)),
  ]
  NimToolsVendoredPaths* = ["codetracer-trace-format-nim/src", "nim-stew",
    "nim-results"]
    ## The ``dist/`` directories a program that links the compiler's
    ## semantic pass needs on its search path (the fork's VM tracer imports
    ## them; ``nimsuggest.nim.cfg`` lists the same three).
  NimToolPcreDefines* = ["-d:usePcreHeader",
    "--passC:-Wno-error=incompatible-pointer-types"]
    ## Bind ``std/re``'s PCRE1 through ``<pcre.h>`` at compile time instead
    ## of loading it by name when the program starts. The wrapper's object
    ## types and ``char **`` arguments differ from the header's in pointer
    ## type only, which GCC 14 and later reject by default; the second flag
    ## keeps that a warning.
  NimToolCommonFlags* = ["--skipUserCfg", "--skipParentCfg", "--noNimblePath",
    "--hints:off"]
    ## Every tool compile's flags beside its own (see the module header).
  NimToolTypeHashRoot* = "/src/"
    ## What the build root is hashed as (``--typeHashPathMap``).
  NimToolNativeBuildDeps* = ["nim >=2.3", "gcc >=11", "sh", "cp", "mkdir",
    "rm", "curl", "sha256sum", "tar", "gzip", "mv"]
    ## The build host's fork and the C compiler it runs, what every build
    ## program runs, and what the pinned fetches of the GitHub archives run
    ## (``operations/pinned_fetch``: a pinned fetch brings no tools of its
    ## own, and an undeclared tool is not on the edge's PATH).
  NimToolBuildTools* = ["sh", "nim", "gcc", "cp", "mkdir", "rm"]
    ## What every tool's compile edge runs.
  NimPrefixToolNativeBuildDeps* = ["nim >=2.3", "gcc >=11", "sh", "cp",
    "mkdir", "rm", "find", "ln", "curl", "sha256sum", "tar", "gzip", "mv"]
    ## `NimToolNativeBuildDeps`, plus what staging a Nim prefix runs
    ## (``nimRuntimeTreeStage``'s ``find`` and the command link's ``ln``).
  NimPrefixToolBuildTools* = ["sh", "nim", "gcc", "cp", "mkdir", "rm", "find",
    "ln"]
    ## What the compile edge of a tool installed as a Nim prefix runs.

proc shellQuote*(value: string): string =
  ## `value` as one single-quoted POSIX shell word.
  "'" & value.replace("'", "'\\''") & "'"

proc nimToolsNimArchives*(): seq[PinnedArchive] =
  ## The fork's archive and its five ``dist/`` archives.
  result = @[NimToolsNimSource]
  for (_, archive) in NimToolsNimDist:
    result.add(archive)

proc nimTreeSetup*(sourcesDir, tree: string): string =
  ## Shell that assembles the fork's tree at `tree`: the fork's archive, and
  ## each vendored archive under `tree/dist/<directory>`, as the
  ## ``nim-fork`` recipe assembles it.
  result = "mkdir -p " & shellQuote(tree / "dist") & "; cp -a " &
    shellQuote(sourcesDir / NimToolsNimSource.name) & "/. " &
    shellQuote(tree) & "/; "
  for (dir, archive) in NimToolsNimDist:
    result.add("cp -a " & shellQuote(sourcesDir / archive.name) & " " &
      shellQuote(tree / "dist" / dir) & "; ")

proc nimToolVendoredPathFlags*(tree: string): seq[string] =
  ## ``--path`` flags for `NimToolsVendoredPaths` under `tree/dist`.
  for dir in NimToolsVendoredPaths:
    result.add("--path:" & tree / "dist" / dir)

proc nimToolLinkFlags*(prefix, library: string): seq[string] =
  ## Flags that compile against and link `library` (``-l<library>``) from
  ## the install tree `prefix` (``include/``, ``lib/``), and record that
  ## ``lib/`` as the program's run path, the first place the loader looks.
  @["--passC:-I" & prefix / "include", "--passL:-L" & prefix / "lib",
    "--passL:-l" & library, "--passL:-Wl,-rpath," & prefix / "lib"]

proc nimToolLibraryCheck*(prefix, header, library: string): string =
  ## Shell that stops the build unless `prefix` holds ``include/<header>``
  ## and ``lib/lib<library>.so``: the sibling recipe has to be built first.
  let h = prefix / "include" / header
  let l = prefix / "lib" / ("lib" & library & ".so")
  "test -f " & shellQuote(h) & " && test -e " & shellQuote(l) &
    " || { echo " & shellQuote("missing " & h & " or " & l &
    ": build the " & library & " recipe first") & " >&2; exit 1; }; "

proc nimToolCompile*(cwd, buildRoot, tree, nimcache, output, main: string;
                     flags: openArray[string]): string =
  ## Shell for one `nim c` of `main` (relative to `cwd`) into `output`: the
  ## tool's own `flags`, the common flags, the Nim tree's standard library
  ## and the build root hashed as `NimToolTypeHashRoot`.
  var args = @["nim", "c"]
  args.add(flags)
  args.add(NimToolCommonFlags)
  args.add("--lib:" & tree / "lib")
  args.add("--nimcache:" & nimcache)
  args.add("--typeHashPathMap:" & buildRoot & "/=" & NimToolTypeHashRoot)
  args.add("-o:" & output)
  args.add(main)
  "(cd " & shellQuote(cwd) & " && " & args.mapIt(shellQuote(it)).join(" ") &
    "); "

proc nimRuntimeTreeStage*(tree, prefix: string): string =
  ## Shell that stages the tree's `lib/`, `config/` and `dist/` under
  ## `prefix` beside `prefix/bin`, as the ``nim-fork`` recipe stages them,
  ## where a program that embeds the compiler finds them (the compiler's
  ## prefix is its binary's parent directory), and drops the links the
  ## copy leaves dangling.
  "cp -a " & shellQuote(tree / "lib") & " " & shellQuote(tree / "config") &
    " " & shellQuote(tree / "dist") & " " & shellQuote(prefix) &
    "/; find " & shellQuote(prefix) & " -xtype l -delete; "

proc emitNimToolBuild*(packageName, buildName: string;
                       archives: openArray[PinnedArchive];
                       script: proc (buildDir, sourcesDir: string): string;
                       output: string;
                       tools: openArray[string]) =
  ## The edges of one tool's build: a pinned fetch per archive (unpacked
  ## under `.repro/<buildName>-sources/<archive name>`), the compile-and-stage
  ## edge running `script(buildDir, sourcesDir)`, which must leave
  ## `<buildDir>/destdir/usr/<output>`, and the install-tree mirror of that
  ## `destdir`. Call it inside the package's `build:` block, with the
  ## package's owner override set.
  requireCrossTargetConsulted(buildName)
  let root = activeProviderProjectRoot()
  let sources = root / ".repro" / (buildName & "-sources")
  var fetches: seq[BuildActionDef]
  for archive in archives:
    fetches.add(emitPinnedFetchAction(root, buildName, archive,
      sources / archive.name))
  let buildDir = targetKeyedDir(".repro/build/" & buildName)
  let compile = buildAction(
    id = buildName & ".compile",
    call = inlineExecCall(@["sh", "-c", script(root / buildDir, sources)],
      root),
    inputs = fetches.mapIt(it.outputs[0]),
    outputs = @[root / buildDir / "destdir" / "usr" / output],
    deps = fetches.mapIt(it.id),
    cacheable = true,
    dependencyPolicy = automaticMonitorPolicy(),
    commandStatsId = buildName & ".compile",
    toolIdentityRefs = @tools)
  emitInstallTreeMirror(compile, buildDir, "destdir", packageName, "custom")
