#!/usr/bin/env python3
"""Switch the internal panel backlight off while the laptop lid is closed.

This listens to the lid switch through evdev (EV_SW / SW_LID) - the same
switch libinput and systemd-logind use - so it works regardless of which
compositor is running. The brightness at the moment the lid closes is saved
in /run and put back when the lid opens again.

The machine itself is NOT suspended here: systemd-logind is configured to
ignore the lid (see default.nix), which is what keeps the laptop running
(and charging a phone) with the lid shut.

Every path can be overridden through environment variables so the script can
be tested without touching real hardware:

    LID_DEV        evdev node of the lid switch
    LID_STATE      /proc file reporting "open"/"closed"
    LID_BACKLIGHT  backlight "brightness" file
    LID_SAVED      where the pre-close brightness is remembered
"""

import glob
import os
import struct

LID_STATE = os.environ.get("LID_STATE", "/proc/acpi/button/lid/LID0/state")
BACKLIGHT = os.environ.get(
    "LID_BACKLIGHT", "/sys/class/backlight/intel_backlight/brightness"
)
SAVED = os.environ.get("LID_SAVED", "/run/lid-backlight")


def find_lid_device():
    """Return the evdev node of the lid switch (PNP0C0D is the ACPI lid)."""
    override = os.environ.get("LID_DEV")
    if override:
        return override
    stable = "/dev/input/by-path/platform-PNP0C0D:00-event"
    if os.path.exists(stable):
        return stable
    matches = sorted(glob.glob("/dev/input/by-path/*PNP0C0D*"))
    return matches[0] if matches else None


def lid_is_closed():
    try:
        with open(LID_STATE) as state:
            return "closed" in state.read()
    except OSError:
        return False


def set_backlight(value):
    try:
        with open(BACKLIGHT, "w") as backlight:
            backlight.write(str(value))
    except OSError:
        pass


def apply(closed):
    if closed:
        # Already dimmed for this lid close - don't overwrite the saved value
        # with 0 if the script restarts while the lid stays shut.
        if os.path.exists(SAVED):
            return
        try:
            with open(BACKLIGHT) as backlight:
                current = backlight.read().strip()
        except OSError:
            return
        with open(SAVED, "w") as saved:
            saved.write(current)
        set_backlight(0)
    else:
        if not os.path.exists(SAVED):
            return
        try:
            with open(SAVED) as saved:
                value = saved.read().strip()
        except OSError:
            value = ""
        if value:
            set_backlight(value)
        os.unlink(SAVED)


def main():
    device = find_lid_device()
    if not device:
        print("lid switch not found", flush=True)
        return 1

    # If the service starts while the lid is already closed, dim right away;
    # evdev only reports *changes* from here on.
    apply(lid_is_closed())

    fmt = "llHHi"  # struct input_event on 64-bit: timeval, type, code, value
    size = struct.calcsize(fmt)

    with open(device, "rb") as events:
        while True:
            data = events.read(size)
            if len(data) < size:
                # Device disappeared (or test input ended); let systemd retry.
                return 1
            _, _, event_type, event_code, value = struct.unpack(fmt, data)
            if event_type == 0x05 and event_code == 0x00:  # EV_SW / SW_LID
                apply(value == 1)


if __name__ == "__main__":
    raise SystemExit(main())
