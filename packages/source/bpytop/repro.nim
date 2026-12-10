## bpytop, the Python terminal resource monitor, from its PyPI source
## release.
##
## bpytop is one Python script, `bpytop.py`, plus colour themes. Its only
## non-standard-library import is psutil. Upstream now develops btop, its
## C++ successor (`packages/interfaces/btop`), and has made no bpytop
## release since 1.0.68.
##
## ## Source and digest
##
## 1.0.68 (2021-12-22, tag `v1.0.68`) is the latest release. The SHA-256 is
## the digest PyPI publishes for `bpytop-1.0.68.tar.gz`. The file downloaded
## on 2026-12-10 matched it (78,658 bytes).
##
## Built in the cloud sandbox (V2): a path-mode `repro build` on x86_64
## Linux, with this catalog's python-psutil build supplying the module. The
## installed `bpytop -v` printed version 1.0.68 with psutil 7.2.2.
##
## ## Layout
##
## Nothing is compiled. The script goes to `share/bpytop/bpytop.py` and the
## themes to `share/bpytop/themes`. bpytop looks for a `themes` directory
## next to its own file before the system-wide `/usr/share/bpytop`, so it
## finds the shipped themes without a patch to its lookup. psutil comes from
## the catalog's `python-psutil` and is copied into
## `share/bpytop/python-modules`. `bin/bpytop` is a shell launcher that puts
## that directory first on `PYTHONPATH` and runs the script with the
## `python3` on `PATH`. The sdist's metadata pins `psutil <6`, but bpytop
## checks only for 5.7.0 or later at run time, and every psutil call it
## makes exists in 7.x.
##
## One line is patched. On Python 3.13, `re.sub(..., line,1)` passes `count`
## positionally and prints a `DeprecationWarning` when bpytop starts.
## Upstream fixed this on its default branch after 1.0.68 (`count=1`), and
## the build applies that fix and fails if it does not match.
##
## At run time bpytop also starts `/bin/sh` to `cat /proc/cpuinfo`. Unless
## its configuration turns the check off, it also fetches its own script
## from GitHub to look for a newer version. Both are upstream behaviour and
## are left as they are.
##
## ## Prior art
##
## Nixpkgs removed bpytop in 2023 in favour of btop, so the pinned revision
## (nixos-unstable `f13cc226`) has no recipe. Its last one,
## `pkgs/tools/system/bpytop/default.nix` on nixos-22.11 (`ea4c80b3`),
## built 1.0.68 from the GitHub tag. It installed the themes under
## `share/bpytop`, the script under `libexec` and a wrapper with psutil on
## `PYTHONPATH`, and it rewrote the theme path with `sed`. It had no
## options. Spack has no bpytop package.

import repro_project_dsl

const
  BpytopVersion* = "1.0.68"
  BpytopSourceUrl* =
    "https://files.pythonhosted.org/packages/97/bb/" &
      "a9c8a28f6c33e6b121ebd6ef92100274418f0774f873f91965a72815a889/" &
      "bpytop-" & BpytopVersion & ".tar.gz"
  BpytopSourceHash* =
    "53b66788e8d7c7abbab43c6275fa1c3b2316e56e46f7a093f2f4dfb397549bb2"
  BpytopSourceRepository* = "https://github.com/aristocratos/bpytop"
  BpytopShare* = "$out/share/bpytop"
  BpytopCountFix* =
    "sed -i 's/\"\", line,1)/\"\", line, count=1)/' " & BpytopShare &
      "/bpytop.py && grep -q '\"\", line, count=1)' " & BpytopShare &
      "/bpytop.py || { echo 'bpytop: the re.sub count fix did not apply' >&2; exit 1; }"
  BpytopLauncher* =
    "printf '#!/bin/sh\\n" &
      "BPYTOP_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/bpytop\" && pwd)\\n" &
      "PYTHONPATH=\"$BPYTOP_ROOT/python-modules${PYTHONPATH:+:$PYTHONPATH}\" " &
      "exec python3 \"$BPYTOP_ROOT/bpytop.py\" \"$@\"\\n' > $out/bin/bpytop"
  BpytopNativeBuildDeps* = [
    "python-psutil",
    "sh",
    "mkdir",
    "cp",
    "sed",
    "grep",
    "chmod",
  ]
  BpytopRuntimeDeps* = [
    "python3 >=3.7",
  ]

package bpytopSource:
  versions:
    "1.0.68":
      sourceRevision = "v" & BpytopVersion
      sourceUrl = BpytopSourceUrl
      sourceRepository = BpytopSourceRepository

  fetch:
    url: BpytopSourceUrl
    sha256: BpytopSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Its command prints the module root whose `psutil` is copied in.
    "python-psutil"
    "sh"
    "mkdir"
    "cp"
    ## Apply and check the one-line `re.sub` fix.
    "sed"
    "grep"
    "chmod"

  config:
    discard

  executable bpytop:
    build:
      shell "mkdir -p $out/bin " & BpytopShare & "/python-modules"
      shell "cp $extracted/bpytop.py " & BpytopShare & "/bpytop.py"
      shell "cp -a $extracted/themes " & BpytopShare & "/"
      shell BpytopCountFix
      shell "root=$(python-psutil); cp -a \"$root\"/psutil " & BpytopShare &
        "/python-modules/"
      shell "test -f " & BpytopShare & "/python-modules/psutil/__init__.py"
      shell BpytopLauncher
      shell "chmod +x $out/bin/bpytop"

  runtimeDeps:
    ## The launcher runs the script with the `python3` on `PATH`.
    "python3 >=3.7"
