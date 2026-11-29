#!/bin/sh
# Put a committed revision of daemons-n8n into DEST for the n8n image to build from, the way musai-services'
# redmine/fork-src.sh does for the Redmine fork. Run it before `docker compose build n8n`.
#
#   deploy/src.sh ~/musai-services/n8n/daemons-n8n-src          origin/main
#   REV=<commit> deploy/src.sh DEST                              a given commit
#
# Only committed work is built: a working copy's edits never reach the server's image.
set -eu
repo=$(cd "$(dirname "$0")/.." && pwd)
dest=${1:?"usage: deploy/src.sh DEST"}
git -C "$repo" fetch -q origin main
rev=$(git -C "$repo" rev-parse "${REV:-FETCH_HEAD}")
rm -rf "$dest.new"
mkdir -p "$dest.new"
git -C "$repo" archive "$rev" | tar -x -C "$dest.new"
printf 'daemons-n8n %s\n' "$rev" > "$dest.new/REVISION"
rm -rf "$dest"
mv "$dest.new" "$dest"
echo "daemons-n8n-src: $rev"
