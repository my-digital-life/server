#!/bin/bash
set -Eeuo pipefail

###############################################################################
# Windows SMB/CIFS Share Setup for Ubuntu
#
# Configures a persistent Windows network share mount.
# Run with: sudo bash winshare.sh
###############################################################################

# Linux mount ownership
MOUNT_UID=1000
MOUNT_GID=1000

# Configuration paths
CREDS_DIR="/etc/samba"
FSTAB="/etc/fstab"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log()  { echo -e "${BLUE}[INFO]${NC} $*"; }
ok()   { echo -e "${GREEN}[ OK ]${NC} $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
fail() { echo -e "${RED}[FAIL]${NC} $*" >&2; exit 1; }

###############################################################################
# ROOT CHECK
###############################################################################

if [[ $EUID -ne 0 ]]; then
    fail "Run this script using sudo: sudo bash winshare.sh"
fi

echo
echo "======================================"
echo "     WINDOWS SHARE MOUNT SETUP"
echo "======================================"
echo

###############################################################################
# COLLECT USER INPUT
###############################################################################

while true; do
    read -rp "Windows server IP address: " SERVER

    if [[ -n "$SERVER" ]]; then
        break
    fi

    warn "Server IP cannot be blank."
done

while true; do
    read -rp "Windows share name: " SHARE

    if [[ -n "$SHARE" ]]; then
        break
    fi

    warn "Share name cannot be blank."
done

while true; do
    read -rp "Windows username: " WIN_USER

    if [[ -n "$WIN_USER" ]]; then
        break
    fi

    warn "Username cannot be blank."
done

while true; do
    read -rsp "Windows password: " WIN_PASS
    echo

    if [[ -n "$WIN_PASS" ]]; then
        break
    fi

    warn "Password cannot be blank."
done

read -rp "Windows workgroup/domain (leave blank if not needed): " WORKGROUP

###############################################################################
# BUILD CONFIGURATION
###############################################################################

WIN_PATH="//$SERVER/$SHARE"

MOUNT_POINT="/mnt/media/$SHARE"

CREDS_FILE="$CREDS_DIR/winshare-${SERVER//./_}-${SHARE}.creds"

OPTIONS="credentials=$CREDS_FILE,uid=$MOUNT_UID,gid=$MOUNT_GID,file_mode=0640,dir_mode=0750,noperm,_netdev"

if [[ -n "$WORKGROUP" ]]; then
    OPTIONS+=",domain=$WORKGROUP"
fi

echo
log "Configuration:"
echo "  Windows server : $SERVER"
echo "  Share          : $SHARE"
echo "  Username       : $WIN_USER"
echo "  Network path   : $WIN_PATH"
echo "  Mount point    : $MOUNT_POINT"
echo

###############################################################################
# INSTALL CIFS UTILITIES
###############################################################################

if ! command -v mount.cifs >/dev/null 2>&1; then
    log "Installing CIFS utilities..."

    apt-get update
    apt-get install -y cifs-utils

    ok "CIFS utilities installed."
else
    ok "CIFS utilities already installed."
fi

###############################################################################
# CREATE MOUNT DIRECTORY
###############################################################################

log "Creating mount directory..."

mkdir -p "$MOUNT_POINT"
chmod 755 "$MOUNT_POINT"

###############################################################################
# CREATE SECURE CREDENTIALS FILE
###############################################################################

log "Creating credentials file..."

mkdir -p "$CREDS_DIR"

umask 077

{
    printf 'username=%s\n' "$WIN_USER"
    printf 'password=%s\n' "$WIN_PASS"

    if [[ -n "$WORKGROUP" ]]; then
        printf 'domain=%s\n' "$WORKGROUP"
    fi
} > "$CREDS_FILE"

chmod 600 "$CREDS_FILE"

unset WIN_PASS

ok "Credentials stored securely."

###############################################################################
# BACKUP FSTAB
###############################################################################

log "Backing up /etc/fstab..."

BACKUP="${FSTAB}.bak.$(date +%Y%m%d-%H%M%S)"

cp -p "$FSTAB" "$BACKUP"

ok "Backup saved: $BACKUP"

###############################################################################
# REMOVE EXISTING ENTRY FOR THIS MOUNT POINT
###############################################################################

log "Checking for existing mount entries..."

TEMP_FSTAB=$(mktemp)

awk -v mpt="$MOUNT_POINT" '
    $2 != mpt { print }
' "$FSTAB" > "$TEMP_FSTAB"

cat "$TEMP_FSTAB" > "$FSTAB"

rm -f "$TEMP_FSTAB"

###############################################################################
# ADD NEW FSTAB ENTRY
###############################################################################

log "Adding Windows share to /etc/fstab..."

{
    printf '\n# Windows share: %s\n' "$WIN_PATH"
    printf '%s %s cifs %s 0 0\n' "$WIN_PATH" "$MOUNT_POINT" "$OPTIONS"
} >> "$FSTAB"

ok "fstab entry added."

###############################################################################
# RELOAD SYSTEMD
###############################################################################

log "Reloading systemd..."

systemctl daemon-reload

###############################################################################
# MOUNT WINDOWS SHARE
###############################################################################

log "Mounting Windows share..."

if mount "$MOUNT_POINT"; then
    ok "Windows share mounted successfully."
else
    echo
    warn "Mount failed."

    echo "Check the following:"
    echo "  1. Windows server IP address"
    echo "  2. Share name"
    echo "  3. Windows username and password"
    echo "  4. Windows network sharing permissions"
    echo "  5. SMB protocol compatibility"

    exit 1
fi

###############################################################################
# FINISHED
###############################################################################

echo
echo "======================================"
echo "           SETUP COMPLETE"
echo "======================================"

ok "Windows share: $WIN_PATH"
ok "Linux mount:   $MOUNT_POINT"

echo
log "Testing mounted share..."

if mountpoint -q "$MOUNT_POINT"; then
    ok "Mount point is active."
else
    warn "Mount point is not currently mounted."
fi

echo
log "You can access your Windows files at:"
echo "$MOUNT_POINT"
echo


