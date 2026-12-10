## The `python-mdurl` realization: upstream's PyPI wheel, kept whole by the
## fetch and unpacked by the build host's interpreter.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonMdurlSource")
  buildPythonMdurlSourcePackage()
  for action in registeredShellActions("pythonMdurlSource"):
    result.add(action.command)

suite "python-mdurl wheel realization":
  test "pins the pure-Python wheel of the newest release":
    let spec = registeredFetchSpec("pythonMdurlSource")
    check spec.url == "https://files.pythonhosted.org/packages/b3/38/89ba8ad64ae25be8de66a6d463314cf1eb366222074cfda9ee839c56a4b4/mdurl-0.1.2-py3-none-any.whl"
    check spec.url.endsWith("-" & MdurlVersion & "-py3-none-any.whl")
    check spec.hashHex ==
      "84008a41e51615a49fc9966191ff91509e3c40b939176e643fd50a5c2196b8f8"

  test "the wheel is fetched whole, not run through tar":
    # A wheel is a zip archive; the tarball fetch kind would fail on it.
    check registeredFetchSpec("pythonMdurlSource").kind == dfkDataFile

  test "unpacking needs only an interpreter":
    var interpreters = 0
    for dep in registeredNativeBuildDeps("pythonMdurlSource"):
      if dep.startsWith("python3"): inc interpreters
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
    check interpreters == 1
    let commands = buildCommands().join("\n")
    check "python3 -m zipfile -e $extracted/source $out/share/python-modules" in commands
    check "mdurl/__init__.py" in commands

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonMdurlSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-mdurl"
    check artifacts[0].kind == dakExecutable

  test "names the modules it imports as runtime dependencies":
    check registeredRuntimeDeps("pythonMdurlSource") == newSeq[string]()
