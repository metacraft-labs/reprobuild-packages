## Contract tests for the python3 source recipe's required-module check.
##
## CPython builds most extension modules only when configure finds their
## libraries' headers, and it finishes successfully without the ones it could
## not build. The recipe therefore runs `Python3RequiredModulesCheck` after
## `make install`; these tests pin that the check is in the emitted install
## step and that the emitted script fails when a required module is missing.
## They also pin the expat check that follows it, the configure settings that
## keep the build independent of the host's libraries, and the routing of
## expat, libffi and gawk to their source recipes.

import std/[os, osproc, sequtils, strutils, unittest]

import repro_core/ambient_execution
import repro_project_dsl
import ./repro
import ../expat/repro as expatSourceRecipe

when defined(reproProviderMode):
  import repro_core

const CleanupActionId = "autotools-la-cleanup-python3Source-build"

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name:
      if arg.encodedValue.len > 0:
        return arg.encodedValue.split("\x1f")
      return @[]

proc emittedActions(): seq[BuildActionDef] =
  ## The build actions the recipe emits, in the mode the test is built in.
  when defined(reproProviderMode):
    let projectRoot = currentSourcePath.parentDir
    let request = ProviderGraphRequest(kind: prkGraphInvocation,
      providerArtifactId: "test-provider", entryPointId: "python3Source.root",
      entryPointBodyHash: "test-body", reason: girExplicitUserRequest,
      arguments: projectRoot, namespace: "project")
    let fragment = buildPackageFragment(PackageDef(packageName: "python3Source",
      sourceFile: projectRoot / "repro.nim"), request,
      proc() = buildPython3SourcePackage(), includeDefault = false)
    for node in fragment.nodes:
      if node.kind != gnkAction: continue
      result.add(decodeBuildActionPayload(toBytes(node.payload)))
  else:
    result = registeredBuildActions()

proc postInstallArgv(): seq[string] =
  ## The argv of the action that runs the recipe's post-install commands.
  for action in emittedActions():
    if action.id == CleanupActionId:
      return action.argValues("argv")
  raise newException(ValueError, CleanupActionId & " was not emitted")

proc configureScript(): string =
  ## The shell script of the configure action (source edits, then configure).
  for action in emittedActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and "--with-system-expat" in argv[2]:
      return argv[2]
  raise newException(ValueError, "python3 configure action was not emitted")

proc configureEnv(): seq[(string, string)] =
  for action in emittedActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and "--with-system-expat" in argv[2]:
      return action.env
  raise newException(ValueError, "python3 configure action was not emitted")

proc emittedInstallRoot(script: string): string =
  ## The staged install directory the post-install script was emitted with:
  ## relative (`out`) when no provider project root is active, absolute in a
  ## provider build.
  const Prefix = "export REPRO_AUTOTOOLS_INSTALL_ROOT=\""
  let start = script.find(Prefix)
  doAssert start >= 0, "the post-install script exports no install root"
  let valueStart = start + Prefix.len
  let valueEnd = script.find('"', valueStart)
  doAssert valueEnd > valueStart
  script[valueStart ..< valueEnd]

proc atFixture(script, fixtureRoot: string): tuple[script, installRoot: string] =
  ## The emitted script pointed at a fixture under `fixtureRoot`, with the
  ## staged install it should be laid out at. Every quoted use of the
  ## emitted install directory moves with it: the checks read it from
  ## REPRO_AUTOTOOLS_INSTALL_ROOT, and the constructor's trailing `.la`
  ## cleanup names it directly and fails under `set -e` when it is missing.
  ## A relative directory is resolved from `fixtureRoot`, the working
  ## directory the script runs in.
  let emitted = emittedInstallRoot(script)
  if emitted.isAbsolute:
    let installRoot = fixtureRoot / "out"
    (script.replace("\"" & emitted & "\"", "\"" & installRoot & "\""),
     installRoot)
  else:
    (script, fixtureRoot / emitted)

