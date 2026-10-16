# Hosted manual bootstrap replay — 16 October 2026

**Pass.** The 18 visible command blocks in infrastructure/01-kubeadm-bootstrap/step1.md were executed separately and in order through the Chrome extension in a fresh Killercoda environment. The all-in-one solution/build scripts were not invoked by the learner replay. The normal platform background setup reset the disposable cluster before the test.

Both controlplane (172.30.1.2) and node01 (172.30.2.2) became Ready on Kubernetes v1.35.9. DNS succeeded from both explicitly placed Pods, the control-plane NoSchedule taint remained, the unchanged direct verifier passed, and the actual Killercoda CHECK reached the completion page. The initial verifier had failed before the commands were run.

The repository update was published as `bb7b8ba28a71c8c16380b13d3f6b517f86cfcf24`. A separate fresh delivery-only session displayed all 18 blocks, and their visible DOM text matched the tested source exactly after removing the HTML's single final newline. Both test environments were exited. The user's active environment was not operated.

The tested step SHA-256 is `0ac3011c4c2864a7fd098b3a54377b87b7aab4b42ff1bb045c33058d4aa0c8a0`. The observed eight-asset aggregate `b7b25853a2fcda8ef8764d98563687fa85fb5d419001b016197846f9e489e2f9` matches current local assets. Per-block and per-asset hashes are recorded in replay.json. The longest command line is 78 columns.

The provider supplied containerd 2.2.1 and Helm v4.1.1 (`v4.1.1+g5caf004`). The exact Helm template/short output is visible in 15-helm-version-delimited.png. The existing Helm branch was exercised; the optional Helm 3.19.0 download branch was not. Earlier progress-message misreadings of Helm's compact output are superseded by this explicit terminal capture.

No generated token value, kubeconfig content or private key is included in these artifacts. The token-bearing kubeadm-init output was not saved as evidence. Literal commands use JOIN_COMMAND without its runtime value.

This report covers this one manual hosted route and its fresh public delivery. It does not claim a new replay of all 33 labs, all book commands, the native three-VM route, or the unexecuted Helm fallback. Historical 33-lab/85-check evidence retains its original date and scope.

The public supplement includes eight selected proof frames. [Structured results](replay.json), [exact tested commands](tested-command-blocks.md), [delivered command text](16-delivered-code-blocks.json), [actual CHECK completion](12-browser-check-completed.png) and [fresh instruction delivery](16-published-instructions.png) retain the relevant provenance without the token-bearing init output. Each published frame was visually reviewed before release.
