## The `python-requests` realization: upstream's PyPI wheel, kept whole by the
## fetch and unpacked by the build host's interpreter.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonRequestsSource")
  buildPythonRequestsSourcePackage()
  for action in registeredShellActions("pythonRequestsSource"):
    result.add(action.command)

suite "python-requests wheel realization":
  test "pins the pure-Python wheel of the newest release":
    let spec = registeredFetchSpec("pythonRequestsSource")
    check spec.url == "https://files.pythonhosted.org/packages/a0/f4/c67b0b3f1b9245e8d266f0f112c500d50e5b4e83cb6f3b71b6528104182a/requests-2.34.2-py3-none-any.whl"
    check spec.url.endsWith("-" & RequestsVersion & "-py3-none-any.whl")
    check spec.hashHex ==
      "2a0d60c172f83ac6ab31e4554906c0f3b3588d37b5cb939b1c061f4907e278e0"

  test "the wheel is fetched whole, not run through tar":
    # A wheel is a zip archive; the tarball fetch kind would fail on it.
    check registeredFetchSpec("pythonRequestsSource").kind == dfkDataFile

  test "unpacking needs only an interpreter":
    var interpreters = 0
    for dep in registeredNativeBuildDeps("pythonRequestsSource"):
      if dep.startsWith("python3"): inc interpreters
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
    check interpreters == 1
    let commands = buildCommands().join("\n")
    check "python3 -m zipfile -e $extracted/source $out/share/python-modules" in commands
    check "requests/__init__.py" in commands

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonRequestsSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-requests"
    check artifacts[0].kind == dakExecutable

  test "names the modules it imports as runtime dependencies":
    check registeredRuntimeDeps("pythonRequestsSource") == @["python-urllib3", "python-idna", "python-certifi", "python-charset-normalizer"]
