## Contract test for the ``notoFontsCjkSerifSource`` recipe.
##
## It pins the recipe's declared contract, which is reproducible from the
## recipe alone: the exact upstream release zip (URL + SHA-256, fetched whole
## because a zip is not a tarball), the version metadata, the tools the
## install runs, the single ``fonts`` files artifact, and the shell steps that
## place the variable OpenType collection under
## ``share/fonts/opentype/noto-cjk``. It does not read a built install tree
## (the suite runs from the repository root, so that would depend on
## host-local build output).

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

const
  ExpectedUrl =
    "https://github.com/notofonts/noto-cjk/releases/download/Serif2.003/02_NotoSerifCJK-OTF-VF.zip"
  ExpectedHash =
    "7898cfb54156cc0d8a2f2c00d5645c573ff367d03d29085bb495966d99d2529e"
  FontDir = "$out/share/fonts/opentype/noto-cjk"
  Faces = ["NotoSerifCJK-VF.otf.ttc"]

proc commands(): seq[string] =
  for action in registeredShellActions("notoFontsCjkSerifSource"):
    result.add(action.command)

suite "Noto Serif CJK source recipe":
  test "pins the upstream variable-font release zip":
    let spec = registeredFetchSpec("notoFontsCjkSerifSource")
    check spec.packageName == "notoFontsCjkSerifSource"
    check spec.kind == dfkDataFile
    check spec.url == ExpectedUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex == ExpectedHash

    let versions = registeredVersions("notoFontsCjkSerifSource")
    check versions.len == 1
    check versions[0].version == "2.003"
    check versions[0].sourceRevision == "Serif2.003"
    check versions[0].sourceUrl == ExpectedUrl
    check versions[0].sourceRepository ==
      "https://github.com/notofonts/noto-cjk"

  test "installs with an interpreter and file tools, no compiler":
    let deps = registeredAuthoredNativeBuildDeps("notoFontsCjkSerifSource")
    check deps == @["sh", "rm", "mkdir", "cp", "python3 >=3.10"]
    check registeredBuildDeps("notoFontsCjkSerifSource").len == 0
    check registeredRuntimeDeps("notoFontsCjkSerifSource").len == 0

  test "declares one fonts artifact with the variable OTC files":
    let artifacts = registeredArtifacts("notoFontsCjkSerifSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "fonts"
    check artifacts[0].kind == dakFiles

    let script = commands().join("\n")
    check "$extracted/source $extracted/unpacked" in script
    for face in Faces:
      # Extracted from the variable OTC directory of the zip ...
      check ("Variable/OTC/" & face) in script
      # ... and checked to be present and non-empty in the build output.
      check ("test -s " & FontDir & "/" & face) in script
    check FontDir & "/" in script
    check "$out/share/licenses/noto-fonts-cjk-serif/LICENSE" in script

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
