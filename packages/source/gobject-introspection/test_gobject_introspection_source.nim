## Smoke test for the from-source ``gobjectIntrospectionSource`` recipe
## (M9.R.15b).

import std/[os, strutils, tempfiles, unittest]

import repro_core/ambient_execution

import repro_project_dsl

import ./repro
import ../python_entry_launcher

when defined(reproProviderMode):
  import repro_core

  proc emittedActions(): seq[BuildActionDef] =
    let projectRoot = currentSourcePath.parentDir
    let package = PackageDef(
      packageName: "gobjectIntrospectionSource", sourceFile: projectRoot / "repro.nim",
      hasDevEnv: false, devEnvBodyHash: "", toolUses: @[])
    let request = ProviderGraphRequest(
      kind: prkGraphInvocation, providerArtifactId: "test-provider",
      entryPointId: "gobjectIntrospectionSource.root", entryPointBodyHash: "test-body",
      reason: girExplicitUserRequest, arguments: projectRoot, namespace: "project")
    let fragment = buildPackageFragment(package, request,
      proc() = buildGobjectIntrospectionSourcePackage(), includeDefault = false)
    for node in fragment.nodes:
      if node.kind == gnkAction:
        result.add(decodeBuildActionPayload(toBytes(node.payload)))

const ExpectedUrl =
  "https://download.gnome.org/sources/gobject-introspection/1.86/gobject-introspection-1.86.0.tar.xz"

const ExpectedHash =
  "920d1a3fcedeadc32acff95c2e203b319039dd4b4a08dd1a2dfd283d19c0b9ae"

when defined(linux):
  proc runLoaderFixture(inherited: string; present: bool; exitCode = 0):
      tuple[code: int, lines: seq[string], meson: string] =
    # A recording loader makes argv/environment handling observable. The real
    # source-build gate separately executes glibc on compiler-generated ELF.
    let root = createTempDir("gir loader's paths ", "")
    defer: removeDir(root)
    let libdir = root / "glibc lib64"
    createDir(libdir)
    createDir(root / "src/gir")
    let loader = libdir / "ld-linux-x86-64.so.2"
    let shellPath = uncontrolledFindExe("sh")
    writeFile(loader, "#!" & shellPath & "\nprintf '%s\\n' \"$@\" \"env=$" &
      "{LD_LIBRARY_PATH-unset}\"\nexit " & $exitCode & "\n")
    setFilePermissions(loader, {fpUserRead, fpUserWrite, fpUserExec})
    writeFile(root / "src/gir/meson.build",
      "command = [\n  find_program('g-ir-scanner', native: true),\n]\n")
    let patch = uncontrolledExecCmdEx(quoteShellCommand(
      @[shellPath, "-ec", gobjectIntrospectionLddPatch(loader)]), workingDir = root)
    doAssert patch.exitCode == 0, patch.output
    result.meson = readFile(root / "src/gir/meson.build")
    let envSetup = if present:
      "export LD_LIBRARY_PATH=" & quoteShell(inherited) & "; "
      else: "unset LD_LIBRARY_PATH; "
    let probe = uncontrolledExecCmdEx(quoteShellCommand(@[shellPath, "-ec",
      envSetup & "exec " & quoteShell(root / "src/repro-ldd") & " " &
        quoteShell(root / "test ELF")]), workingDir = root)
    result.code = probe.exitCode
    for line in probe.output.strip().splitLines():
      result.lines.add(line.replace(root, "<root>"))

when defined(posix):
  ## The lines of upstream's `tools/meson.build` (1.86.0) the launcher
  ## patch edits, in their order there.
  const UpstreamToolsMeson =
    "tools = [\n" &
    "  ['g-ir-scanner', 'scannermain', 'scanner_main'],\n" &
    "  ['g-ir-annotation-tool', 'annotationmain', 'annotation_main'],\n" &
    "]\n" &
    "foreach tool : tools\n" &
    "  tool_bin = configure_file(\n" &
    "    input: 'g-ir-tool-template.in',\n" &
    "    output: tool[0],\n" &
    "    configuration: tools_conf,\n" &
    "    install_dir: get_option('bindir'),\n" &
    "  )\n" &
    "endforeach\n"

  proc runLauncherPatch(meson: string):
      tuple[code: int, output, meson: string, launchers: seq[string]] =
    let root = createTempDir("gir launcher patch ", "")
    defer: removeDir(root)
    createDir(root / "src/tools")
    writeFile(root / "src/tools/meson.build", meson)
    let patch = uncontrolledExecCmdEx(quoteShellCommand(@[
      uncontrolledFindExe("sh"), "-ec", gobjectIntrospectionLauncherPatch()]),
      workingDir = root)
    result.code = patch.exitCode
    result.output = patch.output
    result.meson = readFile(root / "src/tools/meson.build")
    for tool in GobjectIntrospectionPythonTools:
      let path = root / "src/tools" / (tool & ".launcher")
      result.launchers.add(if fileExists(path): readFile(path) else: "")

