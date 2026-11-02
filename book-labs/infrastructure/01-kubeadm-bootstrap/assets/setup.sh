#!/usr/bin/env bash
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/infra.sh"
mkdir -p "$STATE_DIR"
if test -f "$STATE_DIR/ready"; then
  printf 'Environment checks already completed; no installation or reset performed.\n'
  exit 0
fi
rm -f "$STATE_DIR/error"
trap 'rc=$?; if test "$rc" -ne 0; then printf "Setup checks failed (exit %s); inspect %s/setup.log\n" "$rc" "$STATE_DIR" > "$STATE_DIR/error"; fi' EXIT
exec > >(tee "$STATE_DIR/setup.log") 2>&1
test "$(id -u)" = 0
source /etc/os-release
test "$ID" = ubuntu || fail 'Use the Ubuntu image.'
test "$VERSION_ID" = 24.04 || fail 'Use Ubuntu 24.04.'
case "$(uname -m)" in x86_64|aarch64|arm64) ;; *) fail 'Use amd64 or arm64 Ubuntu.' ;; esac
for tool in bash systemctl timeout python3 ip; do
  command -v "$tool" >/dev/null || fail "The Ubuntu image is missing $tool"
done
python3 -c 'import tomllib' || fail 'Python 3.11 or newer is required.'
test -d /run/systemd/system || fail 'A real systemd Ubuntu VM is required.'
awk '/MemTotal/ {exit !($2 >= 1800000)}' /proc/meminfo || fail 'Use the Ubuntu 4GB image.'
test ! -e /etc/kubernetes/admin.conf || fail 'Use a fresh Ubuntu session, not a running cluster.'
test ! -e /etc/kubernetes/manifests/kube-apiserver.yaml || fail 'Use a fresh Ubuntu session.'
printf 'Ubuntu %s; architecture %s; CPUs %s. No Kubernetes installation performed.\n' "$VERSION_ID" "$(uname -m)" "$(nproc)"
touch "$STATE_DIR/ready"
trap - EXIT
printf 'Ready: install the single-node cluster using the visible commands.\n'
