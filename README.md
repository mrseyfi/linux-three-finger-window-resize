# Three-Finger Window Resize for Linux XFCE

A simple Touchégg configuration that allows users to enter XFCE window-resize mode with a three-finger swipe.

## Overview

This project maps a three-finger upward swipe on a touchpad to the `Alt + F8` keyboard shortcut.

In XFCE, `Alt + F8` activates window resize mode. Users can then resize the active window using the keyboard arrow keys and press `Escape` to exit.

## Gesture mapping

| Touchpad gesture / Key | Action |
|---|---|
| Three-finger swipe up | `Alt + F8` |
| Arrow keys | Resize the active window |
| Escape | Exit resize mode |

Other default Touchégg gestures are preserved.

## Tested environment

- Laptop: Apple MacBook Pro 9,2 (Mid-2012)
- Touchpad: Apple BCM5974
- Operating system: Debian GNU/Linux 13
- Desktop environment: XFCE 4.20
- Display server: X11
- Touchégg: 2.0.18

## Requirements

- Linux with a supported multitouch touchpad
- Touchégg
- X11 session
- XFCE or another desktop environment configured to use `Alt + F8` for window resizing
- A working three-finger swipe gesture

## Configuration

Touchégg user configuration:

`~/.config/touchegg/touchegg.conf`

Inside the `<application name="All">` section, replace the existing three-finger UP gesture with:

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

Do not replace the entire default configuration with this snippet. Preserve the other existing gestures.

## Running Touchégg

Touchégg uses two components:

1. System daemon:
   `touchegg --daemon`

2. Desktop session client:
   `touchegg --client`

On Debian, the system daemon can be managed with:

```bash
sudo systemctl enable --now touchegg.service
```

The client must also start automatically when the desktop session begins.

## Compatibility notes

This configuration has been tested on Debian 13, XFCE 4.20, X11, and an Apple BCM5974 touchpad.

It is not guaranteed to work on every Linux distribution, desktop environment, touchpad, or Wayland session.

The `Alt + F8` shortcut may need to be adapted for other desktop environments.

## Project status

Working on the tested hardware and software configuration.

More testing is needed on other laptops, touchpads, and desktop environments.

## License

MIT License (if distributed under MIT; add the LICENSE file before publishing).