var fixtureNumber = 0

const FixtureExpatRoot = "/catalog/packages/source/expat/.repro/output/install"
const FixtureLibffiRoot = "/catalog/packages/source/libffi/.repro/output/install"

const GoodLibffiFacts = "\nlibffi-expected " & FixtureLibffiRoot &
  "\nlibffi-loaded " & FixtureLibffiRoot & "/usr/lib/libffi.so.8.1.4"

proc goodFacts(): string =
  ## What the staged interpreter reports when pyexpat and _ctypes use the
  ## catalog's expat and libffi builds.
  "expat_" & ExpatRecipeVersion & "\n" &
    "expected " & FixtureExpatRoot & "\n" &
    "loaded " & FixtureExpatRoot & "/usr/lib/libexpat.so.1.10.0" &
    GoodLibffiFacts

proc emittedExpatRoot(script: string): string =
  ## The expat install directory the emitted check hands the interpreter.
  const Before = "' \"$root\" "
  const After = " /proc/self/maps "
  let start = script.find(Before)
  doAssert start >= 0, "the expat check passes no install directory"
  let stop = script.find(After, start)
  doAssert stop > start
  script[start + Before.len ..< stop]

proc emittedLibffiRoot(script: string): string =
  ## The libffi install directory the emitted check hands the interpreter.
  const Before = " /proc/self/maps "
  let start = script.find(Before)
  doAssert start >= 0, "the library check passes no libffi directory"
  let stop = script.find(" /nix/store) || ", start)
  doAssert stop > start
  script[start + Before.len ..< stop]

proc runCheck(present: openArray[string]; failed: openArray[string] = [];
              versions = @["python3.13"]; facts = goodFacts();
              interpreterExit = 0): tuple[code: int, output: string,
              stamped: bool, diagnostic: string] =
  ## Runs the emitted post-install script against a staged install holding
  ## `present` as built modules and `failed` as modules CPython removed after
  ## a failed import, inside the engine's `set -e; ...; touch stamp` wrapper.
  ## The staged `python3` is a stand-in that prints `facts` (what the real
  ## interpreter reports about pyexpat) and exits with `interpreterExit`.
  inc fixtureNumber
  let root = getTempDir() / ("repro-python3-modules-" &
    $getCurrentProcessId() & "-" & $fixtureNumber)
  doAssert not dirExists(root)
  createDir(root)
  defer: removeDir(root)
  let argv = postInstallArgv()
  doAssert argv.len == 3 and argv[0] == "sh" and argv[1] == "-c"
  let (script, installRoot) = atFixture(argv[2], root)
  for version in versions:
    createDir(installRoot / "usr/lib" / version / "lib-dynload")
  if versions.len > 0:
    let dynload = installRoot / "usr/lib" / versions[0] / "lib-dynload"
    for module in present:
      writeFile(dynload / (module & ".cpython-313-x86_64-linux-gnu.so"), "")
    for module in failed:
      writeFile(dynload / (module & ".cpython-313-x86_64-linux-gnu_failed.so"),
        "")
  let shellPath = uncontrolledFindExe("sh")
  doAssert shellPath.len > 0
  createDir(installRoot / "usr/bin")
  writeFile(installRoot / "usr/bin/python3", "#!" & shellPath & "\n" &
    "printf '%s\\n' " & quoteShell(facts) & "\nexit " & $interpreterExit & "\n")
  setFilePermissions(installRoot / "usr/bin/python3",
    {fpUserRead, fpUserWrite, fpUserExec})
  let stamp = root / "stamp"
  let wrapper = "set -e; " & quoteShell(shellPath) & " -c \"$1\"; : > " &
    quoteShell(stamp)
  # The cleanup must name the fixture's install directory, or it would run
  # against a missing one and fail every case after the checks.
  doAssert ("find \"" & emittedInstallRoot(script) & "\" ") in script or
    ("find \"" & installRoot & "\" ") in script,
    "the emitted cleanup names an install directory the fixture does not lay out"
  let (output, code) = uncontrolledExecCmdEx(quoteShellCommand(
    [shellPath, "-c", wrapper, "sh", script]), workingDir = root)
  # `output` is what the checks print; the diagnostic adds the script and the
  # stand-in, for a failing positive control. Messages are matched against
  # `output` only: the script text contains every message.
  let diagnostic = output & "\n--- script run:\n" & script &
    "\n--- staged python3:\n" & readFile(installRoot / "usr/bin/python3")
  (code, output, fileExists(stamp), diagnostic)

