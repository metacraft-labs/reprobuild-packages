## Interface and build-shape tests for the autossh source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc encodedValues(arg: PublicCliArg): seq[string] =
  if arg.encodedValue.len > 0:
    arg.encodedValue.split('\x1f')
  else:
    @[]

proc buildActions(): seq[BuildActionDef] =
  resetBuildActionRegistry()
  buildAutosshSourcePackage()
  registeredBuildActions()

proc configureScript(actions: seq[BuildActionDef]): string =
  ## The shell text of the configure action: the constructor runs
  ## configure (and its post-configure commands) through `sh -c`.
  for action in actions:
    if action.commandStatsId == "autotools_package.configure":
      for arg in action.call.arguments:
        if arg.name == "argv":
          let argv = arg.encodedValues()
          if argv.len >= 3:
            return argv[2]
  raise newException(ValueError, "autossh configure action is missing")

suite "autosshSource source recipe":
  test "pins upstream's 1.4g release tarball":
    let spec = registeredFetchSpec("autosshSource")
    check spec.packageName == "autosshSource"
    check spec.url == AutosshSourceUrl
    check spec.url == "https://www.harding.motd.ca/autossh/autossh-1.4g.tgz"
    check spec.hashHex == AutosshSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("autosshSource")
    check versions.len == 1
    check versions[0].version == AutosshVersion
    check versions[0].sourceRevision == AutosshVersion
    check versions[0].sourceUrl == AutosshSourceUrl

  test "needs only a C toolchain to build; ssh is a runtime dependency":
    check registeredAuthoredNativeBuildDeps("autosshSource") ==
      @AutosshNativeBuildDeps
    check registeredBuildDeps("autosshSource").len == 0
    check registeredRuntimeDeps("autosshSource") == @AutosshRuntimeDeps
    check "openssh" notin registeredAuthoredNativeBuildDeps("autosshSource")

  test "the ssh path is a configurable that defaults to the catalog's ssh":
    check AutosshSshPathConfigKey in registeredConfigKeys()
    check readConfigurable[string](AutosshSshPathConfigKey) ==
      AutosshDefaultSshPath
    check autosshSshPath() == "/usr/bin/ssh"

  test "configure gets the ssh path and nixpkgs' malloc answers":
    check autosshConfigureOptions() == @[
      "--with-ssh=/usr/bin/ssh",
      "ac_cv_func_malloc_0_nonnull=yes",
      "ac_cv_func_realloc_0_nonnull=yes",
    ]
    check autosshConfigureOptions("/opt/ssh/bin/ssh")[0] ==
      "--with-ssh=/opt/ssh/bin/ssh"

  test "an ssh path configure would split or misquote is refused":
    for bad in ["", "ssh", "bin/ssh", "/usr/bin/my ssh", "/usr/bin/ssh'",
                "/usr/bin/\"ssh\"", "/usr/bin/ssh\\"]:
      expect ValueError:
        discard autosshConfigureOptions(bad)

  test "the configure action passes the configured options":
    let script = configureScript(buildActions())
    for option in autosshConfigureOptions():
      check option in script

  test "overriding the configurable changes the baked-in ssh":
    setConfigurable[string](AutosshSshPathConfigKey, "/opt/ssh/bin/ssh")
    try:
      check autosshSshPath() == "/opt/ssh/bin/ssh"
      let script = configureScript(buildActions())
      check "--with-ssh=/opt/ssh/bin/ssh" in script
      check "--with-ssh=/usr/bin/ssh" notin script
    finally:
      setConfigurable[string](AutosshSshPathConfigKey, AutosshDefaultSshPath)

  test "builds in the source tree with make":
    let actions = buildActions()
    let makes = actions.filterIt(it.call.packageName == "make")
    check makes.len >= 2
    for action in actions:
      check action.call.packageName notin ["meson", "cmake", "ninja"]

  test "publishes the autossh command":
    let artifacts = registeredArtifacts("autosshSource")
    check artifacts.mapIt(it.artifactName) == @["autossh"]
    check artifacts[0].packageName == "autosshSource"
    check artifacts[0].kind == dakExecutable
