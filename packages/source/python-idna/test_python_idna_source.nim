## The `python-idna` realization: upstream's PyPI wheel, kept whole by the
## fetch and unpacked by the build host's interpreter.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonIdnaSource")
  buildPythonIdnaSourcePackage()
  for action in registeredShellActions("pythonIdnaSource"):
    result.add(action.command)

suite "python-idna wheel realization":
  test "pins the pure-Python wheel of the newest release":
    let spec = registeredFetchSpec("pythonIdnaSource")
    check spec.url == "https://files.pythonhosted.org/packages/1a/b2/3b613e8a32f9de30d202ae40031f4946248eb716797a3ecb4fc9d9610ef5/idna-3.21-py3-none-any.whl"
    check spec.url.endsWith("-" & IdnaVersion & "-py3-none-any.whl")
    check spec.hashHex ==
      "387ab0bbea1ee7a196ea5b24eb007bad0242cc3127fe96713939942bc9e720d7"

  test "the wheel is fetched whole, not run through tar":
    # A wheel is a zip archive; the tarball fetch kind would fail on it.
    check registeredFetchSpec("pythonIdnaSource").kind == dfkDataFile

  test "unpacking needs only an interpreter":
    var interpreters = 0
    for dep in registeredNativeBuildDeps("pythonIdnaSource"):
      if dep.startsWith("python3"): inc interpreters
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
    check interpreters == 1
    let commands = buildCommands().join("\n")
    check "python3 -m zipfile -e $extracted/source $out/share/python-modules" in commands
    check "idna/__init__.py" in commands

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonIdnaSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-idna"
    check artifacts[0].kind == dakExecutable

  test "names the modules it imports as runtime dependencies":
    check registeredRuntimeDeps("pythonIdnaSource") == newSeq[string]()
