#!/usr/bin/env bash
# Runs 01..05 in order on an empty PostgreSQL database. Usage: ./calistir.sh [database_name]
# The database is created if it does not exist (needs the CREATEDB privilege); a failing script stops the run.
set -euo pipefail
DB="${1:-health_integration}"
cd "$(dirname "$0")"
psql -d postgres -Atc "SELECT 1 FROM pg_database WHERE datname = '$DB'" | grep -q 1 || createdb "$DB"
for f in 0[1-5]_*.sql; do
  echo ">> $f"
  psql -v ON_ERROR_STOP=1 -q -d "$DB" -f "$f"
done
echo "All scripts finished without errors (database: $DB)."
