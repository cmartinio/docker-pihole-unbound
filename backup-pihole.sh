#!/bin/bash
# backup-pihole.sh: Comprehensive, reliable backup script for Docker Pi-hole and Unbound.
set -e # Exit immediately if any command fails

# --- Configuration ---
BASE_DIR=$(dirname "$(realpath "$0")")
BACKUP_DIR="$BASE_DIR/backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="pihole_unbound_backup_${TIMESTAMP}.tar.gz"

# --- Functions ---
# Function to safely exit on error
handle_error() {
    echo "❌ ERROR: Command failed on line $1 with exit code $?." >&2
    echo "🚨 Backup aborted." >&2
    exit 1
}
trap 'handle_error $LINENO' ERR

# --- Execution ---

echo "💾 Starting comprehensive Pi-hole & Unbound backup at ${TIMESTAMP}..."

# 1. Create backup directory if it doesn't exist
mkdir -p "$BACKUP_DIR"

# 2. Create the final compressed archive directly from host volumes.
# This works because the gravity.db file is located inside etc-pihole/ due to the volume mount.
echo "   - Creating compressed archive: ${BACKUP_FILE}..."
tar -czf "$BACKUP_DIR/$BACKUP_FILE" \
    --absolute-names \
    etc-pihole/ \
    etc-dnsmasq.d/ \
    unbound.conf \
    unbound-cache/ \
    var-log/

echo "✅ Backup completed successfully!"
echo "   File location: $BACKUP_DIR/$BACKUP_FILE"

trap - ERR
