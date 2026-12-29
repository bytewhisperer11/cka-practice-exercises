# Practice Exercise 14

**Timebox:** 120 minutes

**Questions:** 16

**Total Score:** 100

## Environment Setup

Run the following script before starting the exercise. Run `Cleanup` before re-running this script.

```bash
#!/usr/bin/env bash
set -euo pipefail

for ns in cron-14 edge-14 rbac-14 cfg-14 err-14 gw-14 pdb-14 net-14 restricted-14; do
    kubectl create ns "${ns}" 2>/dev/null || true
done
mkdir -p /opt/cka14/kustomize/base /opt/cka14/kustomize/overlays/stage

# Q3: Backend Deployment for NodePort + externalTrafficPolicy: Local
kubectl -n edge-14 create deploy edge-api --image=nginx:1.27 --replicas=2

# Q4: ServiceAccount + Role + RoleBinding for permission audit
kubectl -n rbac-14 create sa deploy-reader
kubectl -n rbac-14 create role reader-role --verb=get,list,watch --resource=deployments,pods
kubectl -n rbac-14 create rolebinding reader-bind --role=reader-role --serviceaccount=rbac-14:deploy-reader

# Q7: Pod failing with CreateContainerConfigError (Secret has DB_PASSWORD, Pod expects DB_PASS)
kubectl -n err-14 create secret generic db-creds --from-literal=DB_PASSWORD=changeme
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata: { name: billing-job, namespace: err-14 }
spec:
  containers:
  - name: app
    image: busybox:1.36
    command: ["sleep", "3600"]
    env:
    - name: DB_PASS
      valueFrom:
        secretKeyRef: { name: db-creds, key: DB_PASS }
EOF

# Q8: Backend Services for Gateway API query-param routing
for svc in beta stable; do
    kubectl -n gw-14 create deploy "${svc}-app" --image=nginx:1.27
    kubectl -n gw-14 expose deploy "${svc}-app" --name="${svc}-svc" --port=80
done

# Q9: HA Deployment for PDB
kubectl -n pdb-14 create deploy ha-web --image=nginx:1.27 --replicas=3

# Q11: Service with 0 Ready endpoints due to failing readinessProbe port (9090 vs 80)
kubectl apply -f - <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata: { name: catalog-app, namespace: net-14 }
spec:
  replicas: 2
  selector: { matchLabels: { app: catalog-app } }
  template:
    metadata: { labels: { app: catalog-app } }
    spec:
      containers:
      - name: web
        image: nginx:1.27
        ports: [{ containerPort: 80 }]
        readinessProbe:
          tcpSocket: { port: 9090 }
          initialDelaySeconds: 2
          periodSeconds: 3
---
apiVersion: v1
kind: Service
metadata: { name: catalog-svc, namespace: net-14 }
spec:
  selector: { app: catalog-app }
  ports: [{ port: 80, targetPort: 80 }]
EOF

# Q12: Kustomize base
kubectl -n cfg-14 create deploy web-base --image=nginx:1.25 --dry-run=client -o yaml >/opt/cka14/kustomize/base/deploy.yaml
printf "apiVersion: kustomize.config.k8s.io/v1beta1\nkind: Kustomization\nnamespace: cfg-14\nresources: [deploy.yaml]\n" >/opt/cka14/kustomize/base/kustomization.yaml
```

## Question 1

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

Create a CronJob named `nightly-audit` in namespace `cron-14` scheduled every 15 minutes (`*/15 * * * *`) using image `busybox:1.36` running `sh -c "date; echo audit ok"`. Configure:

- `concurrencyPolicy: Forbid`
- `successfulJobsHistoryLimit: 2`
- `failedJobsHistoryLimit: 1`
- `startingDeadlineSeconds: 120`

## Question 2

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

On the `kubeadm` control-plane node, back up `/etc/kubernetes/manifests/kube-controller-manager.yaml` to `/opt/cka14/kube-controller-manager.yaml.bak`. Simulate a failure by changing `--cluster-signing-cert-file=` to point to a nonexistent path `/etc/kubernetes/pki/ca-missing.crt`. Confirm the controller-manager Pod fails, diagnose the exact error via `crictl ps -a`, `crictl logs`, and `/var/log/pods/`, then restore the manifest and verify `kube-controller-manager` returns to `Running` (`1/1`).

## Question 3

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

Expose Deployment `edge-api` in namespace `edge-14` via a `NodePort` Service named `edge-api-np` with:

- Service port `80` targeting container port `80`
- Fixed `nodePort: 30080`
- `externalTrafficPolicy: Local`

Verify the Service settings and confirm its endpoints list both Pod IPs.

## Question 4

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

Audit the effective permissions of ServiceAccount `deploy-reader` in namespace `rbac-14` using `kubectl auth can-i --list --as=system:serviceaccount:rbac-14:deploy-reader -n rbac-14`. Save the output to `/opt/cka14/sa-perms.txt`.

## Question 5

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

Create a client certificate for user `dev-ops` (organization `engineering`) signed by the Kubernetes cluster CA:

1. Generate a 2048-bit RSA key at `/opt/cka14/dev-ops.key` and CSR at `/opt/cka14/dev-ops.csr` (`CN=dev-ops, O=engineering`).
2. Create a `CertificateSigningRequest` named `dev-ops-csr` using `signerName: kubernetes.io/kube-apiserver-client` and `usages: ["client auth"]`.
3. Approve `dev-ops-csr`, extract the signed certificate, and decode it to `/opt/cka14/dev-ops.crt`. Verify the certificate subject with `openssl x509 -in /opt/cka14/dev-ops.crt -noout -subject`.

