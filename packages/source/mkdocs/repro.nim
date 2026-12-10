## MkDocs, the static site generator for project documentation, from its
## official PyPI release.
##
## MkDocs is pure Python. The build copies the sdist's `mkdocs` package into
## `share/mkdocs`, minus what upstream's wheel leaves out (the unit tests, the
## `.po` / `.pot` message catalogs and `babel.cfg`; the compiled `.mo`
## catalogs the sdist ships stay), and copies beside it every module MkDocs
## imports, each from its own catalog recipe: click, Jinja2 and MarkupSafe,
## Python-Markdown, PyYAML and pyyaml_env_tag, mergedeep, packaging,
## pathspec, watchdog (for `mkdocs serve`), ghp-import with python-dateutil
## and tzdata (for `mkdocs gh-deploy`), and mkdocs-get-deps with platformdirs
## (for `mkdocs get-deps`).
##
## The copy gets `patches/click-8.3.0-compat.patch`, which nixpkgs applies:
## the change of MkDocs pull request 4065, which declares `mkdocs serve`'s
## `--livereload` and `--no-livereload` as two separate flags so that click
## 8.3's flag handling keeps live reload on by default. With the click 8.5.1
## this catalog builds, the released declaration already parses the same way
## with no flag and with either flag (checked on 2026-12-10); the patch keeps
## the source in step with nixpkgs'. `git apply` runs with repository
## discovery stopped at `share/`, as `cabal_package` runs it, so the checkout
## the recipe sits in is never taken for the tree being patched.
##
## MkDocs finds its two built-in themes and its default `search` plugin
## through entry points, so the build also writes the dist-info directory a
## wheel install has: `METADATA` is the sdist's `PKG-INFO` (the same core
## metadata) and `entry_points.txt` repeats the `[project.scripts]` and
## `[project.entry-points]` tables of the sdist's `pyproject.toml`. Without
## it `mkdocs build` stops at "Unrecognised theme name: 'mkdocs'". Bump those
## tables, the dist-info name and the version together.
##
## `bin/mkdocs` runs the `python3` on PATH (3.11 or newer: watchdog,
## platformdirs and python-dateutil require it) with `share/mkdocs` first on
## `PYTHONPATH`, the way a wheel's `mkdocs` console script runs: the program
## name in usage and `--version` output is `mkdocs`, and the current directory
## is not put on `sys.path` (`-P`). It also sets `PYTHONDONTWRITEBYTECODE`,
## so running it never writes `__pycache__` into the installed tree.
## `mkdocs gh-deploy` additionally runs the host's `git`.
##
## Not included: the `i18n` extra, because Babel is not in the catalog, so
## themes render in English whatever their `locale` (MkDocs' documented
## behaviour without that extra); and `lunr`, which only the search plugin's
## optional `prebuild_index` uses.
##
## The sha256 is the digest PyPI publishes for this sdist; it matched the
## bytes downloaded on 2026-12-10. Built in the cloud sandbox (V2) on
## 2026-12-10: a `repro build` of this recipe with `--tool-provisioning=path`,
## each recipe it copies built the same way and on PATH, then `mkdocs new`
## and `mkdocs build --strict` with both built-in themes, every module loaded
## from `share/mkdocs`.
##
## Prior art: nixpkgs `pkgs/development/python-modules/mkdocs/default.nix`
## at afcc6a9 (1.6.1 with the same thirteen direct dependencies, the patch
## above, and the `i18n` extra left optional). This recipe also copies
## python-dateutil and tzdata, which ghp-import imports, because the tree it
## assembles carries every module itself. nixpkgs fetches the GitHub tag and
## builds a wheel with hatchling, Babel compiling the message catalogs; the
## PyPI sdist already ships the compiled catalogs and the core metadata, so
## this recipe copies its tree, as the catalog's other Python recipes do, and
## needs neither. Spack's
## `repos/spack_repo/builtin/packages/py_mkdocs/package.py` at 6421b5b
## stops at 1.3.1 and has no variants, so no option is mirrored.

import repro_project_dsl

const
  MkdocsVersion = "1.6.1"
  MkdocsSourceUrl = "https://files.pythonhosted.org/packages/bc/c6/bbd4f061bd16b378247f12953ffcb04786a618ce5e904b8c5a01a0309061/mkdocs-1.6.1.tar.gz"
  MkdocsRoot = "$out/share/mkdocs"
  MkdocsDistInfo = MkdocsRoot & "/mkdocs-" & MkdocsVersion & ".dist-info"
  MkdocsClickPatch* = "patches/click-8.3.0-compat.patch"
  MkdocsClickPatchText = staticRead(MkdocsClickPatch)
  MkdocsModulePackages* = [
    # The catalog recipes whose module trees are copied beside `mkdocs`.
    # Each publishes a command that prints its module root.
    "python-click",
    "python-dateutil",
    "python-ghp-import",
    "python-jinja2",
    "python-markdown",
    "python-markupsafe",
    "python-mergedeep",
    "python-mkdocs-get-deps",
    "python-packaging",
    "python-pathspec",
    "python-platformdirs",
    "python-pyyaml",
    "python-pyyaml-env-tag",
    "python-tzdata",
    "python-watchdog",
  ]
  MkdocsEntryPoints* =
    # `entry_points.txt` of the wheel, from the sdist's `pyproject.toml`.
    "[console_scripts]\n" &
    "mkdocs = mkdocs.__main__:cli\n" &
    "\n" &
    "[mkdocs.plugins]\n" &
    "search = mkdocs.contrib.search:SearchPlugin\n" &
    "\n" &
    "[mkdocs.themes]\n" &
    "mkdocs = mkdocs.themes.mkdocs\n" &
    "readthedocs = mkdocs.themes.readthedocs\n"

