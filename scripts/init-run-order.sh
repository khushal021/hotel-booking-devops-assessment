#!/bin/bash
# Runs on first container start only (docker-entrypoint-initdb.d convention).
# The official postgres image only auto-executes files placed directly in
# /docker-entrypoint-initdb.d, not subfolders - so this script drives the
# correct order: migrations first, then seed data.
set -e

echo ">>> Running migrations..."
for f in /docker-entrypoint-initdb.d/migrations/*.sql; do
  echo "  -> $f"
  psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" -f "$f"
done

echo ">>> Loading seed data..."
for f in /docker-entrypoint-initdb.d/seed/*.sql; do
  echo "  -> $f"
  psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" -f "$f"
done

echo ">>> Init complete."
