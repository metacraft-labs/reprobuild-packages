## spotify-player -- spotify-player, a terminal Spotify client
## (aome510/spotify-player).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere; nixpkgs
## names it `spotify-player`, and its command is `spotify_player`. The
## catalog's `spotify` is the vendor's desktop client; this is a separate
## program. Besides the release archive below,
## `packages/source/spotify-player` builds the same version from its crate.
##
## The release asset is upstream's own for 0.25.2, as its `cd.yml` workflow
## names it: `spotify_player-x86_64-unknown-linux-gnu.tar.gz`, holding
## `./spotify_player` at its root, so nothing is stripped. Upstream builds
## it with the crate's default features (rodio audio, media control), and
## it is linked dynamically: it loads `libasound.so.2`, `libdbus-1.so.3`,
## `libssl.so.3` and `libcrypto.so.3` from the host. Only the Linux x86_64
## asset is pinned here.
##
## The SHA-256 below is upstream's own: the `.sha256` file published beside
## the asset, which equals the SHA-256 of the asset downloaded on
## 2026-12-10. The executable was inspected, not run.

import repro_project_dsl

const
  SpotifyPlayerVersion = "0.25.2"
  SpotifyPlayerBase =
    "https://github.com/aome510/spotify-player/releases/download/v" &
    SpotifyPlayerVersion & "/spotify_player-"

package `spotify-player`:
  provisioning:
    tarball url = SpotifyPlayerBase & "x86_64-unknown-linux-gnu.tar.gz",
      sha256 = "08b572e0ec4b93418ade1d99703dbd0d2bdd14061babd36ea001153d749a1f4c",
      archiveType = "tar.gz",
      executablePath = "spotify_player",
      packageId = "spotify-player@" & SpotifyPlayerVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:spotify-player@" & SpotifyPlayerVersion &
        ":linux-x86_64:sha256:08b572e0ec4b93418ade1d99703dbd0d2bdd14061babd36ea001153d749a1f4c",
      version = SpotifyPlayerVersion
