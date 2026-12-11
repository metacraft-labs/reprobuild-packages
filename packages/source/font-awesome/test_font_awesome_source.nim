## Contract test for the ``fontAwesomeSource`` recipe.
##
## It pins the recipe's declared contract, which is reproducible from the
## recipe alone: the exact upstream release zip (URL + SHA-256, fetched whole
## because a zip is not a tarball), the version metadata, the tools the
## install runs, the single ``fonts`` files artifact, and the shell steps that
## place the three desktop OTF files under ``share/fonts/opentype``. It does
## not read a built install tree (the suite runs from the repository root, so
## that would depend on host-local build output).

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

const
  ExpectedUrl =
    "https://github.com/FortAwesome/Font-Awesome/releases/download/7.3.1/fontawesome-free-7.3.1-desktop.zip"
  ExpectedHash =
    "c61edde261707f33376a28e9a30bb8c70c1a20bf0bd975206b809f3b3b70add5"
  FontDir = "$out/share/fonts/opentype/font-awesome"

proc commands(): seq[string] =
  for action in registeredShellActions("fontAwesomeSource"):
    result.add(action.command)

suite "Font Awesome source recipe":
  test "pins the upstream desktop release zip":
    let spec = registeredFetchSpec("fontAwesomeSource")
    check spec.packageName == "fontAwesomeSource"
    check spec.kind == dfkDataFile
    check spec.url == ExpectedUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex == ExpectedHash

    let versions = registeredVersions("fontAwesomeSource")
    check versions.len == 1
    check versions[0].version == "7.3.1"
    check versions[0].sourceRevision == "7.3.1"
    check versions[0].sourceUrl == ExpectedUrl
    check versions[0].sourceRepository ==
      "https://github.com/FortAwesome/Font-Awesome"

  test "installs with an interpreter and file tools, no compiler":
    let deps = registeredAuthoredNativeBuildDeps("fontAwesomeSource")
    check deps == @["sh", "rm", "mkdir", "cp", "python3 >=3.10"]
    check registeredBuildDeps("fontAwesomeSource").len == 0
    check registeredRuntimeDeps("fontAwesomeSource").len == 0

  test "declares one fonts artifact that installs the three OTF files":
    let artifacts = registeredArtifacts("fontAwesomeSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "fonts"
    check artifacts[0].kind == dakFiles

    let script = commands().join("\n")
    check "python3 -m zipfile -e $extracted/source" in script
    check "otfs/*.otf " & FontDir & "/" in script
    for face in ["Font Awesome 7 Free-Solid-900.otf",
                 "Font Awesome 7 Free-Regular-400.otf",
                 "Font Awesome 7 Brands-Regular-400.otf"]:
      check (FontDir & "/" & face) in script
    check "$out/share/licenses/font-awesome/LICENSE.txt" in script

  test "writes only under $out/share, which the install mirror publishes":
    # reprobuild's install mirror for shell recipes copies `$out/share` to
    # `.repro/output/install/usr/share`, where the catalog's fontconfig
    # (prefix `/usr`) looks. A write to any other `$out` path would not reach
    # it, and a `$out/usr` tree would replace the `share` copy.
    check "share" in customMirrorFallbackSubdirs
    for command in commands():
      var at = command.find("$out")
      while at >= 0:
        check command[at ..< min(command.len, at + 11)] == "$out/share/"
        at = command.find("$out", at + 1)
