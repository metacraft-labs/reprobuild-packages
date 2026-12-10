## HTTPie from the official PyPI sdist: `http`, `https` and `httpie`,
## installed with every Python module they import into one prefix, without
## pip.
##
## Source: the PyPI sdist of httpie 3.2.4, the newest release. Its SHA-256 is
## the digest PyPI publishes for the file, and it matches the bytes downloaded
## from it.
## Verification: built in the cloud sandbox (V2), 2026-12-10, with `repro
## build --tool-provisioning=path` (reprobuild 053c9e1a) on x86_64 Linux and
## Python 3.13.12: 130 s on 4 vCPU, most of it compiling the recipe; under a
## terminal, `http --offline POST example.org a=1` prints the request with its
## JSON body `{"a": "1"}`, `http --version` answers 3.2.4, `https` and `httpie
## cli plugins list` run, and the prefix holds no bytecode.
##
## ## The build
##
## HTTPie is pure Python, and its wheel holds nothing but files of the sdist:
## the `httpie` package (upstream's `setup.cfg` packages `httpie` and every
## subpackage, which is the sdist's whole `httpie` directory, Python sources
## only) and, as its `[options.data_files]`, the prebuilt man pages in
## `extras/man`. The recipe copies the same files into the prefix: the
## package into the module root `share/python-modules`, the man pages into
## `share/man/man1`. It does not run setuptools. The catalog's
## `python-setuptools` installs setuptools without its `setuptools.egg-info`,
## whose entry points register setuptools' commands and `setup()` keywords,
## so neither the wheel build (`invalid command 'egg_info'`) nor `setup.py
## build_py` (which then cannot read `setup.cfg`'s `[options.entry_points]`)
## runs with it.
##
## Then the module root of every package HTTPie imports is copied in beside
## it, so the prefix is complete on its own:
##
## * `python-defusedxml`, `python-requests-toolbelt`, `python-multidict` (its
##   pure-Python build) and `python-pysocks`, each built from its sdist;
## * `python-requests` and what it imports (`python-urllib3`, `python-idna`,
##   `python-certifi`, `python-charset-normalizer`), `python-pygments`, and
##   `python-rich` with what it imports (`python-markdown-it-py`,
##   `python-mdurl`): upstream's pure-Python wheels, unpacked. The catalog
##   has no from-source recipes for these yet.
##
## A last step imports, from the finished prefix and without writing
## bytecode, HTTPie's start-up modules, its manager, the modules its upload,
## XML and `rich` output paths import, and the SOCKS module, so a missing
## module fails the build rather than a later run.
##
## Each command is a POSIX `sh` launcher, the console script upstream's
## `setup.cfg` declares: it puts the prefix's module root first on
## `PYTHONPATH` and runs the entry point under the `python3` on `PATH` without
## user site-packages, passing its own path as the program name (`https`
## selects the `https://` default from it). The bundled multidict 7.x needs
## Python 3.11 or newer, hence the runtime requirement.
##
## ## What is left out
##
## Upstream's `install_requires` also names `pip` and `setuptools`. Neither is
## imported by HTTPie's package: pip is run, as `python3 -m pip` or `pip`,
## only by `httpie cli plugins install`/`upgrade`/`uninstall`, which need a
## pip from the environment; and no module of httpie 3.2.4 imports setuptools
## or `pkg_resources`. So neither is bundled. The module root has no
## `.dist-info` for HTTPie, like the catalog's other Python modules: HTTPie
## reads its version from `httpie.__version__` and looks up only plugins'
## entry points. Shell completions are not installed: they are not in the
## sdist.
##
## ## Prior art and options
##
## Nixpkgs `python3Packages.httpie` (3.2.4 from the GitHub tag; top-level
## `httpie` is `toPythonApplication`) builds with setuptools, depends on
## charset-normalizer, defusedxml, multidict, pygments, requests,
## requests-toolbelt, setuptools and rich plus `requests`' `socks` extra
## (pysocks), keeps pip for its tests only, and additionally renders `http.1`
## from `docs/README.md` with pandoc and installs Bash and Fish completions
## from the GitHub tree. Spack `httpie` (3.2.4, the same sdist digest)
## depends on the same set, `py-requests+socks` included, with setuptools as
## a run dependency and no pip. This recipe has the same dependency set, SOCKS
## support included, except setuptools (see above). Neither exposes an option
## (no Spack variant, no Nixpkgs flag), so there is none to mirror.

import std/[os, strutils]

import repro_project_dsl

