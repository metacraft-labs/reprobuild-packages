## Contract tests for the Template Toolkit distribution recipe: the pinned
## release, the declared dependencies, the module-tree steps, and the
## rewrite that makes the pure-Perl stash the default, run against copies of
## the shipped `Template/Config.pm` lines.

import std/[os, strutils, unittest]

when defined(reproProviderMode) and defined(linux):
  import repro_core/ambient_execution

import repro_project_dsl

import ../perl_module_tree
import ./repro

# The `$STASH` assignment of the 3.106 `lib/Template/Config.pm` and the lines
# around it, verbatim.
const ShippedConfig = """
our $SERVICE   = 'Template::Service';
our $STASH;
$STASH     = 'Template::Stash::XS';
our $CONSTANTS = 'Template::Namespace::Constants';
"""

when defined(reproProviderMode) and defined(linux):
  var fixtureNumber = 0

  proc rewriteStash(config: string; present = true): tuple[code: int,
      diagnostic: string, config: string] =
    ## Runs the rewrite the way the build does, against a `Config.pm` in an
    ## output prefix whose path has a space in it.
    inc fixtureNumber
    let root = getTempDir() / ("repro-perl-tt-stash-" &
      $getCurrentProcessId() & "-" & $fixtureNumber)
    doAssert not dirExists(root)
    let outDir = root / "output prefix"
    let configPath = outDir / PerlModuleLibDir / "Template" / "Config.pm"
    createDir(configPath.parentDir)
    defer: removeDir(root)
    if present:
      writeFile(configPath, config)
    let shellPath = uncontrolledFindExe("sh")
    doAssert shellPath.len > 0
    let command = dslPortSubstituteShellPlaceholders(
      pureStashDefaultCommand(), "", root / "extracted", outDir)
    let execution = uncontrolledExecCmdEx(quoteShellCommand(
      @[shellPath, "-ec", command]), workingDir = root)
    result.code = execution.exitCode
    result.diagnostic = execution.output
    if fileExists(configPath):
      result.config = readFile(configPath)

suite "perlTemplateToolkitSource source recipe":
  test "pins the 3.106 release from CPAN":
    let spec = registeredFetchSpec("perlTemplateToolkitSource")
    check spec.url == PerlTemplateToolkitSourceUrl
    check spec.url.endsWith("/Template-Toolkit-" &
      PerlTemplateToolkitVersion & ".tar.gz")
    check spec.hashHex == PerlTemplateToolkitSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("perlTemplateToolkitSource")
    check versions.len == 1
    check versions[0].version == PerlTemplateToolkitVersion
    check versions[0].sourceRevision == "v" & PerlTemplateToolkitVersion
    check versions[0].sourceUrl == PerlTemplateToolkitSourceUrl
    check versions[0].sourceRepository == PerlTemplateToolkitSourceRepository

  test "declares the copy and rewrite tools, and AppConfig":
    check registeredAuthoredNativeBuildDeps("perlTemplateToolkitSource") ==
      @PerlTemplateToolkitNativeBuildDeps
    for tool in PerlModuleTreeTools:
      check tool in PerlTemplateToolkitNativeBuildDeps
    check registeredBuildDeps("perlTemplateToolkitSource").len == 0
    check registeredRuntimeDeps("perlTemplateToolkitSource") ==
      @["perl-appconfig"]

  test "publishes the module tree, then makes the pure-Perl stash the default":
    let artifacts = registeredArtifacts("perlTemplateToolkitSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "perl-template-toolkit"
    check artifacts[0].kind == dakExecutable

    resetDslPortShellStateForPackage("perlTemplateToolkitSource")
    buildPerlTemplateToolkitSourcePackage()
    var commands: seq[string] = @[]
    for action in registeredShellActions("perlTemplateToolkitSource"):
      commands.add(action.command)
    check commands == perlModuleTreeCommands("perl-template-toolkit",
      PerlTemplateToolkitEntryModules) & @[pureStashDefaultCommand()]

  test "the new default is the line Makefile.PL writes for TT_XS_DEFAULT=n":
    check TemplateConfigXsStashLine in ShippedConfig
    check TemplateConfigPerlStashLine == TemplateConfigXsStashLine.replace(
      "'Template::Stash::XS'", "'Template::Stash'")
    check "Template/Stash.pm" in PerlTemplateToolkitEntryModules

  when defined(reproProviderMode) and defined(linux):
    test "rewrites the shipped default and nothing else":
      let rewritten = rewriteStash(ShippedConfig)
      check rewritten.code == 0
      check rewritten.config == ShippedConfig.replace(
        TemplateConfigXsStashLine, TemplateConfigPerlStashLine)

    test "refuses a Config.pm that does not name the XS stash":
      let already = ShippedConfig.replace(TemplateConfigXsStashLine,
        TemplateConfigPerlStashLine)
      let rewritten = rewriteStash(already)
      check rewritten.code != 0
      check "does not name the XS stash" in rewritten.diagnostic
      check rewritten.config == already

    test "refuses a Config.pm that names it twice":
      let twice = ShippedConfig & TemplateConfigXsStashLine & "\n"
      let rewritten = rewriteStash(twice)
      check rewritten.code != 0
      check "does not name the XS stash" in rewritten.diagnostic
      check rewritten.config == twice

    test "refuses a tree without Config.pm":
      let rewritten = rewriteStash("", present = false)
      check rewritten.code != 0
      check "does not name the XS stash" in rewritten.diagnostic
