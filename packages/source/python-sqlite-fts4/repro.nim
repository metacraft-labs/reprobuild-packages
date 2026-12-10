## sqlite-fts4, Python functions for ranking SQLite FTS4 full-text search
## results, from the official PyPI sdist.
##
## sqlite-utils registers its `rank_bm25` function on every connection, for
## `sqlite-utils search` on FTS4 tables. The package is pure Python and needs
## nothing outside the standard library. Like the catalog's other pure-Python
## modules, the sdist's `sqlite_fts4` package is copied as-is, without
## running `setup.py`, and the module root is published through a
## `python-sqlite-fts4` command. The sdist's `PKG-INFO` is installed as the
## distribution's `METADATA`, so `importlib.metadata` sees the package the
## way a wheel install shows it.
##
## The SHA-256 is the digest PyPI publishes for the sdist; it matches the
## bytes downloaded on 2026-12-10. Built in the cloud sandbox (V2).

import repro_project_dsl

const
  SqliteFts4Version* = "1.0.3"
  SqliteFts4SourceUrl* =
    "https://files.pythonhosted.org/packages/c2/6d/9dad6c3b433ab8912ace969c66abd595f8e0a2ccccdb73602b1291dbda29/sqlite-fts4-1.0.3.tar.gz"
  SqliteFts4SourceHash* =
    "78b05eeaf6680e9dbed8986bde011e9c086a06cb0c931b3cf7da94c214e8930c"
  SqliteFts4SourceRepository* = "https://github.com/simonw/sqlite-fts4"
  SqliteFts4DistInfo* = "sqlite_fts4-" & SqliteFts4Version & ".dist-info"

package pythonSqliteFts4Source:
  versions:
    "1.0.3":
      sourceRevision = SqliteFts4Version
      sourceUrl = SqliteFts4SourceUrl
      sourceRepository = SqliteFts4SourceRepository

  fetch:
    url: SqliteFts4SourceUrl
    sha256: SqliteFts4SourceHash
    extractStrip: 1

  nativeBuildDeps:
    discard

  executable `python-sqlite-fts4`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules/" & SqliteFts4DistInfo
      shell "cp -a $extracted/sqlite_fts4 $out/share/python-modules/"
      shell "cp $extracted/PKG-INFO $out/share/python-modules/" & SqliteFts4DistInfo & "/METADATA"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-sqlite-fts4"
      shell "chmod +x $out/bin/python-sqlite-fts4"

  runtimeDeps:
    discard
