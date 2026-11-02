#!/usr/bin/env bash
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/infra.sh"
require_ready

# Author convenience: the same visible commands, in the same order.

# Visible command block 1
(
set -eu
test "$(id -u)" = 0
hostname
nproc
free -h
ip -br address
ip route
test ! -e /etc/kubernetes/admin.conf
systemctl is-active docker || true
docker ps --format '{{.Names}}' 2>/dev/null || true
python3 - <<'PY'
import ipaddress, json, subprocess
routes = json.loads(subprocess.check_output(['ip', '-j', '-4', 'route']))
pools = [ipaddress.ip_network(x) for x in ('10.244.0.0/16', '10.96.0.0/12')]
for route in routes:
    dest = route.get('dst', 'default')
    if dest == 'default':
        continue
    net = ipaddress.ip_network(dest, strict=False)
    assert not any(net.overlaps(pool) for pool in pools), (
        'Host route overlaps the planned Kubernetes network: ' + dest)
print('Host routes do not overlap the Pod or Service CIDR')
PY
)

# Visible command block 2
(
set -eu
export DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=l
apt-get update
apt-get install -y ca-certificates curl gpg python3 jq conntrack socat
)

# Visible command block 3
(
set -eu
swapoff -a
sed -i.bak '/^[^#].*[[:space:]]swap[[:space:]]/s/^/#/' /etc/fstab
modprobe overlay
modprobe br_netfilter
cat > /etc/modules-load.d/cka01.conf <<'MODULES'
overlay
br_netfilter
MODULES
cat > /etc/sysctl.d/99-cka01.conf <<'SYSCTL'
net.bridge.bridge-nf-call-iptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward = 1
SYSCTL
sysctl --system
swapon --show
)

# Visible command block 4
(
set -eu
export DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=l
if dpkg-query -W -f='${Status}' containerd.io 2>/dev/null |
   grep -qx 'install ok installed'; then
  apt-get install -y containerd.io
else
  apt-get install -y containerd
fi
containerd --version
runc --version
)

# Visible command block 5
(
set -eu
mkdir -p /etc/containerd
if test -f /etc/containerd/config.toml &&
   ! test -f /etc/containerd/config.toml.before-cka01; then
  cp /etc/containerd/config.toml /etc/containerd/config.toml.before-cka01
fi
containerd config default > /tmp/cka01-containerd.toml
python3 - <<'PY'
from pathlib import Path
import tomllib
p = Path('/tmp/cka01-containerd.toml')
s = p.read_text()
s = s.replace('SystemdCgroup = false', 'SystemdCgroup = true')
d = tomllib.loads(s)
assert not d.get('disabled_plugins'), 'CRI must not be disabled'
plugins = d['plugins']
cri = plugins.get('io.containerd.cri.v1.runtime')
if cri is None:
    cri = plugins['io.containerd.grpc.v1.cri']
assert cri['containerd']['runtimes']['runc']['options']['SystemdCgroup'] is True
p.write_text(s)
PY
install -m 0644 /tmp/cka01-containerd.toml /etc/containerd/config.toml
systemctl daemon-reload
systemctl enable --now containerd
systemctl restart containerd
systemctl is-active containerd
systemctl is-active docker || true
docker ps --format '{{.Names}}' 2>/dev/null || true
)

# Visible command block 6
(
set -eu
K8S_REPO=https://pkgs.k8s.io/core:/stable:/v1.35/deb
install -d -m 0755 /etc/apt/keyrings
curl -fsSL "$K8S_REPO/Release.key" -o /tmp/cka01-kubernetes.key
gpg --dearmor --yes -o /etc/apt/keyrings/kubernetes.gpg \
  /tmp/cka01-kubernetes.key
printf 'deb [signed-by=/etc/apt/keyrings/kubernetes.gpg] %s/ /\n' \
  "$K8S_REPO" > /etc/apt/sources.list.d/kubernetes.list
cat /etc/apt/sources.list.d/kubernetes.list
apt-get update
)

# Visible command block 7
(
set -eu
export DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=l
K8S_PACKAGE=$(apt-cache madison kubeadm |
  awk '$3 ~ /^1\.35\.9-/ && !seen {print $3; seen=1}')
test -n "$K8S_PACKAGE"
apt-get install -y kubeadm="$K8S_PACKAGE" kubelet="$K8S_PACKAGE" \
  kubectl="$K8S_PACKAGE"
apt-mark hold kubeadm kubelet kubectl
systemctl enable kubelet
kubeadm version -o short
kubectl version --client
)

