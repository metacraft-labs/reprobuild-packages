## Interface and graph-shape tests for the mblaze source recipe, and a
## Maildir smoke run of a present build output.

import std/[os, sequtils, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl

import ./repro

proc argByName(action: BuildActionDef; name: string): PublicCliArg =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg
  raise newException(ValueError, "no argument named '" & name & "'")

proc encodedValues(arg: PublicCliArg): seq[string] =
  if arg.encodedValue.len > 0:
    arg.encodedValue.split('\x1f')
  else:
    @[]

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "mblazeSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("mblazeSource")
    check spec.url == MblazeSourceUrl
    check spec.url == "https://leahneukirchen.org/releases/mblaze-1.4.tar.gz"
    check spec.hashHex == MblazeSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("mblazeSource")
    check versions.len == 1
    check versions[0].version == MblazeVersion
    check versions[0].sourceRevision == "v1.4"
    check versions[0].sourceUrl == MblazeSourceUrl
    check versions[0].sourceRepository == MblazeSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("mblazeSource") ==
      @MblazeNativeBuildDeps
    check registeredBuildDeps("mblazeSource").len == 0
    check registeredRuntimeDeps("mblazeSource").len == 0

  test "drives the upstream GNUmakefile without a configure step":
    resetBuildActionRegistry()
    buildMblazeSourcePackage()
    let actions = makeActions()
    var builds, installs = 0
    for action in actions:
      let vars = action.argByName("vars").encodedValues()
      for value in MblazeMakeVars:
        check value in vars
      # Upstream's default CFLAGS carry `-g`; the recipe drops it.
      check not vars.anyIt(it.startsWith("CFLAGS=") and "-g" in it.split(' '))
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "keeps git and the build date out of museragent":
    check ("SOURCE_DATE_EPOCH", "0") in @MblazeBuildEnv
    check ("GIT_DIR", "/nonexistent") in @MblazeBuildEnv

  test "publishes the mail tools":
    let artifacts = registeredArtifacts("mblazeSource")
    check artifacts.mapIt(it.artifactName) == @MblazeExecutables
    for artifact in artifacts:
      check artifact.packageName == "mblazeSource"
      check artifact.kind == dakExecutable

const FixtureMessage = """From: Alice <alice@example.org>
To: Bob <bob@example.org>
Subject: Maildir smoke test
Date: Thu, 10 Dec 2026 12:00:00 +0000
Message-Id: <smoke-1@example.org>

Hello from the fixture Maildir.
"""

suite "mblaze build output":
  test "a present build output reads a fixture Maildir":
    let bin = currentSourcePath.parentDir / ".repro" / "output" / "install" /
      "usr" / "bin"
    if not fileExists(bin / "mlist"):
      skip("no build output in this checkout; run `repro build " &
        "packages/source/mblaze` first")
    else:
      let root = getTempDir() / "mblaze-smoke-" & $getCurrentProcessId()
      removeDir(root)
      let maildir = root / "INBOX"
      for sub in ["cur", "new", "tmp"]:
        createDir(maildir / sub)
      let message = maildir / "cur" / "1700000000.1.smoke:2,S"
      writeFile(message, FixtureMessage)
      # `MBLAZE` names a profile directory of the test's own, holding a
      # sequence of the one message, so the user's profile and sequence
      # never take part.
      createDir(root / "profile")
      writeFile(root / "profile" / "seq", message & "\n")
      let env = "unset MAILSEQ; export MBLAZE=" & quoteShell(root / "profile") &
        " PATH=" & quoteShell(bin) & ":\"$PATH\"; "
      try:
        let listed = uncontrolledExecCmdEx(env & "mlist " & quoteShell(maildir))
        check listed.exitCode == 0
        check listed.output.strip == message

        let subject = uncontrolledExecCmdEx(env & "mhdr -h subject " &
          quoteShell(message))
        check subject.exitCode == 0
        check subject.output.strip == "Maildir smoke test"

        let scanned = uncontrolledExecCmdEx(env & "mlist " &
          quoteShell(maildir) & " | mscan -f '%f|%S'")
        check scanned.exitCode == 0
        check scanned.output.strip == "Alice|Maildir smoke test"

        let shown = uncontrolledExecCmdEx(env & "mshow " &
          quoteShell(message) & " </dev/null")
        check shown.exitCode == 0
        check "Hello from the fixture Maildir." in shown.output

        let agent = uncontrolledExecCmdEx(env & "museragent")
        check agent.exitCode == 0
        check agent.output.strip == "User-Agent: mblaze/" & MblazeVersion
      finally:
        removeDir(root)
