#!/usr/bin/env bash
# Reports wear, health and write totals for every physical disk on Linux or macOS.
# Uses smartctl (smartmontools). Run with sudo for complete counters:
#   sudo ./disk-health.sh

set -u

if [ "$(id -u)" -ne 0 ]; then
  echo "WARNING: Not running as root: smartctl may fail to read some disks. Re-run with sudo." >&2
fi

if ! command -v smartctl >/dev/null 2>&1; then
  echo "smartctl not found. Install smartmontools first:"
  echo "  Debian/Ubuntu: sudo apt install smartmontools"
  echo "  Fedora/RHEL:   sudo dnf install smartmontools"
  echo "  Arch:          sudo pacman -S smartmontools"
  echo "  macOS:         brew install smartmontools"
  exit 1
fi

printf '\n=== Disk health (Percentage Used = %% of rated life used, 0 = new) ===\n'

if command -v lsblk >/dev/null 2>&1; then
  lsblk -d -o NAME,MODEL,SIZE,ROTA,TRAN -e 7,11
  echo "(ROTA 1 = spinning HDD, 0 = SSD)"
fi

smart_field_pattern='Model Number|Device Model|SMART overall-health|Percentage Used|Data Units Written|Temperature:|Power On Hours|Media and Data Integrity Errors|Wear_Leveling|Total_LBAs_Written|Media_Wearout|Power_On_Hours|Reallocated_Sector|Temperature_Celsius'

while read -r device_path _; do
  smart_fields=$(smartctl -H -A -i "$device_path" 2>/dev/null | grep -E "$smart_field_pattern" | sed 's/^[[:space:]]*//')
  [ -z "$smart_fields" ] && continue
  printf '\n--- %s ---\n%s\n' "$device_path" "$smart_fields"
done < <(smartctl --scan)

printf '\nNVMe: TB written = Data Units Written x 512,000 bytes (the bracketed value already shows it).\n'
