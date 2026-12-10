## Shared shape of the recipes that build a Nim program from pinned source
## archives (`nimble`, `nim-atlas`, `nph`, `c2nim`, `nimlangserver`).
##
## Nim programs name their dependencies in a `.nimble` file, a
## `nimble.lock` or git submodules, and nimble or atlas would clone them at
## build time. A recipe here pins every one of them instead, as the GitHub
## archive of one commit with its sha256, and compiles with a plain `nim c`
## and one `--path` per dependency: no package manager runs and nothing is
## fetched that the recipe does not name.
##
## The build edge assembles one tree: the program's archive at its root and
## each dependency at its `dest`, in the order given, so a git submodule's
## archive (which GitHub's archives leave out) lands inside the dependency
## archive that names it. It then compiles each entry point into
## `destdir/usr/bin` and the install mirror publishes that.
##
## The compile passes `--skipParentCfg`: the tree sits under this catalog's
## checkout, whose `config.nims` is for the recipes, not for the program.
## The program's own configuration beside its entry point (`nim.cfg`,
## `config.nims`, `<entry>.nim.cfg`, `<entry>.nims`) is still read; whatever
## upstream sets in a configuration file further up is repeated in the
## recipe's `flags`. `--skipUserCfg` keeps the build user's own
## `~/.config/nim` out.
##
## Programs that import the Nim compiler's own modules (`compiler/ast`,
## ...) get the compiler sources of the build compiler's release as one more
## pinned archive, with its root on the search path: the installed compiler
## of this catalog carries no `compiler/` tree.

import std/[os, sequtils, strutils]

import repro_project_dsl
import repro_dsl_stdlib/active_context
import repro_dsl_stdlib/operations/pinned_fetch
import repro_dsl_stdlib/operations/zig_c
import repro_dsl_stdlib/types/package_result

type
  NimSourceArchive* = object
    ## One pinned archive of a Nim program's source tree.
    archive*: PinnedArchive
    dest*: string
      ## Where the archive lands, relative to the tree root; empty for the
      ## program itself, which is the root.
    searchPath*: string
      ## The directory, relative to the tree root, given to `nim` as a
      ## `--path`; empty for none (the program itself, a C submodule).

  NimEntryPoint* = object
    source*: string   ## the main module, relative to the tree root
    binary*: string   ## the installed name under `usr/bin`

  NimProgram* = object
    package*: string        ## the recipe's package identity (`...Source`)
    sourcesId*: string      ## a short id for edge ids and build directories
    archives*: seq[NimSourceArchive]
      ## The program first, then its dependencies in placement order.
    entries*: seq[NimEntryPoint]
    flags*: seq[string]     ## extra `nim c` flags, after the common ones
    prepare*: seq[string]
      ## Shell commands run at the tree root before the compile (the
      ## patches a recipe applies, each one said why in the recipe).
    forkCompiler*: bool
      ## Compiled by the catalog's Nim fork, which hashes a type by the
      ## absolute path of its defining file: the tree is then mapped to
      ## `/<sourcesId>/` (`--typeHashPathMap`, as the `nim-fork` recipe
      ## does), so the program is the same bytes from any checkout. A stock
      ## Nim knows no such flag and needs none.

const
  NimProgramCommonFlags* = ["--skipUserCfg", "--skipParentCfg",
    "--noNimblePath", "-d:release", "--hints:off"]

proc githubCommitArchive*(name, repository, commit, sha256: string):
    PinnedArchive =
  ## The GitHub archive of `commit` in `repository` (`owner/repo`); it
  ## carries one leading directory, `<repo>-<commit>/`.
  PinnedArchive(name: name,
    url: "https://github.com/" & repository & "/archive/" & commit &
      ".tar.gz",
    sha256: sha256, kind: pakTarball, stripComponents: 1)

proc shellQuote(value: string): string =
  "'" & value.replace("'", "'\\''") & "'"

