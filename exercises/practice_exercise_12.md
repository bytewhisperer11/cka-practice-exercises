# Practice Exercise 12

**Timebox:** 120 minutes

**Questions:** 17

**Total Score:** 100

## Environment Setup

Run the following script before starting the exercise. Run `Cleanup` before re-running this script.

```bash
#!/usr/bin/env bash
set -euo pipefail

for ns in ops helm-apps net-lab storage-lab sec-lab stateful-lab app-lab; do
    kubectl create ns "${ns}" 2>/dev/null || true
done
mkdir -p /opt/cka/charts/webapp/templates

# Q3: Deployment with a working revision (v1) followed by a broken rollout (v2)
kubectl -n app-lab create deploy payments --image=nginx:1.25 --replicas=2
kubectl -n app-lab rollout status deploy/payments --timeout=60s || true
kubectl -n app-lab set image deploy/payments nginx=nginx:1.999-bad

# Q4: Two static PVs with different capacities and reclaim policies
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: PersistentVolume
metadata: { name: pv-alpha }
spec: { capacity: { storage: 2Gi }, accessModes: [ReadWriteOnce], persistentVolumeReclaimPolicy: Delete, storageClassName: manual, hostPath: { path: /opt/cka/pv-alpha } }
---
apiVersion: v1
kind: PersistentVolume
metadata: { name: pv-beta }
spec: { capacity: { storage: 5Gi }, accessModes: [ReadWriteOnce], persistentVolumeReclaimPolicy: Retain, storageClassName: manual, hostPath: { path: /opt/cka/pv-beta } }
EOF

# Q6: Minimal local Helm chart
printf "apiVersion: v2\nname: webapp\nversion: 0.1.0\nappVersion: '1.25'\n" >/opt/cka/charts/webapp/Chart.yaml
printf "replicaCount: 1\nimage: nginx:1.25\n" >/opt/cka/charts/webapp/values.yaml
printf "apiVersion: apps/v1\nkind: Deployment\nmetadata:\n  name: {{ .Release.Name }}\nspec:\n  replicas: {{ .Values.replicaCount }}\n  selector:\n    matchLabels:\n      app: {{ .Release.Name }}\n  template:\n    metadata:\n      labels:\n        app: {{ .Release.Name }}\n    spec:\n      containers:\n      - name: web\n        image: {{ .Values.image }}\n" >/opt/cka/charts/webapp/templates/deploy.yaml

# Q11: StorageClass (allowVolumeExpansion false) + PVC
kubectl apply -f - <<'EOF'
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata: { name: expand-sc }
provisioner: kubernetes.io/no-provisioner
volumeBindingMode: WaitForFirstConsumer
allowVolumeExpansion: false
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: data-pvc, namespace: storage-lab }
spec: { accessModes: [ReadWriteOnce], storageClassName: expand-sc, resources: { requests: { storage: 1Gi } } }
EOF

# Q12: Broken RBAC (Role missing pods/log, RoleBinding targets wrong SA)
kubectl -n sec-lab create sa audit-bot
kubectl -n sec-lab create role log-reader --verb=get,list --resource=pods
kubectl -n sec-lab create rolebinding audit-binding --role=log-reader --serviceaccount=sec-lab:audit-viewer
kubectl -n sec-lab run target-pod --image=nginx:1.27

# Q13: StatefulSet backend for headless Service
kubectl apply -f - <<'EOF'
apiVersion: apps/v1
kind: StatefulSet
metadata: { name: db-cluster, namespace: stateful-lab }
spec:
  serviceName: db-headless
  replicas: 2
  selector: { matchLabels: { app: db-cluster } }
  template:
    metadata: { labels: { app: db-cluster } }
    spec:
      containers: [{ name: db, image: nginx:1.27, ports: [{ containerPort: 5432 }] }]
EOF

# Q5 & Q14: Backends + NetworkPolicy blocking web-front -> api-back (wrong selector & missing DNS egress)
kubectl -n net-lab create deploy api-v2 --image=nginx:1.27
kubectl -n net-lab expose deploy api-v2 --name=api-v2-svc --port=80
kubectl -n net-lab run web-front --image=busybox:1.36 -l app=web-front --command -- sleep 3600
kubectl -n net-lab run api-back --image=nginx:1.27 -l app=api-back --port=80
kubectl -n net-lab expose pod api-back --name=api-back-svc --port=80
kubectl apply -f - <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: restrict-api, namespace: net-lab }
spec:
  podSelector: { matchLabels: { app: api-back } }
  policyTypes: [Ingress, Egress]
  ingress:
  - from: [{ podSelector: { matchLabels: { app: web-wrong } } }]
    ports: [{ protocol: TCP, port: 80 }]
EOF
```

