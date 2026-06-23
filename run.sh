#!/bin/bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export CONFIG_DIR="$DIR"

set -a
# shellcheck source=/dev/null
source "$DIR/.env"
set +a

exec sing-box run -c <(envsubst < "$DIR/config.json.tmpl")
