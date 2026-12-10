## The `ranger` from-source recipe: the PyPI sdist, a copy of the package,
## and two relocatable launchers.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "ranger source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("rangerSource")
    check spec.url ==
      "https://files.pythonhosted.org/packages/source/r/ranger-fm/ranger_fm-1.9.4.tar.gz"
    check spec.hashHex ==
      "bee308b636137b9135111fc795a57cdbb95257f2670101042ac3d7747dec32c8"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("rangerSource")
    check versions.len == 1
    check versions[0].version == "1.9.4"
    check versions[0].sourceRevision == "v1.9.4"

  test "runs on the catalog's interpreter and needs no compiler":
    check registeredRuntimeDeps("rangerSource") ==
      rangerRuntimeDeps(DefaultRangerOptions)
    for dep in registeredNativeBuildDeps("rangerSource"):
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")

  test "the package exports the ranger command":
    let artifacts = registeredArtifacts("rangerSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "rangerSource"
    check artifacts[0].artifactName == "ranger"
    check artifacts[0].kind == dakExecutable

  test "install actions copy the package and write both launchers":
    let rows = registeredShellActions("rangerSource")
    var all = ""
    for row in rows:
      check row.packageName == "rangerSource"
      check row.artifactName == "ranger"
      all.add(row.command & "\n")
    check "cp -r $extracted/ranger $out/share/ranger/" in all
    check "ranger-main.py" in all
    # `-O`, as upstream's shebang: ranger keys its debug mode on __debug__.
    check "exec python3 -O" in all
    check "python3 -m ranger.ext.rifle" in all
    check "> $out/bin/ranger" in all
    check "> $out/bin/rifle" in all
    check "ranger.1" in all and "rifle.1" in all
    check "ranger.desktop" in all
    # printf's format string: `%%` so the script receives `${0%/*}`.
    check "${0%%/*}" in all

suite "ranger options":
  test "the defaults add nothing beyond the interpreter and the pager":
    check rangerRuntimeDeps(DefaultRangerOptions) == @["python3 >=3.8", "less"]

  test "each Nixpkgs switch adds what it adds there":
    let deps = rangerRuntimeDeps(RangerOptions(imagePreview: true,
      sixelPreview: true, improvedEncodingDetection: true,
      rightToLeftText: true))
    check "python-pillow" in deps
    check "imagemagick" in deps
    check "python-chardet" in deps
    check "python-bidi" in deps