## Question 6

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

Create a Pod named `meta-reader` in namespace `cfg-14` using image `busybox:1.36` running `sleep 3600`. Use a `downwardAPI` volume mounted at `/etc/podinfo` exposing:

- `name` from `metadata.name`
- `namespace` from `metadata.namespace`
- `labels` from `metadata.labels` (add label `tier=backend` on the Pod)

Verify `/etc/podinfo/name`, `/etc/podinfo/namespace`, and `/etc/podinfo/labels` contain the expected values inside the container.

## Question 7

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

The Pod `billing-job` in namespace `err-14` is stuck in `CreateContainerConfigError`. Diagnose the cause with `kubectl describe pod` and fix the existing Secret `db-creds` so `billing-job` transitions to `Running` (`1/1`) **without deleting or recreating the Pod**.

## Question 8

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

In namespace `gw-14`, create a Gateway API `Gateway` named `beta-gw` (HTTP port `80`, hostname `portal.local`, same-namespace routes) and an `HTTPRoute` named `beta-query-route` attached to it:

- Requests matching path prefix `/` **and** query parameter `tier=beta` add request header `X-Routed-By: gateway` (`RequestHeaderModifier`) and route to `beta-svc` on port `80`.
- All other requests matching path prefix `/` route to `stable-svc` on port `80`.

## Question 9

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

Create a `PodDisruptionBudget` named `ha-web-pdb` in namespace `pdb-14` protecting the Pods managed by Deployment `ha-web` (`3` replicas) with `minAvailable: 2`. Verify `kubectl -n pdb-14 get pdb ha-web-pdb` reports `ALLOWED DISRUPTIONS: 1`.

## Question 10

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

Label your worker node(s) with `topology.kubernetes.io/zone=us-east-1a` (use `us-east-1b` on a second worker if present). Then output a table with columns `NAME`, `ZONE`, `ROLES`, and `VERSION` using `kubectl get nodes -o custom-columns=...` to `/opt/cka14/nodes-table.txt`.

## Question 11

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

In namespace `net-14`, `catalog-svc` has zero Ready endpoints even though `catalog-app` Pods appear `Running`. Diagnose the root cause using `kubectl -n net-14 describe pod`, `get endpointslices`, and `describe svc`. Fix the issue in `catalog-app` **without modifying `catalog-svc`**, and confirm both Pod IPs show as Ready endpoints.

## Question 12

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

Using the Kustomize base at `/opt/cka14/kustomize/base`, build an overlay under `/opt/cka14/kustomize/overlays/stage` that:

1. References `../../base`.
2. Uses the `images` transformer to override `nginx` to tag `1.27`.
3. Uses `configMapGenerator` to generate a ConfigMap named `app-settings` with literal `ENV=stage`.

Apply the overlay with `kubectl apply -k /opt/cka14/kustomize/overlays/stage` and confirm the generated ConfigMap has a hash suffix and `web-base` runs `nginx:1.27`.

## Question 13

**Difficulty:** Easy

**Target:** 4 minutes

**Score:** 4

In namespace `restricted-14`, create a NetworkPolicy named `default-deny-ingress` that denies all incoming traffic to every Pod in the namespace by default while leaving egress traffic unaffected.

## Question 14

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

On a `kubeadm` node, investigate container runtime disk usage and eviction settings:

1. Record filesystem usage (`df -h`), directory sizes for `/var/log/pods` and `/var/lib/containerd` (if present), and the output of `crictl images` to `/opt/cka14/node-disk.txt`.
2. Inspect `/var/lib/kubelet/config.yaml` for any `evictionHard` thresholds (or record that defaults apply) and append your finding to `/opt/cka14/node-disk.txt`.

## Question 15

**Difficulty:** Medium

**Target:** 8 minutes

**Score:** 6

In namespace `cfg-14`:

1. Create an **immutable** ConfigMap named `cfg-v1` (`immutable: true`) with key `MODE=alpha`.
2. Create a Deployment named `cfg-app` using image `busybox:1.36` running `sleep 3600` that reads `MODE` from `cfg-v1` as an environment variable.
3. Verify attempting to patch `cfg-v1` fails due to immutability, then create a second immutable ConfigMap `cfg-v2` with `MODE=beta` and update `cfg-app` to roll over to `cfg-v2`. Confirm the new Pod sees `MODE=beta`.

## Question 16

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 10

On the `kubeadm` control-plane node, using the etcd endpoint and TLS certificate paths from `/etc/kubernetes/manifests/etcd.yaml` (`ETCDCTL_API=3`):

1. Run `etcdctl member list --write-out=table`.
2. Run `etcdctl endpoint status --write-out=table`.
3. Record both outputs—plus the current DB size and leader ID—in `/opt/cka14/etcd-cluster-status.txt`.

## Cleanup

```bash
#!/usr/bin/env bash
set -euo pipefail

kubectl delete ns cron-14 edge-14 rbac-14 cfg-14 err-14 gw-14 pdb-14 net-14 restricted-14 --ignore-not-found
kubectl delete csr dev-ops-csr --ignore-not-found
for node in $(kubectl get nodes -l topology.kubernetes.io/zone -o jsonpath='{.items[*].metadata.name}'); do
    kubectl label node "${node}" topology.kubernetes.io/zone- 2>/dev/null || true
done
rm -rf /opt/cka14
```
