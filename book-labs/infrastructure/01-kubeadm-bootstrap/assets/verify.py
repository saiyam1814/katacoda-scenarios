#!/usr/bin/env python3
"""Read-only cluster checks plus real in-Pod DNS/HTTP probes; no setup/solution work."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tomllib


class CheckFailed(Exception):
    pass


def need(condition, message):
    if not condition:
        raise CheckFailed(message)


def ready(obj):
    return any(c.get('type') == 'Ready' and c.get('status') == 'True'
               for c in obj.get('status', {}).get('conditions', []))


def items_by_kind(data, kind):
    return {o['metadata']['name']: o for o in data['items'] if o['kind'] == kind}


def scheduled_pod(pod):
    spec = pod['spec']
    need(spec.get('nodeName') == 'cka01' and ready(pod),
         'Application and client Pods must be Ready on cka01')
    need(not spec.get('hostNetwork') and spec.get('dnsPolicy') == 'ClusterFirst',
         'Use ordinary Pod networking and ClusterFirst DNS')
    need(not spec.get('hostAliases') and not spec.get('dnsConfig'),
         'Do not replace cluster DNS with host aliases or custom DNS')
    need(spec.get('schedulerName', 'default-scheduler') == 'default-scheduler',
         'Use the normal Kubernetes scheduler')
    need(not pod['metadata'].get('deletionTimestamp'), 'A test Pod is terminating')
    for tol in spec.get('tolerations', []):
        need(tol.get('key') not in ('node-role.kubernetes.io/control-plane',
                                   'node-role.kubernetes.io/master'),
             'The test Pods must not tolerate the control-plane taint')
        need(not (not tol.get('key') and tol.get('operator') == 'Exists'),
             'Do not add a blanket taint toleration to the test Pods')


def validate_cluster(nodes, system, app, runtime, version):
    need(version.get('serverVersion', {}).get('gitVersion') == 'v1.35.9',
         'The API server must run v1.35.9')
    need(len(nodes.get('items', [])) == 1, 'Create exactly one Kubernetes node')
    node = nodes['items'][0]
    need(node['metadata']['name'] == 'cka01', 'Name the Kubernetes node cka01')
    need(ready(node), 'The node must be Ready')
    need(node['status']['nodeInfo']['kubeletVersion'] == 'v1.35.9',
         'The kubelet must run v1.35.9')
    need(node['status']['nodeInfo']['containerRuntimeVersion'].startswith('containerd://'),
         'The node must use containerd')
    need(not node['spec'].get('unschedulable'), 'Uncordon the node')
    need(not any(t.get('effect') in ('NoSchedule', 'NoExecute')
                 for t in node['spec'].get('taints', [])),
         'Remove blocking taints so ordinary Pods can be scheduled')
    need(all(any(c.get('type') == name and c.get('status') is True
                 for c in runtime['status']['conditions'])
             for name in ('RuntimeReady', 'NetworkReady')),
         'The CRI runtime and Pod network must both be ready')
    ds = items_by_kind(system, 'DaemonSet').get('cilium', {})
    status = ds.get('status', {})
    need(status.get('desiredNumberScheduled') == 1 and status.get('numberReady') == 1
         and status.get('updatedNumberScheduled') == 1,
         'The Cilium agent must be updated and Ready on the node')
    need(any(c.get('image', '').split('@')[0].endswith(':v1.20.2')
             for c in ds.get('spec', {}).get('template', {}).get('spec', {})
             .get('containers', [])), 'Install Cilium v1.20.2')
    deployments = items_by_kind(system, 'Deployment')
    for name in ('cilium-operator', 'coredns'):
        dep = deployments.get(name, {})
        status = dep.get('status', {})
        replicas = dep.get('spec', {}).get('replicas', 1)
        need(replicas >= 1 and status.get('availableReplicas', 0) == replicas
             and status.get('updatedReplicas', 0) == replicas
             and status.get('observedGeneration', 0) >= dep.get('metadata', {})
             .get('generation', 1), f'{name} must be fully updated and available')
    need(deployments['cilium-operator']['spec']['replicas'] == 1,
         'Use one Cilium operator replica')
    dep = items_by_kind(app, 'Deployment').get('web', {})
    status = dep.get('status', {})
    need(dep.get('spec', {}).get('replicas') == 1
         and status.get('availableReplicas') == 1 and status.get('updatedReplicas') == 1
         and status.get('observedGeneration', 0) >= dep.get('metadata', {})
         .get('generation', 1), 'The one-replica web Deployment must be available')
    template = dep['spec']['template']['spec']
    need(not template.get('nodeName') and not template.get('nodeSelector')
         and not template.get('affinity'), 'Let the scheduler place the web Pod')
    need(template['containers'][0]['image'] == 'nginx:1.28.0-alpine',
         'Use nginx:1.28.0-alpine for the web Deployment')
    pods = items_by_kind(app, 'Pod')
    need('client' in pods, 'Create the client Pod')
    client = pods['client']
    need(client['spec']['containers'][0]['image'] == 'busybox:1.37.0',
         'Use busybox:1.37.0 for the client')
    scheduled_pod(client)
    web = [p for p in pods.values() if p['metadata'].get('labels', {}).get('app') == 'web'
           and not p['metadata'].get('deletionTimestamp')]
    need(len(web) == 1, 'Keep exactly one active web Pod')
    scheduled_pod(web[0])
    need(any(o.get('kind') == 'ReplicaSet' and o.get('controller') is True
             for o in web[0]['metadata'].get('ownerReferences', [])),
         'The web Pod must belong to the Deployment ReplicaSet')
    svc = items_by_kind(app, 'Service').get('web', {})
    need(svc.get('spec', {}).get('type') == 'ClusterIP'
         and svc['spec'].get('clusterIP') not in (None, '', 'None')
         and svc['spec'].get('selector') == {'app': 'web'}
         and not svc['spec'].get('externalIPs'),
         'Expose web with a ClusterIP Service selecting app=web')
    need(any(p.get('port') == 80 and p.get('targetPort') == 80
             and p.get('protocol', 'TCP') == 'TCP'
             for p in svc['spec'].get('ports', [])), 'Expose Service port 80 to target port 80')
    slices = [o for o in app['items'] if o['kind'] == 'EndpointSlice'
              and o['metadata'].get('labels', {}).get('kubernetes.io/service-name') == 'web']
    need(any(ep.get('conditions', {}).get('ready') is True
             and ep.get('targetRef', {}).get('uid') == web[0]['metadata']['uid']
             and web[0]['status'].get('podIP') in ep.get('addresses', [])
             for obj in slices for ep in obj.get('endpoints', [])),
         'The Service needs a ready endpoint targeting the actual web Pod')


def run(args, timeout=4):
    try:
        proc = subprocess.run(args, capture_output=True, text=True, timeout=timeout,
                              check=False)
    except (OSError, subprocess.TimeoutExpired):
        raise CheckFailed(f'{args[0]} is unavailable or timed out') from None
    need(proc.returncode == 0, f'{args[0]} failed; check installation and readiness')
    return proc.stdout


def read_json(args):
    try:
        return json.loads(run(args))
    except json.JSONDecodeError:
        raise CheckFailed(f'{args[0]} did not return valid JSON') from None


def main():
    need(Path('/etc/kubernetes/admin.conf').is_file(), 'Initialise the cluster first')
    need(Path('/etc/kubernetes/manifests/kube-apiserver.yaml').is_file(),
         'Create the local kubeadm control plane')
    run(['systemctl', 'is-active', '--quiet', 'containerd', 'kubelet'])
    config = tomllib.loads(Path('/etc/containerd/config.toml').read_text())
    plugins = config['plugins']
    cri = plugins.get('io.containerd.cri.v1.runtime')
    if cri is None:
        cri = plugins['io.containerd.grpc.v1.cri']
    need(not config.get('disabled_plugins')
         and cri['containerd']['runtimes']['runc']['options']['SystemdCgroup'] is True,
         'Enable CRI and systemd cgroups in containerd')
    k = ['kubectl', '--kubeconfig=/etc/kubernetes/admin.conf', '--request-timeout=3s']
    nodes = read_json(k + ['get', 'nodes', '-o', 'json'])
    system = read_json(k + ['-n', 'kube-system', 'get', 'ds,deploy', '-o', 'json'])
    app = read_json(k + ['-n', 'cka01', 'get', 'pod,deploy,svc,endpointslice', '-o', 'json'])
    runtime = read_json(['crictl', 'info'])
    version = read_json(k + ['version', '-o', 'json'])
    validate_cluster(nodes, system, app, runtime, version)
    run(k + ['-n', 'cka01', 'exec', 'client', '--', 'sh', '-ec',
             'nslookup kubernetes.default.svc.cluster.local >/dev/null; '
             'nslookup web.cka01.svc.cluster.local >/dev/null'], timeout=5)
    page = run(k + ['-n', 'cka01', 'exec', 'client', '--',
                    'wget', '-qO-', '-T', '3', 'http://web.cka01.svc.cluster.local'], timeout=5)
    need('Welcome to nginx!' in page, 'The real Service HTTP request must return nginx')
    print('PASS: one Ready kubeadm node, containerd, Cilium, scheduling, DNS and Service HTTP')


if __name__ == '__main__':
    try:
        main()
    except (CheckFailed, OSError, KeyError, TypeError, ValueError) as exc:
        print(f'FAIL: {exc}', file=sys.stderr)
        sys.exit(1)
