## speedtest-cli -- the command-line client that measures latency, download
## and upload bandwidth against Ookla's speedtest.net servers
## (sivel/speedtest-cli), one pure-Python module with the `speedtest-cli` and
## `speedtest` commands.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no executables, only a source distribution and a wheel on PyPI,
## so this definition declares no archive realization. The from-source recipe
## `packages/source/speedtest-cli` builds 2.1.3, upstream's latest release,
## from that source distribution; nixpkgs packages the same release as
## `speedtest-cli`.
##
## Not to be confused with `librespeed-cli`, LibreSpeed's client, whose
## upstream repository is also named `speedtest-cli`, or with Ookla's own
## proprietary `speedtest` program.

import repro_project_dsl

package `speedtest-cli`:
  discard
