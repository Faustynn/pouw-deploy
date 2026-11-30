#!/usr/bin/env bash
# Starts a new devnet: a new genesis, the nodes, the light node and the indexer
# database from scratch. Run it in the checkout of the network to reset: on the
# server ~/pouw/pouw-deploy-dev (the dev network) or ~/pouw/pouw-deploy (staging):
#
#   ./scripts/devnet-reset.sh
#
# Needed when the genesis changes: devnet/chainspec.json was updated (e.g. after
# pouw-node/chainspec/devnet.json changed), or the chain should start over.
# A node refuses its database under another genesis, and the indexer stops
# syncing a chain that shares no block with its database ("not even the
# genesis"). Monitoring, Grafana and Jenkins keep their data, the dumps of the
# old database stay in BACKUP_DIR.
set -euo pipefail

cd "$(dirname "$0")/.."
# The compose project of this checkout, as docker compose sees it (the
# environment, .env, compose.yml): pouw on staging, pouw-dev in the checkout of
# the dev network. Its volumes are removed by name below, so it is never
# guessed: COMPOSE_PROJECT_NAME is only in .env there, and a default of pouw
# made a reset of the dev network go for the volumes of staging (30 Nov).
project="$(docker compose config --format json | grep -m1 -oE '"name": *"[^"]+"' | cut -d'"' -f4)"
[[ -n "$project" ]] || { echo "Cannot tell the compose project of $(pwd)" >&2; exit 1; }

read -r -p "Delete the chain of the devnet of project $project (genesis, nodes, light node, indexer database) and start a new one? Type yes: " answer
[[ "$answer" == yes ]] || { echo "Nothing changed"; exit 1; }

# What holds the chain or reads it from the database
docker compose stop indexer hasura workload dashboard
# The light node mounts the chain spec and keeps the headers of the old chain
docker compose rm -fs genesis node-1 node-2 node-3 light-node
for v in devnet node-1-data node-2-data node-3-data light-node-data; do
    docker volume rm -f "${project}_$v" >/dev/null
done
docker compose exec -T postgres dropdb -U pouw --force pouw
docker compose exec -T postgres createdb -U pouw pouw

# A new genesis (service genesis), the indexer migrates and syncs from block 0,
# Hasura applies its metadata again
make up
echo "New devnet: $(docker compose logs --no-log-prefix genesis | tail -1)"