# Visible command block 8
(
set -eu
cat > /etc/crictl.yaml <<'CRI'
runtime-endpoint: unix:///run/containerd/containerd.sock
image-endpoint: unix:///run/containerd/containerd.sock
timeout: 10
debug: false
CRI
crictl info > /tmp/cka01-cri-info.json
python3 - <<'PY'
import json
with open('/tmp/cka01-cri-info.json') as f:
    d = json.load(f)
assert any(c['type'] == 'RuntimeReady' and c['status'] is True
           for c in d['status']['conditions']), 'CRI runtime is not ready'
print('Container runtime is ready')
PY
)

# Visible command block 9
(
set -eu
PREFLIGHT=()
if test "$(nproc)" -lt 2; then
  PREFLIGHT=(--ignore-preflight-errors=NumCPU)
fi
kubeadm init --kubernetes-version v1.35.9 \
  --node-name cka01 \
  --cri-socket unix:///run/containerd/containerd.sock \
  --pod-network-cidr 10.244.0.0/16 \
  --skip-token-print "${PREFLIGHT[@]}"
)

# Visible command block 10
mkdir -p /root/.kube
install -m 0600 /etc/kubernetes/admin.conf /root/.kube/config
export KUBECONFIG=/root/.kube/config
kubectl get nodes -o wide

# Visible command block 11
(
set -eu
case "$(uname -m)" in
  x86_64) HELM_ARCH=amd64 ;;
  aarch64|arm64) HELM_ARCH=arm64 ;;
  *) printf 'Unsupported architecture\n' >&2; exit 1 ;;
esac
mkdir -p /tmp/cka01-helm
cd /tmp/cka01-helm
ARCHIVE="helm-v3.19.0-linux-${HELM_ARCH}.tar.gz"
curl -fsSLO "https://get.helm.sh/$ARCHIVE"
curl -fsSL "https://get.helm.sh/$ARCHIVE.sha256sum" -o helm.sha256
printf '%s  %s\n' "$(awk '{print $1}' helm.sha256)" "$ARCHIVE" |
  sha256sum -c -
tar -xzf "$ARCHIVE"
install -m 0755 "linux-${HELM_ARCH}/helm" /usr/local/bin/helm
helm version --short
)

# Visible command block 12
(
set -eu
helm repo add cilium https://helm.cilium.io/ --force-update
helm repo update
helm upgrade --install cilium cilium/cilium --version 1.20.2 \
  --namespace kube-system \
  --set operator.replicas=1 \
  --set kubeProxyReplacement=false \
  --set ipam.mode=cluster-pool \
  --set 'ipam.operator.clusterPoolIPv4PodCIDRList={10.244.0.0/16}' \
  --set routingMode=tunnel --set tunnelProtocol=vxlan \
  --set tunnelPort=4789 --set MTU=1400
)

# Visible command block 13
(
set -eu
kubectl taint nodes cka01 node-role.kubernetes.io/control-plane:NoSchedule-
kubectl uncordon cka01
kubectl -n kube-system rollout status daemonset/cilium --timeout=300s
kubectl -n kube-system rollout status deployment/cilium-operator --timeout=300s
kubectl -n kube-system rollout status deployment/coredns --timeout=300s
kubectl wait --for=condition=Ready node/cka01 --timeout=300s
kubectl get nodes -o wide
kubectl -n kube-system get pods
)

# Visible command block 14
(
set -eu
kubectl create namespace cka01
kubectl -n cka01 wait --for=create serviceaccount/default --timeout=60s
kubectl -n cka01 create deployment web --image=nginx:1.28.0-alpine
kubectl -n cka01 expose deployment web --port=80 --target-port=80
kubectl -n cka01 run client --image=busybox:1.37.0 \
  --restart=Never --command -- sleep 3600
kubectl -n cka01 rollout status deployment/web --timeout=180s
kubectl -n cka01 wait --for=condition=Ready pod/client --timeout=180s
kubectl -n cka01 get pods -o wide
)

# Visible command block 15
(
set -eu
kubectl -n cka01 exec client -- nslookup kubernetes.default.svc.cluster.local
kubectl -n cka01 exec client -- nslookup web.cka01.svc.cluster.local
kubectl -n cka01 exec client -- \
  wget -qO- -T 3 http://web.cka01.svc.cluster.local
)

bash "$ASSET_DIR/verify1.sh"
