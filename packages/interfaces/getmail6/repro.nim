## getmail6 -- the getmail mail retriever for POP3, IMAP and SDPS
## (getmail6/getmail6).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes a Python source distribution and no platform binaries, so this
## definition declares no prebuilt realization: `packages/source/getmail6`
## lays the application out from that source distribution. nixpkgs carries
## it as the attribute `getmail6`.
##
## The catalog's getmail6 verifies an SSL server's certificate and host name
## by default, against the system CA bundle, where upstream does so only
## when a retriever sets `ca_certs`; the source recipe's header describes
## the change and its opt-outs.

import repro_project_dsl

package getmail6:
  discard
