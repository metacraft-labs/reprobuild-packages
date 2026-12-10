## xkcdpass, a generator of memorable multi-word passphrases, from its PyPI
## source distribution.
##
## The fetch pins the 1.30.0 sdist. Its SHA-256 is the digest PyPI publishes
## for the file, and the same digest was computed over the bytes downloaded
## on 2026-12-10. The sdist matches the upstream tag `xkcdpass-1.30.0`.
## License: BSD-3-Clause; the bundled word lists keep the notices shipped
## beside them in the sdist.
##
## The project is pure Python with no runtime dependencies. Upstream builds
## it with setuptools from `pyproject.toml`, so the recipe runs setuptools'
## `build` step on a scratch copy of the source with the catalog's
## setuptools and packaging module roots on PYTHONPATH (setuptools reads the
## SPDX `license` field through packaging). That copies the `xkcdpass`
## package and its 18 word lists into the module root. The `xkcdpass`
## command is a small sh launcher, the equivalent of the console script a
## wheel install writes: it puts the module root on PYTHONPATH and calls
## `xkcdpass.xkcd_password:main`. Upstream's man page is installed too, and
## the build ends by generating one passphrase through the launcher to show
## that the package and its default word list load.
##
## Nixpkgs builds `python3Packages.xkcdpass` the same way (pyproject build
## with setuptools, man page installed) and has no build options. It also
## byte-compiles the modules and copies the README; this recipe ships
## neither, like the catalog's other pure-Python module recipes. Spack has
## no xkcdpass package.
##
## `xkcdpass` has no `--version` option; `xkcdpass --help` or
## `xkcdpass -n 4` smoke-test it.
##
## Not built.

import repro_project_dsl

const
  XkcdpassVersion* = "1.30.0"
  XkcdpassSourceUrl* =
    "https://files.pythonhosted.org/packages/18/98/" &
      "bdd7df66d995eab38887a8eb0afb023750b0c590eb7d8545a7b722f683ef/" &
      "xkcdpass-" & XkcdpassVersion & ".tar.gz"
  XkcdpassSourceSha256* =
    "8a3a6b60255da40d0e5c812458280278c82d2c1cb90e48afbd6777dbbf8795c3"
  XkcdpassSourceRepository* = "https://github.com/redacted/XKCD-password-generator"
  XkcdpassModuleRoot* = "share/python-modules"
  XkcdpassNativeBuildDeps* = [
    "python3 >=3.9",
    "python-setuptools",
    "python-packaging",
    "sh",
    "mkdir",
    "cp",
    "rm",
    "chmod",
  ]
  XkcdpassRuntimeDeps* = [
    "python3 >=3.6",
  ]

package xkcdpassSource:
  versions:
    "1.30.0":
      sourceRevision = XkcdpassVersion
      sourceUrl = XkcdpassSourceUrl
      sourceRepository = XkcdpassSourceRepository

  fetch:
    url: XkcdpassSourceUrl
    sha256: XkcdpassSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    ## Runs setuptools; setuptools 80 needs Python 3.9 or newer.
    "python3 >=3.9"
    ## The build backend upstream's `pyproject.toml` names, and the library
    ## it validates the SPDX license expression with. Both are pure Python
    ## module roots put on PYTHONPATH for the one build step.
    "python-setuptools"
    "python-packaging"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  buildDeps:
    discard

  executable xkcdpass:
    build:
      shell "rm -rf $out/.xkcdpass-build && mkdir -p $out/.xkcdpass-build/src " &
        "$out/bin $out/share/man/man1 $out/" & XkcdpassModuleRoot
      shell "cp -a $extracted/. $out/.xkcdpass-build/src/"
      shell "cd $out/.xkcdpass-build/src && " &
        "PYTHONPATH=\"$(python-setuptools):$(python-packaging)\" " &
        "PYTHONNOUSERSITE=1 PYTHONDONTWRITEBYTECODE=1 " &
        "python3 -c 'from setuptools import setup; setup()' build " &
        "--build-lib $out/" & XkcdpassModuleRoot
      shell "rm -rf $out/.xkcdpass-build"
      shell "test -f $out/" & XkcdpassModuleRoot & "/xkcdpass/xkcd_password.py && " &
        "test -f $out/" & XkcdpassModuleRoot & "/xkcdpass/static/eff-long || " &
        "{ echo 'xkcdpass or its default word list was not built' >&2; exit 1; }"
      shell "cp $extracted/xkcdpass.1 $out/share/man/man1/xkcdpass.1"
      shell "printf '#!/bin/sh\\nprefix=$(CDPATH= cd -- \"$(dirname -- \"$0\")/..\" && pwd)\\n" &
        "PYTHONPATH=\"$prefix/" & XkcdpassModuleRoot & "${PYTHONPATH:+:$PYTHONPATH}\" " &
        "exec python3 -c \"import sys; del sys.argv[0]; " &
        "from xkcdpass.xkcd_password import main; sys.exit(main())\" \"$0\" \"$@\"\\n' " &
        "> $out/bin/xkcdpass"
      shell "chmod +x $out/bin/xkcdpass"
      shell "PYTHONDONTWRITEBYTECODE=1 sh $out/bin/xkcdpass -n 4 >/dev/null"

  runtimeDeps:
    "python3 >=3.6"
