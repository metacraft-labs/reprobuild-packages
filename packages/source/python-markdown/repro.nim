## Python-Markdown module sourced from the official PyPI release.
##
## GObject Introspection uses this pure-Python package while generating
## documentation metadata embedded in GIR output, and MkDocs renders every
## page with it.
##
## The module root also carries the sdist's `Markdown.egg-info`, the metadata
## setuptools wrote into it. Python-Markdown finds its own built-in extensions
## by short name (`toc`, `tables`, `fenced_code`, ...) through the
## `markdown.extensions` entry points listed there, and `importlib.metadata`
## reads an `.egg-info` directory on `sys.path` as it reads a wheel's
## dist-info. Without it `markdown.Markdown(extensions=["toc"])` fails with
## "No module named 'toc'", and so does every MkDocs build.
##
## Built in the cloud sandbox (V2) on 2026-12-10: a `repro build` of this
## recipe with `--tool-provisioning=path`, then MkDocs' strict builds with it.

import repro_project_dsl

package pythonMarkdownSource:
  versions:
    "3.9":
      sourceRevision = "3.9"
      sourceUrl = "https://files.pythonhosted.org/packages/source/m/markdown/markdown-3.9.tar.gz"
      sourceRepository = "https://github.com/Python-Markdown/markdown"

  fetch:
    url: "https://files.pythonhosted.org/packages/source/m/markdown/markdown-3.9.tar.gz"
    sha256: "d2900fe1782bd33bdbbd56859defef70c2e78fc46668f8eb9df3128138f2cb6a"
    extractStrip: 1

  nativeBuildDeps:
    discard

  executable `python-markdown`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules"
      shell "cp -a $extracted/markdown $extracted/Markdown.egg-info " &
        "$out/share/python-modules/"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-markdown"
      shell "chmod +x $out/bin/python-markdown"

  runtimeDeps:
    discard
