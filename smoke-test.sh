#!/usr/bin/env bash
set -Eeuo pipefail

root_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
project="aw-smoke-$$-${RANDOM}-${RANDOM}"
export AW_PORT=0
compose=(docker compose -p "$project" -f "$root_dir/compose.yaml")

cleanup() {
    local status=$?
    trap - EXIT
    if (( status != 0 )); then
        "${compose[@]}" logs --no-color >&2 || true
    fi
    if ! "${compose[@]}" down --volumes --remove-orphans; then
        echo "No se pudieron eliminar los recursos del test: $project" >&2
        status=1
    fi
    exit "$status"
}
trap cleanup EXIT

"${compose[@]}" up --build -d
address="$("${compose[@]}" port activitywatch 5600)"
url="http://$address"

wait_for_server() {
    local attempt
    for ((attempt = 0; attempt < 60; attempt++)); do
        if curl --noproxy '*' -fsS --max-time 2 "$url/api/0/info" > /dev/null 2>&1; then
            return 0
        fi
        sleep 1
    done
    echo "El servidor no respondió en $url" >&2
    return 1
}

wait_for_server
curl --noproxy '*' -fsS "$url/api/0/info" \
    | python3 -c 'import json, sys; data = json.load(sys.stdin); assert isinstance(data["version"], str) and data["version"]'
curl --noproxy '*' -fsSL "$url/" | grep -qi '<html'
curl --noproxy '*' -fsS -X POST -H 'Content-Type: application/json' \
    -d '{"client":"smoke-test","type":"test.smoke","hostname":"smoke-test"}' \
    "$url/api/0/buckets/smoke-test" > /dev/null

"${compose[@]}" restart activitywatch
wait_for_server
curl --noproxy '*' -fsS "$url/api/0/buckets/smoke-test" \
    | python3 -c 'import json, sys; data = json.load(sys.stdin); assert data["id"] == "smoke-test"'
echo "Test de humo correcto: API, interfaz y persistencia."