## Question 1

**Difficulty:** Easy

**Target:** 4 minutes

**Score:** 4

Retrieve the `InternalIP` address of every node in the cluster sorted alphabetically by node name using `kubectl` JSONPath. Write the output in the format `<node-name> <internal-ip>` (one node per line) to `/opt/cka/node-ips.txt`.

## Question 2

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

On the `kubeadm` control-plane node, back up `/etc/kubernetes/manifests/kube-scheduler.yaml` to `/opt/cka/kube-scheduler.yaml.bak`. Simulate a control-plane outage by modifying the container command binary name in `/etc/kubernetes/manifests/kube-scheduler.yaml` to `kube-scheduler-broken`, verify the Pod fails and new Pods remain `Pending`, then diagnose the failure using `crictl ps -a`, `journalctl -u kubelet -n 50`, and Pod logs under `/var/log/pods/`. Repair the manifest and confirm `kube-scheduler` returns to `Running` (`1/1`) and a test Pod schedules successfully (delete the test Pod afterward).

## Question 3

**Difficulty:** Medium

**Target:** 6 minutes

**Score:** 5

The Deployment `payments` in namespace `app-lab` is stuck in a failing rollout after an image update. Inspect the rollout history, roll it back to the last working revision, and verify all `2/2` replicas are `Running` and `Ready`. Record the restored image tag in `/opt/cka/payments-image.txt`.

## Question 4

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

Inspect all PersistentVolumes in the cluster. Identify the PersistentVolume with `reclaimPolicy` set to `Retain` and the largest storage capacity. Write only its name to `/opt/cka/largest-pv.txt`.

## Question 5

**Difficulty:** Hard

**Target:** 9 minutes

**Score:** 8

