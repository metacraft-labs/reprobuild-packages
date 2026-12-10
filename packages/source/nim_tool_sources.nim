## What the catalog's Nim developer tools (``nimsuggest``, ``nimpretty``,
## ``nimgrep``, ``nim-atlas``, ``nimlsp``) share: the Nim source tree they
## build from, and the edges that fetch, compile and stage one of them.
##
## The tree is upstream's Nim 2.4.2 source release, ``nim-2.4.2.tar.xz``
## from nim-lang.org. Its SHA-256 is the one upstream publishes beside it
## (``nim-2.4.2.tar.xz.sha256``), and the downloaded bytes were checked
## against it. ``nimsuggest``, ``nimpretty`` and ``nimgrep`` are programs of
## that tree, built with the defines ``koch tools`` uses. atlas parses
## ``.nimble`` files with the tree's compiler parser, and nimlsp links all of
## nimsuggest from it. The release carries the ``dist/checksums`` tree the
## compiler modules import, so nothing else is fetched for it.
##
## The build host's Nim compiles every tool against the TREE's standard
## library (``--lib:<tree>/lib``), the way ``koch boot`` compiles a release
## with an older bootstrap compiler. A tool's compiler modules are then
## 2.4.2's, matched by the ``lib/`` it compiles against and the ``lib/`` it
## reads at run time. The host compiler is the catalog's fork (``nim
## >=2.3``, which the ``nim-fork`` recipe builds). It hashes a type by the
## absolute path of the file that defines it (metacraft-labs/nim 9a49ee3c),
## so the build root is mapped to ``/src/`` (``--typeHashPathMap``), and a
## tool is the same bytes from any checkout.
##
## Every compile passes ``--skipParentCfg``, because the build tree lies
## inside this checkout and its ``config.nims`` (the DSL search paths, the
## worktree-local nimcache) is not the tool's. ``--skipUserCfg`` and
## ``--noNimblePath`` keep a builder's own configuration and nimble packages
## out.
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
  NimToolsNimVersion* = "2.4.2"
    ## The Nim release the tools build from: upstream's latest stable.
  NimToolsNimTag* = "v" & NimToolsNimVersion
  NimToolsNimRepository* = "https://github.com/nim-lang/Nim.git"
  NimToolsNimSource* = PinnedArchive(name: "nim",
    url: "https://nim-lang.org/download/nim-" & NimToolsNimVersion &
      ".tar.xz",
    sha256: "b28bf4da1fce46dba9d16685c981b3d5e98de8db1b60d66f279b0bd2af2d8211",
    kind: pakTarball, stripComponents: 1)
  NimToolCommonFlags* = ["--skipUserCfg", "--skipParentCfg", "--noNimblePath",
    "--hints:off"]
    ## Every tool compile's flags beside its own (see the module header).
  NimToolTypeHashRoot* = "/src/"
    ## What the build root is hashed as (``--typeHashPathMap``).
  NimToolNativeBuildDeps* = ["nim >=2.3", "gcc >=11", "sh", "cp", "find",
    "mkdir", "rm", "ln", "curl", "sha256sum", "tar", "xz", "mv"]
    ## The build host's fork and the C compiler it runs, what the build
    ## program runs, and what the pinned fetch of the Nim release runs
    ## (``operations/pinned_fetch``: a pinned fetch brings no tools of its
    ## own, and an undeclared tool is not on the edge's PATH). A recipe that
    ## also fetches a GitHub ``.tar.gz`` adds ``gzip``.

proc shellQuote*(value: string): string =
  ## `value` as one single-quoted POSIX shell word.
  "'" & value.replace("'", "'\\''") & "'"

proc nimTreeSetup*(sourcesDir, tree: string): string =
  ## Shell that copies the unpacked Nim release to `tree`.
  "mkdir -p " & shellQuote(tree) & "; cp -a " &
    shellQuote(sourcesDir / NimToolsNimSource.name) & "/. " &
    shellQuote(tree) & "/; "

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
  ## Shell that stages the Nim tree's `lib/` and `config/` under `prefix`
  ## beside `prefix/bin`, where a program that embeds the compiler finds
  ## them (the compiler's prefix is its binary's parent directory), and
  ## drops the links the copy leaves dangling.
  "cp -a " & shellQuote(tree / "lib") & " " & shellQuote(tree / "config") &
    " " & shellQuote(prefix) & "/; find " & shellQuote(prefix) &
    " -xtype l -delete; "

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
