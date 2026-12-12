## Interface and graph-shape tests for the LXC source recipe.

import std/[os, osproc, sequtils, strutils, tempfiles, unittest]

when defined(reproProviderMode):
  import repro_core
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

proc findMesonSetupAction(): BuildActionDef =
  for action in registeredBuildActions():
    if action.call.packageName == "meson" and
        action.call.executableName == "mesonBin" and
        action.call.subcommand == "setup":
      return action
  raise newException(ValueError, "meson setup action not found")

proc rebuild() =
  ## Re-run the build body. The target-export registry is reset too: the
  ## Meson actions export implicit targets, and a second registration of
  ## the same name is refused.
  resetBuildActionRegistry()
  resetTargetExportRegistry()
  buildLxcSourcePackage()

proc setupOptions(): seq[string] =
  ## The recipe's own options, after the constructor's leading `libdir=lib`.
  rebuild()
  let options = findMesonSetupAction().argByName("options").encodedValues()
  check options[0] == "libdir=lib"
  options[1 .. ^1]

when defined(reproProviderMode):
  proc dummyRequest(projectRoot: string): ProviderGraphRequest =
    ProviderGraphRequest(
      kind: prkGraphInvocation,
      providerArtifactId: "test-provider",
      entryPointId: "lxcSource.root",
      entryPointBodyHash: "test-body",
      reason: girExplicitUserRequest,
      arguments: projectRoot,
      namespace: "project")

  proc extractActions(fragment: GraphFragment): seq[BuildActionDef] =
    for node in fragment.nodes:
      if node.kind == gnkAction:
        result.add(decodeBuildActionPayload(toBytes(node.payload)))

  proc findById(actions: seq[BuildActionDef]; id: string): BuildActionDef =
    for action in actions:
      if action.id == id:
        return action
    raise newException(ValueError, "action not found: " & id)

proc argvText(action: BuildActionDef): string =
  action.call.arguments.mapIt(it.encodedValue).join(" ")

proc runSh(script, dir: string): int =
  ## Run `script` with `sh -c` in `dir`; its exit status.
  let p = startProcess("sh", workingDir = dir, args = ["-c", script],
    options = {poUsePath, poParentStreams})
  result = p.waitForExit()
  p.close()

proc writeMesonFile(root, rel, body: string) =
  createDir(parentDir(root / rel))
  writeFile(root / rel, body)

const UpstreamUserNicBlock = """
cmd_programs += executable(
    'lxc-user-nic',
    cmd_lxc_user_nic_sources,
    include_directories: liblxc_includes,
    dependencies: liblxc_dep,
    install: true,
    install_mode: 'rwsr-xr-x', # 4755
    install_dir: lxclibexec)
"""

proc srcPatchScript(lines: seq[string] = @LxcSrcPatches): string =
  ## The source-patch step's script: by default every line the build runs.
  "set -e; " & lines.join("; ")

const
  LxcContainerC = "src/src/lxc/lxccontainer.c"
  RecipeDirInCheckout = "packages/source/lxc"
    ## Where the recipe sits in its repository's checkout.
  ReleaseHostnamePath = "\"%s/etc/hostname\", bdev->dest"
    ## How the release builds the `/etc/hostname` path it hands to
    ## `fopen()`; the file has no other line like it.

proc recipeFile(rel: string): string =
  currentSourcePath.parentDir / rel

proc hunkPreimage(patch: string): string =
  ## The text a vendored diff's hunks expect, each hunk after a line of its
  ## own, so `git apply` finds every hunk by its context.
  var inHunk = false
  for line in readFile(recipeFile(patch)).splitLines():
    if line.startsWith("diff --git "):
      inHunk = false
    elif line.startsWith("@@ "):
      inHunk = true
      result.add("/* ... */\n")
    elif inHunk and line.len > 0 and line[0] in {' ', '-'}:
      result.add(line[1 .. ^1] & "\n")

proc fixFixture(lxccontainer: string): tuple[checkout, root: string] =
  ## A recipe root with the vendored diffs and an unpacked "release" that
  ## holds `lxccontainer.c` and lxc-user-nic's `meson.build`, as deep in a
  ## git checkout as the recipe is in its own.
  result.checkout = createTempDir("lxc-src-fixes-", "")
  result.root = result.checkout / RecipeDirInCheckout
  createDir(result.root / "patches")
  for patch in LxcUpstreamPatches:
    copyFile(recipeFile(patch), result.root / patch)
  writeMesonFile(result.root, "src/src/lxc/cmd/meson.build",
    UpstreamUserNicBlock)
  writeMesonFile(result.root, LxcContainerC, lxccontainer)
  doAssert runSh("git init -q", result.checkout) == 0

