# Build a functioning two-VM cluster

Build Kubernetes **v1.35.9** on the two machines in this hosted lab: `controlplane` (`172.30.1.2`) and `node01` (`172.30.2.2`). Keep the control-plane scheduling taint. This environment has one worker; the book's separate three-VM recipe uses two workers.

Run the following blocks, in order, in the **controlplane root terminal**. The commands that begin with `ssh node01` run on the worker. Wait for each block to finish, and stop if it reports an error. The background setup has already reset the old cluster. Keep the provider's existing containerd configuration: do not reinstall containerd, overwrite its configuration, or run another reset midway through this exercise.

## 1. Confirm that setup has finished

```bash
if test -f /tmp/book-labs/infra-01-kubeadm-bootstrap/error; then
  cat /tmp/book-labs/infra-01-kubeadm-bootstrap/error
elif test -f /tmp/book-labs/infra-01-kubeadm-bootstrap/ready; then
  printf 'Ready. Start the scenario.\n'
else
  printf 'Setup is still running. Wait, then check again.\n'
fi
```{{exec}}

Continue only after the Ready message. Confirm the host names, addresses and running container runtime:

```bash
hostname
getent hosts controlplane node01
systemctl is-active containerd
ssh node01 'hostname; systemctl is-active containerd'
```{{exec}}

## 2. Configure the Kubernetes package repository

Disable swap on both hosts:

```bash
swapoff -a
ssh node01 'swapoff -a'
```{{exec}}

Keep the repository URL on one line. The final `/` in the generated `deb` entry is the APT suite; it is not a second line of the URL. This block replaces an incomplete `kubernetes.list` entry and overwrites the signing key without an interactive prompt.

```bash
K8S_REPO='https://pkgs.k8s.io/core:/stable:/v1.35/deb/'
KEYRING=/etc/apt/keyrings/book-kubernetes.gpg
install -d -m 0755 /etc/apt/keyrings
curl -fLsS --max-time 30 "${K8S_REPO}Release.key" \
  -o /tmp/book-kubernetes.key
gpg --dearmor --yes --output "$KEYRING" /tmp/book-kubernetes.key
printf 'deb [signed-by=%s] %s /\n' "$KEYRING" "$K8S_REPO" \
  > /etc/apt/sources.list.d/kubernetes.list
cat /etc/apt/sources.list.d/kubernetes.list
```{{exec}}

Copy this same repository configuration and public signing key to the worker:

```bash
ssh node01 'install -d -m 0755 /etc/apt/keyrings'
scp /etc/apt/keyrings/book-kubernetes.gpg \
  node01:/etc/apt/keyrings/book-kubernetes.gpg
scp /etc/apt/sources.list.d/kubernetes.list \
  node01:/etc/apt/sources.list.d/kubernetes.list
apt-get update -qq
ssh node01 'apt-get update -qq'
```{{exec}}

## 3. Install matching packages on both hosts

Resolve the repository's exact package suffix for **1.35.9**. This reads the entire package listing and does not silently select a newer Kubernetes release. The printed value must begin with `1.35.9-`; if it is empty, stop and inspect the repository error before continuing.

```bash
PKG=$(apt-cache madison kubeadm | \
  awk '!found && index($3,"1.35.9-")==1 {print $3; found=1}')
printf 'Selected package: %s\n' "$PKG"
test -n "$PKG"
```{{exec}}

Install the selected version locally, then on the worker. `--allow-downgrades` is needed because the reset teaching image may contain newer packages. `NEEDRESTART_MODE=l` keeps package installation noninteractive; the kubelet is managed explicitly below.

```bash
apt-mark unhold kubeadm kubelet kubectl
env DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=l \
  apt-get install -y --allow-downgrades \
  kubeadm="$PKG" kubelet="$PKG" kubectl="$PKG"
apt-mark hold kubeadm kubelet kubectl
systemctl daemon-reload
systemctl enable kubelet
```{{exec}}

```bash
ssh node01 'apt-mark unhold kubeadm kubelet kubectl'
ssh node01 "env DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=l \
  apt-get install -y --allow-downgrades \
  kubeadm=$PKG kubelet=$PKG kubectl=$PKG"
ssh node01 'apt-mark hold kubeadm kubelet kubectl'
ssh node01 'systemctl daemon-reload; systemctl enable kubelet'
kubeadm version -o short
ssh node01 'kubeadm version -o short'
```{{exec}}

Both version commands must print `v1.35.9`. Before `init` or `join`, the kubelet may restart while it waits for its cluster configuration.

## 4. Initialise the control plane

The hosted machines may expose only one CPU. Exempt only the CPU sizing check when necessary; all other preflight checks remain enabled.

```bash
KUBEADM_EXTRA=()
if test "$(nproc)" -lt 2; then
  KUBEADM_EXTRA=(--ignore-preflight-errors=NumCPU)
fi
kubeadm init "${KUBEADM_EXTRA[@]}" \
  --kubernetes-version v1.35.9 \
  --apiserver-advertise-address 172.30.1.2 \
  --control-plane-endpoint controlplane:6443 \
  --pod-network-cidr 10.244.0.0/16 \
  --cri-socket unix:///run/containerd/containerd.sock
```{{exec}}

Configure `kubectl` in this root terminal:

