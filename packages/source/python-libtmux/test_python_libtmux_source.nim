## The `python-libtmux` recipe: the PyPI sdist tmuxp pins, copied as a
## module tree without pip.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonLibtmuxSource")
  buildPythonLibtmuxSourcePackage()
  registeredShellActions("pythonLibtmuxSource").mapIt(it.command)

suite "python-libtmux source recipe":
  test "pins the PyPI sdist of the release tmuxp requires":
    let spec = registeredFetchSpec("pythonLibtmuxSource")
    check spec.url == "https://files.pythonhosted.org/packages/51/f1/a44043193fd4c212858cdca04b8e628ce557726bf81f04fdc9765d4c2ac7/libtmux-0.70.0.tar.gz"
    check spec.hashHex ==
      "1496d6253aea98321a99b5e414f378154967a570ffd1f5dc9f1effaa01f782c3"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # The sdist wraps its tree in `libtmux-0.70.0/`.
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonLibtmuxSource")
    check versions.len == 1
    check versions[0].version == LibtmuxVersion
    check spec.url.endsWith("/libtmux-" & LibtmuxVersion & ".tar.gz")

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonLibtmuxSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-libtmux"
    check artifacts[0].kind == dakExecutable

  test "copies the package directory and drops what the wheel leaves out":
    let commands = buildCommands()
    check commands.anyIt(it == "cp -a $extracted/src/libtmux $out/" &
      LibtmuxModuleRoot & "/")
    check commands.anyIt("libtmux/AGENTS.md" in it and
      "libtmux/CLAUDE.md" in it and it.startsWith("rm -f "))
    check commands.anyIt("> $out/bin/python-libtmux" in it)

  test "declares the tools its shell steps run, and no toolchain":
    check registeredAuthoredNativeBuildDeps("pythonLibtmuxSource") ==
      @LibtmuxNativeBuildDeps
    # Pure Python copied into place: a compiler or an interpreter here
    # would mean the module had stopped being a plain tree.
    for dep in registeredNativeBuildDeps("pythonLibtmuxSource"):
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("python3")
    check registeredRuntimeDeps("pythonLibtmuxSource").len == 0
