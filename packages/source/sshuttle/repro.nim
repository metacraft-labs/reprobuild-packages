## sshuttle 2.0.0, installed from its PyPI source distribution. Not built.
##
## Source: https://files.pythonhosted.org/packages/0b/80/a656e8958cd35102aeaa2e5c4edf6d781d806df58650fa4368c8102df47d/sshuttle-2.0.0.tar.gz,
## the latest release (2026-09-28). The SHA-256 below is the digest PyPI
## publishes for that file; the bytes downloaded on 2026-12-10 match it.
##
## sshuttle is pure Python and has no Python dependencies. Upstream builds
## its wheel with hatchling, which the catalog does not package, so the
## install is a plain copy of the `sshuttle` package directory and a
## launcher, as for meson. nixpkgs (`pkgs/by-name/ss/sshuttle/package.nix`)
## builds the wheel with hatchling; Spack has no sshuttle package.
##
## The launcher runs `python3 -m sshuttle`, as upstream's own `run` script
## does for a checkout. That form matters: sshuttle starts its firewall
## helper by running its own `sys.argv[0]` again, as root through `sudo` or
## `doas` with `PYTHONPATH` set to the directory that holds the package, and
## under `-m` that is the package's `__main__.py`, which `python3` runs.
##
## At run time it needs python3 (3.10 or later, upstream's floor) and the
## `ssh` client, from openssh. nixpkgs also puts procps, sshpass, iptables
## and net-tools on its wrapper's PATH. On Linux the firewall helper runs
## `iptables` (the default `nat` method) or `nft`, as root through `sudo` or
## `doas`; those are host tools, not dependencies of this package. The man
## page needs Sphinx and is not built (nixpkgs builds it).

import repro_project_dsl

const
  SshuttleVersion* = "2.0.0"
  SshuttleSourceUrl* =
    "https://files.pythonhosted.org/packages/0b/80/a656e8958cd35102aeaa2e5c4edf6d781d806df58650fa4368c8102df47d/sshuttle-2.0.0.tar.gz"
  SshuttleSourceHash* =
    "7347ff01093d471c4e9a299b9c7abd4a18eac4fddfd4cf868bedc623cab71091"
  SshuttleSourceRepository* = "https://github.com/sshuttle/sshuttle"
  SshuttleModuleRoot* = "share/sshuttle"
  SshuttleNativeBuildDeps* = ["python3 >=3.10", "mkdir", "cp", "chmod", "grep"]
  SshuttleRuntimeDeps* = ["python3 >=3.10", "openssh"]

package sshuttleSource:
  versions:
    "2.0.0":
      sourceRevision = "v2.0.0"
      sourceUrl = SshuttleSourceUrl
      sourceRepository = SshuttleSourceRepository

  fetch:
    url: SshuttleSourceUrl
    sha256: SshuttleSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Runs the installed launcher once, to check the copy imports and
    ## reports the pinned version.
    "python3 >=3.10"
    "mkdir"
    "cp"
    "chmod"
    "grep"

  executable sshuttle:
    build:
      shell "mkdir -p $out/bin $out/" & SshuttleModuleRoot
      shell "cp -a $extracted/sshuttle $out/" & SshuttleModuleRoot & "/"
      shell "printf '#!/bin/sh\\nSSHUTTLE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../" &
        SshuttleModuleRoot & "\" && pwd)\\nPYTHONPATH=\"$SSHUTTLE_ROOT${PYTHONPATH:+:$PYTHONPATH}\" exec python3 -m sshuttle \"$@\"\\n' > $out/bin/sshuttle"
      shell "chmod +x $out/bin/sshuttle"
      ## No bytecode is written into the output: it would not be
      ## reproducible.
      shell "PYTHONDONTWRITEBYTECODE=1 $out/bin/sshuttle --version | grep -qx '" &
        SshuttleVersion & "'"

  runtimeDeps:
    "python3 >=3.10"
    "openssh"
