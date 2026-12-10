## ssh-audit -- ssh-audit, which audits the key exchange, host key, cipher
## and MAC algorithms an SSH server (or, with `-c`, a client) offers against
## current security guidance.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## (https://github.com/jtesta/ssh-audit) publishes a Python source
## distribution and wheel, a Windows executable, a Snap and a container
## image, but no Linux binary archive, so this definition declares no
## archive realization. `packages/source/ssh-audit` builds it from the PyPI
## source distribution.

import repro_project_dsl

package `ssh-audit`:
  executable `ssh-audit`:
    discard
