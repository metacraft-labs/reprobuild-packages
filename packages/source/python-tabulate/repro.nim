## tabulate, the Python library that prints tabular data as plain-text,
## Markdown, HTML and other tables, from the official PyPI sdist.
##
## sqlite-utils prints `--table` and `--fmt` output with it. The package is
## pure Python and needs nothing outside the standard library. Its optional
## `widechars` extra adds `wcwidth`, for aligning wide (CJK) characters;
## this catalog has no `wcwidth`, so tabulate measures widths with `len`, as
## it does whenever `wcwidth` cannot be imported. Like the catalog's other
## pure-Python modules, the sdist's `tabulate` package is copied as-is,
## without running the setuptools-scm build, and the module root is
## published through a `python-tabulate` command.
##
## `tabulate.__version__` asks `importlib.metadata` for the installed
## distribution's version, so the sdist's `PKG-INFO` is installed as the
## distribution's `METADATA` in a `.dist-info` directory, which is what a
## wheel install provides.
##
## The sdist records its entries as world-writable (0666 files, 0777
## directories), and an extraction by root keeps those modes, so the copied
## tree is made writable by its owner only.
##
## The SHA-256 is the digest PyPI publishes for the sdist; it matches the
## bytes downloaded on 2026-12-10. Built in the cloud sandbox (V2).

import repro_project_dsl

const
  TabulateVersion* = "0.10.0"
  TabulateSourceUrl* =
    "https://files.pythonhosted.org/packages/46/58/8c37dea7bbf769b20d58e7ace7e5edfe65b849442b00ffcdd56be88697c6/tabulate-0.10.0.tar.gz"
  TabulateSourceHash* =
    "e2cfde8f79420f6deeffdeda9aaec3b6bc5abce947655d17ac662b126e48a60d"
  TabulateSourceRepository* = "https://github.com/astanin/python-tabulate"
  TabulateDistInfo* = "tabulate-" & TabulateVersion & ".dist-info"

package pythonTabulateSource:
  versions:
    "0.10.0":
      sourceRevision = "v" & TabulateVersion
      sourceUrl = TabulateSourceUrl
      sourceRepository = TabulateSourceRepository

  fetch:
    url: TabulateSourceUrl
    sha256: TabulateSourceHash
    extractStrip: 1

  nativeBuildDeps:
    discard

  executable `python-tabulate`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules/" & TabulateDistInfo
      shell "cp -a $extracted/tabulate $out/share/python-modules/"
      shell "cp $extracted/PKG-INFO $out/share/python-modules/" & TabulateDistInfo & "/METADATA"
      shell "chmod -R go-w $out/share/python-modules"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-tabulate"
      shell "chmod +x $out/bin/python-tabulate"

  runtimeDeps:
    discard
