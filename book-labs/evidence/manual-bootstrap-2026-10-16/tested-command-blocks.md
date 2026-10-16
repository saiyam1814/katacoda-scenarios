# Exact manually replayed hosted command blocks

These are the 18 blocks from the tested step1.md. Runtime-generated token values are not included.

## Block 1

```bash
if test -f /tmp/book-labs/infra-01-kubeadm-bootstrap/error; then
  cat /tmp/book-labs/infra-01-kubeadm-bootstrap/error
elif test -f /tmp/book-labs/infra-01-kubeadm-bootstrap/ready; then
  printf 'Ready. Start the scenario.\n'
else
  printf 'Setup is still running. Wait, then check again.\n'
fi
```

## Block 2

```bash
hostname
getent hosts controlplane node01
systemctl is-active containerd
ssh node01 'hostname; systemctl is-active containerd'
```

## Block 3

```bash
swapoff -a
ssh node01 'swapoff -a'
```

## Block 4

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
```

## Block 5

```bash
ssh node01 'install -d -m 0755 /etc/apt/keyrings'
scp /etc/apt/keyrings/book-kubernetes.gpg \
  node01:/etc/apt/keyrings/book-kubernetes.gpg
scp /etc/apt/sources.list.d/kubernetes.list \
  node01:/etc/apt/sources.list.d/kubernetes.list
apt-get update -qq
ssh node01 'apt-get update -qq'
```

## Block 6

```bash
PKG=$(apt-cache madison kubeadm | \
  awk '!found && index($3,"1.35.9-")==1 {print $3; found=1}')
printf 'Selected package: %s\n' "$PKG"
test -n "$PKG"
```

## Block 7

```bash
apt-mark unhold kubeadm kubelet kubectl
env DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=l \
  apt-get install -y --allow-downgrades \
  kubeadm="$PKG" kubelet="$PKG" kubectl="$PKG"
apt-mark hold kubeadm kubelet kubectl
systemctl daemon-reload
systemctl enable kubelet
```

## Block 8

```bash
ssh node01 'apt-mark unhold kubeadm kubelet kubectl'
ssh node01 "env DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=l \
  apt-get install -y --allow-downgrades \
  kubeadm=$PKG kubelet=$PKG kubectl=$PKG"
ssh node01 'apt-mark hold kubeadm kubelet kubectl'
ssh node01 'systemctl daemon-reload; systemctl enable kubelet'
kubeadm version -o short
ssh node01 'kubeadm version -o short'
```

## Block 9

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
```

## Block 10

```bash
mkdir -p /root/.kube
cp /etc/kubernetes/admin.conf /root/.kube/config
export KUBECONFIG=/etc/kubernetes/admin.conf
kubectl get nodes
```

## Block 11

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
```

## Block 12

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
```

## Block 13

```bash
JOIN_COMMAND=$(kubeadm token create --ttl 30m --print-join-command)
ssh node01 "$JOIN_COMMAND --cri-socket unix:///run/containerd/containerd.sock"
unset JOIN_COMMAND
```

## Block 14

```bash
kubectl -n kube-system rollout status daemonset/cilium --timeout=300s
kubectl -n kube-system rollout status deployment/cilium-operator \
  --timeout=300s
kubectl wait --for=condition=Ready node --all --timeout=300s
```

## Block 15

```bash
helm upgrade cilium cilium/cilium \
  --version 1.20.2 --namespace kube-system \
  --reuse-values --set cleanState=false
kubectl -n kube-system rollout status daemonset/cilium --timeout=300s
kubectl -n kube-system rollout status deployment/coredns --timeout=300s
kubectl get nodes -o wide
```

## Block 16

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
```

## Block 17

```bash
kubectl -n cka01 get pods -o wide
kubectl -n cka01 exec dns-controlplane -- \
  nslookup kubernetes.default.svc.cluster.local
kubectl -n cka01 exec dns-node01 -- \
  nslookup kubernetes.default.svc.cluster.local
kubectl get node controlplane \
  -o jsonpath='{.spec.taints}{"\n"}'
```

## Block 18

```bash
bash /opt/book-labs/infra-01-kubeadm-bootstrap/verify1.sh
```
