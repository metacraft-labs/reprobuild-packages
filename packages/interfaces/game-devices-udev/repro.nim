## game-devices-udev -- udev rules that give the user at the seat access to
## game controllers (Steam, PlayStation, Nintendo, 8BitDo and others) over
## USB and Bluetooth.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It is data:
## rules files for the udev rules directory, which tag the controllers'
## device nodes, and `/dev/uinput` for virtual controllers, `uaccess` so
## that logind (or elogind) grants the active seat's user access. Loading
## the `uinput` module stays with the image. The rules take effect only
## where the system's udev reads them (an image's rules directory), not
## from a user profile. The source recipe is `packages/source/game-devices-udev`;
## nixpkgs packages the same rules as `game-devices-udev-rules`. No archive
## arm: upstream publishes no binary.

import repro_project_dsl

package `game-devices-udev`:
  discard
