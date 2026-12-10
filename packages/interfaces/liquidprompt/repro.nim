## liquidprompt -- Liquid Prompt, the adaptive prompt for bash and zsh.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Liquid Prompt
## is shell code that an interactive shell sources; upstream publishes it as
## source only, so this definition declares no archive realization. The
## from-source realization is the recipe under `packages/source/liquidprompt`;
## otherwise a profile naming the package is realized from the host or
## reported missing.

import repro_project_dsl

package liquidprompt:
  discard
