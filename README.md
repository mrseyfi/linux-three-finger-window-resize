# Three-Finger Window Resize for Linux XFCE

A small Touchégg configuration that lets you enter XFCE window-resize mode with a three-finger upward swipe.

## What it does

| Gesture / Key | Action |
|---|---|
| Three-finger swipe up | Activate `Alt + F8` window-resize mode |
| Arrow keys | Resize the active window |
| Escape | Exit resize mode |

Other default Touchégg gestures are preserved.

## One-command installation

Tested on Debian 13, XFCE 4.20, X11, Touchégg 2.0.18, and an Apple BCM5974 touchpad.

Open a terminal inside an XFCE X11 session and run:

```bash
git clone https://github.com/mrseyfi/linux-three-finger-window-resize.git &&
cd linux-three-finger-window-resize &&
bash install.sh
```

The installer runs as your normal user and asks for `sudo` only when system-level operations are required. It will:

1. Install the Debian `touchegg` package if it is missing.
2. Back up the existing user Touchégg configuration (if present).
3. Change only the three-finger UP gesture in the `All` application section to send `Alt + F8`.
4. Preserve the remaining gestures from the existing configuration.
5. Enable and start `touchegg.service`.
6. Ensure the Touchégg client is started by the desktop session, without replacing an already active user autostart entry.

The installer is idempotent: running it again does not replace the original backup.

## Uninstallation

From the cloned repository directory:

```bash
bash uninstall.sh
```

The uninstaller restores the user configuration and service state recorded before installation. If the installer created the configuration, it moves it to `touchegg.conf.before-uninstall` instead of deleting it. Any post-install configuration is preserved as `touchegg.conf.before-uninstall` when restoring an older file.

The Touchégg package is intentionally not removed automatically.

## Requirements and compatibility

- Debian GNU/Linux 13
- XFCE desktop environment
- X11 session (Wayland is not supported by this configuration yet)
- A touchpad and input stack that expose three-finger swipe gestures to Touchégg
- `sudo`, `systemd`, and `python3`

The installer checks the OS, desktop session, and required files before changing the user configuration. It does not modify Touchégg's system-wide default configuration.

This project has been verified on the hardware/software combination listed above. Other touchpads and systems need testing; successful installation does not guarantee that the hardware generates a usable three-finger swipe.

## Manual configuration

User configuration path:

`~/.config/touchegg/touchegg.conf`

The three-finger UP gesture is configured as:

```xml
<gesture type="SWIPE" fingers="3" direction="UP">
  <action type="SEND_KEYS">
    <repeat>false</repeat>
    <modifiers>Alt_L</modifiers>
    <keys>F8</keys>
    <on>begin</on>
  </action>
</gesture>
```

## License

MIT. See [LICENSE](LICENSE).
