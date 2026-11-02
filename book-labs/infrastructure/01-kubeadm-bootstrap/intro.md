# Install Kubernetes on one Ubuntu VM

Start with the **Ubuntu 4GB** environment and build a single-node Kubernetes cluster yourself. The background script checks the base machine only. It does not install packages, initialise Kubernetes or reset a pre-existing cluster.

Run the task's commands in the root terminal. Install and configure containerd, install the pinned kubeadm tools, initialise the control plane, install Cilium, and run ordinary Pods on the same node. This exercise has no worker machine or SSH step. Removing the control-plane taint is deliberate for this one-node practice cluster.

Wait for **Ready** before starting. If you see a prompt without the Ready message, check setup:

```bash
STATE=/tmp/book-labs/infra-01-kubeadm-bootstrap
if test -f "$STATE/error"; then
  cat "$STATE/error"
elif test -f "$STATE/ready"; then
  printf 'Ready. Start with the task.\n'
else
  tail -n 20 "$STATE/setup.log" 2>/dev/null || true
fi
```{{exec}}

Use a fresh disposable session. The runtime configuration is changed for this exercise, so do not run it on a machine with important Docker workloads. Keep generated cluster credentials private. The task suppresses the bootstrap token in kubeadm's output.
