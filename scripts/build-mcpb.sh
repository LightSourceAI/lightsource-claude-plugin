#!/usr/bin/env bash
# Builds the LightSource desktop extension (dist/lightsource.mcpb) from extension/manifest.json
# and the shared server in mcp-server/index.js. An .mcpb file is a zip with manifest.json at its root.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
dist="$root/dist"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT

mkdir -p "$stage/server" "$dist"
cp "$root/extension/manifest.json" "$stage/manifest.json"
cp "$root/mcp-server/index.js" "$stage/server/index.js"

rm -f "$dist/lightsource.mcpb"
(cd "$stage" && zip -q -X -r "$dist/lightsource.mcpb" manifest.json server)
echo "$dist/lightsource.mcpb"
