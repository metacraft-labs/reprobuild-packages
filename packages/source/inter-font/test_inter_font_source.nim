## Contract test for the ``interFontSource`` recipe.
##
## It pins the recipe's declared contract, which is reproducible from the
## recipe alone: the exact upstream release zip (URL + SHA-256, fetched whole
## because a zip is not a tarball), the version metadata, the tools the
## install runs, the single ``fonts`` files artifact, and the shell steps that
## place ``Inter.ttc`` and the two variable fonts under
## ``share/fonts/truetype``. It does not read a built install tree (the suite
## runs from the repository root, so that would depend on host-local build
## output).

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

const
  ExpectedUrl =
    "https://github.com/rsms/inter/releases/download/v4.1/Inter-4.1.zip"
  ExpectedHash =
    "9883fdd4a49d4fb66bd8177ba6625ef9a64aa45899767dde3d36aa425756b11e"
  FontDir = "$out/share/fonts/truetype/inter"

proc commands(): seq[string] =
  for action in registeredShellActions("interFontSource"):
    result.add(action.command)

suite "Inter source recipe":
  test "pins the upstream release zip":
    let spec = registeredFetchSpec("interFontSource")
    check spec.packageName == "interFontSource"
    check spec.kind == dfkDataFile
    check spec.url == ExpectedUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex == ExpectedHash

    let versions = registeredVersions("interFontSource")
    check versions.len == 1
    check versions[0].version == "4.1"
    check versions[0].sourceRevision == "v4.1"
    check versions[0].sourceUrl == ExpectedUrl
    check versions[0].sourceRepository == "https://github.com/rsms/inter"

  test "installs with an interpreter and file tools, no compiler":
    let deps = registeredAuthoredNativeBuildDeps("interFontSource")
    check deps == @["sh", "rm", "mkdir", "cp", "python3 >=3.10"]
    check registeredBuildDeps("interFontSource").len == 0
    check registeredRuntimeDeps("interFontSource").len == 0

  test "declares one fonts artifact with the desktop font files":
    let artifacts = registeredArtifacts("interFontSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "fonts"
    check artifacts[0].kind == dakFiles

    let script = commands().join("\n")
    check "$extracted/source $extracted/unpacked" in script
    for face in ["Inter.ttc", "InterVariable.ttf", "InterVariable-Italic.ttf"]:
      check ("$extracted/unpacked/" & face) in script
    check FontDir & "/" in script
    check "$out/share/licenses/inter-font/LICENSE.txt" in script
    for face in ["Inter.ttc", "InterVariable.ttf", "InterVariable-Italic.ttf"]:
      # Checked to be present and non-empty in the build output.
      check ("test -s " & FontDir & "/" & face) in script
    # The web fonts and the per-style extras duplicate faces already in the
    # collection; upstream recommends against installing them on a desktop.
    check "extras/" notin script
    check "web/" notin script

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
