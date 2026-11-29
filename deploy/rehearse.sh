#!/bin/sh
# Rehearse an n8n image on a COPY of the live n8n's data before it goes live. The live volume is only read.
#
#   deploy/rehearse.sh                  origin/main
#   REV=<commit> deploy/rehearse.sh     a given commit
#   KEEP=1 deploy/rehearse.sh           leave the rehearsal running afterwards, to look at it (remove it yourself)
#
# The copy runs with NO NETWORK (--network none). Its workflows are active, as the live ones are, so a schedule may
# fire, but nothing it does can reach anything outside the container: no mail, no message, no call to a model.
# What it checks: n8n becomes ready, every node in nodes/ is in the node list n8n writes for its editor, how many
# workflows started, and any error at start-up. Afterwards it removes only what it made (its container, its volume and
# its image), never anything else; it never prunes.
set -eu
repo=$(cd "$(dirname "$0")/.." && pwd)
live_volume=${LIVE_VOLUME:-musai-services_n8n_data}
stamp=$(date +%Y%m%d-%H%M%S)
name="n8n-rehearsal-$stamp"
tmp=$(mktemp -d)
cleanup() {
  if [ "${KEEP:-}" != 1 ]; then
    docker rm -f -v "$name" >/dev/null 2>&1 || true
    docker volume rm "$name" >/dev/null 2>&1 || true
    docker rmi "daemons-n8n:$name" >/dev/null 2>&1 || true
  fi
  rm -rf "$tmp"
}
trap cleanup EXIT

REV=${REV:-} "$repo/deploy/src.sh" "$tmp/src"
docker build -q -t "daemons-n8n:$name" "$tmp/src" >/dev/null
echo "built daemons-n8n:$name ($(cat "$tmp/src/REVISION"))"

# the copy: everything in the live volume; the old custom/ moved aside, as the switch does to the live one
docker volume create "$name" >/dev/null
docker run --rm --user root --entrypoint sh -v "$live_volume:/from:ro" -v "$name:/to" "daemons-n8n:$name" -c \
  'cp -a /from/. /to/ && if [ -d /to/custom ]; then mv /to/custom /to/custom.before-daemons-n8n; fi'
echo "copied $live_volume into $name"

docker run -d --name "$name" --network none -v "$name:/home/node/.n8n" \
  -e N8N_CUSTOM_EXTENSIONS=/opt/daemons-n8n/custom -e N8N_LOG_LEVEL=debug -e N8N_DIAGNOSTICS_ENABLED=false \
  "daemons-n8n:$name" >/dev/null

ready=""
i=0
while [ $i -lt 120 ]; do
  if docker exec "$name" wget -qO- http://127.0.0.1:5678/healthz/readiness 2>/dev/null | grep -q ok; then
    ready=1
    break
  fi
  i=$((i + 1))
  sleep 2
done
if [ -z "$ready" ]; then
  echo "FAIL: n8n did not become ready in four minutes"
  docker logs --tail 40 "$name" 2>&1
  exit 1
fi
echo "ready: n8n $(docker exec "$name" n8n --version 2>/dev/null)"

fail=0
types=/home/node/.cache/n8n/public/types/nodes.json
for f in $(cd "$repo" && find nodes -name '*.node.js' | sort); do
  node=$(grep -m1 -oE "name: '[A-Za-z0-9]+'" "$repo/$f" | cut -d"'" -f2)
  if docker exec "$name" grep -q "\"CUSTOM.$node\"" "$types"; then
    echo "  node CUSTOM.$node: loaded"
  else
    echo "  node CUSTOM.$node: NOT LOADED ($f)"
    fail=1
  fi
done
echo "  workflows started: $(docker logs "$name" 2>&1 | grep -c 'Activated workflow')"
# at debug level each line reads "<time> | <level> | ..."; a copy of a running n8n always carries its crash journal
errors=$(docker logs "$name" 2>&1 | grep -E '\| (error|warn) \|' \
  | grep -viE 'Error tracking disabled|crash-journal|ERR_ERL_|getaddrinfo|ENOTFOUND|EAI_AGAIN|ENETUNREACH|network' || true)
if [ -n "$errors" ]; then
  echo "  errors and warnings at start-up (beyond the network being cut off):"
  echo "$errors" | head -20 | sed 's/^/    /'
fi
if [ "${KEEP:-}" = 1 ]; then
  echo "kept: container, volume and image $name"
fi
[ $fail = 0 ] && echo "REHEARSAL PASSED" || { echo "REHEARSAL FAILED"; exit 1; }
