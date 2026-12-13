## KDE Frameworks 6 and Qt 6 in nix mode: one package, two realizations.
##
## Each package below is built from source by its recipe under
## `packages/source/<name>` and realized from nixpkgs by its public
## interface under `packages/interfaces/<name>`. A KDE recipe in this catalog
## names its dependencies by those public names, and the engine resolves such
## a name to the sibling recipe directory (`../<name>`) before it looks in
## the catalog. The sibling's module defines the private `<name>Source`
## package, so the public interface, and with it the Nix realization, reaches
## that recipe's compile only because the source recipe imports it.
##
## So what has to hold, and what these cases check, is:
##
## - importing the source recipe alone registers the public package, once;
## - its one Nix realization is the expected nixpkgs attribute and outputs at
##   the pinned nixpkgs, anchored on the file a consumer's build finds;
## - reprobuild's bundled stdlib does not claim the name, which it would
##   resolve before this catalog for a consumer outside it.
##
## The anchors were checked against the pinned nixpkgs' builds. That needs
## Nix and the binary cache, so it is not repeated here.

import std/[sequtils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

# The source recipes, and only those: each brings its interface in itself.
import "../packages/source/extra-cmake-modules/repro" as extraCmakeModulesRecipe
import "../packages/source/qt6-base/repro" as qt6BaseRecipe
import ../packages/source/libxkbcommon/repro as libxkbcommonRecipe
import ../packages/source/mesa/repro as mesaRecipe
import ../packages/source/kauth/repro as kauthRecipe
import ../packages/source/kcmutils/repro as kcmutilsRecipe
import ../packages/source/kconfig/repro as kconfigRecipe
import ../packages/source/kcoreaddons/repro as kcoreaddonsRecipe
import ../packages/source/kdeclarative/repro as kdeclarativeRecipe
import ../packages/source/kded/repro as kdedRecipe
import ../packages/source/kglobalaccel/repro as kglobalaccelRecipe
import ../packages/source/ki18n/repro as ki18nRecipe
import ../packages/source/kidletime/repro as kidletimeRecipe
import ../packages/source/kio/repro as kioRecipe
import ../packages/source/kirigami/repro as kirigamiRecipe
import ../packages/source/kitemmodels/repro as kitemmodelsRecipe
import ../packages/source/knewstuff/repro as knewstuffRecipe
import ../packages/source/knotifications/repro as knotificationsRecipe
import ../packages/source/kpackage/repro as kpackageRecipe
import ../packages/source/kservice/repro as kserviceRecipe
import ../packages/source/ksolid/repro as ksolidRecipe
import ../packages/source/ksvg/repro as ksvgRecipe
import ../packages/source/kwidgetsaddons/repro as kwidgetsaddonsRecipe
import ../packages/source/kxmlgui/repro as kxmlguiRecipe
import "../packages/source/syntax-highlighting/repro" as syntaxHighlightingRecipe

type Realization = object
  name: string           ## the public package, and its recipe's directory
  sourcePackage: string  ## the recipe's private package identity
  selector: string
  anchor: string

proc framework(name, attr, cmakePackage, sourcePackage: string): Realization =
  ## A KDE framework: nixpkgs' KDE builder moves the CMake package and the
  ## headers to `dev` and keeps the libraries, and the tools the CMake
  ## targets name, in `out`. A consumer needs both, and finds the framework
  ## through the CMake package's config file.
  Realization(name: name, sourcePackage: sourcePackage,
    selector: "nixpkgs#kdePackages." & attr & "^out,dev",
    anchor: "lib/cmake/" & cmakePackage & "/" & cmakePackage & "Config.cmake")

let realizations = @[
  Realization(name: "extra-cmake-modules",
    sourcePackage: "extraCmakeModulesSource",
    selector: "nixpkgs#kdePackages.extra-cmake-modules",
    anchor: "share/ECM/cmake/ECMConfig.cmake"),
  # Qt keeps its CMake packages in `out`; `dev` lists what they find.
  Realization(name: "qt6-base", sourcePackage: "qt6BaseSource",
    selector: "nixpkgs#qt6.qtbase^out,dev",
    anchor: "lib/cmake/Qt6/Qt6Config.cmake"),
  Realization(name: "libxkbcommon", sourcePackage: "libxkbcommonSource",
    selector: "nixpkgs#libxkbcommon^out,dev",
    anchor: "include/xkbcommon/xkbcommon.h"),
  Realization(name: "mesa", sourcePackage: "mesaSource",
    selector: "nixpkgs#mesa", anchor: "lib/libEGL_mesa.so.0"),
  framework("kauth", "kauth", "KF6Auth", "kauthSource"),
  framework("kcmutils", "kcmutils", "KF6KCMUtils", "kcmutilsSource"),
  framework("kconfig", "kconfig", "KF6Config", "kconfigSource"),
  framework("kcoreaddons", "kcoreaddons", "KF6CoreAddons",
    "kcoreaddonsSource"),
  framework("kdeclarative", "kdeclarative", "KF6Declarative",
    "kdeclarativeSource"),
  framework("kded", "kded", "KF6KDED", "kdedSource"),
  framework("kglobalaccel", "kglobalaccel", "KF6GlobalAccel",
    "kglobalaccelSource"),
  framework("ki18n", "ki18n", "KF6I18n", "ki18nSource"),
  framework("kidletime", "kidletime", "KF6IdleTime", "kidletimeSource"),
  framework("kio", "kio", "KF6KIO", "kioSource"),
  # `kdePackages.kirigami` is a wrapper that only propagates this build.
  framework("kirigami", "kirigami.unwrapped", "KF6Kirigami",
    "kirigamiSource"),
  framework("kitemmodels", "kitemmodels", "KF6ItemModels",
    "kitemmodelsSource"),
  framework("knewstuff", "knewstuff", "KF6NewStuff", "knewstuffSource"),
  framework("knotifications", "knotifications", "KF6Notifications",
    "knotificationsSource"),
  framework("kpackage", "kpackage", "KF6Package", "kpackageSource"),
  framework("kservice", "kservice", "KF6Service", "kserviceSource"),
  # The catalog's `ksolid` is upstream's and nixpkgs' `solid`.
  framework("ksolid", "solid", "KF6Solid", "ksolidSource"),
  framework("ksvg", "ksvg", "KF6Svg", "ksvgSource"),
  framework("kwidgetsaddons", "kwidgetsaddons", "KF6WidgetsAddons",
    "kwidgetsaddonsSource"),
  framework("kxmlgui", "kxmlgui", "KF6XmlGui", "kxmlguiSource"),
  framework("syntax-highlighting", "syntax-highlighting",
    "KF6SyntaxHighlighting", "syntaxHighlightingSource"),
]

proc registered(name: string): seq[PackageDef] =
  registeredPackages().filterIt(it.packageName == name)

suite "KDE Frameworks 6 and Qt 6 realized by Nix":
  test "importing a source recipe registers its public package once":
    # Twice would mean a second definition, from reprobuild's stdlib or
    # another module, and the engine merges the Nix arms of every package of
    # one name and takes the first.
    for r in realizations:
      checkpoint(r.name)
      check registered(r.name).len == 1
      check registeredVersions(r.sourcePackage).len > 0

  test "the Nix realization is the pinned nixpkgs attribute and its anchor":
    for r in realizations:
      checkpoint(r.name)
      let found = registered(r.name)
      require found.len == 1
      let arms = found[0].nixProvisioning
      require arms.len == 1
      check arms[0].selector == r.selector
      check arms[0].executablePath == r.anchor
      check arms[0].nixpkgsRev == CanonicalNixpkgsRev
      check arms[0].nixpkgsNarHash == CanonicalNixpkgsNarHash
      check arms[0].expressionFile.len == 0

  test "reprobuild's bundled stdlib does not claim any of the names":
    for r in realizations:
      checkpoint(r.name)
      check not isBundledStdlibSelector(r.name)
