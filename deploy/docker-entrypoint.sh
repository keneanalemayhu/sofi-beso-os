#!/usr/bin/env bash
# deploy/docker-entrypoint.sh: run pending migrations, then the API.
# MIGRATE_ON_START=false skips them (for a database you migrate by hand).
set -euo pipefail
if [ "${MIGRATE_ON_START:-true}" != false ]; then
  "$(dirname "$0")/migrate.sh"
fi
exec "$@"
