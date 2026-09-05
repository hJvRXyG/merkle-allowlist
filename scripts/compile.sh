#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONTRACT="$ROOT_DIR/contracts/MerkleAllowlist.sol"
OUT_DIR="${1:-$ROOT_DIR/build}"

if ! command -v solc >/dev/null 2>&1; then
  printf 'solc was not found on PATH\n' >&2
  exit 1
fi

mkdir -p "$OUT_DIR"
solc --version
solc --bin --abi "$CONTRACT" -o "$OUT_DIR" --overwrite
printf 'artifacts written to %s\n' "$OUT_DIR"
