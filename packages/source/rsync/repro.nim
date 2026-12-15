## Source-built rsync for ReproOS root-mirror installation.
##
## ## Source and release signing keys
##
## rsync 3.5.2, the release tarball from download.samba.org. Its sha256
## (a10d5918...f6c8, below) equals the digest GitHub publishes for the
## ``rsync-3.5.2.tar.gz`` asset of the v3.5.2 release, and the tarball's
## detached ``.asc`` signature verifies by the signing subkey
## ``8EDF 88F4 731A 1E8B 45D6 7FBE 6909 546B 2C52 EC2D`` of
## ``C0E1 0545 0570 4F75 7D92 5AB2 6A64 E8AA 2EFB CF5D`` (Zen Dodd).
##
## Releases up to 3.5.0 were signed by Andrew Tridgell's key
## ``9FEF 112D CE19 A0DC 7E88 2CB8 1BB2 4997 A853 5F6F``. The signer changed
## at 3.5.1, and this is how the new key was traced to the project:
##
##   * the 3.5.1 tarball carries signatures by both keys;
##   * its NEWS, inside the tarball signed by the earlier key, says "Zen Dodd
##     (@steadytao) now has release authority as an rsync maintainer";
##   * GitHub user steadytao publishes the same key and signing subkey, and
##     published the RsyncProject/rsync v3.5.2 release, whose tag object
##     GitHub reports as verified;
##   * the GitHub release asset's sha256 equals that of the
##     download.samba.org tarball.
##
## ``RsyncReleaseKeyFingerprints`` lists both primary fingerprints: a
## future release signed by either key is to be checked against this
## record by hand (nothing in the build verifies signatures).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const RsyncReleaseKeyFingerprints* = [
  "C0E1054505704F757D925AB26A64E8AA2EFBCF5D",
    # Zen Dodd; signs from 3.5.1 with subkey
    # 8EDF88F4731A1E8B45D67FBE6909546B2C52EC2D.
  "9FEF112DCE19A0DC7E882CB81BB24997A8535F6F",
    # Andrew Tridgell; signed releases up to 3.5.0 and co-signed 3.5.1.
]

package rsyncSource:
  versions:
    "3.5.2":
      sourceRevision = "v3.5.2"
      sourceUrl = "https://download.samba.org/pub/rsync/src/rsync-3.5.2.tar.gz"
      sourceRepository = "https://github.com/RsyncProject/rsync"

  fetch:
    url: "https://download.samba.org/pub/rsync/src/rsync-3.5.2.tar.gz"
    sha256: "a10d591825251e070f74c98df3daad195def4ed81b4a2de16169026aea33f6c8"
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## configure.sh uses cp, rm, mkdir, ln, and sed while libacl is on the
    ## runtime library path. Keep those helpers on the source toolchain.
    "coreutils"
    "sed"
    "awk"
    "diff"

  buildDeps:
    "libacl >=2.3"

  config:
    discard

  executable rsync:
    discard

  build:
    setCurrentOwningPackageOverride("rsyncSource")
    try:
      # ReproOS image installation preserves ACLs and extended attributes.
      # The libacl package also exposes the libattr development files used by
      # rsync's xattr support.
      #
      # The optional libraries stay off so configure's result does not depend
      # on what happens to be on the include path. That includes libidn2,
      # which configure probes for since 3.5.1 and the catalog does not
      # provide.
      let opts = @[
        "--disable-xxhash",
        "--disable-zstd",
        "--disable-lz4",
        "--disable-openssl",
        "--disable-idn",
        "--disable-md2man",
      ]
      let pkg = autotools_package(srcDir = "./src", configureOptions = opts)
      discard pkg.executable("rsync")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
