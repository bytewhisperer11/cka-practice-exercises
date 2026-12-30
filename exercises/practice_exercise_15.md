# Practice Exercise 15

**Timebox:** 120 minutes

**Questions:** 17

**Total Score:** 100

## Environment Setup

Run the following script before starting the exercise. Run `Cleanup` before re-running this script.

```bash
#!/usr/bin/env bash
set -euo pipefail

for ns in app-15 net-15 stor-15 sched-15 quota-15 frontend-15 backend-15 mon-15 dev-15; do
    kubectl create ns "${ns}" 2>/dev/null || true
done
kubectl label ns frontend-15 access=gw --overwrite
mkdir -p /opt/cka15

# Q1: Existing Deployment using default RollingUpdate strategy
kubectl -n app-15 create deploy legacy-erp --image=nginx:1.27 --replicas=2

# Q4: Test Pod for CIDR ipBlock NetworkPolicy
kubectl -n net-15 run fetcher --image=busybox:1.36 -l role=fetcher --command -- sleep 3600

# Q9: Backend Service in separate namespace for ReferenceGrant
kubectl -n backend-15 create deploy shared-api --image=nginx:1.27
kubectl -n backend-15 expose deploy shared-api --name=shared-api-svc --port=80

# Q10: Existing docker-registry Secret + Deployment referencing wrong secret name & bad tag
kubectl -n app-15 create secret docker-registry corp-regcred \
    --docker-server=registry.example.com --docker-username=bot --docker-password=secret
kubectl apply -f - <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata: { name: private-app, namespace: app-15 }
spec:
  replicas: 1
  selector: { matchLabels: { app: private-app } }
  template:
    metadata: { labels: { app: private-app } }
    spec:
      imagePullSecrets: [{ name: wrong-regcred }]
      containers: [{ name: app, image: nginx:1.999-missing }]
EOF

# Q11: Existing LimitRange for JSON patch
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: LimitRange
metadata: { name: default-mem, namespace: quota-15 }
spec:
  limits:
  - type: Container
    default: { memory: 256Mi }
    defaultRequest: { memory: 128Mi }
EOF

# Q14: Backend Deployment for sessionAffinity Service
kubectl -n net-15 create deploy sticky-app --image=nginx:1.27 --replicas=2

# Q15: PV/PVC mismatch (PV is 5Gi RWO; PVC requests 10Gi RWX)
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: PersistentVolume
metadata: { name: app-pv }
spec: { capacity: { storage: 5Gi }, accessModes: [ReadWriteOnce], storageClassName: manual, hostPath: { path: /opt/cka15/app-data } }
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: app-pvc, namespace: stor-15 }
spec: { accessModes: [ReadWriteMany], storageClassName: manual, resources: { requests: { storage: 10Gi } } }
EOF
```

## Question 1

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

Update the existing Deployment `legacy-erp` in namespace `app-15` so its deployment strategy is `Recreate` (instead of `RollingUpdate`) and its `revisionHistoryLimit` is set to `2`. Verify both fields on the live Deployment and trigger a rollout check.

## Question 2

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

Use `kubectl api-resources --namespaced=true` to list all namespace-scoped resources under the `networking.k8s.io` API group (and `gateway.networking.k8s.io` if installed). Save the output to `/opt/cka15/net-resources.txt`.

## Question 3

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

On a `kubeadm` cluster, inspect the `kube-proxy` DaemonSet and `kube-proxy` ConfigMap in namespace `kube-system`:

1. Record the current proxy `mode` (`iptables`, `ipvs`, or `nftables`) and `clusterCIDR` from `cm/kube-proxy` in `/opt/cka15/kube-proxy-audit.txt`.
2. Inspect logs from one `kube-proxy` Pod for errors or active sync lines and append the last 20 lines to `/opt/cka15/kube-proxy-audit.txt`.
3. Confirm `kube-proxy` Pods are `Running` on every node in `kubectl -n kube-system get pods -l k8s-app=kube-proxy -o wide`.

## Question 4

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

In namespace `net-15`, create a NetworkPolicy named `egress-cidr-policy` targeting Pods labeled `role=fetcher`. Set `policyTypes` to `Egress` and allow:

- TCP port `443` to CIDR `10.0.0.0/8`, **excluding** `10.10.0.0/16` (`except`).
- DNS egress on UDP and TCP port `53` to `kube-system` Pods labeled `k8s-app=kube-dns`.

Deny all other egress traffic from `role=fetcher`.

## Question 5

**Difficulty:** Easy

**Target:** 4 minutes

**Score:** 4

Create a Pod named `cache-tmp` in namespace `stor-15` using image `busybox:1.36` running `sleep 3600`. Mount an `emptyDir` volume backed by memory (`medium: Memory`) with `sizeLimit: 128Mi` at `/mnt/cache`. Verify the mount is listed as `tmpfs` inside the container (`df -h /mnt/cache`).

## Question 6

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

Create a namespaced `CustomResourceDefinition` named `backups.ops.example.com` (`group: ops.example.com`, `version: v1`, `kind: Backup`, `plural: backups`, `shortNames: [bkp]`) with an `openAPIV3Schema` requiring:

- `spec.target` (string)
- `spec.retentionDays` (integer, minimum `1`, maximum `30`)

Then create a valid `Backup` custom resource named `nightly-db` in namespace `app-15` (`target: postgres`, `retentionDays: 7`) and verify an object with `retentionDays: 99` is rejected by the API server.

## Question 7

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 5

