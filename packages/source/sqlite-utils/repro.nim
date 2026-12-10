## sqlite-utils, the command-line tool and Python library for building and
## querying SQLite databases, from the official PyPI sdist.
##
## `sqlite-utils insert` loads CSV, TSV and JSON into tables, detecting the
## column types, and `sqlite-utils query` runs SQL and prints the rows as
## JSON, CSV or a table. It works through the standard library's `sqlite3`
## module, which the catalog's `python3` builds against the catalog's SQLite.
##
## The build assembles one self-contained module tree, `share/sqlite-utils`:
## the sdist's `sqlite_utils` package, and the module roots of its pure-Python
## dependencies copied from their catalog recipes -- Click,
## click-default-group, tabulate, sqlite-fts4, pluggy, python-dateutil and
## six. That is the dependency set Nixpkgs builds sqlite-utils with, less
## pip (see below). Nothing is compiled: like the catalog's other
## pure-Python modules, the trees are copied as they are in the sdists. An
## import of `sqlite_utils.cli` against the assembled tree, without writing
## bytecode, fails the build when a dependency is missing, as Nixpkgs'
## `pythonImportsCheck` does.
##
## `--version` comes from Click's `version_option`, which asks
## `importlib.metadata` for the installed distribution's version, so the
## sdist's `PKG-INFO` is installed as `sqlite_utils-<version>.dist-info/
## METADATA`, with the console-script entry point beside it, as a wheel
## install lays them out.
##
## `bin/sqlite-utils` runs the `python3` on PATH in isolated mode (`-I`), so
## neither `PYTHONPATH` nor a user site-packages can shadow a module of the
## tree, and puts the tree first on `sys.path`. It finds the tree from its
## own resolved path, so a profile can link the launcher from anywhere.
##
## Upstream also requires pip, for `sqlite-utils install` and `uninstall`,
## which pip-install plugins into the interpreter's environment. This tree is
## a read-only package output, so those two commands cannot work here and pip
## is left out; every other command works without it.
##
## The SHA-256 is the digest PyPI publishes for the sdist; it matches the
## bytes downloaded on 2026-12-10. Built in the cloud sandbox (V2).

import std/[os, strutils]

import repro_project_dsl

const
  SqliteUtilsVersion* = "4.2.2"
  SqliteUtilsSourceUrl* =
    "https://files.pythonhosted.org/packages/ca/02/e627be6718f4fe6afc16c803d76efd2cddee47d8a929ca6ba244d8f98427/sqlite_utils-4.2.2.tar.gz"
  SqliteUtilsSourceHash* =
    "5c54dc4d77260b44e8d0ccf4461c321c40ca1451dd6b6a63398ed058722aff13"
  SqliteUtilsSourceRepository* = "https://github.com/simonw/sqlite-utils"
  SqliteUtilsTree* = "share/sqlite-utils"
  SqliteUtilsDistInfo* = "sqlite_utils-" & SqliteUtilsVersion & ".dist-info"
  SqliteUtilsModuleDeps* = [
    "python-click",
    "python-click-default-group",
    "python-tabulate",
    "python-sqlite-fts4",
    "python-pluggy",
    "python-dateutil",
    "python-six",
  ]
    ## The catalog commands that print each dependency's module root. The
    ## launcher's tree is the union of these roots.
  SqliteUtilsNativeBuildDeps* = [
    "python-click",
    "python-click-default-group",
    "python-tabulate",
    "python-sqlite-fts4",
    "python-pluggy",
    "python-dateutil",
    "python-six",
    "python3 >=3.10",
    "sh",
    "mkdir",
    "cp",
    "chmod",
  ]
  SqliteUtilsRuntimeDeps* = [
    "python3 >=3.10",
  ]
  SqliteUtilsLauncher* = [
    "#!/bin/sh",
    "exec python3 -I -c 'import os, sys; sys.argv.pop(0); " &
      "sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(" &
      "os.path.realpath(sys.argv[0]))), \"share\", \"sqlite-utils\")); " &
      "from sqlite_utils.cli import cli; sys.exit(cli())' \"$0\" \"$@\"",
  ]
    ## `python3 -c CODE "$0" ARGS...` puts `-c` in `sys.argv[0]`; popping it
    ## leaves the launcher's own path there, which locates the tree and gives
    ## Click the program name `sqlite-utils`.

proc sqliteUtilsLauncherCommand*(): string =
  ## The shell step that writes `bin/sqlite-utils`.
  var quoted: seq[string] = @[]
  for line in SqliteUtilsLauncher:
    quoted.add(quoteShellPosix(line))
  "printf '%s\\n' " & quoted.join(" ") & " > $out/bin/sqlite-utils"

package sqliteUtilsSource:
  versions:
    "4.2.2":
      sourceRevision = SqliteUtilsVersion
      sourceUrl = SqliteUtilsSourceUrl
      sourceRepository = SqliteUtilsSourceRepository

  fetch:
    url: SqliteUtilsSourceUrl
    sha256: SqliteUtilsSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Each prints the module root of one dependency; the roots are copied
    ## into the tree. sqlite-utils 4.2.2 needs Click 8.3.1 or newer and
    ## click-default-group 1.2.3 or newer; the catalog's recipes pin 8.5.1
    ## and 1.2.4. A module-root command reports no version to hold a range
    ## against, so these names stay bare, like the module-root dependencies
    ## of the catalog's other Python recipes.
    "python-click"
    "python-click-default-group"
    "python-tabulate"
    "python-sqlite-fts4"
    "python-pluggy"
    "python-dateutil"
    "python-six"
    ## Imports the CLI from the assembled tree to check that it is complete.
    "python3 >=3.10"
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable `sqlite-utils`:
    build:
      shell "mkdir -p $out/bin $out/" & SqliteUtilsTree & "/" & SqliteUtilsDistInfo
      shell "cp -a $extracted/sqlite_utils $out/" & SqliteUtilsTree & "/"
      shell "cp $extracted/PKG-INFO $out/" & SqliteUtilsTree & "/" &
        SqliteUtilsDistInfo & "/METADATA"
      shell "cp $extracted/sqlite_utils.egg-info/entry_points.txt $out/" &
        SqliteUtilsTree & "/" & SqliteUtilsDistInfo & "/"
      shell "for dep in " & SqliteUtilsModuleDeps.join(" ") & "; do " &
        "root=$($dep) && cp -a \"$root\"/. $out/" & SqliteUtilsTree & "/ || exit 1; done"
      shell "python3 -I -B -c 'import sys; sys.path.insert(0, sys.argv[1]); " &
        "import sqlite_utils.cli' $out/" & SqliteUtilsTree
      shell sqliteUtilsLauncherCommand()
      shell "chmod +x $out/bin/sqlite-utils"

  runtimeDeps:
    ## The launcher runs `python3`; its `sqlite3` module is the SQLite
    ## binding. Click and pluggy need 3.10 or newer.
    "python3 >=3.10"
