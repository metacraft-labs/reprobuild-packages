## Contract tests for the todo.txt-cli source recipe: the pinned release
## archive and the layout of upstream's `make install`.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  registeredShellActions("todoTxtCliSource").mapIt(it.command)

suite "todoTxtCliSource source recipe":
  test "pins the 2.15.0 release archive":
    let spec = registeredFetchSpec("todoTxtCliSource")
    check spec.packageName == "todoTxtCliSource"
    check spec.url == TodoTxtCliSourceUrl
    check spec.url.endsWith("/v2.15.0/todo.txt_cli-2.15.0.tar.gz")
    check spec.hashHex == TodoTxtCliSourceHash
    check spec.hashHex ==
      "f7b5da8e5c43cfc217efd62b874a7ab2a4b4d9db7c3567a1bdb54c807201ece2"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("todoTxtCliSource")
    check versions.len == 1
    check versions[0].version == TodoTxtCliVersion
    check versions[0].sourceRevision == "v2.15.0"
    check versions[0].sourceUrl == TodoTxtCliSourceUrl
    check versions[0].sourceRepository == TodoTxtCliSourceRepository

  test "installs a Bash script and needs no toolchain":
    check registeredAuthoredNativeBuildDeps("todoTxtCliSource") ==
      @TodoTxtCliNativeBuildDeps
    check registeredRuntimeDeps("todoTxtCliSource") == @TodoTxtCliRuntimeDeps
    for dep in registeredNativeBuildDeps("todoTxtCliSource"):
      check not dep.startsWith("gcc")
      check not dep.startsWith("make")

  test "follows upstream's make install layout":
    let artifacts = registeredArtifacts("todoTxtCliSource")
    check artifacts.mapIt(it.artifactName) == @["todo.sh"]
    check artifacts[0].kind == dakExecutable

    let commands = buildCommands()
    check "cp $extracted/todo.sh $out/bin/todo.sh && chmod 755 $out/bin/todo.sh" in
      commands
    check "cp $extracted/todo_completion " &
      "$out/share/bash-completion/completions/todo.sh" in commands
    check "cp $extracted/todo.cfg $out/share/todo-txt-cli/todo.cfg" in commands
    check commands[^1] == "chmod 644 " &
      "$out/share/bash-completion/completions/todo.sh " &
      "$out/share/todo-txt-cli/todo.cfg"
    # A published package carries the bin and share trees only, so the
    # configuration must not be installed under etc, where it would be lost.
    check commands.allIt("$out/etc" notin it)
    # The configuration is installed as upstream ships it: no probe of the
    # build machine's sed rewrites it.
    check commands.allIt("sed" notin it)
    check commands.allIt("cd $extracted" notin it)

    let rows = registeredShellActions("todoTxtCliSource")
    for index, row in rows:
      check row.packageName == "todoTxtCliSource"
      check row.artifactName == "todo.sh"
      check row.id == "todoTxtCliSource-todo.sh-" & $(index + 1)