Create a Deployment named `cache-web` in namespace `sched-15` with `2` replicas using image `nginx:1.27`. Configure:

- Preferred node affinity (`weight: 80`) favoring nodes labeled `tier=compute`.
- Preferred Pod anti-affinity (`weight: 100`, `topologyKey: kubernetes.io/hostname`) spreading `app=cache-web` Pods onto separate nodes when possible.

## Question 8

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

Create a `ResourceQuota` named `object-quota` in namespace `quota-15` limiting object counts to:

- `pods`: `5`
- `services`: `3`
- `secrets`: `4`

Verify the hard limits and current usage with `kubectl -n quota-15 describe resourcequota object-quota`.

## Question 9

**Difficulty:** Hard

**Target:** 9 minutes

**Score:** 8

Configure cross-namespace Gateway API routing:

1. Create a `Gateway` named `shared-gw` in namespace `net-15` (HTTP port `80`, hostname `api.local`) allowing routes from namespaces labeled `access=gw`.
2. Create an `HTTPRoute` named `cross-ns-route` in namespace `frontend-15` attached to `shared-gw` routing path prefix `/` to Service `shared-api-svc` (port `80`) in namespace `backend-15`.
3. Create a `ReferenceGrant` named `allow-frontend-route` in namespace `backend-15` permitting `HTTPRoute` objects from `frontend-15` to reference `Service` objects in `backend-15`.

## Question 10

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

The Deployment `private-app` in namespace `app-15` fails to start its Pod. Inspect `describe pod` and the existing Secrets in `app-15`, then fix **both** issues:

1. Update `imagePullSecrets` from `wrong-regcred` to the existing Secret `corp-regcred`.
2. Update the container image to `nginx:1.27`.

Verify `private-app` reaches `1/1` Ready.

## Question 11

**Difficulty:** Easy

**Target:** 4 minutes

**Score:** 4

Use `kubectl patch --type=json` to update the existing `LimitRange` named `default-mem` in namespace `quota-15` so its container default memory limit (`default.memory`) increases from `256Mi` to `512Mi`. Confirm the updated value.

## Question 12

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

On a `kubeadm` worker node, perform a container runtime health audit and write findings to `/opt/cka15/runtime-audit.txt`:

1. Record `systemctl is-active containerd` and `systemctl is-enabled containerd`.
2. Check `/etc/containerd/config.toml` for `SystemdCgroup = true`.
3. Capture the output of `crictl pods` and the last 15 lines of `journalctl -u containerd --no-pager`.

## Question 13

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

Configure RBAC `ClusterRole` aggregation:

1. Create a `ClusterRole` named `custom-viewer` with label `rbac.example.com/aggregate-to-view: "true"` granting `get` and `list` on `configmaps` and `events`.
2. Create an aggregating `ClusterRole` named `team-view` using `aggregationRule.clusterRoleSelectors` matching `rbac.example.com/aggregate-to-view: "true"` (with no static `rules` field).

Verify `kubectl describe clusterrole team-view` automatically includes the rules from `custom-viewer`.

## Question 14

**Difficulty:** Easy

**Target:** 4 minutes

**Score:** 4

Expose Deployment `sticky-app` in namespace `net-15` via a `ClusterIP` Service named `sticky-svc` on TCP port `80` with `sessionAffinity: ClientIP` and `sessionAffinityConfig.clientIP.timeoutSeconds: 1800`.

## Question 15

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

The PersistentVolumeClaim `app-pvc` in namespace `stor-15` is stuck in `Pending` even though PersistentVolume `app-pv` exists and is `Available`. Diagnose the mismatches using `kubectl describe pvc` and `kubectl describe pv`, then recreate `app-pvc` with compatible access mode (`ReadWriteOnce`) and size (`4Gi`) using `storageClassName: manual`. Verify `app-pvc` becomes `Bound` to `app-pv`.

## Question 16

**Difficulty:** Easy

**Target:** 6 minutes

**Score:** 5

Create a `DaemonSet` named `node-agent` in namespace `mon-15` using image `busybox:1.36` running `sleep 3600`. Configure:

- `updateStrategy.type: OnDelete`
- Tolerations allowing it to run on **all** nodes, including control-plane nodes tainted `node-role.kubernetes.io/control-plane:NoSchedule`.

Verify one Pod is scheduled on every cluster node.

## Question 17

**Difficulty:** Medium

**Target:** 8 minutes

**Score:** 6

Create a standalone kubeconfig file at `/opt/cka15/dev.kubeconfig` using `kubectl config` subcommands (do not edit `~/.kube/config`):

1. Add a cluster named `cka-cluster` pointing to the current cluster's API server URL.
2. Add a user named `dev-ops` (dummy token `dev-token` is sufficient for this drill).
3. Create a context named `dev-ctx` combining `cka-cluster`, user `dev-ops`, and default namespace `dev-15`.
4. Switch the current context in `/opt/cka15/dev.kubeconfig` to `dev-ctx` and confirm with `kubectl --kubeconfig=/opt/cka15/dev.kubeconfig config view --minify`.

## Cleanup

```bash
#!/usr/bin/env bash
set -euo pipefail

kubectl delete ns app-15 net-15 stor-15 sched-15 quota-15 frontend-15 backend-15 mon-15 dev-15 --ignore-not-found
kubectl delete crd backups.ops.example.com --ignore-not-found
kubectl delete clusterrole custom-viewer team-view --ignore-not-found
kubectl delete pv app-pv --ignore-not-found
rm -rf /opt/cka15
```
