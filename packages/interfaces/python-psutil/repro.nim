## python-psutil -- psutil, the cross-platform Python library for process
## and system information (CPU, memory, disks, network, sensors).
##
## The canonical identity of the library, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream's
## binary distributions are Python wheels, not programs, so this definition
## declares no archive realization. The from-source realization is
## `packages/source/python-psutil`, whose `python-psutil` command prints the
## module root to put on `PYTHONPATH`.

import repro_project_dsl

package `python-psutil`:
  discard
