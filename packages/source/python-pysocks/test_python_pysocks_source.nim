## The `python-pysocks` recipe: the PyPI sdist, its two modules built into the
## module root by upstream's `setup.py build_py` under the catalog's
## setuptools.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonPysocksSource")
  buildPythonPysocksSourcePackage()
  for action in registeredShellActions("pythonPysocksSource"):
    result.add(action.command)

suite "python-pysocks source recipe":
  test "pins the PyPI sdist of the newest release":
    let spec = registeredFetchSpec("pythonPysocksSource")
    check spec.kind == dfkTarball
    check spec.url == "https://files.pythonhosted.org/packages/bd/11/293dd436aea955d45fc4e8a35b6ae7270f5b8e00b53cf6c024c83b657a11/PySocks-1.7.1.tar.gz"
    check spec.url.endsWith("/PySocks-1.7.1.tar.gz")
    check spec.hashHex ==
      "3f8804571ebe159c380ac6de37643bb4685970655d3bba243530d6558b799aa0"
    check spec.extractStrip == 1

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonPysocksSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-pysocks"
    check artifacts[0].kind == dakExecutable

  test "builds with the catalog's setuptools and packaging, no compiler":
    let deps = registeredNativeBuildDeps("pythonPysocksSource")
    check "python-setuptools" in deps
    check "python-packaging" in deps
    var interpreters = 0
    for dep in deps:
      if dep.startsWith("python3"):
        inc interpreters
        check dep == "python3 >=3.9"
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
    check "cp -a $extracted/. $out/.pysocks-build/src/" in commands
    check "rm -rf $out/.pysocks-build\n" in commands & "\n"
    # No wheel: the catalog's setuptools carries no entry points, so its
    # egg_info and bdist_wheel commands cannot run. And no pip.
    check "bdist_wheel" notin commands
    check "build_meta" notin commands
    check "pip" notin commands

  test "installs the two top-level modules":
    let commands = buildCommands().join("\n")
    check "python-modules/socks.py" in commands
    check "python-modules/sockshandler.py" in commands