proc without(modules: openArray[string]; name: string): seq[string] =
  for module in modules:
    if module != name:
      result.add(module)

suite "python3Source release":
  test "builds the pinned CPython release":
    let versions = registeredVersions("python3Source")
    check versions.len == 1
    check versions[0].version == "3.13.12"
    check versions[0].sourceRevision == "v3.13.12"
    let spec = registeredFetchSpec("python3Source")
    check spec.kind == dfkTarball
    check spec.url ==
      "https://www.python.org/ftp/python/3.13.12/Python-3.13.12.tgz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "12e7cb170ad2d1a69aee96a1cc7fc8de5b1e97a2bdac51683a3db016ec9a2996"
    check spec.extractStrip == 1

suite "python3Source host-independent configure":
  test "_decimal uses the bundled libmpdec":
    check "--with-system-libmpdec=no" in configureScript()

  test "modules without a catalog library are marked not available":
    # CPython 3.13's configure recomputes `py_cv_module_<name>` from what it
    # finds unless the preset is `n/a`. This is its generated check for one
    # module (PY_STDLIB_MOD with no "enabled" condition), run with the
    # library present: only `n/a` survives it.
    proc stateAfterConfigure(module, preset: string): string =
      let variable = "py_cv_module_" & module
      let script = variable & "=" & quoteShell(preset) & "; have_lib=yes; " &
        "if test \"$" & variable & "\" != \"n/a\"; then " &
        "if true; then if test \"$have_lib\" = \"yes\"; then " &
        variable & "=yes; else " & variable & "=missing; fi; else " &
        variable & "=disabled; fi; fi; printf %s \"$" & variable & "\""
      let shellPath = uncontrolledFindExe("sh")
      doAssert shellPath.len > 0
      uncontrolledExecCmdEx(quoteShellCommand([shellPath, "-c", script]),
        options = {poUsePath}).output.strip()
    let env = configureEnv()
    for module in ["_bz2", "_dbm", "_gdbm", "_tkinter", "_uuid"]:
      checkpoint(module)
      check ("py_cv_module_" & module, "n/a") in env
      check stateAfterConfigure(module, "n/a") == "n/a"
      # Why `disabled` is not enough.
      check stateAfterConfigure(module, "disabled") == "yes"

  test "configure does not run its getaddrinfo program":
    # The program makes glibc connect a UDP socket to a loopback port nothing
    # listens on, which the engine refuses in a step without network access.
    check ("ac_cv_buggy_getaddrinfo", "no") in configureEnv()

  test "the configure step clears a LIBB2_CFLAGS/LIBB2_LIBS override":
    let script = configureScript()
    check "unset LIBB2_CFLAGS LIBB2_LIBS" in script
    check script.find("unset LIBB2_CFLAGS LIBB2_LIBS") <
      script.find("--with-system-expat")
    let shellPath = uncontrolledFindExe("sh")
    doAssert shellPath.len > 0
    let probe = "export LIBB2_CFLAGS=-I/host/include LIBB2_LIBS=-lb2; "
    let cleared = "[ -z \"${LIBB2_CFLAGS+x}${LIBB2_LIBS+x}\" ]"
    check uncontrolledExecCmdEx(quoteShellCommand([shellPath, "-c",
      "set -e; " & probe & "unset LIBB2_CFLAGS LIBB2_LIBS; " & cleared])).exitCode == 0
    check uncontrolledExecCmdEx(quoteShellCommand([shellPath, "-c",
      "set -e; " & probe & cleared])).exitCode != 0

  test "configure's libb2 probe is disabled and the edit is checked":
    let script = configureScript()
    check "--print-errors \"libb2\") 2>&5$|  false|' src/configure" in script
    check "the libb2 probe in configure was not disabled" in script
    # The edits run before configure, under `set -e`.
    check "set -e; " in script
    check script.find("set -e; ") < script.find("libb2")
    check script.find("libb2") < script.find("--with-system-expat")

  test "the libb2 edit makes the probe fail on CPython's configure":
    # The two probe lines exactly as CPython 3.13's generated configure
    # spells them, run through the recipe's own edit and guard.
    let shellPath = uncontrolledFindExe("sh")
    doAssert shellPath.len > 0
    let root = getTempDir() / ("repro-python3-libb2-" & $getCurrentProcessId())
    createDir(root / "src")
    defer: removeDir(root)
    writeFile(root / "src/configure",
      "if test -n \"$PKG_CONFIG\" && \\\n" &
      "  ($PKG_CONFIG --exists --print-errors \"libb2\") 2>&5\n" &
      "  ($PKG_CONFIG --exists --print-errors \"libb2\") 2>&5\n")
    let script = configureScript()
    proc between(text, first, last: string): string =
      let start = text.find(first)
      doAssert start >= 0, "not emitted: " & first
      let stop = text.find(last, start)
      doAssert stop > start
      text[start ..< stop + last.len]
    let commands = @[
      script.between("sed -i 's|^  ($PKG_CONFIG", " src/configure"),
      script.between("if grep -q 'exists --print-errors", "; fi")]
    let (output, code) = uncontrolledExecCmdEx(quoteShellCommand(
      [shellPath, "-c", "set -e; " & commands.join("; ")]), workingDir = root)
    check code == 0
    check output == ""
    let edited = readFile(root / "src/configure")
    check "libb2" notin edited
    check edited.count("  false\n") == 2
    # A configure the edit does not match keeps its probe, and the guard
    # stops the build instead of letting configure find a host libb2.
    writeFile(root / "src/configure",
      "($PKG_CONFIG --exists --print-errors \"libb2\") 2>&5\n")
    let unmatched = uncontrolledExecCmdEx(quoteShellCommand(
      [shellPath, "-c", "set -e; " & commands.join("; ") & "; : > stamp"]),
      workingDir = root)
    check unmatched.exitCode != 0
    check "the libb2 probe in configure was not disabled" in unmatched.output
    check not fileExists(root / "stamp")

