## etcd -- the distributed reliable key-value store (github.com/etcd-io/etcd),
## with its `etcdctl` client and `etcdutl` offline utility.
##
## ## Realizations
##
## * From source: `packages/source/etcd` builds the same release.
## * Linux x86_64: upstream's release archive
##   `etcd-v3.6.17-linux-amd64.tar.gz`, static cgo-free builds of `etcd`,
##   `etcdctl` and `etcdutl` (plus READMEs and `Documentation/`) under
##   `etcd-v3.6.17-linux-amd64/`, which `stripComponents = 1` removes. Its
##   SHA-256 is the one upstream's `SHA256SUMS` for the release lists, and
##   it matches the downloaded archive (2026-12-10).
##
## 3.6.17 is the latest release of the 3.6 line; see the source recipe for
## why it is pinned rather than 3.7. Upstream also publishes archives for
## other platforms; only Linux x86_64 is pinned here.

import repro_project_dsl

const
  EtcdVersion = "3.6.17"
  EtcdBase = "https://github.com/etcd-io/etcd/releases/download/v" &
    EtcdVersion & "/etcd-v" & EtcdVersion

package etcd:
  versions:
    "3.6.17":
      sourceRepository = "https://github.com/etcd-io/etcd"

  provisioning:
    tarball url = EtcdBase & "-linux-amd64.tar.gz",
      sha256 = "5c6365e03d0c81f605458f3f9a115f6daaebca08d1fb42d3ab0f1a38fd30909c",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "etcd",
      extraExecutable = "etcdctl",
      extraExecutable = "etcdutl",
      packageId = "etcd@" & EtcdVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:etcd@" & EtcdVersion &
        ":linux-x86_64:sha256:5c6365e03d0c81f605458f3f9a115f6daaebca08d1fb42d3ab0f1a38fd30909c",
      version = EtcdVersion

  executable etcd:
    discard

  executable etcdctl:
    discard

  executable etcdutl:
    discard
