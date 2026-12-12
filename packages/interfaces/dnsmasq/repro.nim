## dnsmasq -- the DNS forwarder and cache, DHCP/DHCPv6 server, router
## advertiser and TFTP server (thekelleys.org.uk/dnsmasq).
##
## NetworkManager's shared connections and libvirt's virtual networks start
## it. The canonical identity of the package; `packages/source/dnsmasq`
## builds it from source.
##
## Realization: nixpkgs' `dnsmasq` at the pinned nixpkgs (2.91 there), whose
## `bin/dnsmasq` is the anchor. No release archive is pinned: upstream
## publishes source tarballs only.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package dnsmasq:
  provisioning:
    nixPackage "nixpkgs#dnsmasq", executablePath = "bin/dnsmasq",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
