## nimpretty -- the Nim source formatter: the compiler's own parser and
## layouter writing a file back in the standard style.
##
## The canonical identity of the package. nimsuggest, nimpretty and nimgrep
## ship inside every Nim release, so the one release-archive slice is
## upstream's Nim 2.4.2 Linux x86_64 release, ``nim-2.4.2-linux_x64.tar.xz``
## from nim-lang.org, the latest stable release. Its static ``linux_arm64``
## and ``linux_x32`` archives and its macOS and Windows ones are not added
## here.
##
## The archive's top directory ``nim-2.4.2/`` is stripped. nimpretty reads
## nothing else from the release at run time; the realization is the
## release because that is the archive upstream publishes. It reports its
## own version (``0.2``) rather than Nim's.
##
## The SHA-256 is the one upstream publishes beside the archive
## (``nim-2.4.2-linux_x64.tar.xz.sha256``); the downloaded bytes match it
## (2026-12-10), and the archive lists ``bin/nimpretty``. The from-source
## realization is ``packages/source/nimpretty``.

import repro_project_dsl

const
  NimprettyVersion = "2.4.2"
  NimprettyArchive = "https://nim-lang.org/download/nim-" & NimprettyVersion &
    "-linux_x64.tar.xz"
  NimprettySha256 = "0ee5b16e81852a956d4fddb4aa44b5958c645c992132fa43be45f489573ee325"

package nimpretty:
  provisioning:
    tarball url = NimprettyArchive,
      sha256 = NimprettySha256,
      archiveType = "tar.xz",
      stripComponents = 1,
      executablePath = "bin/nimpretty",
      packageId = "nimpretty@" & NimprettyVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:nimpretty@" & NimprettyVersion &
        ":linux-x86_64:sha256:" & NimprettySha256,
      version = NimprettyVersion
