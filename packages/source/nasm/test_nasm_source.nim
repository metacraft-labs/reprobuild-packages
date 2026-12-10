## Contract test for the from-source ``nasmSource`` recipe: the pinned
## archive, the configure flags, the backported source fix, the build tools
## and the exported executables.

import std/[os, osproc, strutils, unittest]

import repro_project_dsl

import ./repro

suite "nasmSource — from-source recipe contract":

  test "fetch spec pins the upstream tarball":
    let spec = registeredFetchSpec("nasmSource")
    check spec.packageName == "nasmSource"
    check spec.url == NasmUrl
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    check spec.hashAlg == dshaSha256
    check spec.hashHex == NasmSha256

  test "versions block records the release":
    let vs = registeredVersions("nasmSource")
    check vs.len == 1
    check vs[0].version == NasmVersion
    check vs[0].sourceRevision == "nasm-" & NasmVersion
    check vs[0].sourceUrl == NasmUrl
    check vs[0].sourceRepository ==
      "https://github.com/netwide-assembler/nasm"

  test "configure builds the bundled zlib":
    check NasmConfigureOptions == @["--without-zlib"]

  test "declares the build tools the build and the source fix run":
    let deps = registeredNativeBuildDeps("nasmSource")
    for dep in ["make", "gcc >=11", "perl >=5.32", "grep"]:
      check dep in deps

  test "exports nasm and ndisasm":
    let arts = registeredArtifacts("nasmSource")
    check arts.len == 2
    var names: seq[string]
    for art in arts:
      check art.packageName == "nasmSource"
      check art.kind == dakExecutable
      names.add(art.artifactName)
    check "nasm" in names
    check "ndisasm" in names

  when defined(linux):
    test "the source fix inserts the GROUP_MAX check once":
      # The anchor as it stands in output/outobj.c of nasm 3.02.
      const before = """
                    continue;
                }
                for (seg = seghead; seg; seg = seg->next)
                    if (!strcmp(seg->name, p))
                        break;
"""
      let root = getTempDir() / "nasm-source-fix-" & $getCurrentProcessId()
      removeDir(root)
      createDir(root / "src" / "output")
      defer: removeDir(root)
      let file = root / "src" / "output" / "outobj.c"
      writeFile(file, before)
      for round in 1 .. 2:
        let (output, code) = execCmdEx(
          "sh -c " & quoteShell(NasmGroupOverflowFix), workingDir = root)
        checkpoint("round " & $round & ": " & output)
        check code == 0
      let after = readFile(file)
      check after.count("if (grp->nentries >= GROUP_MAX) {") == 1
      check after.count("nasm_nonfatal(\"too many segments in a group\");") == 1
      check after.find("GROUP_MAX") <
        after.find("for (seg = seghead; seg; seg = seg->next)")

    test "the source fix fails when its anchor is missing":
      let root = getTempDir() / "nasm-source-miss-" & $getCurrentProcessId()
      removeDir(root)
      createDir(root / "src" / "output")
      defer: removeDir(root)
      writeFile(root / "src" / "output" / "outobj.c", "int main(void);\n")
      let (_, code) = execCmdEx(
        "sh -c " & quoteShell(NasmGroupOverflowFix), workingDir = root)
      check code != 0
