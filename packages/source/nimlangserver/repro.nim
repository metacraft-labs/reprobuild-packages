## ``nimlangserver`` -- the Nim language server (nim-lang/langserver), built
## from upstream's v1.18.0 tag, its latest release. A source realization of
## the existing ``nimlangserver`` identity, not a new package.
##
## Sources, each the GitHub archive of one commit:
##
## * langserver at the commit tag ``v1.18.0`` names;
## * every package of the tag's ``nimble.lock``, at its locked revision,
##   each one directory under ``deps/`` with its source directory on the
##   search path (no nimble runs; upstream's ``config.nims`` already passes
##   ``--noNimblePath``);
## * the two C trees the lock's packages carry as git submodules, which
##   GitHub's archives leave out: BearSSL (``status-im/BearSSL``) in
##   nim-bearssl and zlib (``madler/zlib``) in nim-zlib, at the commits those
##   packages record. Both are compiled in; nothing links a system TLS or
##   zlib library. (Nixpkgs fetches these two with ``fetchSubmodules``.)
##
## Upstream publishes no checksums for these archives. Each sha256 was
## computed locally over the archive bytes, which were reproduced from the
## pinned commit with ``git archive`` and ``gzip -cn``, GitHub's archive
## format, because GitHub's archive endpoint refused downloads from the
## sandbox this recipe was written in; the same method reproduced the
## published digests of four other GitHub archives. Built in the cloud
## sandbox (V2): a path-mode build and a smoke run (``--version`` and an LSP
## ``initialize``), with Nim 2.2.12.
##
## It is compiled by Nim 2.2, at least the 2.2.12 its ``.nimble`` asks for
## and its lock pins, not by the catalog's Nim fork: the fork's 2.3.1
## compiler stops on ``ls.nim`` with an internal error ("yield in expr not
## lowered").
##
## The compile reads upstream's ``nim.cfg``, ``config.nims`` and
## ``nimlangserver.nims`` beside the entry point (``--threads:on``, the
## chronicles settings, ``-d:asyncBackend=none``). ``nimlangserver
## --version`` prints ``1.18.0``, read from the ``.nimble`` file at compile
## time. At run time it starts ``nimsuggest`` (from a project's ``nimble
## dump``, else from PATH) once a document opens, and runs ``nim --version``;
## the profile provides both. Nixpkgs packages v1.14.0 the same way from its
## own lock file, with ``doCheck = false``; Spack has no package for it.

import repro_project_dsl
import repro_dsl_stdlib/operations/pinned_fetch

import ../nim_program_source

const
  NimlangserverVersion* = "1.18.0"
  NimlangserverRevision* = "e70b7cd12718b0a8760c1093a55753b5374da6b4"
    ## The commit tag ``v1.18.0`` names.

proc locked(name, repository, commit, sha256, dest, searchPath: string):
    NimSourceArchive =
  NimSourceArchive(archive: githubCommitArchive(name, repository, commit,
    sha256), dest: dest, searchPath: searchPath)

