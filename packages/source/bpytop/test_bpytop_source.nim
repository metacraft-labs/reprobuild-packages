## Interface and build-step tests for the bpytop source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("bpytopSource")
  buildBpytopSourcePackage()
  registeredShellActions("bpytopSource").mapIt(it.command)

suite "bpytopSource source recipe":
  test "pins the PyPI sdist by PyPI's published digest":
    let spec = registeredFetchSpec("bpytopSource")
    check spec.url == BpytopSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/bpytop-1.0.68.tar.gz")
    check spec.hashHex ==
      "53b66788e8d7c7abbab43c6275fa1c3b2316e56e46f7a093f2f4dfb397549bb2"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("bpytopSource")
    check versions.len == 1
    check versions[0].version == BpytopVersion
    check versions[0].sourceRevision == "v1.0.68"
    check versions[0].sourceRepository == BpytopSourceRepository

  test "declares psutil to assemble and python3 to run":
    check registeredAuthoredNativeBuildDeps("bpytopSource") ==
      @BpytopNativeBuildDeps
    check "python-psutil" in registeredAuthoredNativeBuildDeps("bpytopSource")
    check registeredRuntimeDeps("bpytopSource") == @BpytopRuntimeDeps
    # Nothing is compiled.
    check registeredAuthoredNativeBuildDeps("bpytopSource").allIt(
      not it.startsWith("gcc"))

  test "installs the script beside its themes":
    let commands = buildCommands()
    check commands.anyIt(
      "cp $extracted/bpytop.py $out/share/bpytop/bpytop.py" == it)
    # bpytop finds `themes` next to its own file before /usr/share/bpytop.
    check commands.anyIt("cp -a $extracted/themes $out/share/bpytop/" == it)
    check commands.allIt("THEME_DIR" notin it)

  test "applies upstream's re.sub count fix and fails if it misses":
    let commands = buildCommands()
    check BpytopCountFix in commands
    check "s/\"\", line,1)/\"\", line, count=1)/" in BpytopCountFix
    check "grep -q '\"\", line, count=1)'" in BpytopCountFix
    check "exit 1" in BpytopCountFix
    # Fixed after the script is copied, never in the fetched tree.
    check commands.find(BpytopCountFix) > commands.find(
      "cp $extracted/bpytop.py $out/share/bpytop/bpytop.py")
    check commands.allIt("sed -i" notin it or "$extracted" notin it)

  test "copies psutil from the catalog into its own prefix":
    let commands = buildCommands()
    check commands.anyIt("root=$(python-psutil);" in it and
      "$out/share/bpytop/python-modules/" in it)
    check commands.anyIt(
      "test -f $out/share/bpytop/python-modules/psutil/__init__.py" == it)

  test "launches the script with psutil first on PYTHONPATH":
    let commands = buildCommands()
    check BpytopLauncher in commands
    check "> $out/bin/bpytop" in BpytopLauncher
    check "PYTHONPATH=\"$BPYTOP_ROOT/python-modules${PYTHONPATH:+:$PYTHONPATH}\"" in
      BpytopLauncher
    check "exec python3 \"$BPYTOP_ROOT/bpytop.py\" \"$@\"" in BpytopLauncher
    check commands.find("chmod +x $out/bin/bpytop") >
      commands.find(BpytopLauncher)
    let artifacts = registeredArtifacts("bpytopSource")
    check artifacts.mapIt(it.artifactName) == @["bpytop"]
    check artifacts[0].kind == dakExecutable
    check artifacts[0].packageName == "bpytopSource"
