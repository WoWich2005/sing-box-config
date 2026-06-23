#!/bin/bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    exec sudo "$0" "$@"
fi

LABEL="com.lemyashevich.sing-box"
PLIST="/Library/LaunchDaemons/${LABEL}.plist"
RESOLVERS=(
    "/etc/resolver/indev.by"
    "/etc/resolver/chat.indev.by"
    "/etc/resolver/e-pravo.by"
)

launchctl bootout system "$PLIST" 2>/dev/null || true
rm -f "$PLIST"

for resolver in "${RESOLVERS[@]}"; do
    rm -f "$resolver"
done

echo "Removed ${LABEL} and scoped DNS resolvers."
