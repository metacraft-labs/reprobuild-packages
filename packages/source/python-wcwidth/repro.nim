## wcwidth, the Python module that measures how many terminal cells a
## Unicode string occupies, from its PyPI sdist.
##
## prompt_toolkit lays out the screen with it, and through prompt_toolkit
## xonsh's interactive prompt does. The release has an optional C accelerator
## (`wcwidth/_wcwidth_c.c`), and the package falls back to its pure-Python
## implementation whenever that extension is absent. Like the catalog's other
## pure-Python modules (python-markupsafe), this realization compiles nothing:
## it copies the `wcwidth` package, Unicode tables and the
## `table_grapheme_overrides` subpackage included, drops the C source, which
## leaves exactly the files of upstream's `py3-none-any` wheel, and publishes
## the module root through a `python-wcwidth` command. The version is a
## literal in `wcwidth/__init__.py`, so no distribution metadata is needed.
##
## Nixpkgs (`python3Packages.wcwidth`, at 0.9.2) builds the sdist with
## setuptools, the C extension included; Spack (`py-wcwidth`, at 0.9.1) builds
## it with setuptools and declares no C compiler, which yields the
## pure-Python fallback this recipe ships. Neither exposes a build option.
##
## Digest: the SHA-256 PyPI publishes for `wcwidth-0.9.6.tar.gz`, checked
## against the bytes downloaded on 2026-12-10. Built in the cloud sandbox (V2).

import repro_project_dsl

const
  WcwidthVersion* = "0.9.6"
  WcwidthSourceUrl* =
    "https://files.pythonhosted.org/packages/26/a7/47de4acf6d05145685a9c8ac9de666af935a1cf491197e8add76d4c4f21d/wcwidth-0.9.6.tar.gz"
  WcwidthSourceHash* =
    "17ed780897b9dcc95eb71324425b2bc0500a6f4d4f2461db6ac4fd212daa3f3c"
  WcwidthSourceRepository* = "https://github.com/jquast/wcwidth"
  WcwidthModuleRoot* = "share/python-modules"
  WcwidthNativeBuildDeps* = [
    "sh",
    "mkdir",
    "cp",
    "rm",
    "chmod",
  ]

package pythonWcwidthSource:
  versions:
    "0.9.6":
      sourceRevision = WcwidthVersion
      sourceUrl = WcwidthSourceUrl
      sourceRepository = WcwidthSourceRepository

  fetch:
    url: WcwidthSourceUrl
    sha256: WcwidthSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  executable `python-wcwidth`:
    build:
      shell "mkdir -p $out/bin $out/" & WcwidthModuleRoot
      shell "cp -a $extracted/wcwidth $out/" & WcwidthModuleRoot & "/"
      # The C accelerator's source; upstream's pure wheel leaves it out too.
      shell "rm -f $out/" & WcwidthModuleRoot & "/wcwidth/_wcwidth_c.c"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-wcwidth"
      shell "chmod +x $out/bin/python-wcwidth"

  runtimeDeps:
    discard
