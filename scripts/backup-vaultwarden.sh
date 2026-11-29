#!/usr/bin/env bash
set -euo pipefail

# Cron kör med minimal PATH, så vi pekar ut standardsökvägar explicit
export PATH="/usr/local/bin:/usr/bin:/bin"

DATA_DIR="/home/ak/homelab-data/vaultwarden"
PASS_FILE="/home/ak/.vaultwarden-backup-pass"
RCLONE_DEST="remote:homelab-backup/vaultwarden"
TIMESTAMP="$(date +%Y-%m-%d_%H%M%S)"
WORK_DIR="$(mktemp -d)"

# Körs alltid vid exit (även om något går fel) så inga okrypterade tempfiler ligger kvar
cleanup() {
  rm -rf "$WORK_DIR"
  docker exec vaultwarden sh -c 'rm -f /data/db_*.sqlite3' >/dev/null 2>&1 || true
}
trap cleanup EXIT

# 1. Rensa ev. gammal snapshot och ta en ny säker SQLite-kopia (utan -it så cron funkar)
docker exec vaultwarden sh -c 'rm -f /data/db_*.sqlite3'
docker exec -w / vaultwarden /vaultwarden backup
docker exec vaultwarden sh -c 'chmod 644 /data/db_*.sqlite3'

# 2. Packa Vaultwarden-datan (hoppa över live-databasen och tmp/)
ARCHIVE="$WORK_DIR/vaultwarden-$TIMESTAMP.tar.gz"
tar -czf "$ARCHIVE" \
  --exclude='./db.sqlite3*' \
  --exclude='./tmp' \
  -C "$DATA_DIR" .

# 3. Kryptera arkivet symmetriskt med AES-256 utan interaktiv lösenordsprompt
ENCRYPTED="$ARCHIVE.gpg"
gpg --batch --yes --pinentry-mode loopback \
  --passphrase-file "$PASS_FILE" \
  --symmetric --cipher-algo AES256 \
  --output "$ENCRYPTED" \
  "$ARCHIVE"

# 4. Ladda upp den krypterade backupen till Google Drive
rclone copy --config /home/ak/.config/rclone/rclone.conf "$ENCRYPTED" "$RCLONE_DEST"
echo "Backup klar: vaultwarden-$TIMESTAMP.tar.gz.gpg -> $RCLONE_DEST"
