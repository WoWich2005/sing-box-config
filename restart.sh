#!/bin/bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    exec sudo "$0" "$@"
fi

LABEL="com.lemyashevich.sing-box"
PLIST="/Library/LaunchDaemons/${LABEL}.plist"

if [[ ! -f "$PLIST" ]]; then
    echo "Plist not found: $PLIST. Run install.sh first." >&2
    exit 1
fi

launchctl kickstart -k "system/${LABEL}"

echo "Restarted ${LABEL}."
