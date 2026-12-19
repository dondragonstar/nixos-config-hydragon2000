# GUI askpass helper for `sudo -A`. sudo passes its prompt text as $1.
# Installed by modules/common.nix as /run/current-system/sw/bin/sudo-askpass.
set -u

# Find the uid of the graphical session. sudo may run this as root, in which
# case SUDO_UID is set; otherwise fall back to the first user runtime dir that
# has a session bus (this machine has a single interactive user).
uid="${SUDO_UID:-}"
if [ -z "$uid" ]; then
  for d in /run/user/[0-9]*; do
    [ -S "$d/bus" ] || continue
    uid="${d##*/}"
    break
  done
fi
uid="${uid:-$(id -u)}"

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$uid}"
export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=/run/user/$uid/bus}"

# Recover DISPLAY/WAYLAND_DISPLAY if sudo's env_reset stripped them.
if [ -z "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]; then
  envdump="$(systemctl --user show-environment 2>/dev/null || true)"
  if [ -z "$envdump" ]; then
    pid="$(pgrep -u "$uid" -n mango 2>/dev/null || true)"
    [ -n "$pid" ] && envdump="$(tr '\0' '\n' < "/proc/$pid/environ" 2>/dev/null || true)"
  fi
  while IFS= read -r line; do
    case "$line" in
      WAYLAND_DISPLAY=*|DISPLAY=*|XAUTHORITY=*) export "$line" ;;
    esac
  done <<< "$envdump"
fi

# Last-resort defaults for this Wayland-only laptop.
export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-0}"
export DISPLAY="${DISPLAY:-:0}"

prompt="${1:-Password required}"
# GTK occasionally logs AdwMessageDialog measurement warnings; keep the
# caller's terminal clean by sending them to a log.
exec /run/current-system/sw/bin/zenity \
  --password \
  --title="Administrator authentication" \
  --text="$prompt" \
  --timeout=180 2>>/tmp/sudo-askpass.log
