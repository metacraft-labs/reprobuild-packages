## The tcsh from-source recipe: what it fetches, what it builds against,
## and the `cshLink` option.

import std/[unittest]

import repro_project_dsl
import ./repro

suite "tcsh source recipe":
  test "pins the astron.com release tarball":
    let spec = registeredFetchSpec("tcshSource")
    check spec.url == "https://astron.com/pub/tcsh/tcsh-6.24.16.tar.gz"
    check spec.url == TcshSourceUrl
    check spec.hashHex == TcshSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "records the upstream tag and repository":
    let vs = registeredVersions("tcshSource")
    check vs.len == 1
    check vs[0].version == TcshVersion
    check vs[0].sourceRevision == "TCSH6_24_16"
    check vs[0].sourceRepository == "https://github.com/tcsh-org/tcsh.git"

  test "builds against ncurses and libxcrypt, as Nixpkgs and Spack do":
    check registeredBuildDeps("tcshSource") == @["ncurses >=6.0", "libxcrypt"]
    check registeredRuntimeDeps("tcshSource") == @["ncurses >=6.0", "libxcrypt"]

  test "publishes the tcsh command":
    let arts = registeredArtifacts("tcshSource")
    check arts.len == 1
    check arts[0].packageName == "tcshSource"
    check arts[0].artifactName == "tcsh"
    check arts[0].kind == dakExecutable

  test "message catalogs are off whatever the host offers":
    check TcshConfigureOptions == @["--disable-nls-catalogs"]

  test "the csh symlink is opt-in":
    check TcshCshLinkConfigKey in registeredConfigKeys()
    check not tcshCshLinkRequested()
    check tcshPostInstallCommands(tcshCshLinkRequested()).len == 0
    check tcshPostInstallCommands(cshLink = true) ==
      @["ln -sfn tcsh \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin/csh\""]
    setConfigurable[bool](TcshCshLinkConfigKey, true)
    try:
      check tcshCshLinkRequested()
    finally:
      resetConfigurable(TcshCshLinkConfigKey)
    check not tcshCshLinkRequested()
