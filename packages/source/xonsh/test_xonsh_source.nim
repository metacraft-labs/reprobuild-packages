## Interface and build-step tests for the xonsh source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("xonshSource")
  buildXonshSourcePackage()
  registeredShellActions("xonshSource").mapIt(it.command)

proc indexWhere(commands: seq[string]; pred: proc (c: string): bool): int =
  result = -1
  for i, command in commands:
    if pred(command):
      return i

const Tree = "$out/" & XonshModuleRoot

suite "xonshSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("xonshSource")
    check spec.url == XonshSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/xonsh-" & XonshVersion & ".tar.gz")
    check spec.hashHex == XonshSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("xonshSource")
    check versions.len == 1
    check versions[0].version == XonshVersion
    check versions[0].sourceRevision == XonshVersion
    check versions[0].sourceUrl == XonshSourceUrl
    check versions[0].sourceRepository == XonshSourceRepository

  test "builds with python3 and the bundled modules, runs on python3":
    check registeredAuthoredNativeBuildDeps("xonshSource") ==
      @XonshNativeBuildDeps
    for module in XonshBundledModules:
      check module in XonshNativeBuildDeps
    check registeredBuildDeps("xonshSource").len == 0
    check registeredRuntimeDeps("xonshSource") == @XonshRuntimeDeps

  test "copies the three top-level packages":
    let commands = buildCommands()
    check commands.anyIt(it == "cp -a $extracted/xonsh $extracted/xontrib " &
      "$extracted/xompletions " & Tree & "/")
    check commands.allIt("setup.py" notin it and "pip " notin it and
      "egg-info" notin it)

  test "regenerates the parser tables with a fixed hash seed":
    let commands = buildCommands()
    let removeAt = commands.indexWhere(proc (c: string): bool =
      c.startsWith("rm -f ") and "parser_table.py" in c)
    let generateAt = commands.indexWhere(proc (c: string): bool =
      "python3 -P -c" in c)
    check removeAt >= 0
    check generateAt > removeAt
    for table in XonshParserTables:
      check commands[removeAt].contains(Tree & "/xonsh/" & table & ".py")
    let generate = commands[generateAt]
    check generate.startsWith("PYTHONHASHSEED=0 PYTHONDONTWRITEBYTECODE=1 ")
    check generate.contains(XonshBuildTables)
    check generate.endsWith(" " & Tree)
    check XonshBuildTables.contains("yacc_table=\"parser_table\"")
    check XonshBuildTables.contains(
      "yacc_table=\"completion_parser_table\"")
    # The debug report goes, and both tables must exist afterwards.
    let reportAt = commands.find("rm -f " & Tree & "/xonsh/parser.out")
    check reportAt > generateAt
    check commands.anyIt(it == "test -s " & Tree &
      "/xonsh/parser_table.py && test -s " & Tree &
      "/xonsh/completion_parser_table.py")

  test "copies prompt_toolkit and wcwidth beside xonsh":
    let commands = buildCommands()
    check commands.anyIt(it == "for dep in python-prompt-toolkit " &
      "python-wcwidth; do root=$($dep); cp -a \"$root\"/. " & Tree &
      "/; done")
    check commands.anyIt(it == "test -f " & Tree &
      "/prompt_toolkit/__init__.py && test -f " & Tree &
      "/wcwidth/__init__.py")

  test "byte-compiles the finished tree reproducibly":
    let commands = buildCommands()
    let compileAt = commands.find(XonshByteCompile)
    let copyDepsAt = commands.indexWhere(proc (c: string): bool =
      c.startsWith("for dep in "))
    let tablesAt = commands.indexWhere(proc (c: string): bool =
      "python3 -P -c" in c)
    check compileAt > copyDepsAt
    check compileAt > tablesAt
    check XonshByteCompile.startsWith("cd " & Tree & " && PYTHONHASHSEED=0 ")
    check XonshByteCompile.contains(" --invalidation-mode checked-hash ")
    for package in XonshPackages:
      check XonshByteCompile.contains(" " & package)
    check XonshByteCompile.endsWith(" prompt_toolkit wcwidth")

  test "writes the four console scripts without exporting PYTHONPATH":
    let commands = buildCommands()
    for (command, module) in XonshCommands:
      let launcher = xonshLauncher(command, module)
      check launcher in commands
      check launcher.endsWith("> $out/bin/" & command)
      check launcher.contains("exec python3 -P -c ")
      check launcher.contains("from " & module & " import main")
      check launcher.contains("del sys.argv[:2]")
      check launcher.contains("\"$MODULE_ROOT\" \"$0\" \"$@\"")
      check launcher.contains("/../" & XonshModuleRoot & "\"")
      check "PYTHONPATH" notin launcher
      check ("chmod +x $out/bin/" & command) in commands
    let artifacts = registeredArtifacts("xonshSource")
    check artifacts.mapIt(it.artifactName) == @["xonsh"]
    check artifacts[0].kind == dakExecutable