const NimlangserverProgram* = NimProgram(
  package: "nimlangserverSource",
  sourcesId: "nimlangserver",
  archives: @[
    NimSourceArchive(archive: githubCommitArchive("langserver",
      "nim-lang/langserver", NimlangserverRevision,
      "78a3f1150620eb59def805b9a3e30bd6f5bccad23d00431511ebc14f823c0370")),
    locked("unittest2", "status-im/nim-unittest2",
      "26f2ef3ae0ec72a2a75bfe557e02e88f6a31c189",
      "25db45831b6ec222e1b6064b6e4cdb5112c714c1a66340333d79854ca718b371",
      "deps/unittest2", "deps/unittest2"),
    locked("bearssl", "status-im/nim-bearssl",
      "7c307026d4d86dc560880c6fa716f5e626ff7fc2",
      "30f16222fb7148c687e7e143b27ff2386a276737bc2c94c239a74161455af613",
      "deps/bearssl", "deps/bearssl"),
    locked("bearssl-csources", "status-im/BearSSL",
      "7bea48e5e850ab4cafbe68d3765cdaba13a86d6f",
      "8f02ff853b88477a760df9c963a3feea8fa057328f50ebdb94a7be6886b862cd",
      "deps/bearssl/bearssl/csources", ""),
    locked("intops", "iftech/nim-intops",
      "ade5d78d60124d1fd50d2109c5eb9416ed147231",
      "14eed1198acc69f379980f7d1f28a289ef7d47ce1380a8b9619b22bb33fb9097",
      "deps/intops", "deps/intops/src"),
    locked("results", "arnetheduck/nim-results",
      "df8113dda4c2d74d460a8fa98252b0b771bf1f27",
      "52d47bd4b63d5181d6934330774af1fa75f1607d98cc67cb6f4b882a37dcf187",
      "deps/results", "deps/results"),
    locked("stew", "status-im/nim-stew",
      "4382b18f04b3c43c8409bfcd6b62063773b2bbaa",
      "71b3980612973ca713eaa516580638a40922fee95939c033b12ff45815c48c85",
      "deps/stew", "deps/stew"),
    locked("testutils", "status-im/nim-testutils",
      "74588b8b55d116ca057431ae3a0ca359e0825fcd",
      "a4072ec9a5eea77ea127e207d80e9cbfb4e9f64a536bd5f30930ccb6fb1a1588",
      "deps/testutils", "deps/testutils"),
    locked("zlib", "status-im/nim-zlib",
      "c9e64574438e69f3dd9b64da048f9fffc89e2809",
      "e21cecf7d0c841ce1bd1924addc2ac40cb6e16aad51cffd357928fc444332580",
      "deps/zlib", "deps/zlib"),
    locked("zlib-csources", "madler/zlib",
      "da607da739fa6047df13e66a2af6b8bec7c2a498",
      "b9258cf6254e7f7c37f1cd61dba943a1c5ea3cff5718c789834dac359094f5f7",
      "deps/zlib/zlib/csources", ""),
    locked("httputils", "status-im/nim-http-utils",
      "a9ca86095e262251d8ebafa1c6504fd476c41e43",
      "b0c2e45426f182efeb806bc0ffc2aaf6ab4ce5fb303d7f23d8adc48fd6227b62",
      "deps/httputils", "deps/httputils"),
    locked("chronos", "status-im/nim-chronos",
      "447b3fd8ae0619e847bff46d823d56779e21851b",
      "f1ab30257cc3b6c4b050354543ee6d045bf6a4ea261969ec2e0d0464628d785a",
      "deps/chronos", "deps/chronos"),
    locked("faststreams", "status-im/nim-faststreams",
      "50889cd16ec8771106cdd0eeea460039e8571e06",
      "67a173f1e5a6cabd59365d07926530e244af3ed86b3897acc1a48f97fcccf0f1",
      "deps/faststreams", "deps/faststreams"),
    locked("serialization", "status-im/nim-serialization",
      "4092500cea76154576539371709ae801afbd2a9d",
      "2309c7cee8169bed2f68be934a291f082f0b211a6edcc8d80e688a43a6b34464",
      "deps/serialization", "deps/serialization"),
    locked("json_serialization", "status-im/nim-json-serialization",
      "c343b0e243d9e17e2c40f3a8a24340f7c4a71d44",
      "4c17f25ad61c670777592dec17b5f8abf1b0b241376600dea5143c266b74fcd1",
      "deps/json_serialization", "deps/json_serialization"),
    locked("chronicles", "status-im/nim-chronicles",
      "27ec507429a4eb81edc20f28292ee8ec420be05b",
      "76c9b2e83e2787365556134dc33d3980bfcc62dd45610c6114552aa73612f8e6",
      "deps/chronicles", "deps/chronicles"),
    locked("stint", "status-im/nim-stint",
      "273fcdfa8dce4ceb975b383ffafe5e79e82766e2",
      "ba8ae9caf07e050a6b6f2fdd91653f798f9e67b445051dc869d75cdb099ca253",
      "deps/stint", "deps/stint"),
    locked("unicodedb", "nitely/nim-unicodedb",
      "66f2458710dc641dd4640368f9483c8a0ec70561",
      "e44f6f8732b7254c24a99d45d8806f7195ba51c0db7314b382f9d66b1422b78a",
      "deps/unicodedb", "deps/unicodedb/src"),
    locked("regex", "nitely/nim-regex",
      "4593305ed1e49731fc75af1dc572dd2559aad19c",
      "3f8b2ef3892bb2d8cc1c44943c31b942e707b77401d24c992ab1b87d38baea9f",
      "deps/regex", "deps/regex/src"),
    locked("with", "zevv/with",
      "bd36a44410dd8365649e425ccade817178628e12",
      "d20ccc6d27ee2d257e054b443ab68599b54a77c69f2969a365af639792d3f87c",
      "deps/with", "deps/with"),
    locked("nimcrypto", "cheatfate/nimcrypto",
      "b3dbc9c4d08e58c5b7bfad6dc7ef2ee52f2f4c08",
      "f87852f489d77043fc1994b410b8a544a59b5c50a3559ebea21c06bb0d0a9f63",
      "deps/nimcrypto", "deps/nimcrypto"),
    locked("websock", "status-im/nim-websock",
      "387a8eb7e961e8fdd3b1a717d36bc53b55e4dc5d",
      "329ae22c25aa389995574659ae02cf681624212ff9770f41f276ed49455e7775",
      "deps/websock", "deps/websock"),
    locked("json_rpc", "status-im/nim-json-rpc",
      "e00ae937ed3c35ca65dd2b674eebb9b4a31c19cc",
      "426710c5c7d0adbeb503548f529edade25cb223a5d29d59d04b7bbd1424333ea",
      "deps/json_rpc", "deps/json_rpc"),
  ],
  entries: @[NimEntryPoint(source: "nimlangserver.nim",
    binary: "nimlangserver")])

package nimlangserverSource:
  versions:
    "1.18.0":
      sourceRevision = NimlangserverRevision
      sourceUrl = NimlangserverProgram.archives[0].archive.url
      sourceRepository = "https://github.com/nim-lang/langserver"

  nativeBuildDeps:
    ## Nim 2.2, at least the 2.2.12 its `.nimble` asks for and its lock
    ## pins; not the 2.3 fork, whose compiler stops on `ls.nim` with an
    ## internal error ("yield in expr not lowered").
    "nim >=2.2.12 <2.3"
    "gcc >=11"
    ## The fetch and compile edges are `sh -c` programs.
    "sh"
    "cp"
    "mkdir"
    "rm"
    ## What the pinned fetches run (`operations/pinned_fetch`).
    "curl"
    "sha256sum"
    "tar"
    "gzip"
    "mv"

  config:
    discard

  executable nimlangserver:
    discard

  build:
    setCurrentOwningPackageOverride("nimlangserverSource")
    try:
      emitNimProgramBuild(NimlangserverProgram, [])
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## It runs `nim --version` and starts `nimsuggest`.
    "nim"