const
  HttpieVersion* = "3.2.4"
  HttpieSourceUrl* =
    "https://files.pythonhosted.org/packages/3e/bb/aefb0abbdbadeb9e8e7f04fb0f1942bc084f4215bf8dc729236153d09e1e/httpie-3.2.4.tar.gz"
  HttpieSourceSha256* =
    "302ad436c3dc14fd0d1b19d4572ef8d62b146bcd94b505f3c2521f701e2e7a2a"
  ## The import check writes no bytecode into the prefix and ignores user
  ## site-packages.
  HttpieBuildEnv* = "PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1"
  HttpieBundledModules* = [
    # The catalog packages whose module roots the prefix bundles, each one
    # a `nativeBuildDeps` entry below whose command prints its module root.
    "python-defusedxml",
    "python-requests-toolbelt",
    "python-multidict",
    "python-pysocks",
    "python-requests",
    "python-urllib3",
    "python-idna",
    "python-certifi",
    "python-charset-normalizer",
    "python-pygments",
    "python-rich",
    "python-markdown-it-py",
    "python-mdurl",
  ]
  HttpieConsoleScripts* = [
    # upstream's `[options.entry_points] console_scripts`.
    ("http", "httpie.__main__"),
    ("https", "httpie.__main__"),
    ("httpie", "httpie.manager.__main__"),
  ]
  HttpieManPages* = ["http.1", "https.1", "httpie.1"]
  HttpieImportCheck* = [
    # Start-up, the manager, and the modules the upload (requests-toolbelt),
    # XML (defusedxml), `rich` output and SOCKS proxy paths import lazily.
    "httpie.__main__",
    "httpie.core",
    "httpie.manager.__main__",
    "httpie.output.formatters.colors",
    "httpie.output.ui.rich_help",
    "httpie.output.ui.rich_progress",
    "requests_toolbelt.multipart.encoder",
    "defusedxml.minidom",
    "socks",
  ]

func httpieLauncher*(module: string): string =
  ## The `sh` launcher of one console script: `module.main()` under the
  ## `python3` on PATH, with the prefix's module root first on PYTHONPATH and
  ## no user site-packages. The launcher's own path becomes `sys.argv[0]`,
  ## as in the scripts pip writes.
  "#!/bin/sh\n" &
    "PREFIX=$(CDPATH= cd -- \"$(dirname -- \"$0\")/..\" && pwd)\n" &
    "PYTHONPATH=\"$PREFIX/share/python-modules${PYTHONPATH:+:$PYTHONPATH}\"\n" &
    "export PYTHONPATH\n" &
    "exec python3 -s -c 'import sys; del sys.argv[0]; from " & module &
    " import main; sys.exit(main())' \"$0\" \"$@\"\n"

package httpieSource:
  versions:
    "3.2.4":
      sourceRevision = HttpieVersion
      sourceUrl = HttpieSourceUrl
      sourceRepository = "https://github.com/httpie/cli"

  fetch:
    url: HttpieSourceUrl
    sha256: HttpieSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    ## Runs the import check over the finished prefix.
    "python3 >=3.11"
    ## The bundled modules (`HttpieBundledModules`).
    "python-defusedxml"
    "python-requests-toolbelt"
    "python-multidict"
    "python-pysocks"
    "python-requests"
    "python-urllib3"
    "python-idna"
    "python-certifi"
    "python-charset-normalizer"
    "python-pygments"
    "python-rich"
    "python-markdown-it-py"
    "python-mdurl"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  executable http:
    build:
      shell "rm -rf $out/share/python-modules $out/share/man/man1 && " &
        "mkdir -p $out/bin $out/share/python-modules $out/share/man/man1"
      # `packages = find:` with `include = httpie, httpie.*`: the whole
      # `httpie` directory of the sdist.
      shell "cp -a $extracted/httpie $out/share/python-modules/"
      # `[options.data_files]`: `share/man/man1` gets upstream's man pages.
      shell "cd $extracted/extras/man && cp " & HttpieManPages.join(" ") &
        " $out/share/man/man1/"
      shell "for dep in " & HttpieBundledModules.join(" ") & "; do " &
        "root=$(\"$dep\") && test -d \"$root\" && " &
        "cp -a \"$root\"/. $out/share/python-modules/ || exit 1; done; " &
        "chmod -R u+w $out/share/python-modules $out/share/man/man1"
      shell "test -f $out/share/python-modules/httpie/__main__.py && " &
        "test -f $out/share/python-modules/httpie/manager/__main__.py && " &
        "test -f $out/share/python-modules/multidict/_multidict_py.py && " &
        "test -f $out/share/python-modules/socks.py && " &
        "test -f $out/share/python-modules/requests_toolbelt/__init__.py && " &
        "test -f $out/share/python-modules/defusedxml/minidom.py && " &
        "test -f $out/share/python-modules/rich/console.py && " &
        "test -f $out/share/man/man1/http.1"
      shell "cd $out && " & HttpieBuildEnv & " PYTHONPATH=$out/share/python-modules " &
        "python3 -s -c 'import " & HttpieImportCheck.join(", ") & "'"
      for (command, module) in HttpieConsoleScripts:
        shell "printf '%s' " & quoteShell(httpieLauncher(module)) & " > $out/bin/" & command &
          " && chmod +x $out/bin/" & command

  executable https:
    ## Written by `http`'s build: the same entry point, whose program name
    ## selects `https://` as the default scheme.
    discard

  executable httpie:
    ## Written by `http`'s build: `httpie.manager`, the self-management CLI.
    discard

  runtimeDeps:
    ## The launchers run the `python3` on PATH; the bundled multidict 7.x
    ## requires 3.11 or newer. Every other module is inside the prefix.
    "python3 >=3.11"
