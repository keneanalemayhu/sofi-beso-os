#!/usr/bin/env bash
# deploy/migrate.sh: apply migrations/*.sql that haven't run yet, once each.
#
# Used by the Docker image on every start (deploy/docker-entrypoint.sh).
# Connects with the DB_* variables from the environment, the same ones the
# app reads. Applied files are recorded in schema_migrations; each file has
# its own BEGIN/COMMIT, so one that fails is rolled back, not recorded, and
# stops the start before the app comes up on a half-migrated database.
#
# The migrations bring an existing database up to date; they can't build
# one from nothing (007_imperial_menu.sql expects the imperial branch, which
# was added by hand). So a new database starts as a restore of the live one,
# and an empty one stops here with how to do that.
set -euo pipefail
cd "$(dirname "$0")/.."

export PGHOST="${DB_HOST:-localhost}" PGPORT="${DB_PORT:-5432}" PGDATABASE="${DB_NAME:?DB_NAME is not set}"
export PGUSER="${DB_USER:-postgres}" PGPASSWORD="${DB_PASSWORD:-}"
if [ "${DB_SSL:-false}" = true ]; then export PGSSLMODE=require; fi

# The database may still be starting (Coolify starts both at once).
for i in $(seq 1 30); do
  psql -XAtqc "SELECT 1" >/dev/null 2>&1 && break
  [ "$i" -eq 30 ] && { echo "migrate: can't reach $PGDATABASE on $PGHOST:$PGPORT" >&2; exit 1; }
  sleep 2
done

if [ "$(psql -XAtqc "SELECT to_regclass('public.schema_migrations') IS NOT NULL")" != t ]; then
  tables=$(psql -XAtqc "SELECT count(*) FROM information_schema.tables WHERE table_schema = 'public'")
  if [ "$tables" != 0 ]; then
    echo "migrate: $PGDATABASE has tables but no schema_migrations table. Record the migrations it already has first, e.g. up to 011:" >&2
    echo "  psql -c \"CREATE TABLE schema_migrations (name TEXT PRIMARY KEY, applied_at TIMESTAMPTZ NOT NULL DEFAULT now())\"" >&2
    echo "  for f in migrations/0{00..11}_*.sql; do psql -c \"INSERT INTO schema_migrations (name) VALUES ('\$(basename \$f)')\"; done" >&2
    exit 1
  fi
  echo "migrate: $PGDATABASE is empty. Restore a dump of the live database into it first, e.g.:" >&2
  echo "  pg_dump --no-owner -d sofi_beso > sofi_beso.sql      (on the current server)" >&2
  echo "  psql -d $PGDATABASE -f sofi_beso.sql                  (into this one)" >&2
  echo "The dump carries schema_migrations, so only newer migrations run here." >&2
  exit 1
fi

applied=$(psql -XAtqc "SELECT name FROM schema_migrations")
count=0
for f in migrations/*.sql; do
  name=$(basename "$f")
  grep -qxF "$name" <<<"$applied" && continue
  echo "migrate: applying $name"
  # A file without its own BEGIN/COMMIT (000_baseline.sql, a pg_dump) runs
  # in one transaction, so a failure leaves nothing half-applied.
  single=()
  grep -qi '^BEGIN' "$f" || single=(--single-transaction)
  # Skip psql-only lines (pg_dump's \restrict) and record the file in the
  # same session, so only a file that ran without error is recorded. The
  # table is named with its schema: pg_dump files empty the search_path.
  grep -v '^\\' "$f" | psql -Xq -v ON_ERROR_STOP=1 "${single[@]}" -f - \
    -c "INSERT INTO public.schema_migrations (name) VALUES ('$name')"
  count=$((count + 1))
done
echo "migrate: $count applied"
