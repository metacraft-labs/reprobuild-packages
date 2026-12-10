## python-pyyaml-env-tag -- pyyaml_env_tag, the `!ENV` tag for PyYAML.
##
## The canonical identity of the Python module tree, so that profiles, recipes
## and data files name it the same way everywhere. It declares no
## release-archive arm: upstream publishes pyyaml_env_tag only on PyPI, as a
## wheel and an sdist. The from-source realization is
## `packages/source/python-pyyaml-env-tag`, whose `python-pyyaml-env-tag`
## command prints the module root an application copies or puts on its path;
## `packages/source/mkdocs` uses it to read `mkdocs.yml`.

import repro_project_dsl

package `python-pyyaml-env-tag`:
  discard
