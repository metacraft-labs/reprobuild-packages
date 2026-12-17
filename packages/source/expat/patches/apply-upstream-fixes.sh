#!/bin/sh
# Apply the pinned upstream libexpat fixes to an expat 2.11.0 source tree.
#
# usage: sh apply-upstream-fixes.sh <patches dir> <expat source root>
#
# Fails closed: every patch file and post-checks.tsv must match their pinned
# sha256; every file the patches touch must be byte-identical to expat 2.11.0
# (or, when the configure step runs again on a tree this script already
# patched, byte-identical to the patched result, in which case nothing is
# applied twice); each post-check line (post-checks.tsv: patch, file, count
# in 2.11.0, count after patching, line) must occur exactly its "before"
# count before patching and its "after" count after; every hunk must apply
# (`git apply`, no fuzz); every patched file's sha256 is verified after.
#
# git runs without inherited repository or configuration variables, with
# GIT_CEILING_DIRECTORIES stopping discovery above the source tree, so it
# takes paths relative to the source root, as patch(1) does. A source path
# containing ':' cannot be a ceiling entry, so it is refused.
set -eu

patches=$(cd "$1" && pwd -P)
src=$(cd "$2" && pwd -P)

say() { printf 'expat upstream fixes: %s\n' "$*" >&2; }
die() { say "$*"; exit 1; }

case $src in
  *:*) die "source path contains ':', which git cannot take as a ceiling: $src" ;;
