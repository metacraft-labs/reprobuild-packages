## mosquitto -- the Eclipse Mosquitto MQTT broker (`mosquitto`), its
## `mosquitto_pub`, `mosquitto_sub` and `mosquitto_rr` clients,
## `mosquitto_passwd`, and the `libmosquitto` client library.
##
## Upstream publishes source releases, Windows installers and distribution
## packages, but no Linux archive of prebuilt binaries, so this interface
## has no `tarball` arm. `packages/source/mosquitto` builds it from the
## 2.0.23 release; see its header for why 2.0 rather than 2.1.

import repro_project_dsl

package mosquitto:
  versions:
    "2.0.23":
      sourceRepository = "https://github.com/eclipse-mosquitto/mosquitto"

  executable mosquitto:
    discard

  executable mosquitto_pub:
    discard

  executable mosquitto_sub:
    discard

  executable mosquitto_rr:
    discard

  executable mosquitto_passwd:
    discard

  library libmosquitto:
    discard
