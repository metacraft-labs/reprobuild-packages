## nimsuggest -- Nim's IDE query server (definitions, completions and
## diagnostics for an editor): the compiler's front end run as a service.
##
## The canonical identity of the package. nimsuggest, nimpretty and nimgrep
## ship inside every Nim release, so the one release-archive slice is
## upstream's Nim 2.4.2 Linux x86_64 release, ``nim-2.4.2-linux_x64.tar.xz``
## from nim-lang.org, the latest stable release. Its static ``linux_arm64``
## and ``linux_x32`` archives and its macOS and Windows ones are not added
## here.
##
## The archive's top directory ``nim-2.4.2/`` is stripped, and the whole
## release is the realization: nimsuggest finds the standard library it
## analyses with one level above its own directory (``lib/`` and
## ``config/``), so it cannot be lifted out of the tree. nimlangserver
## starts it per project.
##
## The SHA-256 is the one upstream publishes beside the archive
## (``nim-2.4.2-linux_x64.tar.xz.sha256``); the downloaded bytes match it
## (2026-12-10), and the archive lists ``bin/nimsuggest``. The from-source
## realization is ``packages/source/nimsuggest``.

import repro_project_dsl

const
  NimsuggestVersion = "2.4.2"
  NimsuggestArchive = "https://nim-lang.org/download/nim-" & NimsuggestVersion &
    "-linux_x64.tar.xz"
  NimsuggestSha256 = "0ee5b16e81852a956d4fddb4aa44b5958c645c992132fa43be45f489573ee325"

package nimsuggest:
  provisioning:
    tarball url = NimsuggestArchive,
      sha256 = NimsuggestSha256,
      archiveType = "tar.xz",
      stripComponents = 1,
      executablePath = "bin/nimsuggest",
      packageId = "nimsuggest@" & NimsuggestVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:nimsuggest@" & NimsuggestVersion &
        ":linux-x86_64:sha256:" & NimsuggestSha256,
      version = NimsuggestVersion