proc nimProgramCompileArgs*(program: NimProgram; tree, nimcache: string;
                            entry: NimEntryPoint; output: string):
    seq[string] =
  ## The `nim c` argument vector of one entry point. Exposed for the tests.
  result = @["nim", "c"]
  result.add(NimProgramCommonFlags)
  result.add("--nimcache:" & nimcache)
  for source in program.archives:
    if source.searchPath.len > 0:
      result.add("--path:" & tree / source.searchPath)
  if program.forkCompiler:
    result.add("--typeHashPathMap:" & tree & "/=/" & program.sourcesId & "/")
  result.add(program.flags)
  result.add(@["--out:" & output, entry.source])

proc nimProgramBuildScript*(program: NimProgram;
                            buildDir, sourcesDir: string): string =
  ## The build edge's program: assemble the tree, compile every entry
  ## point, and stage them under `<buildDir>/destdir/usr/bin`. Exposed for
  ## the tests.
  let tree = buildDir / "tree"
  let bin = buildDir / "destdir" / "usr" / "bin"
  result = "set -e; "
  result.add("rm -rf " & shellQuote(buildDir) & "; mkdir -p " &
    shellQuote(tree) & " " & shellQuote(bin) & "; ")
  for source in program.archives:
    let unpacked = sourcesDir / source.archive.name
    if source.dest.len == 0:
      result.add("cp -a " & shellQuote(unpacked) & "/. " & shellQuote(tree) &
        "/; ")
    else:
      let target = tree / source.dest
      # A submodule's directory exists, empty, in the archive that names it.
      result.add("rm -rf " & shellQuote(target) & "; mkdir -p " &
        shellQuote(target.parentDir) & "; cp -a " & shellQuote(unpacked) &
        " " & shellQuote(target) & "; ")
  for step in program.prepare:
    result.add("(cd " & shellQuote(tree) & " && " & step & "); ")
  for entry in program.entries:
    let args = nimProgramCompileArgs(program, tree,
      buildDir / "nimcache" / entry.binary, entry, bin / entry.binary)
    result.add("(cd " & shellQuote(tree) & " && " &
      args.mapIt(shellQuote(it)).join(" ") & "); ")

proc emitNimProgramBuild*(program: NimProgram; tools: openArray[string]) =
  ## The recipe's `build:` body: one pinned fetch per archive, the compile
  ## edge, and the install mirror. `tools` are the identities the compile
  ## runs, besides `sh`, `nim`, `gcc`, `cp`, `mkdir` and `rm`.
  let root = activeProviderProjectRoot()
  let sources = root / ".repro" / (program.sourcesId & "-sources")
  var fetches: seq[BuildActionDef]
  for source in program.archives:
    fetches.add(emitPinnedFetchAction(root, program.sourcesId,
      source.archive, sources / source.archive.name))
  # Native only: the programs run on the machine that builds them.
  requireCrossTargetConsulted(program.sourcesId)
  var toolRefs = @["sh", "nim", "gcc", "cp", "mkdir", "rm"]
  for tool in tools:
    if tool notin toolRefs:
      toolRefs.add(tool)
  let buildDir = targetKeyedDir(".repro/build/" & program.sourcesId)
  let outputs = program.entries.mapIt(
    root / buildDir / "destdir" / "usr" / "bin" / it.binary)
  let compile = buildAction(
    id = program.sourcesId & ".compile",
    call = inlineExecCall(@["sh", "-c",
      nimProgramBuildScript(program, root / buildDir, sources)], root),
    inputs = fetches.mapIt(it.outputs[0]),
    outputs = outputs,
    deps = fetches.mapIt(it.id),
    cacheable = true,
    dependencyPolicy = automaticMonitorPolicy(),
    commandStatsId = program.sourcesId & ".compile",
    toolIdentityRefs = toolRefs)
  emitInstallTreeMirror(compile, buildDir, "destdir", program.package,
    "custom")
