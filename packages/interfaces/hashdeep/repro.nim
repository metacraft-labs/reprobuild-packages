## hashdeep -- hashdeep and the md5deep family (github.com/jessek/hashdeep):
## recursive MD5, SHA-1, SHA-256, Tiger and Whirlpool hashing, and audits
## of a directory tree against a list of known hashes.
##
## The canonical identity of the package, so that profiles and data files
## name it the same way everywhere. It publishes the six commands the
## project installs. Upstream's binary releases are for Windows only, so no
## release archive is pinned; the from-source recipe
## `packages/source/hashdeep` builds the version named here.

import repro_project_dsl

package hashdeep:
  versions:
    "4.4":
      sourceRepository = "https://github.com/jessek/hashdeep"

  executable hashdeep:
    discard

  executable md5deep:
    discard

  executable sha1deep:
    discard

  executable sha256deep:
    discard

  executable tigerdeep:
    discard

  executable whirlpooldeep:
    discard
