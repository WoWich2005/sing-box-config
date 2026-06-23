#!/bin/bash
set -uo pipefail

LABEL="com.lemyashevich.sing-box"
PLIST="/Library/LaunchDaemons/${LABEL}.plist"
OUT_LOG="/var/log/sing-box.log"
ERR_LOG="/var/log/sing-box.err.log"
RESOLVERS=(
    "/etc/resolver/indev.by"
    "/etc/resolver/chat.indev.by"
)

green=$'\033[0;32m'; red=$'\033[0;31m'; yellow=$'\033[0;33m'; bold=$'\033[1m'; reset=$'\033[0m'
ok()   { printf '  %s✓%s %s\n' "$green" "$reset" "$1"; }
bad()  { printf '  %s✗%s %s\n' "$red" "$reset" "$1"; }
warn() { printf '  %s!%s %s\n' "$yellow" "$reset" "$1"; }
hdr()  { printf '\n%s%s%s\n' "$bold" "$1" "$reset"; }

# launchctl print on a system service needs root; re-exec under sudo for full detail.
SUDO=""
if [[ $EUID -ne 0 ]]; then
    SUDO="sudo"
fi

hdr "LaunchDaemon"
if [[ -f "$PLIST" ]]; then
    ok "Installed: $PLIST"
else
    bad "Not installed: $PLIST (run install.sh)"
fi

info="$($SUDO launchctl print "system/${LABEL}" 2>/dev/null)"
if [[ -n "$info" ]]; then
    state="$(awk -F'= ' '/state =/{print $2; exit}' <<<"$info")"
    pid="$(awk -F'= ' '/[^a-z]pid =/{print $2; exit}' <<<"$info")"
    last_exit="$(awk -F'= ' '/last exit code =/{print $2; exit}' <<<"$info")"
    if [[ "$state" == *running* ]]; then
        ok "State: $state (pid ${pid:-?})"
    else
        bad "State: ${state:-unknown}"
    fi
    [[ -n "$last_exit" ]] && printf '    last exit code = %s\n' "$last_exit"
else
    warn "Service not loaded (or run with sudo for details)"
fi

hdr "Process"
if pgrep -fl "sing-box run" >/dev/null 2>&1; then
    pgrep -fl "sing-box run" | sed 's/^/  /'
else
    bad "No sing-box process running"
fi
if command -v sing-box >/dev/null 2>&1; then
    ok "Binary: $(command -v sing-box) ($(sing-box version 2>/dev/null | head -1))"
else
    bad "sing-box binary not found in PATH"
fi

hdr "TUN interface"
tun="$(ifconfig 2>/dev/null | awk '/^utun[0-9]+:/{i=$1} /198\.18\.0\.1/{print i}' | tr -d ':')"
if [[ -n "$tun" ]]; then
    ok "tun-in up on $tun (198.18.0.1/30)"
else
    warn "No utun interface holding 198.18.0.1 found"
fi

hdr "DNS resolvers"
for r in "${RESOLVERS[@]}"; do
    if [[ -f "$r" ]]; then
        ok "${r##*/etc/resolver/} -> $(awk '/nameserver/{printf "%s ", $2}' "$r")"
    else
        warn "missing: $r"
    fi
done

hdr "WireGuard endpoints"
if [[ -f "$(dirname "${BASH_SOURCE[0]}")/.env" ]]; then
    # shellcheck source=/dev/null
    source "$(dirname "${BASH_SOURCE[0]}")/.env"
    for name in NL LA CHANGE_IP; do
        host_var="WG_${name}_PEER_HOST"; port_var="WG_${name}_PEER_PORT"
        host="${!host_var:-}"; port="${!port_var:-}"
        if [[ -n "$host" && -n "$port" ]]; then
            if nc -z -G 3 "$host" "$port" >/dev/null 2>&1; then
                ok "$name peer ${host}:${port} reachable"
            else
                warn "$name peer ${host}:${port} not reachable (UDP — may be a false negative)"
            fi
        fi
    done
else
    warn ".env not found; skipping peer checks"
fi

hdr "Connectivity"
ip="$(curl -fsS --max-time 5 https://api.ipify.org 2>/dev/null)"
if [[ -n "$ip" ]]; then
    ok "Public IP: $ip"
else
    bad "Could not reach the internet (api.ipify.org)"
fi

hdr "Recent logs"
if [[ -f "$ERR_LOG" ]]; then
    printf '  %s (last 10 lines):\n' "$ERR_LOG"
    $SUDO tail -n 10 "$ERR_LOG" 2>/dev/null | sed 's/^/    /'
fi
if [[ -f "$OUT_LOG" ]]; then
    printf '  %s (last 10 lines):\n' "$OUT_LOG"
    $SUDO tail -n 10 "$OUT_LOG" 2>/dev/null | sed 's/^/    /'
fi

printf '\n'
