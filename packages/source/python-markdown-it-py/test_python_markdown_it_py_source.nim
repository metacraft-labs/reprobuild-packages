## The `python-markdown-it-py` realization: upstream's PyPI wheel, kept whole by the
## fetch and unpacked by the build host's interpreter.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonMarkdownItPySource")
  buildPythonMarkdownItPySourcePackage()
  for action in registeredShellActions("pythonMarkdownItPySource"):
    result.add(action.command)

suite "python-markdown-it-py wheel realization":
  test "pins the pure-Python wheel of the newest release":
    let spec = registeredFetchSpec("pythonMarkdownItPySource")
    check spec.url == "https://files.pythonhosted.org/packages/c9/31/5f0ac2f1a1c67423c995c731a11cd4ad05d081a2be969d74f868bdb9cc70/markdown_it_py-4.3.0-py3-none-any.whl"
    check spec.url.endsWith("-" & MarkdownItPyVersion & "-py3-none-any.whl")
    check spec.hashHex ==
      "7aa1511a46c39138de78d9eba92ce47e63124d8003fc98b3a351909e04239efa"

  test "the wheel is fetched whole, not run through tar":
    # A wheel is a zip archive; the tarball fetch kind would fail on it.
    check registeredFetchSpec("pythonMarkdownItPySource").kind == dfkDataFile

  test "unpacking needs only an interpreter":
    var interpreters = 0
    for dep in registeredNativeBuildDeps("pythonMarkdownItPySource"):
      if dep.startsWith("python3"): inc interpreters
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
    check interpreters == 1
    let commands = buildCommands().join("\n")
    check "python3 -m zipfile -e $extracted/source $out/share/python-modules" in commands
    check "markdown_it/__init__.py" in commands

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonMarkdownItPySource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-markdown-it-py"
    check artifacts[0].kind == dakExecutable

  test "names the modules it imports as runtime dependencies":
    check registeredRuntimeDeps("pythonMarkdownItPySource") == @["python-mdurl"]
