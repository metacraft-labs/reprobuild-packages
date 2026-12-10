## aria2 -- the segmented HTTP(S)/FTP, BitTorrent and Metalink downloader
## (`aria2c`).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no Linux x86_64 release binary (its release assets are Windows
## and Android builds only), so this definition carries no archive
## realization. The from-source recipe `packages/source/aria2` builds it.

import repro_project_dsl

package aria2:
  discard
