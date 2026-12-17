#!/usr/bin/env bash
set -Eeuo pipefail

PROJECT_NAME="three-finger-window-resize"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/$PROJECT_NAME"
CONFIG_DIR="$HOME/.config/touchegg"
CONFIG_FILE="$CONFIG_DIR/touchegg.conf"
SYSTEM_CONFIG="/usr/share/touchegg/touchegg.conf"
AUTOSTART_DIR="$HOME/.config/autostart"
USER_AUTOSTART="$AUTOSTART_DIR/touchegg.desktop"
SYSTEM_AUTOSTART="/etc/xdg/autostart/touchegg.desktop"
CUSTOM_AUTOSTART="$AUTOSTART_DIR/three-finger-window-resize.desktop"

log() { printf '[INFO] %s\n' "$*"; }
die() { printf '[ERROR] %s\n' "$*" >&2; exit 1; }

[[ "${EUID}" -ne 0 ]] || die "Run this installer as your normal desktop user, not with sudo."
command -v sudo >/dev/null 2>&1 || die "sudo is required."
command -v apt-get >/dev/null 2>&1 || die "This installer currently supports Debian 13 only."

. /etc/os-release
[[ "${ID:-}" == "debian" && "${VERSION_ID:-}" == "13" ]] || die "Supported platform: Debian 13. Detected: ${PRETTY_NAME:-unknown}."
[[ "${XDG_CURRENT_DESKTOP:-}" =~ [Xx][Ff][Cc][Ee] ]] || die "Supported desktop: XFCE. Detected: ${XDG_CURRENT_DESKTOP:-unknown}."
[[ -n "${DISPLAY:-}" && -z "${WAYLAND_DISPLAY:-}" ]] || die "Run this installer from an XFCE X11 desktop session."

command -v python3 >/dev/null 2>&1 || die "python3 is required."
command -v systemctl >/dev/null 2>&1 || die "systemd is required."

mkdir -p "$STATE_DIR" "$CONFIG_DIR" "$AUTOSTART_DIR"

# Record the pre-install service state only once, so rerunning the installer is safe.
if [[ ! -e "$STATE_DIR/initialized" ]]; then
    if sudo systemctl is-enabled --quiet touchegg.service 2>/dev/null; then
        touch "$STATE_DIR/service-was-enabled"
    fi
    if sudo systemctl is-active --quiet touchegg.service 2>/dev/null; then
        touch "$STATE_DIR/service-was-active"
    fi
    touch "$STATE_DIR/initialized"
fi

if ! dpkg-query -W -f='${Status}' touchegg 2>/dev/null | grep -q 'install ok installed'; then
    log "Installing Touchégg from the configured Debian repositories."
    sudo apt-get install -y touchegg
else
    log "Touchégg is already installed."
fi

[[ -f "$SYSTEM_CONFIG" ]] || die "Touchégg default configuration not found at $SYSTEM_CONFIG."
[[ -f /usr/lib/systemd/system/touchegg.service || -f /lib/systemd/system/touchegg.service ]] || die "Touchégg systemd service unit was not found."

# Preserve the original user configuration once. If none existed, mark the file as installer-created.
if [[ ! -e "$STATE_DIR/config-handled" ]]; then
    if [[ -e "$CONFIG_FILE" ]]; then
        cp -a "$CONFIG_FILE" "$STATE_DIR/touchegg.conf.original"
        touch "$STATE_DIR/config-existed"
    else
        touch "$STATE_DIR/config-created"
    fi
    touch "$STATE_DIR/config-handled"
fi

# Modify only the three-finger UP gesture in the "All" application section.
python3 - "$CONFIG_FILE" "$SYSTEM_CONFIG" <<'PY'
import os
import sys
import tempfile
import xml.etree.ElementTree as ET

target, default = sys.argv[1:3]
source = target if os.path.isfile(target) else default
tree = ET.parse(source)
root = tree.getroot()

application = next(
    (node for node in root.findall(".//application") if node.get("name") == "All"),
    None,
)
if application is None:
    raise SystemExit("Touchégg configuration has no <application name=\"All\"> section.")

matches = [
    node for node in application.findall("gesture")
    if node.get("type") == "SWIPE"
    and node.get("fingers") == "3"
    and node.get("direction") == "UP"
]
if len(matches) != 1:
    raise SystemExit(f"Expected exactly one three-finger UP gesture in All; found {len(matches)}.")

gesture = matches[0]
for child in list(gesture):
    gesture.remove(child)

action = ET.SubElement(gesture, "action", {"type": "SEND_KEYS"})
ET.SubElement(action, "repeat").text = "false"
ET.SubElement(action, "modifiers").text = "Alt_L"
ET.SubElement(action, "keys").text = "F8"
ET.SubElement(action, "on").text = "begin"

ET.indent(tree, space="  ")
directory = os.path.dirname(target)
fd, temporary = tempfile.mkstemp(prefix=".touchegg.conf.", dir=directory)
try:
    with os.fdopen(fd, "wb") as stream:
        tree.write(stream, encoding="utf-8", xml_declaration=True)
    ET.parse(temporary)
    os.chmod(temporary, 0o600)
    os.replace(temporary, target)
except Exception:
    try:
        os.unlink(temporary)
    except FileNotFoundError:
        pass
    raise
PY

# Respect an existing active user autostart entry. Repair only a Hidden=true override.
if [[ -e "$USER_AUTOSTART" ]]; then
    if grep -Eiq '^[[:space:]]*Hidden[[:space:]]*=[[:space:]]*true' "$USER_AUTOSTART"; then
        [[ -f "$SYSTEM_AUTOSTART" ]] || die "A disabled user Touchégg autostart override exists, but the system desktop entry is missing."
        if [[ ! -e "$STATE_DIR/autostart-handled" ]]; then
            cp -a "$USER_AUTOSTART" "$STATE_DIR/touchegg.desktop.original"
            touch "$STATE_DIR/autostart-existed"
            touch "$STATE_DIR/autostart-handled"
        fi
        cp "$SYSTEM_AUTOSTART" "$USER_AUTOSTART"
        log "Restored the user Touchégg autostart entry that was disabled."
    else
        log "An active user Touchégg autostart entry already exists; leaving it unchanged."
    fi
elif [[ -f "$SYSTEM_AUTOSTART" ]]; then
    log "The system Touchégg autostart entry is present; no user override is needed."
else
    if [[ ! -e "$STATE_DIR/autostart-handled" ]]; then
        touch "$STATE_DIR/autostart-created"
        touch "$STATE_DIR/autostart-handled"
    fi
    cat > "$CUSTOM_AUTOSTART" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Touchégg
Comment=Touchégg gesture client
Exec=touchegg --client
Terminal=false
NoDisplay=true
X-GNOME-Autostart-enabled=true
DESKTOP
    log "Created a user-session autostart entry for the Touchégg client."
fi

sudo systemctl enable --now touchegg.service
log "Touchégg system service is enabled and running."
log "Configuration: $CONFIG_FILE"
log "Gesture: three-finger swipe UP -> Alt+F8."
log "Use the arrow keys to resize the active window; press Escape to exit."
log "Original settings are backed up in: $STATE_DIR"
log "Installation completed. Log out and back in if the Touchégg client was not already running."
