## mesa -- Mesa 3D, the open-source OpenGL, OpenGL ES, EGL and Vulkan
## drivers.
##
## Realization: nixpkgs' `mesa` at the pinned nixpkgs (25.3.1), its `out`
## output. nixpkgs builds Mesa for libglvnd: `out` holds the drivers and the
## vendor libraries libglvnd dispatches to (`libEGL_mesa`, `libGLX_mesa`).
## The `libEGL`, `libGL` and `libGLESv2` a program links against, and their
## headers, are libglvnd's, and `libgbm` is a package of its own;
## `qt6-base`'s realization brings both of those in. The anchor is the EGL
## vendor library, under the soname libglvnd's vendor manifest loads.
##
## The engine adds `mesa >=23.3` to the `buildDeps:` of every recipe that
## declares a `qt6-*` dependency, so a nix-mode build of any Qt consumer
## resolves this interface and realizes Mesa's driver closure (about 1 GiB
## with LLVM). See the README, "KDE Frameworks 6 and Qt 6 in nix mode".
##
## The from-source realization is `packages/source/mesa` (`mesaSource`,
## 24.0.9), which builds Mesa without libglvnd, so its `libEGL`,
## `libGLESv2` and `libgbm` are Mesa's own; it imports this module.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package mesa:
  provisioning:
    nixPackage "nixpkgs#mesa",
      executablePath = "lib/libEGL_mesa.so.0",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
