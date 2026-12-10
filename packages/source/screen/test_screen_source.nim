## The GNU Screen from-source recipe: what it fetches, what it builds
## against, and how its two options turn into configure flags.

import std/[unittest]

import repro_project_dsl
import ./repro

suite "screen source recipe":
  test "pins the GNU release tarball":
    let spec = registeredFetchSpec("screenSource")
    check spec.url == "https://ftp.gnu.org/gnu/screen/screen-5.0.3.tar.gz"
    check spec.url == ScreenSourceUrl
    check spec.hashHex == ScreenSourceSha256
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "records the upstream tag and repository":
    let vs = registeredVersions("screenSource")
    check vs.len == 1
    check vs[0].version == ScreenVersion
    check vs[0].sourceRevision == "v.5.0.3"
    check vs[0].sourceRepository ==
      "https://git.savannah.gnu.org/git/screen.git"

  test "builds against ncurses, libxcrypt and PAM":
    check registeredBuildDeps("screenSource") ==
      @["ncurses >=6.0", "libxcrypt", "pam"]
    check registeredRuntimeDeps("screenSource") ==
      @["ncurses >=6.0", "libxcrypt", "pam"]

  test "publishes the screen command":
    let arts = registeredArtifacts("screenSource")
    check arts.len == 1
    check arts[0].packageName == "screenSource"
    check arts[0].artifactName == "screen"
    check arts[0].kind == dakExecutable

  test "defaults match Nixpkgs: telnet and PAM on":
    check ScreenPamConfigKey in registeredConfigKeys()
    check ScreenTelnetConfigKey in registeredConfigKeys()
    check readConfigurable[bool](ScreenPamConfigKey)
    check readConfigurable[bool](ScreenTelnetConfigKey)
    check screenConfigureOptionsRequested() ==
      @["--enable-telnet", "--enable-pam"]

  test "each option turns its own flag off":
    check screenConfigureOptions(pam = false) ==
      @["--enable-telnet", "--disable-pam"]
    check screenConfigureOptions(telnet = false) ==
      @["--disable-telnet", "--enable-pam"]
    setConfigurable[bool](ScreenPamConfigKey, false)
    try:
      check screenConfigureOptionsRequested() ==
        @["--enable-telnet", "--disable-pam"]
    finally:
      resetConfigurable(ScreenPamConfigKey)
    check screenConfigureOptionsRequested() ==
      @["--enable-telnet", "--enable-pam"]