suite "gobjectIntrospectionSource — from-source recipe smoke test":

  test "the Python tools are installed behind the standard launcher":
    let patch = gobjectIntrospectionLauncherPatch()
    for tool in ["g-ir-scanner", "g-ir-annotation-tool", "g-ir-doc-tool"]:
      check tool in GobjectIntrospectionPythonTools
      check "> src/tools/" & tool & ".launcher" in patch
    check "install_dir: get_option('libexecdir'), install_mode: 'rw-r--r--'," in patch
    check "rename: tool[0], install_mode: 'rwxr-xr-x'" in patch

  when defined(posix):
    test "the launcher patch moves the scripts to libexec and installs launchers":
      let run = runLauncherPatch(UpstreamToolsMeson)
      check run.code == 0
      check "install_dir: get_option('bindir'),\n  )" notin run.meson
      check "    install_dir: get_option('libexecdir'), install_mode: 'rw-r--r--',\n" in
        run.meson
      check run.meson.endsWith("endforeach\n" &
        "foreach tool : tools\n" &
        "  install_data(tool[0] + '.launcher', install_dir: get_option('bindir'), " &
        "rename: tool[0], install_mode: 'rwxr-xr-x')\n" &
        "endforeach\n")
      for index, tool in GobjectIntrospectionPythonTools:
        check run.launchers[index] ==
          pythonEntryLauncher(tool, interpreter = "python3-with-modules")

    test "the launcher patch fails when upstream's install line changes":
      let run = runLauncherPatch(UpstreamToolsMeson.replace(
        "install_dir: get_option('bindir'),", "install_dir: bindir,"))
      check run.code != 0

    test "the scanner's launcher runs its libexec script with -P":
      # A recording interpreter in place of python3-with-modules: the
      # launcher's argv and the environment it passes are the claim.
      let root = createTempDir("gir launcher run ", "")
      defer: removeDir(root)
      for directory in ["prefix/bin", "prefix/libexec", "tools", "work"]:
        createDir(root / directory)
      let shellPath = uncontrolledFindExe("sh")
      writeFile(root / "tools/python3-with-modules", "#!" & shellPath &
        "\nprintf '%s\\n' \"$@\" \"PYTHONPATH=${PYTHONPATH-unset}\" " &
        "\"PYTHONSAFEPATH=${PYTHONSAFEPATH-unset}\"\n")
      writeFile(root / "prefix/bin/g-ir-scanner",
        pythonEntryLauncher("g-ir-scanner", interpreter = "python3-with-modules"))
      writeFile(root / "prefix/libexec/g-ir-scanner", "")
      for path in [root / "tools/python3-with-modules", root / "prefix/bin/g-ir-scanner"]:
        setFilePermissions(path, {fpUserRead, fpUserWrite, fpUserExec})
      let probe = uncontrolledExecCmdEx(quoteShellCommand(@[shellPath, "-ec",
        "PATH=" & quoteShell(root / "tools") & ":$PATH " &
        "PYTHONPATH='rel:/abs/one::.' exec " &
        quoteShell(root / "prefix/bin/g-ir-scanner") & " --version"]),
        workingDir = root / "work")
      check probe.exitCode == 0
      check probe.output.strip().splitLines() == @["-P",
        root / "prefix/libexec/g-ir-scanner", "--version",
        "PYTHONPATH=/abs/one", "PYTHONSAFEPATH=1"]

  test "fetch spec carries the upstream URL verbatim":
    let spec = registeredFetchSpec("gobjectIntrospectionSource")
    check spec.packageName == "gobjectIntrospectionSource"
    check spec.url == ExpectedUrl

  test "fetch spec hash is a 64-char sha256 hex string":
    let spec = registeredFetchSpec("gobjectIntrospectionSource")
    check spec.hashHex.len == 64
    check spec.hashHex == ExpectedHash
    check spec.hashAlg == dshaSha256

  test "fetch spec is the tarball variant with extractStrip = 1":
    let spec = registeredFetchSpec("gobjectIntrospectionSource")
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "native build dependencies include pkg-config":
    check "pkg-config" in
      registeredNativeBuildDeps("gobjectIntrospectionSource")

  test "source patch helpers are declared native tools":
    for tool in ["sh", "sed", "chmod"]:
      check tool in registeredAuthoredNativeBuildDeps("gobjectIntrospectionSource")
      check tool notin registeredBuildDeps("gobjectIntrospectionSource")

  when defined(reproProviderMode):
    test "the patch edge installs the tools behind the standard launcher":
      var script = ""
      for action in emittedActions():
        if action.id == "meson-patch-gobjectIntrospectionSource":
          for argument in action.call.arguments:
            if argument.name == "argv":
              # `sh -c <script>`, joined with the unit separator.
              script = argument.encodedValue.split('\x1f')[^1]
      let launcherPatch = gobjectIntrospectionLauncherPatch()
      let shebang = "sed -i '1s|.*|#!/usr/bin/env python3-with-modules|' " &
        "src/tools/g-ir-tool-template.in"
      check launcherPatch in script
      check shebang in script
      check script.find(launcherPatch) < script.find(shebang)

    test "the patch edge records its native shell helpers":
      var found = false
      for action in emittedActions():
        if action.id == "meson-patch-gobjectIntrospectionSource":
          found = true
          require action.toolIdentityRefs.len == action.toolIdentityRefKinds.len
          for tool in ["sh", "sed", "chmod"]:
            let index = action.toolIdentityRefs.find(tool)
            require index >= 0
            check action.toolIdentityRefKinds[index] == tirkNative
      check found

  test "GIR generation uses the source-built ELF loader":
    check "glibc >=2.42" in
      registeredBuildDeps("gobjectIntrospectionSource")
    let patch = gobjectIntrospectionLddPatch(
      "/source/glibc/usr/lib64/ld-linux-x86-64.so.2")
    check "sed -i" in patch
    check "find_program('g-ir-scanner', native: true),$" in patch
    check "--use-ldd-wrapper=" in patch
    check "/source/glibc/usr/lib64/ld-linux-x86-64.so.2" in patch
    check "--list" in patch
    check patch.endsWith("src/gir/meson.build")

  when defined(linux):
    test "loader gets its own libraries without an ambient path":
      let probe = runLoaderFixture("", false)
      check probe.code == 0
      check probe.lines == @["--library-path", "<root>/glibc lib64", "--list",
        "<root>/test ELF", "env=unset"]
      check "meson.project_source_root() / 'repro-ldd'" in probe.meson

    test "empty ambient path does not add the working directory":
      let probe = runLoaderFixture("", true)
      check probe.code == 0
      check probe.lines == @["--library-path", "<root>/glibc lib64", "--list",
        "<root>/test ELF", "env="]

    test "loader preserves dependency paths without exporting its libc":
      let probe = runLoaderFixture("/deps one/lib:/deps two/lib", true)
      check probe.code == 0
      check probe.lines == @["--library-path",
        "<root>/glibc lib64:/deps one/lib:/deps two/lib", "--list",
        "<root>/test ELF", "env=/deps one/lib:/deps two/lib"]

    test "loader failures remain failures":
      let probe = runLoaderFixture("", false, 37)
      check probe.code == 37

  test "runtime closure includes libraries required by libgirepository":
    check registeredRuntimeDeps("gobjectIntrospectionSource") == @[
      "glib2 >=2.62",
      "libffi",
      "glibc >=2.29",
      "ldd >=2.42",
      "python3-with-modules",
    ]

  test "scanner interpreter is available during build and after installation":
    check "python3-with-modules" in
      registeredAuthoredNativeBuildDeps("gobjectIntrospectionSource")
    check "python3-with-modules" in
      registeredRuntimeDeps("gobjectIntrospectionSource")

  test "one library + two executable artifacts registered":
    let arts = registeredArtifacts("gobjectIntrospectionSource")
    check arts.len == 4
    var seenGirepository = false
    var seenScanner = false
    var seenCompiler = false
    var seenIntrospect = false
    for art in arts:
      check art.packageName == "gobjectIntrospectionSource"
      case art.artifactName
      of "libGirepository":
        seenGirepository = true
        check art.kind == dakLibrary
      of "gIrScanner":
        seenScanner = true
        check art.kind == dakExecutable
      of "gIrCompiler":
        seenCompiler = true
        check art.kind == dakExecutable
      of "gobjectIntrospection":
        seenIntrospect = true
        check art.kind == dakExecutable
      else:
        discard
    check seenGirepository
    check seenScanner
    check seenCompiler
    check seenIntrospect

  test "versions block records the upstream tag + URL + repository":
    let vs = registeredVersions("gobjectIntrospectionSource")
    check vs.len == 1
    check vs[0].version == "1.86.0"
    check vs[0].sourceRevision == "1.86.0"
    check vs[0].sourceUrl == ExpectedUrl
    check vs[0].sourceRepository ==
      "https://gitlab.gnome.org/GNOME/gobject-introspection"
