#!/usr/bin/env bash
set -euo pipefail

# Run with pinned versions of curl, jq, nix, and prefetch-npm-deps.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE="$SCRIPT_DIR/package.nix"
TAG="${1:-$(curl -sS --max-time 30 https://api.github.com/repos/open-webui/open-webui/releases/latest | jq -r .tag_name)}"
VERSION="${TAG#v}"

PREFETCH=$(nix flake prefetch --json "github:open-webui/open-webui/$TAG")
SOURCE_HASH=$(jq -r .hash <<<"$PREFETCH")
SOURCE_DIR=$(jq -r .storePath <<<"$PREFETCH")

sed -i "s/^  version = .*/  version = \"$VERSION\";/" "$PACKAGE"
sed -i "0,/^    hash = /s//    hash = \"$SOURCE_HASH\";/" "$PACKAGE"

NPM_HASH=$(prefetch-npm-deps "$SOURCE_DIR/package-lock.json")
sed -i "s/npmDepsHash = \"[^\"]*\"/npmDepsHash = \"$NPM_HASH\"/" "$PACKAGE"

PYODIDE_VERSION=$(jq -r '.packages["node_modules/pyodide"].version' "$SOURCE_DIR/package-lock.json")
PYODIDE_URL="https://github.com/pyodide/pyodide/releases/download/$PYODIDE_VERSION/pyodide-$PYODIDE_VERSION.tar.bz2"
PYODIDE_HASH=$(nix store prefetch-file --json "$PYODIDE_URL" | jq -r .hash)
sed -i "s/pyodideVersion = \"[^\"]*\"/pyodideVersion = \"$PYODIDE_VERSION\"/" "$PACKAGE"
sed -i "/pyodide = fetchurl {/,/}/ s/hash = \"[^\"]*\"/hash = \"$PYODIDE_HASH\"/" "$PACKAGE"

nixfmt "$PACKAGE"
echo "Updated Open WebUI to $VERSION. Review pyproject.toml dependency changes before building."
