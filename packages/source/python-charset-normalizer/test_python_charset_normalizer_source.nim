## The `python-charset-normalizer` realization: upstream's PyPI wheel, kept whole by the
## fetch and unpacked by the build host's interpreter.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonCharsetNormalizerSource")
  buildPythonCharsetNormalizerSourcePackage()
  for action in registeredShellActions("pythonCharsetNormalizerSource"):
    result.add(action.command)

suite "python-charset-normalizer wheel realization":
  test "pins the pure-Python wheel of the newest release":
    let spec = registeredFetchSpec("pythonCharsetNormalizerSource")
    check spec.url == "https://files.pythonhosted.org/packages/d2/0d/07ab8eb9b7015274353eac2add4067bde1ab1b51912bbae505392905eedd/charset_normalizer-3.5.3-py3-none-any.whl"
    check spec.url.endsWith("-" & CharsetNormalizerVersion & "-py3-none-any.whl")
    check spec.hashHex ==
      "96e268b0cbda016ac519513294fcd17032264085b600abaac58b93049477e132"

  test "the wheel is fetched whole, not run through tar":
    # A wheel is a zip archive; the tarball fetch kind would fail on it.
    check registeredFetchSpec("pythonCharsetNormalizerSource").kind == dfkDataFile

  test "unpacking needs only an interpreter":
    var interpreters = 0
    for dep in registeredNativeBuildDeps("pythonCharsetNormalizerSource"):
      if dep.startsWith("python3"): inc interpreters
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
    check interpreters == 1
    let commands = buildCommands().join("\n")
    check "python3 -m zipfile -e $extracted/source $out/share/python-modules" in commands
    check "charset_normalizer/__init__.py" in commands

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonCharsetNormalizerSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-charset-normalizer"
    check artifacts[0].kind == dakExecutable

  test "names the modules it imports as runtime dependencies":
    check registeredRuntimeDeps("pythonCharsetNormalizerSource") == newSeq[string]()
