# Hosted Chrome validation

## 2 November 2026: current single-node Ubuntu bootstrap

The revised [bootstrap lab](https://killercoda.com/saiyampathak/course/book-labs/01-kubeadm-bootstrap) uses one Ubuntu4GB VM. In a fresh published session, all 16 visible task blocks were executed separately and exited 0. The initial unsolved CHECK was rejected; Kubernetes v1.35.9, Cilium 1.20.2, cluster DNS and Service HTTP passed the direct verifier and the actual browser CHECK reached **Cluster created**. No solution helper was invoked. All six automatically delivered assets matched source commit `01cf7fe07bfde1ca2020e71fd66fd2856ef2bbd8` before and after the replay. The observed backend supplied one CPU and about 3.8 GiB RAM.

The [dated report](evidence/ubuntu-bootstrap-2026-11-02/README.md), [raw result](evidence/ubuntu-bootstrap-2026-11-02/results.json) and [completion screenshot](evidence/ubuntu-bootstrap-2026-11-02/published-ubuntu/20-browser-check-complete.png) preserve this run. A separate plain-Ubuntu replay passed the same 16 blocks and direct verifier on about 1.9 GiB RAM; that playground had no course CHECK. Its four-file manual transfer proof is distinct from the published run's six automatically delivered assets. The [privacy review](evidence/ubuntu-bootstrap-2026-11-02/privacy-check.json) covers all 37 new replay images.

The [current assembly](evidence/current/results.json) contains **33 completed labs / 85 CHECKs**: 32 unchanged October records / 84 CHECKs and the new November bootstrap / one CHECK. This is not a full November replay. The following October results remain historical; both earlier bootstrap records describe the superseded two-VM exercise.

## 8 October 2026: historical full-course suite

Recorded 8 October 2026. **All 33 published labs passed all 85 browser CHECKs in Chrome**, covering all 69 book scenarios plus the supporting offline audit exercise. The [companion course](https://killercoda.com/saiyampathak/course/book-labs) contains 32 practical labs and one offline exercise.

Each final record includes setup readiness, actual CHECK advancement to the finish page, current-source verification and a completion screenshot. Prepared unsolved states were rejected before the supplied solutions were run. State-sensitive tasks, including the two-node upgrade, were checked in order. The [combined results](evidence/hosted-full-2026-10-08/results.json) retain the original execution details and the evidence scope for each lab.

| Lab | Passed CHECKs | Completion evidence |
|---|---:|---|
| [cka-01-rbac](https://killercoda.com/saiyampathak/course/book-labs/01-rbac) | 3/3 | [Screenshot](evidence/hosted-full-2026-10-08/cka-01-rbac-completed.jpg) |
| [cka-02-service-repair](https://killercoda.com/saiyampathak/course/book-labs/02-service-repair) | 2/2 | [Screenshot](evidence/hosted-full-2026-10-08/cka-02-service-repair-completed.jpg) |
| [cka-03-kustomize](https://killercoda.com/saiyampathak/course/book-labs/03-kustomize) | 2/2 | [Screenshot](evidence/hosted-full-2026-10-08/cka-03-kustomize-completed.jpg) |
| [cka-04-persistent-volume](https://killercoda.com/saiyampathak/course/book-labs/04-persistent-volume) | 2/2 | [Screenshot](evidence/hosted-full-2026-10-08/cka-04-persistent-volume-completed.jpg) |
| [cka-05-scheduling](https://killercoda.com/saiyampathak/course/book-labs/05-scheduling) | 4/4 | [Screenshot](evidence/hosted-full-2026-10-08/cka-05-final-completed.jpg) |
| [cka-06-rollout-recovery](https://killercoda.com/saiyampathak/course/book-labs/06-rollout-recovery) | 3/3 | [Screenshot](evidence/hosted-full-2026-10-08/cka-06-rollout-recovery-completed.jpg) |
| [cka-07-pod-lifecycle](https://killercoda.com/saiyampathak/course/book-labs/07-pod-lifecycle) | 5/5 | [Screenshot](evidence/hosted-full-2026-10-08/cka-07-pod-lifecycle-completed.jpg) |
| [cka-08-static-pods-logs](https://killercoda.com/saiyampathak/course/book-labs/08-static-pods-logs) | 3/3 | [Screenshot](evidence/hosted-full-2026-10-08/cka-08-static-pods-logs-completed.jpg) |
| [cka-09-metrics-autoscaling](https://killercoda.com/saiyampathak/course/book-labs/09-metrics-autoscaling) | 2/2 | [Screenshot](evidence/hosted-full-2026-10-08/cka09-final-completed.png) |
| [cka-10-probes-configuration](https://killercoda.com/saiyampathak/course/book-labs/10-probes-configuration) | 4/4 | [Screenshot](evidence/hosted-full-2026-10-08/cka-10-probes-configuration-completed.jpg) |
| [cka-11-services-networkpolicy](https://killercoda.com/saiyampathak/course/book-labs/11-services-networkpolicy) | 2/2 | [Screenshot](evidence/hosted-full-2026-10-08/cka-11-services-networkpolicy-completed.jpg) |
| [cka-12-csi-volumes](https://killercoda.com/saiyampathak/course/book-labs/12-csi-volumes) | 2/2 | [Screenshot](evidence/hosted-full-2026-10-08/cka-12-csi-volumes-completed.jpg) |
| [cka-13-helm-certificates](https://killercoda.com/saiyampathak/course/book-labs/13-helm-certificates) | 2/2 | [Screenshot](evidence/hosted-full-2026-10-08/cka-13-helm-certificates-completed.jpg) |
| [cka-14-gateway-ingress](https://killercoda.com/saiyampathak/course/book-labs/14-gateway-ingress) | 2/2 | [Screenshot](evidence/hosted-full-2026-10-08/cka14-service-fix-completed.png) |
| [cks-01-networkpolicy](https://killercoda.com/saiyampathak/course/book-labs/01-networkpolicy) | 3/3 | [Screenshot](evidence/hosted-full-2026-10-08/cks01-final-completed.png) |
| [cks-02-pod-security](https://killercoda.com/saiyampathak/course/book-labs/02-pod-security) | 2/2 | [Screenshot](evidence/hosted-full-2026-10-08/cks02-final-completed.png) |
| [cks-03-runtime-hardening](https://killercoda.com/saiyampathak/course/book-labs/03-runtime-hardening) | 3/3 | [Screenshot](evidence/hosted-full-2026-10-08/cks03-final-completed.png) |
| [cks-04-serviceaccount](https://killercoda.com/saiyampathak/course/book-labs/04-serviceaccount) | 4/4 | [Screenshot](evidence/hosted-full-2026-10-08/cks04-final-completed.png) |
| [cks-05-image-admission](https://killercoda.com/saiyampathak/course/book-labs/05-image-admission) | 2/2 | [Screenshot](evidence/hosted-full-2026-10-08/cks05-completed.png) |
| [cks-06-audit-policy](https://killercoda.com/saiyampathak/course/book-labs/06-audit-policy) | 1/1 | [Screenshot](evidence/hosted-full-2026-10-08/cks06-completed.png) |
| [cks-07-supply-chain](https://killercoda.com/saiyampathak/course/book-labs/07-supply-chain) | 6/6 | [Screenshot](evidence/hosted-full-2026-10-08/cks07-final-completed.png) |
| [cks-08-host-security](https://killercoda.com/saiyampathak/course/book-labs/08-host-security) | 5/5 | [Screenshot](evidence/hosted-full-2026-10-08/cks08-completed.png) |
| [cks-09-ingress-mtls](https://killercoda.com/saiyampathak/course/book-labs/09-ingress-mtls) | 2/2 | [Screenshot](evidence/hosted-full-2026-10-08/cks09-final-completed.png) |
| [cks-10-incident-investigation](https://killercoda.com/saiyampathak/course/book-labs/10-incident-investigation) | 2/2 | [Screenshot](evidence/hosted-full-2026-10-08/cks10-final-completed.png) |
| [infra-01-kubeadm-bootstrap](https://killercoda.com/saiyampathak/course/book-labs/01-kubeadm-bootstrap) | 1/1 | [Screenshot](evidence/hosted-full-2026-10-08/infra-01-kubeadm-bootstrap-completed.jpg) |
| [infra-02-cluster-upgrade](https://killercoda.com/saiyampathak/course/book-labs/02-cluster-upgrade) | 2/2 | [Screenshot](evidence/hosted-full-2026-10-08/infra-02-final-cluster-upgrade-completed.jpg) |
| [infra-03-etcd-recovery](https://killercoda.com/saiyampathak/course/book-labs/03-etcd-recovery) | 2/2 | [Screenshot](evidence/hosted-full-2026-10-08/infra-03-etcd-recovery-completed.png) |
| [infra-04-worker-operations](https://killercoda.com/saiyampathak/course/book-labs/04-worker-operations) | 4/4 | [Screenshot](evidence/hosted-full-2026-10-08/infra-04-worker-operations-completed.png) |
| [infra-05-ha-control-plane](https://killercoda.com/saiyampathak/course/book-labs/05-ha-control-plane) | 3/3 | [Screenshot](evidence/hosted-full-2026-10-08/infra-05-ha-control-plane-completed.png) |
| [infra-06-api-repair](https://killercoda.com/saiyampathak/course/book-labs/06-api-repair) | 1/1 | [Screenshot](evidence/hosted-full-2026-10-08/infra-06-api-repair-completed.png) |
| [infra-07-apiserver-security](https://killercoda.com/saiyampathak/course/book-labs/07-apiserver-security) | 2/2 | [Screenshot](evidence/hosted-full-2026-10-08/infra-07-apiserver-security-completed.png) |
| [infra-08-secret-encryption](https://killercoda.com/saiyampathak/course/book-labs/08-secret-encryption) | 1/1 | [Screenshot](evidence/hosted-full-2026-10-08/infra-08-secret-encryption-completed.png) |
| [infra-09-host-hardening](https://killercoda.com/saiyampathak/course/book-labs/09-host-hardening) | 1/1 | [Screenshot](evidence/hosted-full-2026-10-08/infra-09-direct-completed.jpg) |

## 16 October 2026: manual bootstrap supplement

The [kubeadm bootstrap lab](https://killercoda.com/saiyampathak/course/book-labs/01-kubeadm-bootstrap) at that date included all 18 command blocks directly in its task instructions. In a fresh hosted session, those blocks were pasted separately and in order; the all-in-one solution and cluster-building helpers were not invoked by the learner replay. The normal background setup reset the disposable environment first. Both nodes became Ready on Kubernetes v1.35.9, DNS succeeded from both explicitly placed Pods, the control-plane taint remained, and the unchanged verifier plus actual browser CHECK passed.

The [dated replay report](evidence/manual-bootstrap-2026-10-16/README.md) and [structured evidence](evidence/manual-bootstrap-2026-10-16/replay.json) bind the exact 18 block hashes, task-document hash, eight-asset observed aggregate, initial rejection and [CHECK completion](evidence/manual-bootstrap-2026-10-16/12-browser-check-completed.png). After instruction commit `bb7b8ba`, a separate fresh session delivered all 18 code blocks exactly; that follow-up checked publication only. The existing Helm v4.1.1 branch ran; the optional Helm 3.19.0 download branch did not. This supplement does not replace or re-date the 8 October canonical 33-lab/85-CHECK results, and does not claim execution of the separate native three-VM book route.

## Source and execution scope

The final suite used normal hosted terminals. Earlier terminal connection failures, cached assets and command-launcher attempts are retained as history; launcher-reported output alone is not used as proof. Retakes replaced affected final records. Source fingerprints or explicit byte comparisons with the immutable tested commit bind every indexed checker to the current source.

Most runs independently hashed every delivered asset. CKA service-repair and Kustomize used immutable tested-commit byte equivalence; their original runs did not capture an independent full-file hash. For CKS image-admission, offline audit and host-security, the setup, solution and indexed checkers were hashed, while some executed auxiliary helpers were not separately hashed. These limits are retained in each record; the report does not claim independent hashing of every auxiliary file.

Native bootstrap was replayed from a full reset with the published final helper pinned after the initial session had received an older cached helper. HA was tested through real join, member outage, load-balanced writes and recovery; a fresh automatic-delivery follow-up separately confirmed the final published assets. The two-node upgrade received the final assets automatically and passed the control-plane CHECK before the worker upgrade.

## Runtime issues corrected and retested

- The fresh-book setup audit found that Traefik chart 41.6.1 reads `service.spec.type`. CKA14 now explicitly creates a ClusterIP Service. Commit d4fa0a5 was pushed and a fresh automatic-delivery retake matched all 11 current assets, rejected both unsolved checks and completed both browser CHECKs. The earlier record remains in the history files.

- Native package selection no longer exits early under pipefail; package operations and reboot prompts work in the provider terminal.
- The hosted two-node underlay uses Cilium VXLAN on UDP port 4789 with MTU 1400. Packet captures and successful DNS from both nodes established these settings.
- NetworkPolicy checks exercise real allowed and denied traffic with Cilium identities, including the same-namespace peer and metadata isolation.
- HA setup tolerates the brief API interruption after resetting a member. Join handles the observed nested-host kernel-config and conditional CPU preflight constraints; recovery waits for the container runtime after a cold restart.
- Worker maintenance preserves its intended resident workload across a drain; the checker rejects a terminating replacement.
- Missing starting-state answer files and HTTPRoutes now produce readable checker failures instead of Python tracebacks.
- Autoscaling uses a 50m CPU request on the observed one-CPU hosted VM so the requested replicas fit. It still requires real CPU metrics, scaling above one replica and a fully ready Deployment. The hosted task explains this adaptation from the book example.

Ordinary hosted clusters, including the fresh CKA14 retake, were observed on Kubernetes 1.36.1. Native bootstrap installs its specified version and the upgrade lab performs a real 1.34.12 to 1.35.9 upgrade. HA uses three control-plane containers and a load balancer on one provider host, proving member/process failure and quorum rather than independent physical-host resilience.

The [local validation](VALIDATION.md) remains a separate dated record: 28 labs and 72 local checks. The [7 October hosted report](HOSTED-VALIDATION-2026-10-07.md) preserves the earlier 12-lab suite. Future source or backend changes require affected checks to be repeated.
