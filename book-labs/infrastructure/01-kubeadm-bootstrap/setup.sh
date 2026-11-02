#!/usr/bin/env bash
set -eu
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
if test -f "$here/assets/setup.sh"; then exec bash "$here/assets/setup.sh"; fi
asset_dir=/opt/book-labs/infra-01-kubeadm-bootstrap
for attempt in $(seq 1 30); do
  if test -f "$asset_dir/setup.sh" && test -f "$asset_dir/infra.sh"; then
    exec bash "$asset_dir/setup.sh"
  fi
  sleep 1
done
mkdir -p /tmp/book-labs/infra-01-kubeadm-bootstrap
printf 'Required assets missing\n' > /tmp/book-labs/infra-01-kubeadm-bootstrap/error
printf 'FAIL: required assets are missing from %s\n' "$asset_dir" >&2
exit 1
