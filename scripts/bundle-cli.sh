#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLI_DIR="$ROOT_DIR/packages/cli"
STAGE_DIR="$(mktemp -d)"
trap 'rm -rf "$STAGE_DIR"' EXIT

cd "$ROOT_DIR"

echo "1. Building monorepo..."
npm run build

echo "2. Packing patched internal packages..."
ANALYZER_TGZ=$(cd "$ROOT_DIR/packages/analyzer" && npm pack --pack-destination "$STAGE_DIR" | tail -n 1)
BUILD_TGZ=$(cd "$ROOT_DIR/packages/build" && npm pack --pack-destination "$STAGE_DIR" | tail -n 1)

echo "3. Staging polymer-cli with all bundled dependencies..."
cp -R "$CLI_DIR" "$STAGE_DIR/package"
cd "$STAGE_DIR/package"

rm -rf node_modules package-lock.json

node -e '
  const fs = require("fs");
  const pkg = JSON.parse(fs.readFileSync("package.json", "utf8"));
  fs.writeFileSync("package.json.orig", JSON.stringify(pkg.dependencies));
  pkg.dependencies["polymer-analyzer"] = "file:../" + process.argv[1];
  pkg.dependencies["polymer-build"] = "file:../" + process.argv[2];
  pkg.overrides = {
    "polymer-analyzer": "file:../" + process.argv[1],
    "polymer-build": "file:../" + process.argv[2]
  };
  pkg.bundleDependencies = Object.keys(pkg.dependencies);
  fs.writeFileSync("package.json", JSON.stringify(pkg, null, 2));
' "$ANALYZER_TGZ" "$BUILD_TGZ"

npm install --omit=dev --ignore-scripts --legacy-peer-deps

node -e '
  const fs = require("fs");
  const pkg = JSON.parse(fs.readFileSync("package.json", "utf8"));
  pkg.dependencies = JSON.parse(fs.readFileSync("package.json.orig", "utf8"));
  delete pkg.overrides;
  fs.unlinkSync("package.json.orig");
  fs.writeFileSync("package.json", JSON.stringify(pkg, null, 2));
'

# Remove transient files that npm pack normally excludes
rm -rf package-lock.json src test custom_typings tsconfig.json tslint.json

echo "4. Packing standalone archive (using tar to preserve bower nested node_modules)..."
COPYFILE_DISABLE=1 tar -czf "$ROOT_DIR/polymer-cli-bundled.tgz" -C "$STAGE_DIR" package

echo "Done: $ROOT_DIR/polymer-cli-bundled.tgz"