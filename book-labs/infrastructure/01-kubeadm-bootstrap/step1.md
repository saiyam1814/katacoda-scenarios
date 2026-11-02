# Build a single-node cluster on Ubuntu

Create Kubernetes **v1.35.9** on this one Ubuntu VM using kubeadm and containerd. Install Cilium **1.20.2**, allow ordinary workloads on the control-plane node, and prove that a Pod can resolve cluster DNS and reach a Service. The Kubernetes node will be named `cka01`; keep the VM's existing hostname and network configuration. There is no worker VM or SSH step.

Run every block below, in order, in the **root terminal**. Wait for each block to finish successfully before continuing. The background setup only checks the environment; it does not install Kubernetes. This is a fresh, disposable Ubuntu environment. Docker and Podman may already be installed; we keep their package family and configure the shared containerd service for Kubernetes. Do not use these runtime changes on a machine with workloads you need to preserve.

## 1. Inspect the VM and install tools

Confirm root access, memory, the local network and that Kubernetes has not already been initialised. Do not print kubeconfig or private key contents.

```bash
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
```{{exec}}

Install the tools used in the following commands. The subshell stops this block if a command fails without changing your interactive shell's options.

```bash
(
set -eu
export DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=l
apt-get update
apt-get install -y ca-certificates curl gpg python3 jq conntrack socat
)
```{{exec}}

## 2. Prepare the kernel and disable swap

Kubernetes needs IP forwarding. The modules and sysctl files below make the settings explicit. The swap edit leaves non-swap mount entries unchanged.

```bash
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
```{{exec}}

## 3. Install and configure containerd

Docker's `containerd.io` package and Ubuntu's `containerd` package conflict. Keep `containerd.io` when it is already installed; otherwise install Ubuntu's package. This is an explicit package installation even when the package is already present.

```bash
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
```{{exec}}

Back up the provider configuration once. Generate a default configuration using the installed containerd binary, then enable systemd cgroups in its runc options. The plugin name differs between containerd 1.x and 2.x, so validate the generated TOML rather than adding an assumed section. The default configuration enables CRI.

```bash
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
```{{exec}}

## 4. Install the Kubernetes packages

The repository address must stay on one line in its file. Construct it from a short variable, and make the signing-key conversion non-interactive.

```bash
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
```{{exec}}

Select the package build for **1.35.9** and install the same version of kubeadm, kubelet and kubectl. The lookup consumes the whole package index so it also works with shell pipefail enabled. If that patch is unavailable, stop and inspect the package list rather than silently installing a different version.

```bash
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
```{{exec}}

Configure crictl and confirm that containerd's CRI is ready. `NetworkReady` can still be false before Cilium is installed; `RuntimeReady` must be true.

```bash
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
```{{exec}}

## 5. Initialise the control plane

Use only the conditional CPU exception for this small practice VM. All other kubeadm preflight checks remain enabled. The command suppresses the bootstrap token in its output; this single-node exercise does not join another machine.

```bash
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
```{{exec}}

Set up kubectl for the root terminal. Keep this credential file private; inspect the node rather than printing the file.

```bash
mkdir -p /root/.kube
install -m 0600 /etc/kubernetes/admin.conf /root/.kube/config
export KUBECONFIG=/root/.kube/config
kubectl get nodes -o wide
```{{exec}}

At this point `cka01` can be `NotReady` because the Pod network is not installed.

## 6. Install Cilium

Install a pinned Helm client and check its published checksum before using it.

```bash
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
```{{exec}}

Use one Cilium operator replica on this one-node cluster. Keep kube-proxy. The Pod CIDR matches kubeadm; the MTU and tunnel port suit the hosted network. A single-node test does not prove cross-host overlay connectivity.

```bash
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
```{{exec}}

## 7. Allow workloads on the only node

Normally a dedicated control plane keeps its `NoSchedule` taint. This exercise has one node, so remove that taint to let the scheduler place ordinary Pods there. Do not add control-plane tolerations to the test application.

```bash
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
```{{exec}}

## 8. Create an application and a DNS client

Create every object explicitly. Both Pods use the normal scheduler and cluster DNS, without host networking, node pinning or control-plane tolerations.

```bash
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
```{{exec}}

Resolve the Kubernetes Service and the application Service from inside the client Pod. Then make a real HTTP request through the Service.

```bash
(
set -eu
kubectl -n cka01 exec client -- nslookup kubernetes.default.svc.cluster.local
kubectl -n cka01 exec client -- nslookup web.cka01.svc.cluster.local
kubectl -n cka01 exec client -- \
  wget -qO- -T 3 http://web.cka01.svc.cluster.local
)
```{{exec}}

The HTTP response must contain the nginx welcome page. Run the lab check, then click **CHECK**.

```bash
bash /opt/book-labs/infra-01-kubeadm-bootstrap/verify1.sh
```{{exec}}

You have built a real single-node cluster. Worker joining, drain behaviour between nodes and high availability belong to the separate multi-node exercises. To repeat this installation, exit the scenario and start a fresh Ubuntu session.
