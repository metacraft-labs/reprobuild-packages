## The `python-multidict` recipe: the PyPI sdist, its pure-Python package built
## into the module root by upstream's `setup.py build_py` under the catalog's
## setuptools.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonMultidictSource")
  buildPythonMultidictSourcePackage()
  for action in registeredShellActions("pythonMultidictSource"):
    result.add(action.command)

suite "python-multidict source recipe":
  test "pins the PyPI sdist of the newest release":
    let spec = registeredFetchSpec("pythonMultidictSource")
    check spec.kind == dfkTarball
    check spec.url == "https://files.pythonhosted.org/packages/7b/6b/29ef8e752f5854dcc267ded0652c475bec99b86f255957a0d4fcad657b18/multidict-7.2.1.tar.gz"
    check spec.url.endsWith("/multidict-7.2.1.tar.gz")
    check spec.hashHex ==
      "e8af3e6f1bdbc31fd762b094133b478b89988eaebc63cbe82b1d9e3bbd15cede"
    check spec.extractStrip == 1

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonMultidictSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-multidict"
    check artifacts[0].kind == dakExecutable

  test "builds with the catalog's setuptools and packaging, no compiler":
    let deps = registeredNativeBuildDeps("pythonMultidictSource")
    check "python-setuptools" in deps
    check "python-packaging" in deps
    var interpreters = 0
    for dep in deps:
      if dep.startsWith("python3"):
        inc interpreters
        check dep == "python3 >=3.11"
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
    check interpreters == 1

  test "builds the package with upstream's setup.py build_py":
    let commands = buildCommands().join("\n")
    # setuptools is imported first, so its `distutils` serves setup.py.
    check "import runpy, sys, setuptools; sys.argv[0] = \"setup.py\"" in commands
    check "runpy.run_path(\"setup.py\", run_name=\"__main__\")" in commands
    check "build_py --build-lib $out/share/python-modules" in commands
    check "PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1" in commands
    check "PYTHONPATH=\"$(python-packaging):$(python-setuptools)\"" in commands
    # The sdist is copied before setup.py runs in it, and the scratch copy
    # is removed again.
    check "cp -a $extracted/. $out/.multidict-build/src/" in commands
    check "rm -rf $out/.multidict-build\n" in commands & "\n"
    # No wheel: the catalog's setuptools carries no entry points, so its
    # egg_info and bdist_wheel commands cannot run. And no pip.
    check "bdist_wheel" notin commands
    check "build_meta" notin commands
    check "pip" notin commands

  test "builds upstream's pure-Python implementation, not the C extension":
    let commands = buildCommands()
    var setupRuns = 0
    for command in commands:
      if "build_py" in command:
        inc setupRuns
        check "MULTIDICT_NO_EXTENSIONS=1 " in command
    check setupRuns == 1
    let joined = commands.join("\n")
    check "multidict/_multidict_py.py" in joined
    check "multidict/*.so" in joined
