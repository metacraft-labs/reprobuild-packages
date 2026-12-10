## Contract test for the from-source passage recipe: the one file it pins
## at the tag's commit, the Makefile's Linux install it reproduces, and the
## tools the build and the installed script need.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

suite "passage source recipe":
  test "fetches the script at the 1.7.4a2 commit as one data file":
    let spec = registeredFetchSpec("passageSource")
    check spec.kind == dfkDataFile
    check spec.url == "https://raw.githubusercontent.com/FiloSottile/passage/" &
      "4e4c5ae14be91833791d45608f50868175c1490f/src/password-store.sh"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "1a6394cb946fe469c2a6c4442cbaa2d0d144e09a43ea3d98ad92d482685cbb29"

  test "versions block records the tag's commit":
    let vs = registeredVersions("passageSource")
    check vs.len == 1
    check vs[0].version == "1.7.4a2"
    check vs[0].sourceRevision == "4e4c5ae14be91833791d45608f50868175c1490f"
    check vs[0].sourceUrl == PassageScriptUrl
    check vs[0].sourceRepository == "https://github.com/FiloSottile/passage.git"

  test "one passage executable":
    let arts = registeredArtifacts("passageSource")
    check arts.len == 1
    check arts[0].artifactName == "passage"
    check arts[0].kind == dakExecutable

  test "makes the Makefile's Linux edit with PREFIX=/usr":
    let rows = registeredShellActions("passageSource")
    check rows.len == 1
    check rows[0].command == PassageInstallCommand
    # No platform file on Linux: the line that sources it goes, and the
    # extension directory is LIBDIR's.
    check "sed '/PLATFORM_FUNCTION_FILE/d;" &
      "s:^SYSTEM_EXTENSION_DIR=.*:SYSTEM_EXTENSION_DIR=\"/usr/lib/passage/extensions\":'" &
      " $extracted/source > $out/usr/bin/passage" in rows[0].command
    check "chmod 0755 $out/usr/bin/passage" in rows[0].command
    check rows[0].command.endsWith("cp $out/usr/bin/passage $out/bin/passage")

  test "declares the build tools and the script's runtime tools":
    let native = registeredNativeBuildDeps("passageSource")
    for tool in ["sh", "sed", "coreutils"]:
      check tool in native
    check registeredBuildDeps("passageSource").len == 0
    let runtime = registeredRuntimeDeps("passageSource")
    # age encrypts. GNU getopt parses the options, but the catalog's
    # `util-linux` does not realize it, so it is left to the host.
    check runtime == @["bash", "age", "coreutils", "find", "grep", "sed"]
    check "util-linux" notin runtime
    check "gnupg" notin runtime