proc printfFormat(text: string): string =
  ## `text` as a single-quoted printf format that prints it unchanged. Quotes
  ## and dollar signs become octal escapes, so the quoting holds and the
  ## engine's `$out` placeholders can never match inside the text.
  for ch in text:
    case ch
    of '\n': result.add("\\n")
    of '%': result.add("%%")
    of '\\': result.add("\\\\")
    of '\'': result.add("\\047")
    of '$': result.add("\\044")
    else: result.add(ch)

proc copyModulesCommand*(): string =
  ## Copies the module tree of every `MkdocsModulePackages` entry, found by
  ## running the command the package publishes, into `share/mkdocs`.
  result = "for dep in"
  for dep in MkdocsModulePackages:
    result.add(" " & dep)
  result.add("; do root=$($dep) && cp -a \"$root\"/. " & MkdocsRoot &
    "/ || exit 1; done")

package mkdocsSource:
  versions:
    "1.6.1":
      sourceRevision = MkdocsVersion
      sourceUrl = MkdocsSourceUrl
      sourceRepository = "https://github.com/mkdocs/mkdocs"

  fetch:
    url: MkdocsSourceUrl
    sha256: "7b432f01d928c084353ab39c57282f29f92136665bdd6abf7c1ec8d822ef86f2"
    extractStrip: 1

  nativeBuildDeps:
    # The module trees copied into `share/mkdocs` (MkdocsModulePackages).
    "python-click"
    "python-dateutil"
    "python-ghp-import"
    "python-jinja2"
    "python-markdown"
    "python-markupsafe"
    "python-mergedeep"
    "python-mkdocs-get-deps"
    "python-packaging"
    "python-pathspec"
    "python-platformdirs"
    "python-pyyaml"
    "python-pyyaml-env-tag"
    "python-tzdata"
    "python-watchdog"
    # The shell helpers the actions below run; `dirname` is run by the
    # module-root commands above.
    "sh"
    "mkdir"
    "cp"
    "rm"
    "find"
    "chmod"
    "dirname"
    # `git apply` applies the patch to the build's copy of the source.
    "git"

  executable mkdocs:
    build:
      shell "mkdir -p $out/bin " & MkdocsDistInfo
      shell "cp -a $extracted/mkdocs " & MkdocsRoot & "/"
      shell "printf '" & printfFormat(MkdocsClickPatchText) & "' | " &
        "GIT_CEILING_DIRECTORIES=$out/share GIT_CONFIG_NOSYSTEM=1 " &
        "GIT_CONFIG_GLOBAL=/dev/null git -C " & MkdocsRoot &
        " apply -p1 --whitespace=nowarn"
      # What upstream's wheel excludes (`[tool.hatch.build.targets.wheel]`).
      shell "rm -rf " & MkdocsRoot & "/mkdocs/tests"
      shell "find " & MkdocsRoot & "/mkdocs -type f \\( -name '*.po' " &
        "-o -name '*.pot' -o -name babel.cfg \\) -exec rm -f -- {} +"
      shell "cp $extracted/PKG-INFO " & MkdocsDistInfo & "/METADATA"
      shell "printf '" & printfFormat(MkdocsEntryPoints) & "' > " &
        MkdocsDistInfo & "/entry_points.txt"
      shell copyModulesCommand()
      # A wheel's console script, as a shell launcher: the tree beside the
      # script first on the path, `sys.argv[0]` the script, no `sys.path`
      # entry for the working directory, no bytecode written into the tree.
      shell "printf '#!/bin/sh\\nMKDOCS_BIN_DIR=${0%%/*}\\n" &
        "[ \"$MKDOCS_BIN_DIR\" = \"$0\" ] && MKDOCS_BIN_DIR=.\\n" &
        "MKDOCS_ROOT=$(CDPATH= cd -- \"$MKDOCS_BIN_DIR/../share/mkdocs\" " &
        "&& pwd)\\n" &
        "PYTHONDONTWRITEBYTECODE=1 " &
        "PYTHONPATH=\"$MKDOCS_ROOT${PYTHONPATH:+:$PYTHONPATH}\" " &
        "exec python3 -P -c \"import sys; from mkdocs.__main__ import cli; " &
        "sys.argv[0] = sys.argv.pop(1); sys.exit(cli())\" \"$0\" \"$@\"\\n' " &
        "> $out/bin/mkdocs"
      shell "chmod +x $out/bin/mkdocs"

  runtimeDeps:
    "python3 >=3.11"
