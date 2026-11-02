#!/usr/bin/env bash
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/infra.sh"
require_ready
if ! timeout 9 python3 "$ASSET_DIR/verify.py"; then
  printf 'FAIL: cluster checks did not complete successfully. Inspect the task checkpoints.\n' >&2
  exit 1
fi
