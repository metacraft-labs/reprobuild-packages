## mediainfo -- MediaArea's command-line tool that reports the technical and
## tag metadata of audio and video files.
##
## `mediainfo <file>` prints the container, every stream's codec, duration,
## bit rate, frame rate, sample rate and channel layout, and the file's
## tags, as text or as JSON, XML or other structured output. It is the
## command-line front end of MediaInfoLib (`libmediainfo`).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It is realized
## from source by `packages/source/mediainfo`, against a MediaInfoLib built
## without network support. No release-archive realization is pinned.

import repro_project_dsl

package mediainfo:
  executable mediainfo:
    ## `mediainfo [options] <file>...`: report the metadata of media files.
    discard