suite "python3Source expat":
  test "the expected expat version is the one the expat recipe fetches":
    # The registry may hold the same versions: entry more than once (it
    # appends every registration), so compare the distinct versions whose
    # sourceUrl is the archive the recipe's fetch: block downloads.
    let fetched = registeredFetchSpec("expatSource").url
    var built: seq[string] = @[]
    for entry in registeredVersions("expatSource"):
      if entry.sourceUrl == fetched and entry.version notin built:
        built.add(entry.version)
    check built == @[ExpatRecipeVersion]

  test "the install step runs the expat check":
    let argv = postInstallArgv()
    check Python3LibraryReportScript in argv[2]
    check ("\"expat_" & ExpatRecipeVersion & "\" ]") in argv[2]
    # The interpreter is told where the expat recipe installs: its source
    # recipe's install directory.
    let expatRoot = emittedExpatRoot(argv[2])
    check expatRoot.isAbsolute
    check "/expat/" in expatRoot
    let libraryCheck = python3LibraryCheck(expatRoot, emittedLibffiRoot(argv[2]))
    check libraryCheck in argv[2]
    # After the module check, under the same `set -e` script.
    check argv[2].find(Python3RequiredModulesCheck) <
      argv[2].find(libraryCheck)

  test "pyexpat on the recipe's expat passes":
    let run = runCheck(Python3RequiredModules)
    checkpoint("post-install output:\n" & run.diagnostic)
    check run.code == 0
    check run.stamped

  test "a different expat version fails the build":
    let run = runCheck(Python3RequiredModules, facts =
      "expat_2.7.3\nexpected " & FixtureExpatRoot & "\nloaded " &
      FixtureExpatRoot & "/usr/lib/libexpat.so.1")
    check run.code != 0
    check not run.stamped
    check ("pyexpat reports expat_2.7.3, the expat recipe builds " &
      ExpatRecipeVersion) in run.output

  test "a Nix-provided libexpat in the process fails the build":
    # Any Nix-store libexpat, whatever its store name.
    for loaded in [
        "/nix/store/0123456789abcdfghijklmnpqrsvwxyz-expat-2.7.3/lib/libexpat.so.1",
        "/nix/store/0123456789abcdfghijklmnpqrsvwxyz-xml-libs/lib/libexpat.so.1"]:
      checkpoint(loaded)
      let run = runCheck(Python3RequiredModules, facts = "expat_" &
        ExpatRecipeVersion & "\nexpected " & FixtureExpatRoot & "\nloaded " &
        loaded)
      check run.code != 0
      check not run.stamped
      check ("a Nix-provided libexpat is in python3's closure: " & loaded) in
        run.output

  test "a libexpat outside the expat recipe's install fails the build":
    for loaded in ["/usr/lib/x86_64-linux-gnu/libexpat.so.1",
                   FixtureExpatRoot & "-other/usr/lib/libexpat.so.1"]:
      checkpoint(loaded)
      let run = runCheck(Python3RequiredModules, facts = "expat_" &
        ExpatRecipeVersion & "\nexpected " & FixtureExpatRoot & "\nloaded " &
        FixtureExpatRoot & "/usr/lib/libexpat.so.1\nloaded " & loaded)
      check run.code != 0
      check not run.stamped
      check ("pyexpat loaded a libexpat outside the expat recipe's install " &
        "directory " & FixtureExpatRoot & ": " & loaded) in run.output

  test "an interpreter that reports no expat install directory fails the build":
    let run = runCheck(Python3RequiredModules, facts = "expat_" &
      ExpatRecipeVersion & "\nloaded " & FixtureExpatRoot &
      "/usr/lib/libexpat.so.1")
    check run.code != 0
    check not run.stamped
    check "did not report the expat recipe's install directory" in run.output

  test "a Nix-store expat path embedded in a binary fails the build":
    let run = runCheck(Python3RequiredModules, facts = goodFacts() &
      "\nembedded /out/usr/bin/python3.13 " &
      "/nix/store/0123456789abcdfghijklmnpqrsvwxyz-expat-2.7.3/lib")
    check run.code != 0
    check not run.stamped
    check "a Nix-provided expat is in python3's closure" in run.output

  test "pyexpat with no libexpat loaded (the bundled copy) fails the build":
    let run = runCheck(Python3RequiredModules, facts =
      "expat_" & ExpatRecipeVersion & "\nexpected " & FixtureExpatRoot)
    check run.code != 0
    check not run.stamped
    check "pyexpat loaded no libexpat" in run.output

  test "the interpreter's report reads whole map paths, resolved":
    # The script the staged interpreter runs, run here by this host's
    # Python against a fixture memory map: a path with spaces stays whole, a
    # deleted mapping is still reported, and both sides are resolved through
    # symlinks.
    let python = uncontrolledFindExe("python3")
    doAssert python.len > 0, "the test needs python3"
    let root = getTempDir() / ("repro-python3-maps-" & $getCurrentProcessId())
    createDir(root / "real expat/usr/lib")
    createDir(root / "real libffi/usr/lib")
    defer: removeDir(root)
    createSymlink(root / "real expat", root / "expat link")
    createSymlink(root / "real libffi", root / "libffi link")
    let maps = root / "maps"
    writeFile(maps,
      "7f0000000000-7f0000001000 r-xp 00000000 08:01 1234    " &
        root / "expat link/usr/lib/libexpat.so.1.10.0" & "\n" &
      "7f0000002000-7f0000003000 r--p 00000000 08:01 1235    " &
        "/old place/libexpat.so.1 (deleted)\n" &
      "7f0000004000-7f0000005000 r-xp 00000000 08:01 1236    /usr/lib/libc.so.6\n" &
      "7f0000006000-7f0000007000 r-xp 00000000 08:01 1237    " &
        root / "libffi link/usr/lib/libffi.so.8.1.4" & "\n" &
      "7ffc00000000-7ffc00021000 rw-p 00000000 00:00 0       [stack]\n")
    let (output, code) = uncontrolledExecCmdEx(quoteShellCommand(
      [python, "-B", "-S", "-c", Python3LibraryReportScript, root,
       root / "expat link", maps, root / "libffi link", root / "store"]),
      options = {poUsePath})
    checkpoint(output)
    check code == 0
    let lines = output.splitLines()
    # The fixture root itself may sit under a symlink; compare resolved paths.
    let realExpat = expandFilename(root / "real expat")
    check ("expected " & realExpat) in lines
    check ("loaded " & realExpat / "usr/lib/libexpat.so.1.10.0") in lines
    check "loaded /old place/libexpat.so.1" in lines
    check lines.countIt(it.startsWith("loaded ")) == 2
    let realLibffi = expandFilename(root / "real libffi")
    check ("libffi-expected " & realLibffi) in lines
    check lines.filterIt(it.startsWith("libffi-loaded ")) ==
      @["libffi-loaded " & realLibffi / "usr/lib/libffi.so.8.1.4"]

  test "the interpreter's report names every embedded store path with an expat":
    # Run by this host's Python against a fixture store and fixture binaries
    # standing in for the interpreter, pyexpat and libpython. libpython's
    # RUNPATH names four store paths: an expat package that is no longer in
    # the store, a package of another name whose lib directory holds a
    # libexpat, the same through a symlink, and one without.
    let python = uncontrolledFindExe("python3")
    doAssert python.len > 0, "the test needs python3"
    let root = getTempDir() / ("repro-python3-embedded-" & $getCurrentProcessId())
    let store = root / "store"
    let expat = store / repeat('a', 32) & "-expat-2.7.3/lib"
    let bundle = store / repeat('b', 32) & "-runtime-libs-1.0/lib"
    let linked = store / repeat('c', 32) & "-profile/lib"
    let clean = store / repeat('d', 32) & "-zlib-1.3.1/lib"
    createDir(root / "out/usr/lib")
    defer: removeDir(root)
    for dir in [bundle, linked.parentDir, clean]:
      createDir(dir)
    writeFile(bundle / "libexpat.so.1", "")
    writeFile(clean / "libz.so.1", "")
    createSymlink(bundle, linked)
    writeFile(root / "maps", "")
    let libpython = root / "out/usr/lib/libpython3.13.so.1.0"
    writeFile(libpython, "\x7fELF\0$ORIGIN:" &
      [expat, bundle, linked, clean].join(":") & "\0.dynstr\0")
    writeFile(root / "python3", "\x7fELF\0" & bundle & "\0")
    writeFile(root / "pyexpat.so", "\x7fELF\0" & expat & "\0")
    let standIns = "import sys, types\n" &
      "sys.executable = sys.argv[4] + \"/python3\"\n" &
      "sys.modules[\"pyexpat\"] = types.SimpleNamespace(" &
      "EXPAT_VERSION=\"expat_0\", __file__=sys.argv[4] + \"/pyexpat.so\")\n"
    let (output, code) = uncontrolledExecCmdEx(quoteShellCommand(
      [python, "-B", "-S", "-c", standIns & Python3LibraryReportScript,
       root / "out", root, root / "maps", root, store]), options = {poUsePath})
    checkpoint(output)
    check code == 0
    check output.splitLines()[0] == "expat_0"
    check output.splitLines().filterIt(it.startsWith("embedded ")) == @[
      "embedded " & root / "python3" & " " & bundle,
      "embedded " & root / "pyexpat.so" & " " & expat,
      "embedded " & libpython & " " & expat,
      "embedded " & libpython & " " & bundle,
      "embedded " & libpython & " " & linked]

  test "an interpreter that cannot import pyexpat fails the build":
    let run = runCheck(Python3RequiredModules, facts = "", interpreterExit = 1)
    check run.code != 0
    check not run.stamped
    check "could not import pyexpat and _ctypes" in run.output

