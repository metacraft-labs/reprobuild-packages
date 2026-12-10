## libtmux, the typed Python API over tmux, from its PyPI sdist.
##
## libtmux is pure Python with no runtime dependencies outside the standard
## library; it drives tmux by running the `tmux` command, so tmux is a
## runtime need of whatever uses it, not of this module tree. The catalog's
## first consumer is `tmuxp`, which pins `libtmux~=0.70.0`, so 0.70.0 is both
## the newest release and the one tmuxp accepts.
##
## The sdist's `src/libtmux` directory is copied as-is, without pip, like the
## catalog's other pure-Python modules. Upstream builds its wheel with
## hatchling, and that wheel holds exactly this directory minus `AGENTS.md`
## and `CLAUDE.md` (a symlink to it), so those two are dropped to match what
## an installed libtmux contains. `libtmux/test/` stays: the control-mode
## module imports from it. What a copy without pip does not provide is the
## distribution metadata, so the `pytest11` entry point that registers
## `libtmux.pytest_plugin` is not installed; pytest users load it with
## `-p libtmux.pytest_plugin`.
##
## Nixpkgs (`pkgs/development/python-modules/libtmux`) builds the same
## release from the GitHub tag with hatchling and no dependencies; its
## `postPatch` edits only the test suite. Spack has no libtmux package.
##
## Digest: PyPI's published SHA-256 for the sdist, which the downloaded file
## matched (2026-12-10). Built in the cloud sandbox (V2): a
## `--tool-provisioning=path` build whose module root imports as
## libtmux 0.70.0.

import repro_project_dsl

const
  LibtmuxVersion* = "0.70.0"
  LibtmuxSourceUrl* = "https://files.pythonhosted.org/packages/51/f1/a44043193fd4c212858cdca04b8e628ce557726bf81f04fdc9765d4c2ac7/libtmux-0.70.0.tar.gz"
  LibtmuxSourceSha256* =
    "1496d6253aea98321a99b5e414f378154967a570ffd1f5dc9f1effaa01f782c3"
  LibtmuxModuleRoot* = "share/python-modules"
  LibtmuxNativeBuildDeps* = [
    "sh",
    "mkdir",
    "cp",
    "rm",
    "chmod",
  ]

package pythonLibtmuxSource:
  versions:
    "0.70.0":
      sourceRevision = "v" & LibtmuxVersion
      sourceUrl = LibtmuxSourceUrl
      sourceRepository = "https://github.com/tmux-python/libtmux"

  fetch:
    url: LibtmuxSourceUrl
    sha256: LibtmuxSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    ## The copy and the module-root command below; no interpreter or
    ## compiler runs at build time.
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  executable `python-libtmux`:
    build:
      shell "mkdir -p $out/bin $out/" & LibtmuxModuleRoot
      shell "cp -a $extracted/src/libtmux $out/" & LibtmuxModuleRoot & "/"
      # Not part of the wheel: an agent guide and a symlink to it.
      shell "rm -f $out/" & LibtmuxModuleRoot & "/libtmux/AGENTS.md $out/" &
        LibtmuxModuleRoot & "/libtmux/CLAUDE.md"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-libtmux"
      shell "chmod +x $out/bin/python-libtmux"

  runtimeDeps:
    discard
