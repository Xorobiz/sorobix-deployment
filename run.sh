#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

if ! command -v docker >/dev/null 2>&1; then
  echo "docker is required to deploy the Sorobix stack" >&2
  exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
  echo "docker compose v2 is required to deploy the Sorobix stack" >&2
  exit 1
fi

mkdir -p traefik
if [[ ! -f traefik/acme.json ]]; then
  touch traefik/acme.json
  chmod 600 traefik/acme.json
fi

clone_or_update() {
  local repo_url="$1"
  local directory="$2"
  local branch="$3"

  if [[ -d "$directory/.git" ]]; then
    echo "Updating $directory..."
    git -C "$directory" fetch --all --prune
    git -C "$directory" checkout "$branch"
    git -C "$directory" pull --ff-only origin "$branch"
  else
    echo "Cloning $directory..."
    git clone --branch "$branch" "$repo_url" "$directory"
  fi
}

clone_or_update "${WASM_HANDLER_REPO:-https://github.com/Xorobiz/wasm-handler.git}" wasm-handler main
clone_or_update "${SOROBIX_API_REPO:-https://github.com/Xorobiz/sorobix-api.git}" sorobix-api-rs master

echo "Building wasm-handler image..."
docker build -t "${WASM_HANDLER_IMAGE:-wasm-handler:latest}" wasm-handler
echo "Building sorobix-api-rs image..."
docker build -t "${SOROBIX_API_IMAGE:-sorobix-api-rs:latest}" sorobix-api-rs

echo "Starting the Sorobix stack..."
docker compose up --detach
echo "Sorobix stack is up. Use 'docker compose logs -f' to follow service logs."
