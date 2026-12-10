## ssh-audit 3.9.0, installed from its PyPI source distribution. Built in
## the cloud sandbox (V2): a `repro build` of this directory with PATH-provided
## tools on 2026-12-10; the installed `ssh-audit` audited a local Dropbear
## 2026.95 server.
##
## Source: https://files.pythonhosted.org/packages/b4/95/0dc036428ef8d76e2c812cbec9e69c2020230da32ea0e699908735894a2f/ssh_audit-3.9.0.tar.gz,
## the latest release (2026-07-04). The SHA-256 below is the digest PyPI
## publishes for that file; the bytes downloaded on 2026-12-10 match it.
##
## ssh-audit is pure Python and has no Python dependencies. Upstream's
## setuptools build (`setup.py build`, which nixpkgs'
## `pkgs/by-name/ss/ssh-audit/package.nix` runs through its setuptools
## hook) only copies the `ssh_audit` package out of `src/`: with setuptools
## 80.9.0 its output is byte-identical to `src/ssh_audit` (checked
## 2026-12-10). So the install is that copy and a launcher, the same plain
## install as the catalog's other pure-Python modules. Running `setup.py`
## would also need setuptools' own distribution metadata, which the
## catalog's python-setuptools does not install: without it setuptools does
## not know the `entry_points` option `setup.cfg` declares and stops with
## `KeyError: 'entry_points'`. Spack has no ssh-audit package.
##
## The launcher runs a three-line entry script kept beside the package, the
## same `ssh_audit.ssh_audit:main` call the `ssh-audit` console script makes.
## Running a file (rather than `python3 -c`) keeps `sys.argv[0]` ending in
## `ssh-audit`, which ssh-audit prints in its help banner, and puts the
## package on `sys.path` without setting `PYTHONPATH`.
##
## No `man1` page is installed: the PyPI distribution carries the manual
## only as pre-rendered text, which `ssh-audit --manual` prints (nixpkgs
## installs `ssh-audit.1` from the GitHub tag archive).

import repro_project_dsl

const
  SshAuditVersion* = "3.9.0"
  SshAuditSourceUrl* =
    "https://files.pythonhosted.org/packages/b4/95/0dc036428ef8d76e2c812cbec9e69c2020230da32ea0e699908735894a2f/ssh_audit-3.9.0.tar.gz"
  SshAuditSourceHash* =
    "f1225d0364b3cb61c7dfb1f5065a6958dbb814d98b2c1dd2a779ba2cdef41f61"
  SshAuditSourceRepository* = "https://github.com/jtesta/ssh-audit"
  SshAuditModuleRoot* = "share/ssh-audit"
  SshAuditNativeBuildDeps* = ["python3 >=3.10", "mkdir", "cp", "chmod", "grep"]
  SshAuditRuntimeDeps* = ["python3 >=3.10"]

package sshAuditSource:
  versions:
    "3.9.0":
      sourceRevision = "v3.9.0"
      sourceUrl = SshAuditSourceUrl
      sourceRepository = SshAuditSourceRepository

  fetch:
    url: SshAuditSourceUrl
    sha256: SshAuditSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Runs the installed launcher once, to check the copy imports and
    ## reports the pinned version.
    "python3 >=3.10"
    "mkdir"
    "cp"
    "chmod"
    "grep"

  executable `ssh-audit`:
    build:
      shell "mkdir -p $out/bin $out/" & SshAuditModuleRoot
      shell "cp -a $extracted/src/ssh_audit $out/" & SshAuditModuleRoot & "/"
      shell "printf 'import sys\\nfrom ssh_audit.ssh_audit import main\\nsys.exit(main())\\n' > $out/" &
        SshAuditModuleRoot & "/ssh-audit"
      shell "printf '#!/bin/sh\\nexec python3 \"$(CDPATH= cd -- \"$(dirname -- \"$0\")/../" &
        SshAuditModuleRoot & "\" && pwd)/ssh-audit\" \"$@\"\\n' > $out/bin/ssh-audit"
      shell "chmod +x $out/bin/ssh-audit"
      ## No bytecode is written into the output: it would not be
      ## reproducible.
      shell "PYTHONDONTWRITEBYTECODE=1 $out/bin/ssh-audit --help | grep -q '^# ssh-audit v" &
        SshAuditVersion & ", '"

  runtimeDeps:
    "python3 >=3.10"
