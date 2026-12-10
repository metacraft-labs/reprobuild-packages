## iperf -- iperf 2, the network throughput and latency tester (the 2.x line,
## not iperf3, which is a separate program with its own wire protocol).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The name follows
## Debian and Arch, whose `iperf` package is iperf 2. It declares no
## provisioning arm: upstream publishes no Linux binary to pin, and no Nix
## contribution maps it yet. Note that nixpkgs names iperf 2 `iperf2` and makes
## its own `iperf` attribute iperf3, so a Nix contribution must map `iperf2`
## here, not `iperf`. The source recipe `packages/source/iperf` builds the
## `iperf` command from upstream's release.

import repro_project_dsl

package iperf:
  discard
