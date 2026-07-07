#!/bin/bash
# backup.sh
# Creates a timestamped, compressed dump of the local hotel_bookings_db
# running in the "hotel-booking-db" docker compose container.
#
# Usage: ./scripts/backup.sh

set -euo pipefail

CONTAINER_NAME="hotel-booking-db"
DB_NAME="hotel_bookings_db"
DB_USER="app_admin"
BACKUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/backups"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
BACKUP_FILE="${BACKUP_DIR}/hotel_bookings_db_${TIMESTAMP}.dump"

mkdir -p "$BACKUP_DIR"

echo ">>> Checking that container '${CONTAINER_NAME}' is running..."
if ! docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
  echo "ERROR: Container ${CONTAINER_NAME} is not running. Start it with: docker compose up -d"
  exit 1
fi

echo ">>> Creating backup: ${BACKUP_FILE}"
docker exec "$CONTAINER_NAME" pg_dump -U "$DB_USER" -d "$DB_NAME" -F c -f "/tmp/backup_${TIMESTAMP}.dump"
docker cp "${CONTAINER_NAME}:/tmp/backup_${TIMESTAMP}.dump" "$BACKUP_FILE"
docker exec "$CONTAINER_NAME" rm -f "/tmp/backup_${TIMESTAMP}.dump"

echo ">>> Backup complete: ${BACKUP_FILE}"
echo "$(du -h "$BACKUP_FILE" | cut -f1) written."
