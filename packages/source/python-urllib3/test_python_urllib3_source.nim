## The `python-urllib3` realization: upstream's PyPI wheel, kept whole by the
## fetch and unpacked by the build host's interpreter.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonUrllib3Source")
  buildPythonUrllib3SourcePackage()
  for action in registeredShellActions("pythonUrllib3Source"):
    result.add(action.command)

suite "python-urllib3 wheel realization":
  test "pins the pure-Python wheel of the newest release":
    let spec = registeredFetchSpec("pythonUrllib3Source")
    check spec.url == "https://files.pythonhosted.org/packages/92/9d/c4e665119135114480843e7ab388fa94d8480650450e6f8e26b70d323a4c/urllib3-2.8.0-py3-none-any.whl"
    check spec.url.endsWith("-" & Urllib3Version & "-py3-none-any.whl")
    check spec.hashHex ==
      "0cf3cae568d36aa9576b28dfb35f11328f1cb974ca7647d9475ebb86c75ac6e3"

  test "the wheel is fetched whole, not run through tar":
    # A wheel is a zip archive; the tarball fetch kind would fail on it.
    check registeredFetchSpec("pythonUrllib3Source").kind == dfkDataFile

  test "unpacking needs only an interpreter":
    var interpreters = 0
    for dep in registeredNativeBuildDeps("pythonUrllib3Source"):
      if dep.startsWith("python3"): inc interpreters
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
    check interpreters == 1
    let commands = buildCommands().join("\n")
    check "python3 -m zipfile -e $extracted/source $out/share/python-modules" in commands
    check "urllib3/__init__.py" in commands

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonUrllib3Source")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-urllib3"
    check artifacts[0].kind == dakExecutable

  test "names the modules it imports as runtime dependencies":
    check registeredRuntimeDeps("pythonUrllib3Source") == newSeq[string]()
