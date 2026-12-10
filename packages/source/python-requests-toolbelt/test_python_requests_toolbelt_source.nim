## The `python-requests-toolbelt` recipe: the PyPI sdist, its packages built
## into the module root by upstream's `setup.py build_py` under the catalog's
## setuptools.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonRequestsToolbeltSource")
  buildPythonRequestsToolbeltSourcePackage()
  for action in registeredShellActions("pythonRequestsToolbeltSource"):
    result.add(action.command)

suite "python-requests-toolbelt source recipe":
  test "pins the PyPI sdist of the newest release":
    let spec = registeredFetchSpec("pythonRequestsToolbeltSource")
    check spec.kind == dfkTarball
    check spec.url == "https://files.pythonhosted.org/packages/f3/61/d7545dafb7ac2230c70d38d31cbfe4cc64f7144dc41f6e4e4b78ecd9f5bb/requests-toolbelt-1.0.0.tar.gz"
    check spec.url.endsWith("/requests-toolbelt-1.0.0.tar.gz")
    check spec.hashHex ==
      "7681a0a3d047012b5bdc0ee37d7f8f07ebe76ab08caeccfc3921ce23c88d5bc6"
    check spec.extractStrip == 1

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonRequestsToolbeltSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-requests-toolbelt"
    check artifacts[0].kind == dakExecutable

  test "builds with the catalog's setuptools and packaging, no compiler":
    let deps = registeredNativeBuildDeps("pythonRequestsToolbeltSource")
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
    check "cp -a $extracted/. $out/.requests-toolbelt-build/src/" in commands
    check "rm -rf $out/.requests-toolbelt-build\n" in commands & "\n"
    # No wheel: the catalog's setuptools carries no entry points, so its
    # egg_info and bdist_wheel commands cannot run. And no pip.
    check "bdist_wheel" notin commands
    check "build_meta" notin commands
    check "pip" notin commands

  test "requires requests at run time, not at build time":
    check "python-requests" notin registeredNativeBuildDeps("pythonRequestsToolbeltSource")
    check registeredRuntimeDeps("pythonRequestsToolbeltSource") == @["python-requests"]
