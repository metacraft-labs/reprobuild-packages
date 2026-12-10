## httpie -- HTTPie, the command-line HTTP client for humans.
##
## `http` sends a request built from intuitive `key=value` items and prints
## the colourised exchange; `https` is the same command with `https://` as
## the default scheme; `httpie` manages the tool itself (sessions, plugins,
## update checks).
##
## Realization: the from-source recipe `packages/source/httpie`, a pure-Python
## prefix holding HTTPie and the Python modules it imports, run by the
## `python3` on `PATH`. No archive arm and no Nix arm: no upstream Linux
## binary is pinned here, and Nix contributions live in the separate Nix
## contribution catalog.

import repro_project_dsl

package httpie:
  versions:
    "3.2.4":
      sourceRepository = "https://github.com/httpie/cli"

  executable http:
    discard

  executable https:
    discard

  executable httpie:
    discard
