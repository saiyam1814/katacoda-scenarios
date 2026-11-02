#!/usr/bin/env bash
set -eu
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
if test -f "$here/assets/solution1.sh"; then exec bash "$here/assets/solution1.sh"; fi
asset_dir=/opt/book-labs/infra-01-kubeadm-bootstrap
for attempt in $(seq 1 1); do
  if test -f "$asset_dir/solution1.sh" && test -f "$asset_dir/infra.sh"; then
    exec bash "$asset_dir/solution1.sh"
  fi
  sleep 1
done
printf 'FAIL: required assets are missing from %s\n' "$asset_dir" >&2
exit 1