suite "python3Source libffi":
  test "the install step hands the interpreter the libffi recipe's directory":
    let libffiRoot = emittedLibffiRoot(postInstallArgv()[2])
    check libffiRoot.isAbsolute
    check "/libffi/" in libffiRoot

  test "a libffi from anywhere else fails the build":
    for loaded in ["/nix/store/" & repeat('a', 32) &
          "-libffi-3.5.2/lib/libffi.so.8", "/usr/lib/libffi.so.8",
        FixtureLibffiRoot & "-other/usr/lib/libffi.so.8"]:
      checkpoint(loaded)
      let run = runCheck(Python3RequiredModules,
        facts = goodFacts() & "\nlibffi-loaded " & loaded)
      check run.code != 0
      check not run.stamped
      check ("_ctypes loaded a libffi outside the libffi recipe's install " &
        "directory " & FixtureLibffiRoot & ": " & loaded) in run.output

  test "no libffi loaded fails the build":
    let run = runCheck(Python3RequiredModules, facts =
      goodFacts().replace(GoodLibffiFacts, "\nlibffi-expected " &
        FixtureLibffiRoot))
    check run.code != 0
    check not run.stamped
    check "_ctypes loaded no libffi" in run.output

  test "a report without the libffi recipe's directory fails the build":
    let run = runCheck(Python3RequiredModules, facts =
      goodFacts().replace(GoodLibffiFacts, ""))
    check run.code != 0
    check not run.stamped
    check "did not report the libffi recipe's install directory" in run.output

