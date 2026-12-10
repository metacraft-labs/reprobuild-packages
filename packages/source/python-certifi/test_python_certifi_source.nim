## The `python-certifi` realization: upstream's PyPI wheel, kept whole by the
## fetch and unpacked by the build host's interpreter.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonCertifiSource")
  buildPythonCertifiSourcePackage()
  for action in registeredShellActions("pythonCertifiSource"):
    result.add(action.command)

suite "python-certifi wheel realization":
  test "pins the pure-Python wheel of the newest release":
    let spec = registeredFetchSpec("pythonCertifiSource")
    check spec.url == "https://files.pythonhosted.org/packages/6d/39/5eec3296860b94ac20bb8ed807725b88f6adfab3f343df592afd975f5f86/certifi-2026.11.20-py3-none-any.whl"
    check spec.url.endsWith("-" & CertifiVersion & "-py3-none-any.whl")
    check spec.hashHex ==
      "7422df25243767b9877031a2248cb14d09ddac9beee846f4cef3d5c9191d488f"

  test "the wheel is fetched whole, not run through tar":
    # A wheel is a zip archive; the tarball fetch kind would fail on it.
    check registeredFetchSpec("pythonCertifiSource").kind == dfkDataFile

  test "unpacking needs only an interpreter":
    var interpreters = 0
    for dep in registeredNativeBuildDeps("pythonCertifiSource"):
      if dep.startsWith("python3"): inc interpreters
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
    check interpreters == 1
    let commands = buildCommands().join("\n")
    check "python3 -m zipfile -e $extracted/source $out/share/python-modules" in commands
    check "certifi/cacert.pem" in commands

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonCertifiSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-certifi"
    check artifacts[0].kind == dakExecutable

  test "names the modules it imports as runtime dependencies":
    check registeredRuntimeDeps("pythonCertifiSource") == newSeq[string]()
