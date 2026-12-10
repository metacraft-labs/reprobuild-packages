## The `mkdocs` recipe: MkDocs' PyPI sdist assembled with the module trees of
## its catalog dependencies, the dist-info its themes and plugins are found
## through, and a launcher that behaves like a wheel's console script.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

const
  ExpectedUrl =
    "https://files.pythonhosted.org/packages/bc/c6/bbd4f061bd16b378247f12953ffcb04786a618ce5e904b8c5a01a0309061/mkdocs-1.6.1.tar.gz"
  ExpectedHash =
    "7b432f01d928c084353ab39c57282f29f92136665bdd6abf7c1ec8d822ef86f2"
  ShellHelpers = ["sh", "mkdir", "cp", "rm", "find", "chmod", "dirname", "git"]
  DistInfo = "$out/share/mkdocs/mkdocs-1.6.1.dist-info"
  ClickPatch = staticRead("patches/click-8.3.0-compat.patch")

proc printedBy(command: string): string =
  ## What the `printf '<format>'` in `command` prints: the inverse of the
  ## escaping the recipe applies to the text it writes.
  let start = command.find("printf '")
  doAssert start >= 0, command
  let first = start + "printf '".len
  let stop = command.find('\'', first)
  doAssert stop > first, command
  let format = command[first ..< stop]
  var i = 0
  while i < format.len:
    if format[i] == '\\' and i + 1 < format.len and
        format[i + 1] in {'n', '\\'}:
      result.add(if format[i + 1] == 'n': '\n' else: '\\')
      i += 2
    elif format[i] == '\\' and i + 3 < format.len and format[i + 1] == '0' and
        format[i + 2] in {'0' .. '7'} and format[i + 3] in {'0' .. '7'}:
      result.add(char((ord(format[i + 2]) - ord('0')) * 8 +
        ord(format[i + 3]) - ord('0')))
      i += 4
    elif format[i] == '%' and i + 1 < format.len and format[i + 1] == '%':
      result.add('%')
      i += 2
    else:
      doAssert format[i] notin {'\\', '%'},
        "unescaped printf directive in " & command
      result.add(format[i])
      inc i

suite "mkdocs source recipe":
  test "pins the PyPI sdist by the digest PyPI publishes":
    let spec = registeredFetchSpec("mkdocsSource")
    check spec.url == ExpectedUrl
    check spec.hashHex == ExpectedHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("mkdocsSource")
    check versions.len == 1
    check versions[0].version == "1.6.1"
    check versions[0].sourceRevision == "1.6.1"
    check versions[0].sourceUrl == ExpectedUrl
    check versions[0].sourceRepository == "https://github.com/mkdocs/mkdocs"

  test "publishes the mkdocs command":
    let artifacts = registeredArtifacts("mkdocsSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "mkdocs"
    check artifacts[0].kind == dakExecutable

  test "declares every module tree it copies and only the helpers it runs":
    let authored = registeredAuthoredNativeBuildDeps("mkdocsSource")
    for dep in MkdocsModulePackages:
      check dep in authored
    for dep in authored:
      check dep in MkdocsModulePackages or dep in ShellHelpers
    let nativeDeps = registeredNativeBuildDeps("mkdocsSource")
    for tool in ShellHelpers:
      check tool in nativeDeps
    for dep in nativeDeps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      check not dep.startsWith("python3")

  test "runs on the catalog's Python 3.11 or newer":
    check registeredRuntimeDeps("mkdocsSource") == @["python3 >=3.11"]

  test "installs the package as upstream's wheel does":
    let rows = registeredShellActions("mkdocsSource")
    check rows.len == 10
    for index, row in rows:
      check row.packageName == "mkdocsSource"
      check row.artifactName == "mkdocs"
    check rows[0].command == "mkdir -p $out/bin " & DistInfo
    check rows[1].command == "cp -a $extracted/mkdocs $out/share/mkdocs/"
    check rows[3].command == "rm -rf $out/share/mkdocs/mkdocs/tests"
    check rows[4].command == "find $out/share/mkdocs/mkdocs -type f " &
      "\\( -name '*.po' -o -name '*.pot' -o -name babel.cfg \\) " &
      "-exec rm -f -- {} +"
    check rows[5].command == "cp $extracted/PKG-INFO " & DistInfo & "/METADATA"

  test "applies nixpkgs' click patch to the copy, outside any checkout":
    let rows = registeredShellActions("mkdocsSource")
    check MkdocsClickPatch == "patches/click-8.3.0-compat.patch"
    check printedBy(rows[2].command) == ClickPatch
    check rows[2].command.endsWith("' | " &
      "GIT_CEILING_DIRECTORIES=$out/share GIT_CONFIG_NOSYSTEM=1 " &
      "GIT_CONFIG_GLOBAL=/dev/null git -C $out/share/mkdocs " &
      "apply -p1 --whitespace=nowarn")
    # The patch's own quotes are escaped, so only the format's two remain.
    check rows[2].command.count('\'') == 2
    let patchLines = ClickPatch.splitLines()
    check "--- a/mkdocs/__main__.py" in patchLines
    check "+@click.option('--no-livereload', is_flag=True, " &
      "help=no_reload_help)" in patchLines
    check "+    kwargs['livereload'] = kwargs['livereload'] or " &
      "not kwargs['no_livereload']" in patchLines

  test "writes the entry points its themes and search plugin are found by":
    let rows = registeredShellActions("mkdocsSource")
    check rows[6].command.endsWith("> " & DistInfo & "/entry_points.txt")
    check printedBy(rows[6].command) == MkdocsEntryPoints
    for line in ["mkdocs = mkdocs.__main__:cli",
                 "search = mkdocs.contrib.search:SearchPlugin",
                 "mkdocs = mkdocs.themes.mkdocs",
                 "readthedocs = mkdocs.themes.readthedocs"]:
      check line in MkdocsEntryPoints.splitLines()

  test "copies the module tree of every dependency":
    let rows = registeredShellActions("mkdocsSource")
    check rows[7].command == copyModulesCommand()
    check rows[7].command.startsWith("for dep in python-click ")
    for dep in MkdocsModulePackages:
      check (" " & dep & " ") in rows[7].command or
        (" " & dep & ";") in rows[7].command
    check rows[7].command.endsWith("; do root=$($dep) && " &
      "cp -a \"$root\"/. $out/share/mkdocs/ || exit 1; done")

  test "writes a launcher that behaves like the wheel's console script":
    let rows = registeredShellActions("mkdocsSource")
    check rows[8].command.endsWith("> $out/bin/mkdocs")
    # `${0%/*}` rather than `dirname`, as meson's launcher: no coreutils
    # are needed at run time.
    check "dirname" notin rows[8].command
    check printedBy(rows[8].command) == "#!/bin/sh\n" &
      "MKDOCS_BIN_DIR=${0%/*}\n" &
      "[ \"$MKDOCS_BIN_DIR\" = \"$0\" ] && MKDOCS_BIN_DIR=.\n" &
      "MKDOCS_ROOT=$(CDPATH= cd -- \"$MKDOCS_BIN_DIR/../share/mkdocs\" " &
      "&& pwd)\n" &
      "PYTHONDONTWRITEBYTECODE=1 " &
      "PYTHONPATH=\"$MKDOCS_ROOT${PYTHONPATH:+:$PYTHONPATH}\" " &
      "exec python3 -P -c \"import sys; from mkdocs.__main__ import cli; " &
      "sys.argv[0] = sys.argv.pop(1); sys.exit(cli())\" \"$0\" \"$@\"\n"
    check rows[9].command == "chmod +x $out/bin/mkdocs"
