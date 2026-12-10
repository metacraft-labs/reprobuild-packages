## ``aspell-en`` -- the English dictionaries for GNU Aspell
## (``aspell6-en`` 2026.02.25-0: en_US, en_GB -ise/-ize, en_CA, en_AU and
## their variants), compiled from the upstream word lists.
##
## The tarball carries compressed word lists (``*.cwl``), the ``*.multi``
## and ``*.alias`` files that name each dictionary, and the language data
## (``en.dat``, ``en_affix.dat``, ``en_phonet.dat``). The build decompresses
## each list with ``prezip-bin`` and compiles it to a ``.rws`` with
## ``aspell create master``, so this package builds with the catalog's
## ``aspell``; install copies the ``.rws``, ``.multi``, ``.alias`` and data
## files into ``/usr/lib/aspell-0.60``, the directory that ``aspell``
## recipe compiles in.
##
## Upstream's ``configure`` is not autoconf: it asks the ``aspell`` on PATH
## for its dictionary and data directories and writes their values, with
## ``which``'s paths to ``aspell`` and ``prezip-bin``, above a copy of
## ``Makefile.pre``. This recipe writes the same ``Makefile`` without
## running it: ``Makefile.pre`` copied as is and the directories passed as
## ``make`` variables. That keeps the host's ``aspell`` configuration out
## of the build and makes the install directory explicit, which is also
## what Spack's ``AspellDictPackage`` does (it rewrites ``dictdir`` and
## ``datadir``) and what Nixpkgs' ``buildOfficialDict`` does (it sets them
## in ``makeFlags``).
##
## Licence (from the tarball's ``Copyright``): the SCOWL permissive notice
## (Kevin Atkinson), a similar notice for the Australian data, and the
## Ispell BSD-style licence for the affix file; Nixpkgs records it as
## ``free``/``publicDomain``/``bsdOriginalUC``.
##
## Digest: the SHA-256 of the bytes downloaded from ftp.gnu.org when this
## recipe was written (2026-12-10). GNU publishes only a detached signature
## here, made with a key that is not in the GNU keyring, so it was not
## verified; Nixpkgs records the same digest.
##
## Build verification: built in the cloud sandbox (V2) only if the commit
## that adds this recipe says so; otherwise not built.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  AspellEnVersion* = "2026.02.25-0"
  AspellEnSourceUrl* =
    "https://ftp.gnu.org/gnu/aspell/dict/en/aspell6-en-" & AspellEnVersion &
      ".tar.bz2"
  AspellEnSourceHash* =
    "77a5cb437c45d1115f3b593802c20651d8c93803ed1073278dc1a1240016f10d"
  AspellEnSourceRepository* = "https://github.com/en-wl/wordlist"
  AspellEnDictDir* = "/usr/lib/aspell-0.60"
    ## The ``aspell`` recipe's dictionary and data directory.
  AspellEnMakeVars* = [
    "ASPELL=aspell",
    "PREZIP=prezip-bin",
    "dictdir=" & AspellEnDictDir,
    "datadir=" & AspellEnDictDir,
  ]
  AspellEnMakefilePatch* = "cp src/Makefile.pre src/Makefile"
  AspellEnNativeBuildDeps* = [
    "make",
    "aspell >=0.60",
  ]

package aspellEnSource:
  versions:
    "2026.02.25-0":
      sourceRevision = AspellEnVersion
      sourceUrl = AspellEnSourceUrl
      sourceRepository = AspellEnSourceRepository

  fetch:
    url: AspellEnSourceUrl
    sha256: AspellEnSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## `prezip-bin` decompresses the word lists and `aspell create master`
    ## compiles them; the `.rws` format is aspell 0.60's.
    "aspell >=0.60"

  buildDeps:
    discard

  config:
    discard

  files aspellEnDicts:
    ## The compiled `en*.rws` dictionaries, the `*.multi` and `*.alias`
    ## files and the `en` language data, under `lib/aspell-0.60`.
    discard

  build:
    setCurrentOwningPackageOverride("aspellEnSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @AspellEnMakeVars,
        skipConfigure = true,
        srcPatches = @[AspellEnMakefilePatch])
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## The dictionaries are only read by aspell 0.60.
    "aspell >=0.60"