suite "python3Source required extension modules":
  test "the required set names the modules the recipe provides for":
    for module in ["zlib", "_lzma", "_curses", "_ctypes", "pyexpat", "_ssl",
                   "_hashlib", "_sqlite3", "readline", "_decimal",
                   "_elementtree", "_blake2"]:
      check module in Python3RequiredModules
    for module in ["_bz2", "_dbm", "_gdbm", "_tkinter", "nis", "_uuid",
                   "_crypt"]:
      check module notin Python3RequiredModules

  test "the install step runs the check over every required module":
    let argv = postInstallArgv()
    check argv.len == 3
    check argv[0] == "sh"
    check argv[1] == "-c"
    check Python3RequiredModulesCheck in argv[2]
    check ("for module in " & Python3RequiredModules.join(" ") & ";") in
      argv[2]

  test "a staged install with every required module passes":
    let run = runCheck(Python3RequiredModules)
    checkpoint("post-install output:\n" & run.diagnostic)
    check run.code == 0
    check run.stamped

  test "a missing module fails the build and is named":
    let run = runCheck(Python3RequiredModules.without("zlib"))
    check run.code != 0
    check not run.stamped
    check "required extension modules were not built: zlib" in run.output

  test "every missing module is named":
    let run = runCheck(Python3RequiredModules.without("_lzma").without(
      "_curses").without("_curses_panel"))
    check run.code != 0
    check not run.stamped
    check "not built: _lzma _curses _curses_panel" in run.output

  test "a module removed after a failed import counts as missing":
    let run = runCheck(Python3RequiredModules.without("_ctypes"),
      failed = ["_ctypes"])
    check run.code != 0
    check not run.stamped
    check "not built: _ctypes" in run.output

  test "an install with no single lib-dynload directory fails":
    let none = runCheck([], versions = @[])
    check none.code != 0
    check not none.stamped
    check "expected one lib-dynload directory" in none.output
    let two = runCheck(Python3RequiredModules,
      versions = @["python3.13", "python3.14"])
    check two.code != 0
    check not two.stamped

