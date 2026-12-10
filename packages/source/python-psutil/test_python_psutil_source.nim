## The `python-psutil` module root: the PyPI sdist, its C extension compiled
## in a scratch copy.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "python-psutil source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonPsutilSource")
    check spec.url ==
      "https://files.pythonhosted.org/packages/source/p/psutil/psutil-7.2.2.tar.gz"
    check spec.hashHex ==
      "0746f5f8d406af344fd547f1c8daa5f5c33dbc293bb8d6a16d80b4bb88f59372"
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "declares the interpreter, setuptools and a C compiler":
    let deps = registeredNativeBuildDeps("pythonPsutilSource")
    check "python3 >=3.8" in deps
    check "python-setuptools" in deps
    check "gcc >=11" in deps

  test "builds the extension in place and publishes the module root":
    let artifacts = registeredArtifacts("pythonPsutilSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-psutil"
    var all = ""
    for row in registeredShellActions("pythonPsutilSource"):
      all.add(row.command & "\n")
    check "python3 setup.py build_ext --inplace" in all
    check "$(python-setuptools)" in all
    # The extracted source is never the compile directory.
    check "cd $extracted" notin all
    check "> $out/bin/python-psutil" in all
