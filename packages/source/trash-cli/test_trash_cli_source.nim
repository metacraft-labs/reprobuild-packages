## The `trash-cli` from-source recipe: the PyPI sdist, its two runtime
## modules copied in, and one launcher per upstream command.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "trash-cli source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("trashCliSource")
    check spec.url ==
      "https://files.pythonhosted.org/packages/source/t/trash-cli/trash_cli-0.26.9.29.tar.gz"
    check spec.hashHex ==
      "2ca3300fd9f3b0334cb3f576a3ec95ced8593cc729df4332608d69a28eb50fb0"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("trashCliSource")
    check versions.len == 1
    check versions[0].version == TrashCliVersion

  test "upstream's two runtime requirements are catalog modules":
    let deps = registeredNativeBuildDeps("trashCliSource")
    check "python-six" in deps
    check "python-psutil" in deps
    check registeredRuntimeDeps("trashCliSource") == @["python3 >=3.8"]
    for dep in deps:
      check not dep.startsWith("gcc")

  test "every upstream command gets a launcher":
    var all = ""
    for row in registeredShellActions("trashCliSource"):
      all.add(row.command & "\n")
    check TrashCliCommands.len == 6
    for command in TrashCliCommands:
      check ("> $out/bin/" & command & "\n") in all
      check ("scripts/" & command & "\"") in trashCliLauncherCommand(command)
    check "cp -r $extracted/trashcli $out/share/trash-cli/" in all
    check "for dep in python-six python-psutil" in all
    check "man1" in all

  test "the package exports trash-put":
    let artifacts = registeredArtifacts("trashCliSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "trash-put"
    check artifacts[0].kind == dakExecutable
