## The `nph` recipe: compiled by Nim 2.2 against the v2.2.10 compiler
## sources, with the compiler imports and the version string patched.

import std/[os, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/operations/pinned_fetch

import ../nim_program_source
import ./repro

suite "nphSource":
  test "the tag, the compiler sources and the libraries are pinned":
    check NphRevision in NphProgram.archives[0].archive.url
    check NphProgram.archives[1].archive.url ==
      "https://github.com/nim-lang/Nim/archive/" & NphCompilerRevision &
      ".tar.gz"
    for source in NphProgram.archives:
      check source.archive.sha256.len == 64
      check source.archive.stripComponents == 1

  test "asks for Nim 2.2, the release line nph asserts":
    let nativeDeps = registeredNativeBuildDeps("nphSource")
    check "nim >=2.2 <2.3" in nativeDeps
    check "nim >=2.3" notin nativeDeps
    for tool in ["gcc >=11", "sed", "grep", "curl", "sha256sum", "tar", "gzip",
                 "mv"]:
      check tool in nativeDeps

  test "the build program patches the imports and the version":
    let script = nimProgramBuildScript(NphProgram, "/b", "/s")
    check "s|\"$nim\"/compiler/|compiler/|" in script
    check "|\"0.7.0\"|" in script
    check script.find("sed -i") < script.find("'nim' 'c'")
    for flag in ["--path:/b/tree/deps/nim", "--path:/b/tree/deps/regex/src",
                 "--out:/b/destdir/usr/bin/nph", "src/nph.nim"]:
      check ("'" & flag & "'") in script
    # A stock Nim knows no `--typeHashPathMap`.
    check "--typeHashPathMap" notin script

  test "each patch fails the build when it does not apply":
    let dir = getTempDir() / "nph-patch-check"
    createDir(dir / "src")
    proc run(patch: string): int =
      execShellCmd("cd " & quoteShell(dir) & " && " & patch)
    # The lines as v0.7.0 has them: both patches apply and pass.
    writeFile(dir / "src" / "phast.nim",
      "import \"$nim\"/compiler/[idents, options, int128, ropes]\n")
    writeFile(dir / "src" / "nph.nim", "const\n" &
      "  Version = gorge(\"git describe --long --dirty --always --tags\")\n")
    check run(NphImportPatch) == 0
    check run(NphVersionPatch) == 0
    check readFile(dir / "src" / "nph.nim").contains("  Version = \"0.7.0\"")
    # A source whose lines moved: sed changes nothing, the check fails.
    writeFile(dir / "src" / "phast.nim", "import compilerx/ast\n")
    writeFile(dir / "src" / "nph.nim", "const Version = staticExec(\"x\")\n")
    check run(NphImportPatch) != 0
    check run(NphVersionPatch) != 0
    removeDir(dir)