const ConfigKeys = [
  LxcSeccompConfigKey,
  LxcCapabilitiesConfigKey,
  LxcOpensslConfigKey,
  LxcDbusConfigKey,
]

suite "lxcSource source recipe":
  test "pins the 6.0 LTS release tarball":
    let spec = registeredFetchSpec("lxcSource")
    check LxcVersion.startsWith("6.0.")
    check spec.url == LxcSourceUrl
    check spec.url.startsWith("https://linuxcontainers.org/downloads/lxc/")
    check spec.url.endsWith("/lxc-" & LxcVersion & ".tar.gz")
    check spec.hashHex == LxcSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("lxcSource")
    check versions.len == 1
    check versions[0].version == LxcVersion
    check versions[0].sourceRevision == "v" & LxcVersion
    check versions[0].sourceUrl == LxcSourceUrl
    check versions[0].sourceRepository == LxcSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("lxcSource") ==
      @LxcNativeBuildDeps
    check registeredBuildDeps("lxcSource") == @LxcBuildDeps
    check registeredRuntimeDeps("lxcSource") == @LxcRuntimeDeps

  test "the four feature configurables are declared and on by default":
    for key in ConfigKeys:
      check key in registeredConfigKeys()
      check readConfigurable[bool](key) == true
    check lxcRequestedMesonOptions() == lxcMesonOptions()

  test "configures Meson with every feature decided by the recipe":
    let options = setupOptions()
    check options == lxcMesonOptions()
    for option in LxcBaseMesonOptions:
      check option in options
    for option in ["seccomp=true", "capabilities=true", "openssl=true",
                   "dbus=true"]:
      check option in options
    # Optional upstream features whose libraries the catalog lacks are
    # switched off explicitly rather than left to a host probe.
    for option in ["apparmor=false", "selinux=false", "man=false"]:
      check option in options
    # Paths upstream would otherwise derive from the build host.
    check "distrosysconfdir=default" in options
    check "systemd-unitdir=/usr/lib/systemd/system" in options
    let setup = findMesonSetupAction()
    check setup.argByName("wrapMode").encodedValue == "nofallback"
    check setup.readOnlyRoots == @["./src"]
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake"]

  test "installs the commands as one multi-call binary":
    let options = setupOptions()
    check "tools-multicall=true" in options
    check "tools=false" in options

  test "pins the build date Meson would otherwise take from the clock":
    rebuild()
    var mesonEdges = 0
    for action in registeredBuildActions():
      if action.call.packageName != "meson":
        continue
      inc mesonEdges
      check ("SOURCE_DATE_EPOCH", "315532800") in action.env
    check mesonEdges > 0

  test "each configurable turns its Meson feature off":
    check "seccomp=false" in lxcMesonOptions(seccomp = false)
    check "capabilities=false" in lxcMesonOptions(capabilities = false)
    check "openssl=false" in lxcMesonOptions(openssl = false)
    check "dbus=false" in lxcMesonOptions(dbus = false)
    for key in ConfigKeys:
      setConfigurable[bool](key, false)
    try:
      let options = setupOptions()
      for feature in ["seccomp", "capabilities", "openssl", "dbus"]:
        check (feature & "=false") in options
        check (feature & "=true") notin options
      check options == lxcMesonOptions(false, false, false, false)
    finally:
      for key in ConfigKeys:
        resetConfigurable(key)
    check lxcRequestedMesonOptions() == lxcMesonOptions()

  test "publishes the commands and the library":
    let artifacts = registeredArtifacts("lxcSource")
    check artifacts.mapIt(it.artifactName) == @["lxc", "libLxc"]
    for art in artifacts:
      check art.packageName == "lxcSource"
    check artifacts[0].kind == dakExecutable
    check artifacts[1].kind == dakLibrary

  test "drops the setuid install mode of lxc-user-nic before configuring":
    let tree = createTempDir("lxc-src-patch-", "")
    defer: removeDir(tree)
    writeMesonFile(tree, "src/src/lxc/cmd/meson.build", UpstreamUserNicBlock)
    writeMesonFile(tree, "src/src/lxc/pam/meson.build",
      "install_mode: 'rw-r--r--', # 644\n")
    check runSh(srcPatchScript(@LxcSetuidSrcPatches), tree) == 0
    let patched = readFile(tree / "src/src/lxc/cmd/meson.build")
    check "install_mode" notin patched
    check "'lxc-user-nic'" in patched
    check "install_dir: lxclibexec" in patched

  test "the source patch fails when a setuid or setgid mode is left":
    # A release that moves or respells the line must not install the
    # helper setuid unnoticed.
    for mode in ["['rwsr-xr-x', 'root', 'root']", "'rwxr-sr-x'",
                 "'rwSr--r--'"]:
      let tree = createTempDir("lxc-src-guard-", "")
      defer: removeDir(tree)
      writeMesonFile(tree, "src/src/lxc/cmd/meson.build", "")
      writeMesonFile(tree, "src/src/lxc/other/meson.build",
        "    install_mode: " & mode & ",\n")
      check runSh(srcPatchScript(@LxcSetuidSrcPatches), tree) != 0

  test "applies upstream's two lxc-copy hostname fixes first":
    check LxcUpstreamPatches.len == 2
    check LxcUpstreamPatchCommits.len == LxcUpstreamPatches.len
    check LxcSrcPatches.len ==
      LxcUpstreamPatches.len + 1 + LxcSetuidSrcPatches.len
    for i, patch in LxcUpstreamPatches:
      check LxcSrcPatches[i] == lxcGitApplyCommand(patch)
      # Each diff is the upstream commit it names, and changes only
      # `lxccontainer.c`.
      let text = readFile(recipeFile(patch))
      check text.startsWith("From " & LxcUpstreamPatchCommits[i] & " ")
      var files = 0
      for line in text.splitLines():
        if line.startsWith("diff --git "):
          inc files
          check line ==
            "diff --git a/src/lxc/lxccontainer.c b/src/lxc/lxccontainer.c"
      check files == 1
    check LxcSrcPatches[LxcUpstreamPatches.len] == LxcHostnameFixGuard
    check LxcSrcPatches[LxcUpstreamPatches.len + 1 .. ^1] ==
      @LxcSetuidSrcPatches

  test "the patch step fixes lxc-copy's hostname write in a git checkout":
    let release = hunkPreimage(LxcUpstreamPatches[0])
    check ReleaseHostnamePath in release
    let (checkout, tree) = fixFixture(release)
    defer: removeDir(checkout)
    check runSh(srcPatchScript(), tree) == 0
    let fixed = readFile(tree / LxcContainerC)
    check ReleaseHostnamePath notin fixed
    check "hfd = openat2(dir, \"/etc/hostname\", &how, sizeof(how));" in fixed
    check ".flags = O_RDWR | O_TRUNC," in fixed
    check ".resolve = RESOLVE_IN_ROOT" in fixed
    # The setuid lines ran after the fixes.
    check "install_mode" notin readFile(tree / "src/src/lxc/cmd/meson.build")

  test "the patch step fails rather than keep the release's hostname write":
    let release = hunkPreimage(LxcUpstreamPatches[0])
    block:
      # The second diff changes a line the first adds.
      let (checkout, tree) = fixFixture(release)
      defer: removeDir(checkout)
      check runSh(srcPatchScript(@[LxcSrcPatches[1], LxcSrcPatches[0]]),
        tree) != 0
    block:
      # The guard refuses the release's code, and the first fix alone.
      let (checkout, tree) = fixFixture(release)
      defer: removeDir(checkout)
      check runSh(srcPatchScript(@[LxcHostnameFixGuard]), tree) != 0
      check runSh(srcPatchScript(@[LxcSrcPatches[0], LxcHostnameFixGuard]),
        tree) != 0
      check ".resolve = RESOLVE_IN_ROOT" in readFile(tree / LxcContainerC)
    block:
      # Without its ceiling, `git apply` finds the checkout around the
      # recipe, skips the diff and exits 0; the guard fails the step.
      let (checkout, tree) = fixFixture(release)
      defer: removeDir(checkout)
      let applyFirst = lxcGitApplyCommand(LxcUpstreamPatches[0])
      let noCeiling =
        applyFirst.replace("GIT_CEILING_DIRECTORIES=\"${PWD%/*}\" ", "")
      check noCeiling != applyFirst
      check runSh(srcPatchScript(@[noCeiling]), tree) == 0
      check readFile(tree / LxcContainerC) == release
      check runSh(srcPatchScript(@[noCeiling, LxcHostnameFixGuard]),
        tree) != 0
    block:
      # A tree that already has the fixes, as a later release would, takes
      # neither diff again.
      let (checkout, tree) = fixFixture(release)
      defer: removeDir(checkout)
      check runSh(srcPatchScript(), tree) == 0
      check runSh(srcPatchScript(), tree) != 0
    block:
      let (checkout, tree) = fixFixture(release)
      defer: removeDir(checkout)
      removeFile(tree / LxcContainerC)
      check runSh(srcPatchScript(), tree) != 0

  test "the patch step ignores an inherited GIT_DIR, GIT_WORK_TREE or CDPATH":
    # A build that inherits the caller's environment can carry them: the
    # first two name the checkout around the recipe, past the ceiling, and
    # the third offers `cd` another `src`.
    let release = hunkPreimage(LxcUpstreamPatches[0])
    let decoy = createTempDir("lxc-src-cdpath-", "")
    defer: removeDir(decoy)
    createDir(decoy / "src")
    for exports in ["GIT_DIR=$1 GIT_WORK_TREE=$2", "CDPATH=$3"]:
      let (checkout, tree) = fixFixture(release)
      defer: removeDir(checkout)
      let env = exports % [quoteShell(checkout / ".git"),
        quoteShell(checkout), quoteShell(decoy)]
      check runSh("export " & env & "; " & srcPatchScript(), tree) == 0
      let fixed = readFile(tree / LxcContainerC)
      check ".resolve = RESOLVE_IN_ROOT" in fixed
      check ".flags = O_RDWR | O_TRUNC," in fixed

  test "fails the build when an installed file is setuid or setgid":
    for bits in ["", "u+s", "g+s"]:
      let root = createTempDir("lxc-install-", "")
      defer: removeDir(root)
      let tree = root / "out"
      createDir(tree / "usr/libexec/lxc")
      writeFile(tree / "usr/libexec/lxc/lxc-user-nic", "")
      let stamp = root / "checked.stamp"
      if bits.len > 0:
        check runSh("chmod " & bits & " usr/libexec/lxc/lxc-user-nic",
          tree) == 0
      let status = runSh(lxcNoSetidCheckCommand(tree, stamp), root)
      if bits.len == 0:
        check status == 0
        check fileExists(stamp)
      else:
        check status != 0
        check not fileExists(stamp)

  test "checks the install tree right after meson install":
    rebuild()
    var installId = ""
    for action in registeredBuildActions():
      if action.call.packageName == "meson" and
          action.call.subcommand == "install":
        installId = action.id
    check installId.len > 0
    var checks = 0
    for action in registeredBuildActions():
      if action.id == LxcNoSetidActionId:
        inc checks
        check action.deps == @[installId]
        check "-perm /6000" in action.argvText()
      elif installId in action.deps:
        # Only the check may consume `meson install` directly.
        check action.id == LxcNoSetidActionId
    check checks == 1

  when defined(reproProviderMode):
    test "patches the source and publishes nothing before the check":
      let projectRoot = currentSourcePath.parentDir
      let packageDef = PackageDef(
        packageName: "lxcSource",
        sourceFile: projectRoot / "repro.nim",
        hasDevEnv: false,
        devEnvBodyHash: "",
        toolUses: @[])
      let actions = extractActions(buildPackageFragment(
        packageDef,
        dummyRequest(projectRoot),
        proc() = buildLxcSourcePackage(),
        includeDefault = false))

      let patchAction = actions.findById("meson-patch-lxcSource")
      let patch = patchAction.argvText()
      for entry in LxcSrcPatches:
        check entry in patch
      # The tools the patch step runs are on its PATH, `git` among them.
      for tool in ["sh", "git", "grep", "sed"]:
        check tool in patchAction.toolIdentityRefs

      var installId = ""
      for action in actions:
        if action.call.packageName == "meson" and
            action.call.subcommand == "install":
          installId = action.id
      check installId.len > 0
      let checkAction = actions.findById(LxcNoSetidActionId)
      check checkAction.deps == @[installId]
      let installRoot =
        (projectRoot / "build" / "out").replace("\\", "/")
      check installRoot in checkAction.argvText()

      for id in ["autotools-stage-executable-lxcSource-lxc",
                 "autotools-stage-library-lxcSource-libLxc",
                 "install-mirror-lxcSource"]:
        check actions.findById(id).deps == @[LxcNoSetidActionId]
      for action in actions:
        if installId in action.deps:
          check action.id == LxcNoSetidActionId
