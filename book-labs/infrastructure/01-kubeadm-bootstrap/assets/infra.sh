#!/usr/bin/env bash
set -Eeuo pipefail
LAB_ID=infra-01-kubeadm-bootstrap
ASSET_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
STATE_DIR="${BOOK_LAB_STATE_ROOT:-/tmp/book-labs}/$LAB_ID"
export KUBECONFIG=/etc/kubernetes/admin.conf
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
require_ready() {
  test -f "$STATE_DIR/ready" || fail "Setup is incomplete: inspect $STATE_DIR/setup.log"
}
