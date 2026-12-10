## The `python-six` module root: one file from the PyPI sdist.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "python-six source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonSixSource")
    check spec.url ==
      "https://files.pythonhosted.org/packages/source/s/six/six-1.17.0.tar.gz"
    check spec.hashHex ==
      "ff70335d468e7eb6ec65b95b99d3a2836546063f63acc5171de367e834932a81"
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "copies the module and writes the module-root command":
    let artifacts = registeredArtifacts("pythonSixSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-six"
    var all = ""
    for row in registeredShellActions("pythonSixSource"):
      all.add(row.command & "\n")
    check "cp $extracted/six.py $out/share/python-modules/" in all
    check "> $out/bin/python-six" in all
    for dep in registeredNativeBuildDeps("pythonSixSource"):
      check not dep.startsWith("gcc")
