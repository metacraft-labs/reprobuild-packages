## nimgrep -- Nim's grep and search-and-replace tool (PEG and Perl
## regular expressions, Nim-style identifier matching).
##
## The canonical identity of the package. nimsuggest, nimpretty and nimgrep
## ship inside every Nim release, so the one release-archive slice is
## upstream's Nim 2.4.2 Linux x86_64 release, ``nim-2.4.2-linux_x64.tar.xz``
## from nim-lang.org, the latest stable release. Its static ``linux_arm64``
## and ``linux_x32`` archives and its macOS and Windows ones are not added
## here.
##
## The archive's top directory ``nim-2.4.2/`` is stripped. Upstream's
## Linux binaries are statically linked, and ``bin/nimgrep`` carries PCRE
## inside, so this realization needs no ``libpcre`` on the host (the
## from-source build loads it at run time). nimgrep reports its own version
## (``2.0.0``) rather than Nim's.
##
## The SHA-256 is the one upstream publishes beside the archive
## (``nim-2.4.2-linux_x64.tar.xz.sha256``); the downloaded bytes match it
## (2026-12-10), and the archive lists ``bin/nimgrep``. The from-source
## realization is ``packages/source/nimgrep``.

import repro_project_dsl

const
  NimgrepVersion = "2.4.2"
  NimgrepArchive = "https://nim-lang.org/download/nim-" & NimgrepVersion &
    "-linux_x64.tar.xz"
  NimgrepSha256 = "0ee5b16e81852a956d4fddb4aa44b5958c645c992132fa43be45f489573ee325"

package nimgrep:
  provisioning:
    tarball url = NimgrepArchive,
      sha256 = NimgrepSha256,
      archiveType = "tar.xz",
      stripComponents = 1,
      executablePath = "bin/nimgrep",
      packageId = "nimgrep@" & NimgrepVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:nimgrep@" & NimgrepVersion &
        ":linux-x86_64:sha256:" & NimgrepSha256,
      version = NimgrepVersion
