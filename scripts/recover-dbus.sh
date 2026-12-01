#!/usr/bin/env bash
# Emergency recovery for NixOS systems where dbus-broker refuses to start
# because a package shipped an empty or malformed D-Bus policy file.
#
# Run this from a TTY (Ctrl+Alt+F2) on the broken system:
#     sudo bash recover-dbus.sh
#
# The script replaces every D-Bus policy file mentioned in the current boot's
# dbus-broker log ("Invalid XML in <path>") with a minimal valid policy, backs
# up the original in /root, and restarts the bus + NetworkManager.
#
# This is a temporary repair of the running system. After it brings networking
# back, apply the permanent fix from the repo:
#     services.dbus.implementation = "dbus";
# and run:
#     sudo nixos-rebuild boot --flake ~/dotfiles#$(hostname)
#     sudo reboot

set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    exec sudo -- bash "$(readlink -f "$0")" "$@"
fi

boot_log="$(journalctl -b --no-pager 2>/dev/null || true)"
unit_log="$(journalctl -b -u dbus-broker.service --no-pager 2>/dev/null || true)"

if [ -z "$boot_log" ] && [ -z "$unit_log" ]; then
    echo "No journal found for this boot." >&2
    echo "Try: journalctl -b --no-pager" >&2
    exit 1
fi

mapfile -t bad_files < <(
    printf '%s\n' "$boot_log" \
        | sed -n 's/.*Invalid XML in \([^ ]*\).*/\1/p' \
        | sort -u
)

if [ "${#bad_files[@]}" -eq 0 ]; then
    echo "No 'Invalid XML in ...' paths found in the boot journal." >&2
    echo
    echo "Last dbus-broker lines:"
    if [ -n "$unit_log" ]; then
        printf '%s\n' "$unit_log" | tail -n 40 >&2
    else
        printf '%s\n' "$boot_log" | grep -i dbus | tail -n 40 >&2 || true
    fi
    echo
    echo "If the log mentions /etc/machine-id, check:" >&2
    echo "    ls -l /etc/machine-id /var/lib/dbus/machine-id" >&2
    exit 1
fi

backup_dir="/root/dbus-recovery-backup-$(date +%Y%m%d-%H%M%S)"
install -d -m 0700 "$backup_dir"

fixed=0

for path in "${bad_files[@]}"; do
    echo "Invalid D-Bus policy: $path"

    if [ ! -f "$path" ]; then
        echo "  -> not a regular file, skipping"
        continue
    fi

    target="$(readlink -f "$path")"

    case "$target" in
        /nix/store/*.conf) ;;
        *)
            echo "  -> resolved path is not a Nix store .conf file ($target), skipping"
            continue
            ;;
    esac

    backup="$backup_dir/$(printf '%s' "$target" | tr '/' '_')"
    cp -a "$target" "$backup"
    chmod u+w "$target"
    if [ "$(basename "$target")" = "nvidia-dbus.conf" ]; then
        cat > "$target" <<'EOF'
<busconfig>
  <type>system</type>
  <policy user="root">
    <allow own="nvidia.powerd.server"/>
  </policy>
  <policy context="default">
    <allow send_destination="nvidia.powerd.server"/>
  </policy>
</busconfig>
EOF
    else
        printf '<busconfig>\n</busconfig>\n' > "$target"
    fi
    chmod 0444 "$target"
    echo "  -> replaced with a minimal valid policy (backup: $backup)"
    fixed=$((fixed + 1))
done

if [ "$fixed" -eq 0 ]; then
    echo "Nothing was repaired." >&2
    exit 1
fi

echo
echo "Restarting D-Bus and NetworkManager..."

systemctl reset-failed dbus.socket dbus-broker.service 2>/dev/null || true
systemctl start dbus.socket 2>/dev/null || true
systemctl restart dbus-broker.service 2>/dev/null || true
sleep 1

if systemctl is-active --quiet dbus-broker.service; then
    echo "D-Bus system bus is running."
else
    echo "D-Bus system bus is still not running. Status:" >&2
    systemctl status dbus-broker.service --no-pager >&2 || true
    echo
    echo "Fallback: start the classic daemon manually to get networking back:" >&2
    echo "    sudo systemctl stop dbus.socket dbus-broker.service" >&2
    echo "    sudo rm -f /run/dbus/system_bus_socket" >&2
    echo "    sudo /run/current-system/sw/bin/dbus-daemon --system --fork" >&2
    echo "    sudo systemctl restart NetworkManager" >&2
fi

systemctl restart NetworkManager.service 2>/dev/null || true

echo
echo "Current failed units:"
systemctl --failed --no-pager || true

echo
echo "Check networking with:"
echo "    nmcli device status"
echo
echo "Then apply the permanent fix and rebuild:"
echo "    services.dbus.implementation = \"dbus\";"
echo "    sudo nixos-rebuild boot --flake ~/dotfiles#\$(hostname)"
echo "    sudo reboot"
