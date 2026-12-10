## The `chezmoi` from-source recipe: one pure-Go command from upstream's
## source archive.
##
## The archive, the commit it was cut from and the stamps linked into the
## binary cannot be derived from one another, and a bump that edited one and
## not the others would still compile; each is read back below. The last
## suite runs a present build output: it initialises a source directory from
## a fixture and applies it to a temporary home directory.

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

proc goBuildScript(): string =
  for action in registeredBuildActions():
    if action.id.startsWith("go-build-"):
      let argv = action.argValues("argv")
      if argv.len == 3:
        return argv[2]
  raise newException(ValueError, "go build action not found")

suite "chezmoiSource recipe":
  test "pins upstream's source archive":
    let spec = registeredFetchSpec("chezmoiSource")
    check spec.url == "https://github.com/twpayne/chezmoi/releases/" &
      "download/v2.75.0/chezmoi-2.75.0.tar.gz"
    check spec.url == ChezmoiSourceUrl
    check spec.url.contains("/v" & ChezmoiVersion & "/chezmoi-" &
      ChezmoiVersion & ".tar.gz")
    check spec.hashHex == ChezmoiSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # The archive wraps its tree in `chezmoi-2.75.0/`.
    check spec.extractStrip == 1

    let versions = registeredVersions("chezmoiSource")
    check versions.len == 1
    check versions[0].version == ChezmoiVersion
    check versions[0].sourceRevision == "v" & ChezmoiVersion
    check versions[0].sourceUrl == ChezmoiSourceUrl
    check versions[0].sourceRepository == ChezmoiSourceRepository

  test "publishes the single command":
    let artifacts = registeredArtifacts("chezmoiSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "chezmoiSource"
    check artifacts[0].artifactName == "chezmoi"
    check artifacts[0].kind == dakExecutable

  test "go is new enough for go.mod and is the only driver":
    var sawGo = false
    for dep in registeredNativeBuildDeps("chezmoiSource"):
      if dep.startsWith("go"):
        sawGo = true
        # `go 1.26.0` in go.mod and no `toolchain` line: an older Go would
        # refuse the module instead of building it.
        check dep.contains(">=1.26")
      for other in ["cargo", "cmake", "meson", "make", "autoconf", "zig"]:
        check not dep.startsWith(other)
    check sawGo

  test "stamps the release and leaves out the self-upgrade command":
    check ChezmoiCommit.len == 40
    check ChezmoiLdflags == "-s -w -X main.version=2.75.0" &
      " -X main.commit=2db10fbbe519c47a6dededc29389ab90549dc44f" &
      " -X main.date=2026-12-08T23:54:57Z -X main.builtBy=reprobuild"
    check ChezmoiTags == ["noupgrade"]
    resetBuildActionRegistry()
    buildChezmoiSourcePackage()
    let script = goBuildScript()
    check "CGO_ENABLED=0 " in script
    check "-tags \"noupgrade\" " in script
    check ("-ldflags \"" & ChezmoiLdflags & "\" ") in script

suite "chezmoi build output":
  test "a present build output applies a fixture source directory":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "chezmoi"
    if not fileExists(built):
      skip("no build output in this checkout; run `repro build packages/source/chezmoi` first")
    else:
      let version = uncontrolledExecArgvEx([built, "--version"])
      check version.exitCode == 0
      check ("chezmoi version v" & ChezmoiVersion & ", commit " &
        ChezmoiCommit & ", built at " & ChezmoiCommitDate & ", built by " &
        ChezmoiBuiltBy) in version.output

      # `noupgrade` leaves the command out.
      let upgrade = uncontrolledExecArgvEx([built, "upgrade", "--help"])
      check upgrade.exitCode != 0

      let root = createTempDir("chezmoi-home-", "")
      try:
        let home = root / "home"
        let fixture = root / "fixture"
        createDir(home)
        createDir(fixture / "dot_config" / "fixture")
        writeFile(fixture / "dot_fixturerc", "export FIXTURE=1\n")
        writeFile(fixture / "dot_config" / "fixture" / "settings.tmpl",
          "answer = {{ add 40 2 }}\n")
        let env = "HOME=" & quoteShell(home) &
          " XDG_CONFIG_HOME=" & quoteShell(home / ".config") &
          " XDG_DATA_HOME=" & quoteShell(home / ".local" / "share") &
          " XDG_CACHE_HOME=" & quoteShell(home / ".cache") &
          " XDG_STATE_HOME=" & quoteShell(home / ".local" / "state") & " "
        let chezmoi = env & quoteShell(built) & " --no-tty --source " &
          quoteShell(fixture) & " --destination " & quoteShell(home) & " "

        let init = uncontrolledExecCmdEx(chezmoi & "init")
        check init.exitCode == 0
        let managed = uncontrolledExecCmdEx(chezmoi & "managed")
        check managed.exitCode == 0
        check ".fixturerc" in managed.output
        check ".config/fixture/settings" in managed.output

        let applied = uncontrolledExecCmdEx(chezmoi & "apply")
        check applied.exitCode == 0
        check readFile(home / ".fixturerc") == "export FIXTURE=1\n"
        check readFile(home / ".config" / "fixture" / "settings") ==
          "answer = 42\n"

        let verified = uncontrolledExecCmdEx(chezmoi & "verify")
        check verified.exitCode == 0
      finally:
        removeDir(root)