esac
src_parent=${src%/*}
[ -n "$src_parent" ] || src_parent=/

# Patch files, applied in this order, and the post-check list (sha256, name).
patch_list='
dda692d0a7cd5a8458fdb53ac60d5868c8a2c9b6a169ea378e4ff058a173b820  01-expat-pr1534-e263ba0223b8.patch
40ec9ecbcc6b826cacffc73f8ce64aced1d0552314238f6381813049756a3d85  02-expat-pr1537-ae1ada35c871.patch
ddc8e1b78d4c6d426c2165d943125f575960ed4f3453d2c3e9e8801ff8fd51fb  03-expat-pr1542-506dc1424afc.patch
6e123e27ca30f0cb2ce7859850a3f129f96dd9759aed3aa25dc9aeb7c42b3e65  04-expat-pr1535-d6febd894fd9.patch
22aa88fb01a88d97f6c8dc62dd21b2594a1a436b36be9b02e9d95b3fcd2b26e9  05-expat-pr1545-c878885fe8fb.patch
66a116a334f50354cf654bf39ee764a12e21981866c07af7233f4d0696669603  06-expat-pr1545-c878885fe8fb-tests-reanchored.patch
1692d676d698b12cde22ca9a43daae7b4c44e5e66117ce0741fb1a7fcf5fe5fa  07-expat-pr1543-ed7fd9b9f5f6.patch
90c8d236fff596014b3776078c49e5f5fbb5489eb1327690f17028b7e9c11ad5  08-expat-pr1531-d1ad6236463e.patch
267530f4cccfcd6f525bc6f96d19c89f99490fc24f70dafae9797e7e407e1206  09-expat-pr1558-c50efcc773af.patch
fa23928daaa1b6f633c62bae067476d15b743f6e2bf2359b1c5c57aef8f16054  10-expat-pr1582-91590ace724e.patch
ca165d55266fcd388ffb2834a2ab5f37c1bc29ea7c3f60ccf30ea7ba871f9de9  11-expat-pr1575-d2fde09e5503.patch
4c9731710931f90a7f4090fd1abe71b83047056e16a0f74e6050c131a954010f  12-expat-pr1531-d1ad6236463e-tests.patch
11d9721a73c7fda0a85256f715643234363686c4994e596ff9f8b95e2f9c166c  13-expat-pr1558-c50efcc773af-tests-reanchored.patch
e19d87f6177ed4e08294653fd1cbfa4fea63dcd888e822b9ac902e0665b9ced9  14-expat-pr1575-d2fde09e5503-tests-reanchored.patch
'
post_checks_sha=c35c573bb5f5b683aed90625c913b3ef10cada8740b0e40c645355e8ecb8ebce

# Files the patches touch: expat 2.11.0 sha256, patched sha256, path.
file_list='
9fb20afd85f627248e637f150f5f1031bdaaed2ec3b96fd1c99d56a02fda74d9 45336d5e1e77327d3d48819526644e8973ee19617c0f074826deaaecf2682f38 lib/xmlparse.c
8dfdb5b7d0392391e74cd9cdb74455fcbebfdcfa75c5d7c6ac59fb5855af31fe 41185ef1d20a472aebf2dd221453e1d5b9781aea3a980f331ee2def41cb95bb7 lib/expat.h
ed3546fec0e33f14a99c95753357becfaec7c577965dc442d1cefd437acc5e92 a932c25aeec55bb2d3a0e714739d89380c0c0f2b3452063466ad51441d89c4e1 lib/entities.h
4d2a204c94285b0c459397619acfca5a8f5d690fbd8f419ac45879074e6afebd 09c5165725280b1e286527701a16406e493855406f41e957b201c5c906564500 lib/random_dev_urandom.c
2497fc66434dd9c6824689ec7dfdbd51ff3d819b24fc498cf837b668d86e4ab0 947678efec8a0fca19da0224031db52824836f80980a137a6956a618c08e7699 tests/basic_tests.c
46f513837611c15cd97b8998abdc1c7b90f1faea0a8533f384b23c0109cf8ee7 77e2cef888b323ddb99e5dd078fc9edb677f65d2fc3972789d002183bb0598ee tests/misc_tests.c
'

file_sha() { sha256sum "$1" | { read -r sum _; printf '%s' "$sum"; }; }
tab=$(printf '\t')

# 1. The patch files and the post-check list are the pinned ones.
printf '%s\n' "$patch_list" | while read -r sum name; do
  [ -n "$name" ] || continue
  [ -f "$patches/$name" ] || die "missing patch $name"
  [ "$(file_sha "$patches/$name")" = "$sum" ] || die "patch $name does not match its pinned sha256"
done
[ "$(file_sha "$patches/post-checks.tsv")" = "$post_checks_sha" ] ||
  die "post-checks.tsv does not match its pinned sha256"

# 2. The source tree is expat 2.11.0, or already patched by this script.
state=
for want in pristine patched; do
  ok=yes
  for line in $(printf '%s\n' "$file_list" | while read -r p q f; do
                  [ -n "$f" ] || continue
                  if [ "$want" = pristine ]; then s=$p; else s=$q; fi
                  printf '%s:%s\n' "$s" "$f"
                done); do
    s=${line%%:*}; f=${line#*:}
    [ -f "$src/$f" ] || die "missing source file $f"
    [ "$(file_sha "$src/$f")" = "$s" ] || { ok=no; break; }
  done
  if [ "$ok" = yes ]; then state=$want; break; fi
done
case $state in
  patched) say "already applied to this tree (patched sha256s match)"; exit 0 ;;
  pristine) ;;
  *) die "the tree is neither the pinned 2.11.0 release nor the fully patched tree (a different base release, or a partly applied earlier run): re-extract the source, or drop or rebase these patches" ;;
esac

line_count() { grep -cxF -- "$1" "$2" || true; }

# 3. Each post-check line occurs its "before" count before patching (0 for
#    a line the patch adds: more means the base already carries the fix).
while IFS=$tab read -r name f before after l; do
  n=$(line_count "$l" "$src/$f")
  [ "$n" = "$before" ] ||
    die "post-check line of $name occurs $n times in pristine $f, expected $before: the base already carries this fix, or the list is stale"
done < "$patches/post-checks.tsv"

# 4. Apply, in order.
printf '%s\n' "$patch_list" | while read -r sum name; do
  [ -n "$name" ] || continue
  say "applying $name"
  ( unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY \
      GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_COMMON_DIR GIT_NAMESPACE \
      GIT_CONFIG_PARAMETERS GIT_CONFIG GIT_CONFIG_SYSTEM
    # GIT_CONFIG_KEY_<n>/VALUE_<n> are read only up to GIT_CONFIG_COUNT.
    GIT_CONFIG_COUNT=0 GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
    GIT_CEILING_DIRECTORIES=$src_parent
    export GIT_CONFIG_COUNT GIT_CONFIG_NOSYSTEM GIT_CONFIG_GLOBAL GIT_CEILING_DIRECTORIES
    cd "$src"
    git apply -p2 --verbose "$patches/$name" )
done

# 5. Every post-check line is present, and every patched file is the pinned result.
while IFS=$tab read -r name f before after l; do
  n=$(line_count "$l" "$src/$f")
  [ "$n" = "$after" ] ||
    die "post-check line of $name occurs $n times in $f after patching, expected $after"
done < "$patches/post-checks.tsv"
printf '%s\n' "$file_list" | while read -r p q f; do
  [ -n "$f" ] || continue
  [ "$(file_sha "$src/$f")" = "$q" ] || die "patched $f does not match its pinned sha256"
done
say "applied and verified"
