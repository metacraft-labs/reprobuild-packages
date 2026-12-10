## The `nimble` recipe: the tag and every vendored submodule pinned by
## commit, BearSSL's C sources placed inside nim-bearssl, and the version
## string fixed to the tag.

import std/[os, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/operations/pinned_fetch

import ../nim_program_source
import ./repro

suite "nimbleSource":
  test "the tag and its submodules are pinned to 64-hex digests":
    check NimbleRevision in NimbleProgram.archives[0].archive.url
    for source in NimbleProgram.archives:
      check source.archive.sha256.len == 64
      check source.archive.stripComponents == 1
      check source.archive.url.startsWith("https://github.com/")
    var vendored = 0
    for source in NimbleProgram.archives:
      if source.dest.startsWith("vendor/") and
          source.dest.count('/') == 1:
        inc vendored
    check vendored == 8

  test "BearSSL's C sources land in nim-bearssl after it":
    var bearssl, csources = -1
    for i, source in NimbleProgram.archives:
      if source.dest == "vendor/bearssl": bearssl = i
      if source.dest == "vendor/bearssl/bearssl/csources": csources = i
    check bearssl > 0
    check csources > bearssl
    check NimbleProgram.archives[csources].searchPath == ""

  test "declares the fork, git for the BearSSL patch and the fetch tools":
    let nativeDeps = registeredNativeBuildDeps("nimbleSource")
    for tool in ["nim >=2.3", "gcc >=11", "sh", "git", "sed", "grep", "curl",
                 "sha256sum", "tar", "gzip", "mv"]:
      check tool in nativeDeps

  test "the build program names the tag as the revision":
    let script = nimProgramBuildScript(NimbleProgram, "/b", "/s")
    for flag in ["-d:git_revision_override=v0.28.1",
                 "--path:/b/tree/vendor/zippy/src", "--path:/b/tree/deps/nim",
                 "--typeHashPathMap:/b/tree/=/nimble/",
                 "--out:/b/destdir/usr/bin/nimble", "src/nimble.nim"]:
      check ("'" & flag & "'") in script
    check "rm -rf '/b/tree/vendor/bearssl/bearssl/csources'" in script

  test "the compiler import is rewritten to the pinned sources first":
    let script = nimProgramBuildScript(NimbleProgram, "/b", "/s")
    let rewrite = script.find("|from compiler/nimblecmd|")
    check rewrite > 0
    check rewrite < script.find("'nim' 'c'")
    check "cp -a '/s/nimony' '/b/tree/deps/nim/dist/nimony';" in script

  test "every patch is checked: a sed that no longer applies fails the build":
    for patch in [NimbleImportPatch, NimbleUseSystemNimPatch]:
      let sed = patch.find("sed -i ")
      let grep = patch.find(" && grep -q ")
      check sed == 0
      check grep > sed
    # The check fails on the unpatched line and passes on the patched one.
    let dir = getTempDir() / "nimble-patch-check"
    createDir(dir / "src" / "nimblepkg")
    writeFile(dir / "src" / "nimblepkg" / "options.nim",
      "    solver: skPubGrub\n")
    writeFile(dir / "src" / "nimblepkg" / "tools.nim",
      "from \"$nim\" / compiler/nimblecmd import getPathVersionChecksum\n")
    for patch in [NimbleImportPatch, NimbleUseSystemNimPatch]:
      check execShellCmd("cd " & quoteShell(dir) & " && " & patch) == 0
      # A second run finds nothing to replace, and its check still passes
      # only because the file is already patched.
    writeFile(dir / "src" / "nimblepkg" / "options.nim",
      "    solver: skSat\n")
    check execShellCmd("cd " & quoteShell(dir) & " && " &
      NimbleUseSystemNimPatch) != 0
    removeDir(dir)

  test "useSystemNim is on by default and its patch is the configurable's":
    check NimbleProgram.prepare == @[NimbleImportPatch, NimbleUseSystemNimPatch]
    check nimbleProgram(useSystemNim = false).prepare == @[NimbleImportPatch]
    check NimbleUseSystemNimConfigKey == "package.nimbleSource.useSystemNim"
