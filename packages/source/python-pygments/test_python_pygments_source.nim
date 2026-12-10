## The `python-pygments` realization: upstream's PyPI wheel, kept whole by the
## fetch and unpacked by the build host's interpreter.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonPygmentsSource")
  buildPythonPygmentsSourcePackage()
  for action in registeredShellActions("pythonPygmentsSource"):
    result.add(action.command)

suite "python-pygments wheel realization":
  test "pins the pure-Python wheel of the newest release":
    let spec = registeredFetchSpec("pythonPygmentsSource")
    check spec.url == "https://files.pythonhosted.org/packages/71/46/17f022dd3e953bf20a04a028a21ec746d942f8d2af30fa0f124fa0e6a684/pygments-2.21.0-py3-none-any.whl"
    check spec.url.endsWith("-" & PygmentsVersion & "-py3-none-any.whl")
    check spec.hashHex ==
      "2363c69b61c4a97c838da3b130dcd6468f4848992b21a82f2a63ec34377137d9"

  test "the wheel is fetched whole, not run through tar":
    # A wheel is a zip archive; the tarball fetch kind would fail on it.
    check registeredFetchSpec("pythonPygmentsSource").kind == dfkDataFile

  test "unpacking needs only an interpreter":
    var interpreters = 0
    for dep in registeredNativeBuildDeps("pythonPygmentsSource"):
      if dep.startsWith("python3"): inc interpreters
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
    check interpreters == 1
    let commands = buildCommands().join("\n")
    check "python3 -m zipfile -e $extracted/source $out/share/python-modules" in commands
    check "pygments/__init__.py" in commands

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonPygmentsSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-pygments"
    check artifacts[0].kind == dakExecutable

  test "names the modules it imports as runtime dependencies":
    check registeredRuntimeDeps("pythonPygmentsSource") == newSeq[string]()
