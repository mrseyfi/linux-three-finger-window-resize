#!/usr/bin/env bash
set -Eeuo pipefail

PROJECT_NAME="three-finger-window-resize"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/$PROJECT_NAME"
CONFIG_FILE="$HOME/.config/touchegg/touchegg.conf"
USER_AUTOSTART="$HOME/.config/autostart/touchegg.desktop"
CUSTOM_AUTOSTART="$HOME/.config/autostart/three-finger-window-resize.desktop"

log() { printf '[INFO] %s\n' "$*"; }
die() { printf '[ERROR] %s\n' "$*" >&2; exit 1; }

[[ "${EUID}" -ne 0 ]] || die "Run this uninstaller as your normal desktop user, not with sudo."
command -v sudo >/dev/null 2>&1 || die "sudo is required."
[[ -d "$STATE_DIR" && -e "$STATE_DIR/initialized" ]] || die "No installation state was found at $STATE_DIR."

# Preserve any post-install edits before restoring/removing the configuration.
if [[ -e "$STATE_DIR/config-existed" && -f "$STATE_DIR/touchegg.conf.original" ]]; then
    if [[ -e "$CONFIG_FILE" ]]; then
        cp -a "$CONFIG_FILE" "$CONFIG_FILE.before-uninstall"
    fi
    cp -a "$STATE_DIR/touchegg.conf.original" "$CONFIG_FILE"
    log "Restored the original Touchégg user configuration."
elif [[ -e "$STATE_DIR/config-created" && -e "$CONFIG_FILE" ]]; then
    mv "$CONFIG_FILE" "$CONFIG_FILE.before-uninstall"
    log "Moved the installer-created configuration to $CONFIG_FILE.before-uninstall."
fi

if [[ -e "$STATE_DIR/autostart-existed" && -f "$STATE_DIR/touchegg.desktop.original" ]]; then
    cp -a "$STATE_DIR/touchegg.desktop.original" "$USER_AUTOSTART"
    log "Restored the original user autostart entry."
elif [[ -e "$STATE_DIR/autostart-created" && -e "$CUSTOM_AUTOSTART" ]]; then
    rm -- "$CUSTOM_AUTOSTART"
    log "Removed the autostart entry created by this installer."
fi

# Restore the service state observed before the first installation.
if [[ -e "$STATE_DIR/service-was-active" ]]; then
    sudo systemctl start touchegg.service
else
    sudo systemctl stop touchegg.service 2>/dev/null || true
fi

if [[ -e "$STATE_DIR/service-was-enabled" ]]; then
    sudo systemctl enable touchegg.service
else
    sudo systemctl disable touchegg.service 2>/dev/null || true
fi

rm -rf -- "$STATE_DIR"
log "Configuration and service state restored."
log "The Touchégg package was intentionally left installed; remove it separately if you no longer need it."
