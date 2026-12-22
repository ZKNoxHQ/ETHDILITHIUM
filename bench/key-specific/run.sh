#!/bin/bash
set -eu
ANVIL=${ANVIL:-node_modules/@foundry-rs/anvil-linux-amd64/bin/anvil}
"$ANVIL" --port "$1" --hardfork osaka --prune-history 5 --silent &
pid=$!
trap 'kill "$pid" || true' EXIT
sleep 1
kill -0 "$pid"
node --max-old-space-size=512 "$2"
