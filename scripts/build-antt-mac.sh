#!/usr/bin/env bash
# Sparse-clone and build Anthropic's AnTT proof checker on macOS (Apple Silicon)
# without running the 4-6 hour x86-64 Linux Rattle compiler bootstrap.
#
# Usage:
#   ./scripts/build-antt-mac.sh            # fast opt-level=1 dev build (~3 min on M1 Max)
#   ./scripts/build-antt-mac.sh --release  # full fat-LTO release build (~11 min on M1 Max)
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
UPSTREAM_DIR="${ANTT_UPSTREAM_DIR:-$ROOT_DIR/../rattle-upstream}"
MODE="${1:-fast}"

if [ ! -d "$UPSTREAM_DIR/antt" ]; then
  git clone --depth 1 --filter=blob:none --sparse https://github.com/anthropics/rattle.git "$UPSTREAM_DIR"
  git -C "$UPSTREAM_DIR" sparse-checkout set antt
fi

cd "$UPSTREAM_DIR/antt"
if [ "$MODE" = "--release" ]; then
  cargo build --release --bin antt
  PROFILE_DIR="release"
else
  # antt/Cargo.toml sets [profile.dev] opt-level = 1, debug = 0 (skips fat LTO)
  cargo build --bin antt
  PROFILE_DIR="debug"
fi

TARGET_DIR="$(cargo metadata --format-version=1 --no-deps | python3 -c 'import sys,json; print(json.load(sys.stdin)["target_directory"])')"
echo "Built AnTT binary: $TARGET_DIR/$PROFILE_DIR/antt"
