## sshuttle -- sshuttle, a transparent proxy that forwards a host's traffic
## to a network over SSH: a poor man's VPN that needs no server-side admin
## rights, only Python on the remote host.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## (https://github.com/sshuttle/sshuttle) publishes a Python source
## distribution and a universal wheel, no Linux binaries, so this definition
## declares no archive realization. `packages/source/sshuttle` installs it
## from the PyPI source distribution.

import repro_project_dsl

package sshuttle:
  executable sshuttle:
    discard