suite "python3Source build dependencies routed to their source recipes":
  test "expat, libffi and gawk are named by the recipe":
    let deps = registeredBuildDeps("python3Source")
    check "expat" in deps
    check "libffi" in deps
    check "gawk" in registeredNativeBuildDeps("python3Source")
    # Another awk provider would come before gawk's own `awk` on PATH.
    check "awk" notin registeredNativeBuildDeps("python3Source")

  test "the configure step accepts only the gawk recipe's awk":
    let script = configureScript()
    const Before = "expected=$(cd -P "
    let start = script.find(Before)
    check start >= 0
    let gawkRoot = script[start + Before.len ..< script.find(" && pwd -P)", start)]
    check gawkRoot.isAbsolute
    check "/gawk/" in gawkRoot
    check script.find("set -e; ") < start
    check start < script.find("--with-system-expat")
    let shellPath = uncontrolledFindExe("sh")
    doAssert shellPath.len > 0
    let root = getTempDir() / ("repro-python3-awk-" & $getCurrentProcessId())
    for dir in ["gawk/usr/bin", "gawk-other/bin", "empty"]:
      createDir(root / dir)
    defer: removeDir(root)
    createSymlink(root / "gawk", root / "gawk link")
    for dir in ["gawk/usr/bin", "gawk-other/bin"]:
      writeFile(root / dir / "awk", "#!" & shellPath & "\n")
      setFilePermissions(root / dir / "awk",
        {fpUserRead, fpUserWrite, fpUserExec})
    proc runAwkCheck(path, gawkRoot: string): (string, int) =
      let (output, code) = uncontrolledExecCmdEx(quoteShellCommand([shellPath,
        "-c", "PATH=$1; AWK=/other/awk; export AWK; set -e; " &
        python3AwkCheck(gawkRoot) & "; echo \"passed${AWK-}\"", "sh", path]))
      (output.strip(), code)
    let ours = root / "gawk/usr/bin"
    let other = root / "gawk-other/bin"
    # Accepted when it is first, also through a symlink on either side. AWK,
    # which would win over PATH, is cleared.
    check runAwkCheck(ours & ":" & other, root / "gawk") == ("passed", 0)
    check runAwkCheck(ours, root / "gawk link") == ("passed", 0)
    check runAwkCheck(root / "gawk link/usr/bin", root / "gawk") == ("passed", 0)
    for (path, recipeRoot, message) in [
        (other & ":" & ours, root / "gawk", "awk is not the gawk recipe's: "),
        (root / "empty", root / "gawk", "no awk on PATH"),
        (ours, root / "absent",
          "the gawk recipe's install directory is missing")]:
      checkpoint(message)
      let (output, code) = runAwkCheck(path, recipeRoot)
      check code != 0
      check message in output
      check "passed" notin output

  test "python3 routes expat, libffi and gawk to their source recipes":
    let config = readFile(currentSourcePath.parentDir /
      "repro-tool-provisioning.toml")
    var table = ""
    var entries: seq[string] = @[]
    for raw in config.splitLines():
      let line = raw.strip()
      if line.len == 0 or line.startsWith("#"): continue
      if line.startsWith("["):
        table = line
      else:
        entries.add(table & " " & line)
    # The engine refuses the file without its schema key.
    check entries == @[
      " schema = \"reprobuild.project.tool-provisioning.v1\"",
      "[tool-provisioning.overrides] expat = \"from-source\"",
      "[tool-provisioning.overrides] libffi = \"from-source\"",
      "[tool-provisioning.overrides] gawk = \"from-source\""]
