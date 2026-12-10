## Interface and build-shape tests for the Dropbear source recipe.

import std/[sequtils, strutils, unittest]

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

proc buildActions(): seq[BuildActionDef] =
  resetBuildActionRegistry()
  buildDropbearSourcePackage()
  registeredBuildActions()

proc makeActions(actions: seq[BuildActionDef]): seq[BuildActionDef] =
  actions.filterIt(it.call.packageName == "make")

proc configureScript(actions: seq[BuildActionDef]): string =
  ## The shell text of the configure action: the constructor runs
  ## configure, then the post-configure commands, through `sh -c`.
  for action in actions:
    if action.commandStatsId == "autotools_package.configure":
      for arg in action.call.arguments:
        if arg.name == "argv":
          let argv = arg.encodedValues()
          if argv.len >= 3:
            return argv[2]
  raise newException(ValueError, "dropbear configure action is missing")

proc programsVars(action: BuildActionDef): seq[string] =
  ## The `PROGRAMS=` assignments of a make invocation. The constructor adds
  ## its own variables (the install's `DESTDIR=`) beside the recipe's.
  action.argByName("vars").encodedValues().filterIt(it.startsWith("PROGRAMS="))

proc allArgText(actions: seq[BuildActionDef]): string =
  for action in actions:
    for arg in action.call.arguments:
      result.add(arg.encodedValue)
      result.add('\n')

suite "dropbearSource source recipe":
  test "pins upstream's 2026.95 release tarball":
    let spec = registeredFetchSpec("dropbearSource")
    check spec.packageName == "dropbearSource"
    check spec.url == DropbearSourceUrl
    check spec.url ==
      "https://matt.ucc.asn.au/dropbear/releases/dropbear-2026.95.tar.bz2"
    check spec.hashHex == DropbearSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("dropbearSource")
    check versions.len == 1
    check versions[0].version == DropbearVersion
    check versions[0].sourceRevision == "DROPBEAR_" & DropbearVersion
    check versions[0].sourceRepository == DropbearSourceRepository

  test "links zlib and libxcrypt and needs them at run time":
    check registeredAuthoredNativeBuildDeps("dropbearSource") ==
      @DropbearNativeBuildDeps
    check registeredBuildDeps("dropbearSource") == @DropbearLinkDeps
    check registeredRuntimeDeps("dropbearSource") == @DropbearLinkDeps

  test "the configurables keep upstream's and nixpkgs' defaults":
    let keys = registeredConfigKeys()
    for key in [DropbearScpConfigKey, DropbearSftpServerPathConfigKey,
                DropbearSessionPathConfigKey, DropbearRootSessionPathConfigKey]:
      check key in keys
    check readConfigurable[bool](DropbearScpConfigKey) == false
    check not dropbearScpRequested()
    check readConfigurable[string](DropbearSftpServerPathConfigKey) ==
      DropbearDefaultSftpServerPath
    check readConfigurable[string](DropbearSessionPathConfigKey) ==
      DropbearDefaultSessionPath
    check readConfigurable[string](DropbearRootSessionPathConfigKey) ==
      DropbearDefaultRootSessionPath

  test "localoptions.h carries the paths as C string literals":
    check dropbearLocalOptions() == @[
      "#define SFTPSERVER_PATH \"/usr/libexec/sftp-server\"",
      "#define DEFAULT_PATH \"/usr/bin:/bin\"",
      "#define DEFAULT_ROOT_PATH \"/usr/sbin:/usr/bin:/sbin:/bin\"",
    ]
    check dropbearConfiguredLocalOptions() == dropbearLocalOptions()
    check dropbearLocalOptionsCommand(["#define A \"/x\""]) ==
      "printf '%s\\n' '#define A \"/x\"' > localoptions.h"

  test "a path that would break the header or the shell word is refused":
    for bad in ["", "usr/libexec/sftp-server", "/usr/lib'exec",
                "/usr/\"libexec\"", "/usr/libexec\\", "/usr/bin\n/bin"]:
      expect ValueError:
        discard dropbearLocalOptions(sftpServerPath = bad)
      expect ValueError:
        discard dropbearLocalOptions(sessionPath = bad)
      expect ValueError:
        discard dropbearLocalOptions(rootSessionPath = bad)

  test "configure uses the bundled libtom and writes localoptions.h":
    let script = configureScript(buildActions())
    check "--enable-bundled-libtom" in script
    check dropbearLocalOptionsCommand(dropbearLocalOptions()) in script
    # The header is written after configure succeeds, in the build directory.
    check script.find("configure") < script.find("localoptions.h")

  test "make builds and installs upstream's four programs":
    check dropbearPrograms() ==
      @["dropbear", "dbclient", "dropbearkey", "dropbearconvert"]
    check dropbearMakeVars() ==
      @["PROGRAMS=dropbear dbclient dropbearkey dropbearconvert"]
    let makes = makeActions(buildActions())
    check makes.len >= 2
    var installs = 0
    for action in makes:
      check action.programsVars() == dropbearMakeVars()
      if "install" in action.argByName("targets").encodedValues():
        inc installs
    check installs == 1

  test "the scp configurable adds scp and nixpkgs' dbscp link":
    check dropbearPrograms(scp = true) ==
      @["dropbear", "dbclient", "dropbearkey", "dropbearconvert", "scp"]
    check "dbscp" notin allArgText(buildActions())
    setConfigurable[bool](DropbearScpConfigKey, true)
    try:
      let actions = buildActions()
      for action in makeActions(actions):
        check action.programsVars() == dropbearMakeVars(scp = true)
      check DropbearScpLinkCommand in allArgText(actions)
    finally:
      setConfigurable[bool](DropbearScpConfigKey, false)

  test "overriding a path reaches localoptions.h":
    setConfigurable[string](DropbearSftpServerPathConfigKey,
      "/usr/lib/ssh/sftp-server")
    try:
      let script = configureScript(buildActions())
      check "#define SFTPSERVER_PATH \"/usr/lib/ssh/sftp-server\"" in script
      check "/usr/libexec/sftp-server" notin script
    finally:
      setConfigurable[string](DropbearSftpServerPathConfigKey,
        DropbearDefaultSftpServerPath)

  test "publishes the server, the client and the key tools":
    let artifacts = registeredArtifacts("dropbearSource")
    check artifacts.mapIt(it.artifactName) ==
      @["dropbear", "dbclient", "dropbearkey", "dropbearconvert"]
    for artifact in artifacts:
      check artifact.packageName == "dropbearSource"
      check artifact.kind == dakExecutable
