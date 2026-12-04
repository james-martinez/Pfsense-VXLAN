#!/bin/sh
# Regenerate the System_Patches unified diff from the repo's .orig (base)
# and patched files. Output format matches the checked-in patch exactly:
# plain ---/+++ headers with a/ b/ prefixes (Path Strip Count 1), 3-line
# context, files in the order listed below. New files diff from /dev/null.
#
# Usage (from repo root):
#   ./scripts/make_patch.sh > vxlan-<version>.patch
#
# The version stamp in the output filename is up to the caller; this script
# only emits the diff on stdout so it can be verified with diff/git first.

set -eu

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE:-$0}")/.." && pwd)"
cd "$REPO_DIR"

# Files that exist in base pfSense and are modified by the patch.
MODIFIED="
etc/inc/interfaces.inc
etc/inc/interfaces_fast.inc
etc/inc/util.inc
etc/rc.newwanip
usr/local/www/interfaces_assign.php
usr/local/www/interfaces_bridge.php
usr/local/www/interfaces_gif.php
usr/local/www/interfaces_gre.php
usr/local/www/interfaces_groups.php
usr/local/www/interfaces_lagg.php
usr/local/www/interfaces_ppps.php
usr/local/www/interfaces_qinq.php
usr/local/www/interfaces_vlan.php
usr/local/www/interfaces_vlan_edit.php
usr/local/www/interfaces_wireless.php
"

# Files the patch adds (no .orig, diffed against /dev/null).
ADDED="
usr/local/www/interfaces_vxlan.php
usr/local/www/interfaces_vxlan_edit.php
"

for f in $MODIFIED; do
  if [ ! -f "$f.orig" ]; then
    echo "ERROR: missing base file $f.orig" >&2
    exit 1
  fi
  # diff exits 1 when files differ (normal); only exit 2 is a real error.
  diff -u --label "a/$f" --label "b/$f" "$f.orig" "$f" || [ $? -eq 1 ]
done

for f in $ADDED; do
  if [ ! -f "$f" ]; then
    echo "ERROR: missing added file $f" >&2
    exit 1
  fi
  diff -u --label /dev/null --label "b/$f" /dev/null "$f" || [ $? -eq 1 ]
done
