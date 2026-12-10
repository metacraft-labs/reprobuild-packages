## flawfinder 2.0.20 built from its upstream release archive.
##
## flawfinder scans C/C++ source for calls with a history of security
## weaknesses (`strcpy`, `gets`, `system`, ...) and ranks each hit by risk.
## It is one Python module with no dependencies beyond the standard library.
##
## Source: the release archive on the author's download page. PyPI carries
## only a wheel for 2.0.20, no source archive. The SHA-256 below was computed
## over bytes we downloaded from that URL; SourceForge's copy is
## byte-identical. It matches the MD5 and size SourceForge publishes for
## `flawfinder-2.0.20.tar.gz`, and the SHA-256 nixpkgs pins for the same URL.
##
## Build: setuptools' `build` step with the catalog's python3,
## python-setuptools and python-packaging, run on a scratch copy of the
## source so nothing is written beside the extracted archive. The built
## module is installed as `bin/flawfinder`, the same layout upstream's own
## `make install` produces: the file keeps its `#!/usr/bin/env python3` line,
## so it needs no import path. `setup.py`'s console-script wrapper would
## instead need the module on an installed site-packages path. The man page
## is the `flawfinder.1.gz` the archive ships, which `setup.py` installs
## too.
##
## Status: built in the cloud sandbox (V2); smoke-tested by reporting a `strcpy`
## call in a small C file.

import repro_project_dsl

const
  FlawfinderVersion* = "2.0.20"
  FlawfinderSourceUrl* =
    "https://dwheeler.com/flawfinder/flawfinder-" & FlawfinderVersion &
      ".tar.gz"
  FlawfinderSourceHash* =
    "9d732a4e0fef1cd4eaeefd4a0093f183c5981f6c843711ceae6a63419404996b"
  FlawfinderSourceRepository* = "https://github.com/david-a-wheeler/flawfinder"
  FlawfinderNativeBuildDeps* = [
    "python3 >=3.8",
    "python-setuptools",
    "python-packaging",
    "sh",
    "mkdir",
    "cp",
    "rm",
    "chmod",
  ]
  FlawfinderRuntimeDeps* = [
    "python3 >=3.8",
  ]

package flawfinderSource:
  versions:
    "2.0.20":
      sourceRevision = FlawfinderVersion
      sourceUrl = FlawfinderSourceUrl
      sourceRepository = FlawfinderSourceRepository

  fetch:
    url: FlawfinderSourceUrl
    sha256: FlawfinderSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "python3 >=3.8"
    "python-setuptools"
    ## setuptools imports `packaging`; the catalog ships it separately.
    "python-packaging"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  buildDeps:
    discard

  config:
    discard

  executable flawfinder:
    build:
      shell "rm -rf $out/.flawfinder-build && " &
        "mkdir -p $out/.flawfinder-build $out/bin $out/share/man/man1"
      shell "cp -a $extracted/. $out/.flawfinder-build/src/"
      shell "cd $out/.flawfinder-build/src && " &
        "PYTHONPATH=\"$(python-setuptools):$(python-packaging)\" " &
        "PYTHONNOUSERSITE=1 PYTHONDONTWRITEBYTECODE=1 " &
        "python3 setup.py build --build-lib $out/.flawfinder-build/lib"
      shell "cp $out/.flawfinder-build/lib/flawfinder.py $out/bin/flawfinder"
      shell "cp $out/.flawfinder-build/src/flawfinder.1.gz $out/share/man/man1/"
      shell "rm -rf $out/.flawfinder-build"
      shell "chmod 0755 $out/bin/flawfinder"

  runtimeDeps:
    "python3 >=3.8"
