import std/[strutils, unittest]

import repro_project_dsl

# Side-effect import: the package macro registers the fetch spec, the
# dependencies, the configurables and the executables of `globalSource` at
# module init time.
import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureCommand(): string =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return argv[2]
  raise newException(ValueError, "configure action not found")

suite "globalSource — GNU GLOBAL from the release tarball":

  test "fetch spec pins the 6.7 release tarball":
    let spec = registeredFetchSpec("globalSource")
    check spec.packageName == "globalSource"
    check spec.url == GlobalUrl
    check spec.url == "https://ftp.gnu.org/gnu/global/global-6.7.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == GlobalSha256
    check spec.hashHex.len == 64
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "versions block records the release":
    let vs = registeredVersions("globalSource")
    check vs.len == 1
    check vs[0].version == GlobalVersion
    check vs[0].sourceUrl == GlobalUrl

  test "global, gtags and htags are published":
    let arts = registeredArtifacts("globalSource")
    check arts.len == 3
    var names: seq[string]
    for art in arts:
      check art.kind == dakExecutable
      names.add(art.artifactName)
    check names == @["global", "gtags", "htags"]

  test "no parser generator is needed to build the release tarball":
    let native = registeredNativeBuildDeps("globalSource")
    check "make" in native
    check "gcc >=11" in native
    check "sed" in native
    for tool in ["flex", "bison", "gperf", "autoconf", "automake", "libtool"]:
      for dep in native:
        check not dep.startsWith(tool)

  test "ncurses is declared against the catalog identity":
    check registeredBuildDeps("globalSource") == @["ncurses >=6.0"]

  test "the linked ncurses and the plugin's ctags are runtime dependencies":
    check registeredRuntimeDeps("globalSource") == @["ncurses >=6.0", "ctags"]

  test "perl and lid are fixed values, never probed on the build host":
    for cscope in [true, false]:
      for sqlite3 in [true, false]:
        let opts = globalConfigureOptions(cscope = cscope, sqlite3 = sqlite3)
        check "ac_cv_path_PERL=/usr/bin/perl" in opts
        check "ac_cv_path_LID=no" in opts

  test "the ctags command is a bare name, never a build-host path":
    # configure would otherwise probe the build host's PATH and bake the
    # path it finds (or nothing) into the plugin parser and gtags.conf.
    for cscope in [true, false]:
      for sqlite3 in [true, false]:
        let opts = globalConfigureOptions(cscope = cscope, sqlite3 = sqlite3)
        check "--with-universal-ctags=ctags" in opts
        check "--with-exuberant-ctags=no" in opts
        for opt in opts:
          if opt.startsWith("--with-universal-ctags") or
              opt.startsWith("--with-exuberant-ctags"):
            check '/' notin opt

  test "configurables default to gtags-cscope on, bundled SQLite off":
    let keys = registeredConfigKeys()
    check GlobalCscopeConfigKey in keys
    check GlobalSqlite3ConfigKey in keys
    check globalCscopeRequested()
    check not globalSqlite3Requested()

  test "default flags select ncurses and probe nothing on the build host":
    let opts = globalConfigureOptions(cscope = true, sqlite3 = false)
    check opts == @["--with-included-ltdl", "--with-posix-sort=no",
      "--with-universal-ctags=ctags", "--with-exuberant-ctags=no",
      "ac_cv_path_PERL=/usr/bin/perl", "ac_cv_path_LID=no",
      "--with-ncurses=/usr"]
    let patches = globalSourcePatches(cscope = true)
    check patches == @[GlobalNcursesLinkPatch, GlobalNcursesLinkCheck,
      GlobalConfigureMtimeRestore]
    check "-lncursesw -ltinfow" in GlobalNcursesLinkPatch
    check GlobalNcursesLinkPatch.endsWith(" src/configure")

  test "turning cscope off drops ncurses from configure and the patch":
    setConfigurable[bool](GlobalCscopeConfigKey, false)
    try:
      check not globalCscopeRequested()
      let opts = globalConfigureOptions(cscope = globalCscopeRequested(),
        sqlite3 = globalSqlite3Requested())
      check "--disable-gtagscscope" in opts
      check "--with-ncurses=/usr" notin opts
      check globalSourcePatches(globalCscopeRequested()).len == 0
    finally:
      resetConfigurable(GlobalCscopeConfigKey)
    check globalCscopeRequested()

  test "turning sqlite3 on adds the bundled SQLite format":
    setConfigurable[bool](GlobalSqlite3ConfigKey, true)
    try:
      check "--with-sqlite3" in globalConfigureOptions(cscope = true,
        sqlite3 = globalSqlite3Requested())
    finally:
      resetConfigurable(GlobalSqlite3ConfigKey)
    check not globalSqlite3Requested()

  test "the configure action patches the link line before configure":
    resetBuildActionRegistry()
    buildGlobalSourcePackage()
    let command = configureCommand()
    check GlobalNcursesLinkPatch & ";" in command
    check GlobalNcursesLinkCheck & ";" in command
    check command.find(GlobalNcursesLinkPatch) <
      command.find("../src/configure ")
    # The timestamp is restored after the edit, before configure runs.
    check GlobalConfigureMtimeRestore & ";" in command
    check command.find(GlobalNcursesLinkCheck) <
      command.find(GlobalConfigureMtimeRestore)
    check command.find(GlobalConfigureMtimeRestore) <
      command.find("../src/configure ")
    check ("../src/configure --prefix=/usr " &
      globalConfigureOptions(cscope = true, sqlite3 = false).join(" ")) in
      command
    check " --with-universal-ctags=ctags " in command
    check " --with-exuberant-ctags=no " in command
    check " ac_cv_path_PERL=/usr/bin/perl " in command
    check " ac_cv_path_LID=no " in command
