## The `python-rich` realization: upstream's PyPI wheel, kept whole by the
## fetch and unpacked by the build host's interpreter.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonRichSource")
  buildPythonRichSourcePackage()
  for action in registeredShellActions("pythonRichSource"):
    result.add(action.command)

suite "python-rich wheel realization":
  test "pins the pure-Python wheel of the newest release":
    let spec = registeredFetchSpec("pythonRichSource")
    check spec.url == "https://files.pythonhosted.org/packages/82/3b/64d4899d73f91ba49a8c18a8ff3f0ea8f1c1d75481760df8c68ef5235bf5/rich-15.0.0-py3-none-any.whl"
    check spec.url.endsWith("-" & RichVersion & "-py3-none-any.whl")
    check spec.hashHex ==
      "33bd4ef74232fb73fe9279a257718407f169c09b78a87ad3d296f548e27de0bb"

  test "the wheel is fetched whole, not run through tar":
    # A wheel is a zip archive; the tarball fetch kind would fail on it.
    check registeredFetchSpec("pythonRichSource").kind == dfkDataFile

  test "unpacking needs only an interpreter":
    var interpreters = 0
    for dep in registeredNativeBuildDeps("pythonRichSource"):
      if dep.startsWith("python3"): inc interpreters
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
    check interpreters == 1
    let commands = buildCommands().join("\n")
    check "python3 -m zipfile -e $extracted/source $out/share/python-modules" in commands
    check "rich/__init__.py" in commands

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonRichSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-rich"
    check artifacts[0].kind == dakExecutable

  test "names the modules it imports as runtime dependencies":
    check registeredRuntimeDeps("pythonRichSource") == @["python-markdown-it-py", "python-pygments"]
