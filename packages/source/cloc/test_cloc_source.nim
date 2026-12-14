import std/[strutils, unittest]

import repro_project_dsl
import ./repro

proc commands(): seq[string] =
  for action in registeredShellActions("clocSource"):
    result.add(action.command)

suite "clocSource — the released cloc script":

  test "fetch spec pins the 2.12 release script":
    let spec = registeredFetchSpec("clocSource")
    check spec.packageName == "clocSource"
    check spec.url == ClocUrl
    check spec.url ==
      "https://github.com/AlDanial/cloc/releases/download/v2.12/cloc-2.12.pl"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == ClocSha256
    check spec.hashHex.len == 64

  test "the script is fetched whole, not run through tar":
    check registeredFetchSpec("clocSource").kind == dfkDataFile

  test "versions block records the release tag and repository":
    let vs = registeredVersions("clocSource")
    check vs.len == 1
    check vs[0].version == ClocVersion
    check vs[0].sourceRevision == "v2.12"
    check vs[0].sourceUrl == ClocUrl
    check vs[0].sourceRepository == "https://github.com/AlDanial/cloc"

  test "publishes the cloc command":
    let artifacts = registeredArtifacts("clocSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "cloc"
    check artifacts[0].kind == dakExecutable

  test "Perl is the only build and runtime requirement":
    # The engine adds the tools its own fetch and staging steps run (curl,
    # sha256sum, cp, ...) to the registered list; the recipe authors Perl.
    check registeredAuthoredNativeBuildDeps("clocSource") == @["perl >=5.10"]
    check "perl >=5.10" in registeredNativeBuildDeps("clocSource")
    check registeredRuntimeDeps("clocSource") == @["perl >=5.10"]
    check registeredBuildDeps("clocSource").len == 0
    for dep in registeredNativeBuildDeps("clocSource"):
      check not dep.startsWith("gcc")
      check not dep.startsWith("make")

  test "the build installs the fetched script as an executable and checks it":
    check commands() == @[
      "mkdir -p $out/bin",
      "cp $extracted/source $out/bin/cloc",
      "chmod 0755 $out/bin/cloc",
      "perl -c $out/bin/cloc",
    ]
    for action in registeredShellActions("clocSource"):
      check action.artifactName == "cloc"
