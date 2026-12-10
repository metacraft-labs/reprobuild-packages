## nmon -- nmon, Nigel's performance monitor for Linux: an interactive
## curses view of CPU, memory, disk, network and process statistics that
## also records samples to a spreadsheet-ready file (`nmon -f`).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream's
## prebuilt binaries are one dynamically linked build per distribution
## release (RHEL, SLES, Ubuntu, Debian, ...), each tied to that release's
## glibc and ncurses sonames, so none runs on an arbitrary Linux x86_64 host
## and this definition declares no archive realization. The from-source
## realization is `packages/source/nmon`; without it a profile naming the
## package is realized from the host (PATH) or reported missing.

import repro_project_dsl

package nmon:
  discard