In namespace `net-lab`, create a Gateway API `HTTPRoute` named `api-canary-route` attached to a `Gateway` named `edge-gw` (create the `Gateway` referencing the cluster's `GatewayClass` if absent, listening on HTTP port `80` for hostname `shop.example.com`). Configure two rules for `shop.example.com`:

- Requests with path prefix `/api` **and** header `X-Env: canary` route to Service `api-v2-svc` on port `80` with the path rewritten to `/v2` (`ReplacePrefixMatch`).
- All other requests with path prefix `/api` route to Service `api-back-svc` on port `80`.

## Question 6

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

Using the local Helm chart at `/opt/cka/charts/webapp`, install a release named `portal` into namespace `helm-apps`. Override `replicaCount` to `3` and `image` to `nginx:1.27`. Verify the Helm release status is `deployed` and the Deployment `portal` in namespace `helm-apps` has `3/3` Ready replicas.

## Question 7

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

Create a Pod named `ephemeral-worker` in namespace `ops` using image `busybox:1.36` running `sleep 3600`. Configure a toleration for taint key `maintenance`, value `planned`, effect `NoExecute`, with `tolerationSeconds: 60`.

## Question 8

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

On a worker node, inspect the `kubelet` systemd unit and `/var/lib/kubelet/config.yaml` to verify its health:

1. Save the `kubelet` systemd unit path and current active status to `/opt/cka/kubelet-status.txt`.
2. Confirm `cgroupDriver` matches the container runtime (`containerd`) cgroup driver (`systemd`), and record the `cgroupDriver` value and `clusterDNS` IP from `/var/lib/kubelet/config.yaml` in `/opt/cka/kubelet-config.txt`.
3. Capture the last 20 lines of `kubelet` logs indicating node readiness/sync errors (or current healthy state) in `/opt/cka/kubelet-logs.txt`.

## Question 9

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

Update the `coredns` ConfigMap in namespace `kube-system` to forward DNS queries for the domain `corp.internal` to upstream resolver `10.200.0.53` without breaking default cluster DNS resolution. Perform a rolling restart of the `coredns` Deployment and verify `coredns` Pods are `Running` (`1/1`) and cluster DNS resolution for `kubernetes.default.svc.cluster.local` still succeeds.

## Question 10

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

Inspect the Kubernetes API server certificate expiration on the control-plane node using `kubeadm certs check-expiration` (or `openssl x509 -in /etc/kubernetes/pki/apiserver.crt -noout -enddate`). Save the API server certificate expiry date to `/opt/cka/apiserver-expiry.txt`.

## Question 11

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

In namespace `storage-lab`, the StorageClass `expand-sc` currently disables volume expansion. Patch `expand-sc` to set `allowVolumeExpansion: true`. Then inspect `data-pvc` and verify whether it can be resized by updating its storage request from `1Gi` to `2Gi` (if blocked due to `Pending` binding state on `no-provisioner`, document the exact API/event reason in `/opt/cka/pvc-resize-note.txt`).

## Question 12

**Difficulty:** Hard

**Target:** 9 minutes

**Score:** 8

In namespace `sec-lab`, the ServiceAccount `audit-bot` must be able to read logs from `target-pod`, but permission checks currently fail. Diagnose and fix **all** RBAC misconfigurations in `log-reader` and `audit-binding` so that:

- `kubectl auth can-i get pods --subresource=log --as=system:serviceaccount:sec-lab:audit-bot -n sec-lab` returns `yes`.
- `kubectl auth can-i delete pods --as=system:serviceaccount:sec-lab:audit-bot -n sec-lab` returns `no`.

## Question 13

**Difficulty:** Easy

**Target:** 4 minutes

**Score:** 4

Create a headless Service named `db-headless` in namespace `stateful-lab` targeting the existing StatefulSet Pods labeled `app=db-cluster` on TCP port `5432` with `clusterIP: None`. Verify that DNS resolves `db-cluster-0.db-headless.stateful-lab.svc.cluster.local` from a temporary Pod.

## Question 14

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

In namespace `net-lab`, `web-front` cannot reach `api-back-svc` on port `80`. Inspect the existing NetworkPolicy `restrict-api` and fix it so that:

- `web-front` (label `app=web-front`) is allowed to reach `api-back` on TCP port `80`.
- `api-back` allows outbound DNS resolution (UDP and TCP port `53`) to `kube-system` Pods labeled `k8s-app=kube-dns`.
- All other ingress and egress traffic to/from `api-back` remains denied.

Verify connectivity from `web-front` with `wget -qO- --timeout=3 http://api-back-svc`.

## Question 15

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

Create a Deployment named `spread-web` in namespace `ops` with `3` replicas using image `nginx:1.27`. Add `topologySpreadConstraints` using `topologyKey: kubernetes.io/hostname`, `maxSkew: 1`, `whenUnsatisfiable: DoNotSchedule`, and `labelSelector` matching `app=spread-web`.

## Question 16

**Difficulty:** Hard

**Target:** 11 minutes

**Score:** 9

On the `kubeadm` control-plane node, create a fresh `etcd` snapshot at `/opt/cka/etcd-snapshot.db` using the certificate paths and endpoint from `/etc/kubernetes/manifests/etcd.yaml`. Verify the snapshot with `etcdutl snapshot status` (or `etcdctl snapshot status`). Then restore the snapshot into a separate directory `/var/lib/etcd-restored` without modifying or stopping the live `/var/lib/etcd` datastore. Confirm `/var/lib/etcd-restored/member` exists and write the snapshot hash/revision output to `/opt/cka/etcd-status.txt`.

## Question 17

**Difficulty:** Medium

**Target:** 9 minutes

**Score:** 6

Create a Pod named `secure-sidecar` in namespace `app-lab` containing:

- A main container named `app` using image `nginx:1.27` with `securityContext.readOnlyRootFilesystem: true`, mounting `emptyDir` volumes at `/var/cache/nginx`, `/var/run`, and `/var/log/nginx`.
- A native sidecar container under `spec.initContainers` named `log-shipper` with `restartPolicy: Always`, using image `busybox:1.36`, running `sh -c 'tail -n+1 -F /var/log/nginx/access.log'`, and mounting the same log `emptyDir` at `/var/log/nginx`.

Verify the Pod reaches `2/2` `Running` with `0` restarts.

## Cleanup

```bash
#!/usr/bin/env bash
set -euo pipefail

kubectl delete ns ops helm-apps net-lab storage-lab sec-lab stateful-lab app-lab --ignore-not-found
kubectl delete pv pv-alpha pv-beta --ignore-not-found
kubectl delete sc expand-sc --ignore-not-found
rm -rf /opt/cka /var/lib/etcd-restored
```