```bash
mkdir -p /root/.kube
cp /etc/kubernetes/admin.conf /root/.kube/config
export KUBECONFIG=/etc/kubernetes/admin.conf
kubectl get nodes
```{{exec}}

The control plane is normally `NotReady` until the Pod network is installed. Do not remove its scheduling taint.

## 5. Install Cilium for this hosted network

Helm may already be installed. If it is absent, this block downloads Helm 3.19.0 from its official distribution and verifies the published checksum:

```bash
if ! command -v helm >/dev/null; then
  HELM_ARCH=$(uname -m)
  case "$HELM_ARCH" in
    x86_64) HELM_ARCH=amd64 ;;
    aarch64|arm64) HELM_ARCH=arm64 ;;
  esac
  HELM_FILE="helm-v3.19.0-linux-$HELM_ARCH.tar.gz"
  curl -fLsS --max-time 120 "https://get.helm.sh/$HELM_FILE" \
    -o "/tmp/$HELM_FILE"
  HELM_SHA=$(curl -fLsS --max-time 30 \
    "https://get.helm.sh/$HELM_FILE.sha256sum" | awk '{print $1}')
  if printf '%s  %s\n' "$HELM_SHA" "/tmp/$HELM_FILE" | sha256sum -c -; then
    tar -xzf "/tmp/$HELM_FILE" -C /tmp
    install -m 0755 "/tmp/linux-$HELM_ARCH/helm" /usr/local/bin/helm
  fi
fi
helm version --short
```{{exec}}

Use UDP **4789** and MTU **1400** for this provider's network. Retain kube-proxy. The one-time `cleanState=true` removes Cilium state left by the cluster that background setup reset.

```bash
helm repo add cilium https://helm.cilium.io/ --force-update
helm repo update
helm install cilium cilium/cilium \
  --version 1.20.2 --namespace kube-system \
  --set cleanState=true \
  --set operator.replicas=1 \
  --set kubeProxyReplacement=false \
  --set routingMode=tunnel --set tunnelProtocol=vxlan \
  --set tunnelPort=4789 --set MTU=1400 \
  --set ipam.mode=cluster-pool \
  --set 'ipam.operator.clusterPoolIPv4PodCIDRList[0]=10.244.0.0/16'
```{{exec}}

## 6. Join the worker and wait for both nodes

Generate a fresh, short-lived join command and run it on `node01`. Keep the token private; the variable lets you use it without copying it into notes.

```bash
JOIN_COMMAND=$(kubeadm token create --ttl 30m --print-join-command)
ssh node01 "$JOIN_COMMAND --cri-socket unix:///run/containerd/containerd.sock"
unset JOIN_COMMAND
```{{exec}}

Wait for the CNI agents, operator and both nodes:

```bash
kubectl -n kube-system rollout status daemonset/cilium --timeout=300s
kubectl -n kube-system rollout status deployment/cilium-operator \
  --timeout=300s
kubectl wait --for=condition=Ready node --all --timeout=300s
```{{exec}}

Disable one-time state cleanup for future Cilium restarts, then wait for the updated agents and DNS:

```bash
helm upgrade cilium cilium/cilium \
  --version 1.20.2 --namespace kube-system \
  --reuse-values --set cleanState=false
kubectl -n kube-system rollout status daemonset/cilium --timeout=300s
kubectl -n kube-system rollout status deployment/coredns --timeout=300s
kubectl get nodes -o wide
```{{exec}}

## 7. Test DNS from each host

Create the namespace and the two Pods explicitly. The first Pod tolerates the control-plane taint; both use a node selector so each DNS test runs on the intended machine.

```bash
kubectl create namespace cka01 --dry-run=client -o yaml | kubectl apply -f -
cat <<'EOF' | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: dns-controlplane
  namespace: cka01
spec:
  nodeSelector:
    kubernetes.io/hostname: controlplane
  tolerations:
  - key: node-role.kubernetes.io/control-plane
    operator: Exists
    effect: NoSchedule
  containers:
  - name: dns
    image: busybox:1.37.0
    command: [sleep, '3600']
---
apiVersion: v1
kind: Pod
metadata:
  name: dns-node01
  namespace: cka01
spec:
  nodeSelector:
    kubernetes.io/hostname: node01
  containers:
  - name: dns
    image: busybox:1.37.0
    command: [sleep, '3600']
EOF
kubectl -n cka01 wait --for=condition=Ready \
  pod/dns-controlplane pod/dns-node01 --timeout=180s
```{{exec}}

```bash
kubectl -n cka01 get pods -o wide
kubectl -n cka01 exec dns-controlplane -- \
  nslookup kubernetes.default.svc.cluster.local
kubectl -n cka01 exec dns-node01 -- \
  nslookup kubernetes.default.svc.cluster.local
kubectl get node controlplane \
  -o jsonpath='{.spec.taints}{"\n"}'
```{{exec}}

Both lookups must return the Kubernetes Service address. The control-plane taint must still contain `node-role.kubernetes.io/control-plane` with effect `NoSchedule`.

Check the actual result, then use **CHECK**:

```bash
bash /opt/book-labs/infra-01-kubeadm-bootstrap/verify1.sh
```{{exec}}

The optional author solution remains available at `/opt/book-labs/infra-01-kubeadm-bootstrap/solution1.sh`, but all commands needed to complete the task are shown above.
