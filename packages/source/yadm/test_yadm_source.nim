## The `yadm` from-source recipe: upstream's tag archive and its Makefile,
## with no configure step and nothing to compile.
##
## The graph tests read back the pins and the make command lines. The
## Makefile test runs the appended install rule against a copy of a Makefile
## shaped like upstream's, with the same make command lines the recipe
## emits. The last suite runs a present build output.

import std/[os, strutils, tempfiles, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc shellWords(words: openArray[string]): string =
  for word in words:
    if result.len > 0:
      result.add(' ')
    result.add(quoteShell(word))

proc actionWithPrefix(prefix: string): BuildActionDef =
  for action in registeredBuildActions():
    if action.id.startsWith(prefix):
      return action
  raise newException(ValueError, "no action id starts with " & prefix)

suite "yadmSource recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("yadmSource")
    check spec.url ==
      "https://github.com/yadm-dev/yadm/archive/refs/tags/3.5.0.tar.gz"
    check spec.url == YadmSourceUrl
    check spec.url.endsWith("/refs/tags/" & YadmVersion & ".tar.gz")
    check spec.hashHex == YadmSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    check YadmCommit.len == 40

    let versions = registeredVersions("yadmSource")
    check versions.len == 1
    check versions[0].version == YadmVersion
    check versions[0].sourceRevision == YadmVersion
    check versions[0].sourceUrl == YadmSourceUrl
    check versions[0].sourceRepository == YadmSourceRepository

  test "publishes the yadm command and needs bash and git to run it":
    let artifacts = registeredArtifacts("yadmSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "yadmSource"
    check artifacts[0].artifactName == "yadm"
    check artifacts[0].kind == dakExecutable
    check registeredRuntimeDeps("yadmSource") == @["bash", "git", "awk"]

  test "make builds nothing and installs through the appended rule":
    resetBuildActionRegistry()
    buildYadmSourcePackage()
    let build = actionWithPrefix("autotools-make-build-yadmSource-")
    check build.argValues("targets").len == 0
    check build.argValues("vars") == @YadmMakeVars
    let install = actionWithPrefix("autotools-make-install-yadmSource-")
    check install.argValues("targets") == @["repro_install"]
    let vars = install.argValues("vars")
    check "PREFIX=/usr" in vars
    check ".DEFAULT_GOAL=yadm" in vars
    for action in registeredBuildActions():
      let argv = action.argValues("argv")
      check not (argv.len == 3 and "configure " in argv[2])

  test "the appended rule installs upstream's files and the completions":
    if uncontrolledFindExe("make").len == 0:
      skip("no make on PATH to run the appended rule with")
    else:
      let root = createTempDir("yadm-make-", "")
      try:
        let src = root / "src"
        createDir(src / "completion" / "bash")
        createDir(src / "completion" / "zsh")
        createDir(src / "completion" / "fish")
        createDir(src / "contrib")
        # Upstream's default goal and install rule, reduced to their effect.
        writeFile(src / "Makefile",
          ".PHONY: all\nall:\n\t@echo paged usage; false\n\n" &
          ".PHONY: install\ninstall:\n" &
          "\t@[ -n \"$(PREFIX)\" ] || { echo \"PREFIX is not set\"; exit 1; }\n" &
          "\tinstall -d \"$(DESTDIR)$(PREFIX)/bin\"\n" &
          "\tinstall -m 0755 yadm \"$(DESTDIR)$(PREFIX)/bin\"\n")
        writeFile(src / "yadm", "#!/bin/sh\necho yadm\n")
        writeFile(src / "completion" / "bash" / "yadm", "bash\n")
        writeFile(src / "completion" / "zsh" / "_yadm", "zsh\n")
        writeFile(src / "completion" / "fish" / "yadm.fish", "fish\n")

        # Twice: a configure step that runs again appends nothing more.
        for _ in 1 .. 2:
          let patched = uncontrolledExecCmdEx(yadmInstallRule(),
            workingDir = root)
          check patched.exitCode == 0
        check readFile(src / "Makefile").count("repro_install:") == 1

        let make = "make --no-print-directory -C " & quoteShell(src) & " "
        let built = uncontrolledExecCmdEx(make & shellWords(YadmMakeVars))
        check built.exitCode == 0
        check "paged usage" notin built.output

        let dest = root / "dest"
        let installed = uncontrolledExecCmdEx(make & YadmInstallTarget & " " &
          shellWords(YadmMakeVars) & " DESTDIR=" & quoteShell(dest))
        check installed.exitCode == 0
        check fileExists(dest / "usr" / "bin" / "yadm")
        for (source, target) in YadmCompletions:
          check readFile(dest / "usr" / target) == readFile(src / source)
      finally:
        removeDir(root)

suite "yadm build output":
  test "a present build output reports the pinned version":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "yadm"
    if not fileExists(built):
      skip("no build output in this checkout; run `repro build packages/source/yadm` first")
    elif uncontrolledFindExe("git").len == 0:
      skip("no git on PATH; `yadm version` runs `git --version`")
    else:
      let home = createTempDir("yadm-home-", "")
      try:
        let version = uncontrolledExecCmdEx("HOME=" & quoteShell(home) &
          " " & quoteShell(built) & " version")
        check version.exitCode == 0
        check ("yadm version " & YadmVersion) in version.output
        check "git version " in version.output
      finally:
        removeDir(home)
