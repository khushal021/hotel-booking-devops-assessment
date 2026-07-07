#!/bin/bash
# restore.sh
# Restores a backup created by backup.sh into a FRESH database
# (hotel_bookings_db_restore) inside the same running container, so the
# restore can be verified without touching the original data.
#
# Usage:
#   ./scripts/restore.sh                     # restores the most recent backup
#   ./scripts/restore.sh path/to/backup.dump # restores a specific backup file

set -euo pipefail

CONTAINER_NAME="hotel-booking-db"
DB_USER="app_admin"
RESTORE_DB_NAME="hotel_bookings_db_restore"
BACKUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/backups"

if ! docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
  echo "ERROR: Container ${CONTAINER_NAME} is not running. Start it with: docker compose up -d"
  exit 1
fi

if [ "${1:-}" != "" ]; then
  BACKUP_FILE="$1"
else
  BACKUP_FILE="$(ls -t "${BACKUP_DIR}"/*.dump 2>/dev/null | head -n1 || true)"
  if [ -z "$BACKUP_FILE" ]; then
    echo "ERROR: No backup files found in ${BACKUP_DIR}. Run ./scripts/backup.sh first."
    exit 1
  fi
fi

echo ">>> Restoring from: ${BACKUP_FILE}"

BASENAME="$(basename "$BACKUP_FILE")"
docker cp "$BACKUP_FILE" "${CONTAINER_NAME}:/tmp/${BASENAME}"

echo ">>> Dropping and recreating fresh database '${RESTORE_DB_NAME}'..."
docker exec "$CONTAINER_NAME" psql -U "$DB_USER" -d postgres -c "DROP DATABASE IF EXISTS ${RESTORE_DB_NAME};"
docker exec "$CONTAINER_NAME" psql -U "$DB_USER" -d postgres -c "CREATE DATABASE ${RESTORE_DB_NAME};"

echo ">>> Running pg_restore into ${RESTORE_DB_NAME}..."
docker exec "$CONTAINER_NAME" pg_restore -U "$DB_USER" -d "$RESTORE_DB_NAME" "/tmp/${BASENAME}"

docker exec "$CONTAINER_NAME" rm -f "/tmp/${BASENAME}"

echo ">>> Restore complete. Verifying row counts..."
echo ""
echo "Original DB (hotel_bookings_db):"
docker exec "$CONTAINER_NAME" psql -U "$DB_USER" -d hotel_bookings_db -c \
  "SELECT (SELECT COUNT(*) FROM hotel_bookings) AS hotel_bookings, (SELECT COUNT(*) FROM booking_events) AS booking_events;"

echo "Restored DB (${RESTORE_DB_NAME}):"
docker exec "$CONTAINER_NAME" psql -U "$DB_USER" -d "$RESTORE_DB_NAME" -c \
  "SELECT (SELECT COUNT(*) FROM hotel_bookings) AS hotel_bookings, (SELECT COUNT(*) FROM booking_events) AS booking_events;"

echo ""
echo ">>> If the two row counts above match, the restore is verified."
