## libmediainfo -- MediaInfoLib, the library that reads the technical and tag
## metadata of audio and video files.
##
## The parser behind the `mediainfo` command-line tool and the file-manager
## and media-player integrations built on it: containers, codecs, streams,
## durations, bit rates and tags. It links ZenLib (`libzen`) and zlib.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It is realized
## from source by `packages/source/libmediainfo`.
##
## MediaArea's Linux x86_64 library archive
## (`MediaInfo_DLL_<version>_Lambda_x86_64.zip`) holds only
## `libmediainfo.so.0`, with ZenLib linked in, and no headers or
## `libmediainfo.pc`. It cannot stand in for this library where a consumer
## compiles against it, so no release-archive realization is pinned.

import repro_project_dsl

package libmediainfo:
  library libMediainfo:
    ## `libmediainfo.so.0`, the `MediaInfo/` and `MediaInfoDLL/` headers
    ## and `libmediainfo.pc`.
    discard
