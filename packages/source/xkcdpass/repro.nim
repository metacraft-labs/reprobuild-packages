## xkcdpass, a generator of memorable multi-word passphrases, from its PyPI
## source distribution.
##
## The fetch pins the 1.30.0 sdist. Its SHA-256 is the digest PyPI publishes
## for the file, and the same digest was computed over the bytes downloaded
## on 2026-12-10. The sdist matches the upstream tag `xkcdpass-1.30.0`.
## License: BSD-3-Clause; the bundled word lists keep the notices shipped
## beside them in the sdist.
##
## The project is pure Python with no runtime dependencies. Like the
## catalog's other pure-Python recipes, this one copies the package tree
## into the module root: the `xkcdpass` package with its 18 word lists in
## `xkcdpass/static`, which is exactly what upstream's setuptools
## configuration installs (`packages.find` plus `include-package-data` with
## `include xkcdpass/static/*` in MANIFEST.in). Running setuptools itself is
## not an option with the catalog's inputs: the `python-setuptools` module
## root carries no distribution metadata, so setuptools cannot find its own
## commands and setup keywords, falls back to distutils' `build_py`, and
## leaves the word lists out. The `xkcdpass` command is a small sh
## launcher, the equivalent of the console script a wheel install writes:
## it puts the module root on PYTHONPATH and calls
## `xkcdpass.xkcd_password:main`. Upstream's man page is installed too, and
## the build ends by generating one passphrase through the launcher to show
## that the package and its default word list load.
##
## Nixpkgs builds `python3Packages.xkcdpass` as a pyproject build with
## setuptools, installs the man page, and has no build options. It also
## byte-compiles the modules and copies the README; this recipe ships
## neither, like the catalog's other pure-Python module recipes. Spack has
## no xkcdpass package.
##
## `xkcdpass` has no `--version` option; `xkcdpass --help` or
## `xkcdpass -n 4` smoke-test it.
##
## Built in the cloud sandbox (V2): a path-mode build, after which
## `xkcdpass --help` and `xkcdpass -n 4` ran from the install tree.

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
    "python3 >=3.6",
    "sh",
    "mkdir",
    "cp",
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
    ## Runs the installed launcher once as the build's last step.
    "python3 >=3.6"
    "sh"
    "mkdir"
    "cp"
    "chmod"

  buildDeps:
    discard

  executable xkcdpass:
    build:
      shell "mkdir -p $out/bin $out/share/man/man1 $out/" & XkcdpassModuleRoot
      shell "cp -a $extracted/xkcdpass $out/" & XkcdpassModuleRoot & "/"
      shell "test -f $out/" & XkcdpassModuleRoot & "/xkcdpass/xkcd_password.py && " &
        "test -f $out/" & XkcdpassModuleRoot & "/xkcdpass/static/eff-long || " &
        "{ echo 'xkcdpass or its default word list was not installed' >&2; exit 1; }"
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
