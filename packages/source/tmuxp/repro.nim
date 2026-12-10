## tmuxp, the tmux session manager, from its PyPI sdist.
##
## tmuxp loads, freezes and edits tmux workspaces described in YAML or JSON.
## It is pure Python on top of libtmux and PyYAML, the two dependencies of
## its `pyproject.toml` (`libtmux~=0.70.0`, `PyYAML>=6.0`); both come from
## their catalog recipes, `python-libtmux` and `python-pyyaml`.
##
## The prefix is self-contained: the sdist's `src/tmuxp` and the module
## trees of those two recipes are copied into `lib/tmuxp/site-packages`,
## without pip, and `bin/tmuxp` runs the `python3` found on PATH with that
## directory first on `PYTHONPATH`. The launcher calls the console-script
## target upstream declares (`tmuxp = 'tmuxp:cli.cli'`) with `-P`, so the
## working directory is never put on the module path, and resolves a
## symlink to itself first, so it also works from a profile's `bin`. The
## build imports the CLI from the assembled tree alone, so a missing
## dependency fails the build instead of the first run.
##
## Upstream builds its wheel with hatchling; that wheel holds `src/tmuxp`
## minus `AGENTS.md` and `CLAUDE.md`, which are dropped here too. Without
## distribution metadata the `tmuxp.workspace_builders` entry point is not
## registered: a workspace may still name a builder as `module:attr`, and
## the default builder needs no lookup.
##
## tmuxp checks the tmux version before it parses its arguments (minimum
## 3.3a), so even `tmuxp --version` needs `tmux` on PATH: with none it
## prints `tmux not found` and exits 0. tmux is therefore a runtime
## dependency, not a build one.
##
## Prior art: nixpkgs (`pkgs/by-name/tm/tmuxp`) builds the same sdist as a
## Python application with libtmux, PyYAML and colorama (1.84.0 no longer
## imports colorama), and generates shell completions with `shtab`, which
## the catalog does not package; no completions are installed here. Spack
## has no tmuxp package.
##
## Digest: PyPI's published SHA-256 for the sdist, which the downloaded file
## matched (2026-12-10). Built in the cloud sandbox (V2): a
## `--tool-provisioning=path` build against the `python-libtmux` and
## `python-pyyaml` recipes' outputs; `tmuxp -V` reports tmuxp 1.84.0 with
## libtmux 0.70.0, and `tmuxp load -d` starts a two-window workspace.

import repro_project_dsl

const
  TmuxpVersion* = "1.84.0"
  TmuxpSourceUrl* = "https://files.pythonhosted.org/packages/fd/ab/f1738d5e2cb4731692071b77403375b8c692bb050c3b69bfdc103b86669f/tmuxp-1.84.0.tar.gz"
  TmuxpSourceSha256* =
    "eae5eb933e109d829f9f07a6eba10dba3a17e6387da3fe5dce329b5a5b021e83"
  TmuxpSitePackages* = "lib/tmuxp/site-packages"
  TmuxpNativeBuildDeps* = [
    "python-libtmux",
    "python-pyyaml",
    "python3 >=3.11",
    "sh",
    "mkdir",
    "cp",
    "rm",
    "chmod",
  ]
  TmuxpRuntimeDeps* = [
    "python3 >=3.11",
    "tmux",
  ]
  TmuxpLauncher* = """#!/bin/sh
# tmuxp from this prefix: its own module tree first on the path, then the
# python3 found on PATH. A symlink to this file is resolved first, so the
# launcher also works from a profile bin directory.
self=$(readlink -f -- "$0" 2>/dev/null) || self=$0
here=$(CDPATH= cd -- "$(dirname -- "$self")/.." && pwd)
PYTHONPATH="$here/lib/tmuxp/site-packages${PYTHONPATH:+:$PYTHONPATH}"
export PYTHONPATH
exec python3 -P -c "import sys; from tmuxp.cli import cli; sys.exit(cli())" "$@"
"""
    ## No single quote anywhere: the build writes it with `printf '%s'`.

package tmuxpSource:
  versions:
    "1.84.0":
      sourceRevision = "v" & TmuxpVersion
      sourceUrl = TmuxpSourceUrl
      sourceRepository = "https://github.com/tmux-python/tmuxp"

  fetch:
    url: TmuxpSourceUrl
    sha256: TmuxpSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    ## The two module trees copied into the prefix; each command prints
    ## its module root.
    "python-libtmux"
    "python-pyyaml"
    ## Imports the assembled CLI once, as the completeness check.
    "python3 >=3.11"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  executable tmuxp:
    build:
      shell "mkdir -p $out/bin $out/" & TmuxpSitePackages
      shell "cp -a $extracted/src/tmuxp $out/" & TmuxpSitePackages & "/"
      # Not part of the wheel: an agent guide and a symlink to it.
      shell "rm -f $out/" & TmuxpSitePackages & "/tmuxp/AGENTS.md $out/" &
        TmuxpSitePackages & "/tmuxp/CLAUDE.md"
      shell "for dep in python-libtmux python-pyyaml; do " &
        "root=$($dep) && cp -a \"$root\"/. $out/" & TmuxpSitePackages &
        "/ || exit 1; done"
      shell "PYTHONPATH=$out/" & TmuxpSitePackages & " " &
        "PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1 " &
        "python3 -P -c 'import tmuxp.cli, libtmux, yaml'"
      shell "printf '%s' '" & TmuxpLauncher & "' > $out/bin/tmuxp"
      shell "chmod +x $out/bin/tmuxp"

  runtimeDeps:
    "python3 >=3.11"
    "tmux"
