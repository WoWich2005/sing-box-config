#!/bin/bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    exec sudo "$0" "$@"
fi

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LABEL="com.lemyashevich.sing-box"
PLIST="/Library/LaunchDaemons/${LABEL}.plist"
RESOLVER="/etc/resolver/indev.by"
RESOLVER_CHAT="/etc/resolver/chat.indev.by"
RESOLVER_EPRAVO="/etc/resolver/e-pravo.by"

chmod +x "$DIR/run.sh"

mkdir -p /etc/resolver
cat > "$RESOLVER" <<'EOF'
nameserver 10.10.16.1
nameserver 10.10.16.10
EOF
chown root:wheel "$RESOLVER"
chmod 644 "$RESOLVER"

cat > "$RESOLVER_CHAT" <<'EOF'
nameserver 8.8.8.8
nameserver 1.1.1.1
EOF
chown root:wheel "$RESOLVER_CHAT"
chmod 644 "$RESOLVER_CHAT"

cat > "$RESOLVER_EPRAVO" <<'EOF'
nameserver 198.18.0.1
EOF
chown root:wheel "$RESOLVER_EPRAVO"
chmod 644 "$RESOLVER_EPRAVO"

cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>${LABEL}</string>
    <key>ProgramArguments</key>
    <array>
        <string>${DIR}/run.sh</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key>
        <string>/opt/homebrew/bin:/opt/local/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string>
    </dict>
    <key>StandardOutPath</key>
    <string>/var/log/sing-box.log</string>
    <key>StandardErrorPath</key>
    <string>/var/log/sing-box.err.log</string>
</dict>
</plist>
EOF

chown root:wheel "$PLIST"
chmod 644 "$PLIST"

launchctl bootout system "$PLIST" 2>/dev/null || true
launchctl bootstrap system "$PLIST"
launchctl enable "system/${LABEL}"

echo "Installed ${LABEL}. Logs: /var/log/sing-box.log /var/log/sing-box.err.log"
echo "Installed scoped DNS resolvers: ${RESOLVER}, ${RESOLVER_CHAT}, ${RESOLVER_EPRAVO}"
