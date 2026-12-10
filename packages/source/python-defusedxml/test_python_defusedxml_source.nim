## The `python-defusedxml` recipe: the PyPI sdist, its package built into the
## module root by upstream's `setup.py build_py` under the catalog's
## setuptools.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonDefusedxmlSource")
  buildPythonDefusedxmlSourcePackage()
  for action in registeredShellActions("pythonDefusedxmlSource"):
    result.add(action.command)

suite "python-defusedxml source recipe":
  test "pins the PyPI sdist of the newest stable release":
    let spec = registeredFetchSpec("pythonDefusedxmlSource")
    check spec.kind == dfkTarball
    check spec.url == "https://files.pythonhosted.org/packages/0f/d5/c66da9b79e5bdb124974bfe172b4daf3c984ebd9c2a06e2b8a4dc7331c72/defusedxml-0.7.1.tar.gz"
    check spec.url.endsWith("/defusedxml-" & DefusedxmlVersion & ".tar.gz")
    check spec.hashHex ==
      "1bb3032db185915b62d7c6209c5a8792be6a32ab2fedacc84e01b52c51aa3e69"
    check spec.extractStrip == 1

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonDefusedxmlSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-defusedxml"
    check artifacts[0].kind == dakExecutable

  test "builds with the catalog's setuptools and packaging, no compiler":
    let deps = registeredNativeBuildDeps("pythonDefusedxmlSource")
    check "python-setuptools" in deps
    check "python-packaging" in deps
    var interpreters = 0
    for dep in deps:
      if dep.startsWith("python3"): inc interpreters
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
    check "cp -a $extracted/. $out/.defusedxml-build/src/" in commands
    check "rm -rf $out/.defusedxml-build\n" in commands & "\n"
    # No wheel: the catalog's setuptools carries no entry points, so its
    # egg_info and bdist_wheel commands cannot run. And no pip.
    check "bdist_wheel" notin commands
    check "build_meta" notin commands
    check "pip" notin commands
