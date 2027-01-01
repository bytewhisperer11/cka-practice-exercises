# Practice Exercise 17

**Timebox:** 120 minutes

**Questions:** 16

**Total Score:** 100

## Environment Setup

Run the following script before starting the exercise. Run `Cleanup` before re-running this script.

```bash
#!/usr/bin/env bash
set -euo pipefail

for ns in trouble-17 sts-17 net-17 stor-17 gw-17 sec-17 cron-17 roll-17 prod-clients-17 dev-clients-17; do
    kubectl create ns "${ns}" 2>/dev/null || true
done
mkdir -p /opt/cka17

# Q1: Deployment with broken readinessProbe behind a matching Service
kubectl apply -f - <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: checkout-api
  namespace: trouble-17
spec:
  replicas: 2
  selector:
    matchLabels:
      app: checkout-api
  template:
    metadata:
      labels:
        app: checkout-api
    spec:
      containers:
      - name: web
        image: nginx:1.27
        ports:
        - containerPort: 80
        readinessProbe:
          httpGet:
            path: /healthz
            port: 8080
          initialDelaySeconds: 2
          periodSeconds: 5
---
apiVersion: v1
kind: Service
metadata:
  name: checkout-svc
  namespace: trouble-17
spec:
  selector:
    app: checkout-api
  ports:
  - port: 80
    targetPort: 80
EOF

# Q5: NetworkPolicy AND-vs-OR test namespaces and Pods
kubectl label ns prod-clients-17 env=prod --overwrite
kubectl label ns dev-clients-17 env=dev --overwrite
kubectl -n net-17 run ledger-app --image=nginx:1.27 --labels="app=ledger" --port=80 2>/dev/null || true
kubectl -n net-17 expose pod ledger-app --name=ledger-svc --port=80 --target-port=80 2>/dev/null || true
kubectl -n prod-clients-17 run reporter-ok --image=busybox:1.36 --labels="role=reporter" -- sleep 3600 2>/dev/null || true
kubectl -n prod-clients-17 run other-client --image=busybox:1.36 --labels="role=guest" -- sleep 3600 2>/dev/null || true
kubectl -n dev-clients-17 run dev-reporter --image=busybox:1.36 --labels="role=reporter" -- sleep 3600 2>/dev/null || true

# Q8: Deployment with nonexistent image tag and invalid command flag
kubectl apply -f - <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: ingest-worker
  namespace: trouble-17
spec:
  replicas: 2
  selector:
    matchLabels:
      app: ingest-worker
  template:
    metadata:
      labels:
        app: ingest-worker
    spec:
      containers:
      - name: worker
        image: nginx:9.99-broken
        command: ["nginx", "-g", "daemon off; --bad-flag"]
        ports:
        - containerPort: 80
EOF

# Q9: Backend Services for Gateway API header matching
kubectl -n gw-17 create deploy canary-app --image=nginx:1.27 2>/dev/null || true
kubectl -n gw-17 expose deploy canary-app --name=canary-svc --port=80 --target-port=80 2>/dev/null || true
kubectl -n gw-17 create deploy stable-app --image=nginx:1.27 2>/dev/null || true
kubectl -n gw-17 expose deploy stable-app --name=stable-svc --port=80 --target-port=80 2>/dev/null || true

# Q15: Deployment with 3 rollout revisions
kubectl -n roll-17 delete deploy portal-17 --ignore-not-found
kubectl -n roll-17 create deploy portal-17 --image=nginx:1.25 --replicas=2
kubectl -n roll-17 annotate deploy portal-17 kubernetes.io/change-cause="Initial v1.25 release" --overwrite
kubectl -n roll-17 set image deploy/portal-17 nginx=nginx:1.26
kubectl -n roll-17 annotate deploy portal-17 kubernetes.io/change-cause="Upgrade to v1.26" --overwrite
kubectl -n roll-17 set image deploy/portal-17 nginx=nginx:1.27
kubectl -n roll-17 annotate deploy portal-17 kubernetes.io/change-cause="Upgrade to v1.27" --overwrite

# Q16: Multi-layer broken payments stack
kubectl -n trouble-17 create secret generic payments-secret --from-literal=API_KEY=demo123 2>/dev/null || true
kubectl -n trouble-17 create cm payments-cm --from-literal=PORT=80 2>/dev/null || true
kubectl apply -f - <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: payments-api
  namespace: trouble-17
spec:
  replicas: 1
  selector:
    matchLabels:
      app: payments-api
  template:
    metadata:
      labels:
        app: payments-api
    spec:
      containers:
      - name: api
        image: nginx:1.27
        ports:
        - containerPort: 80
        env:
        - name: SERVICE_PORT
          valueFrom:
            configMapKeyRef:
              name: payments-cm
              key: APP_PORT
        envFrom:
        - secretRef:
            name: pay-secret
---
apiVersion: v1
kind: Service
metadata:
  name: payments-svc
  namespace: trouble-17
spec:
  selector:
    app: payment-api
  ports:
  - port: 80
    targetPort: 80
EOF
```

## Question 1

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

In namespace `trouble-17`, Service `checkout-svc` has zero Ready endpoints even though both `checkout-api` Pods are `Running`. Diagnose the failing `readinessProbe` using `kubectl describe pod` and `kubectl get endpointslices -n trouble-17`, update Deployment `checkout-api` so its HTTP readiness probe checks path `/` on port `80`, and verify both replicas become `1/1` Ready and `checkout-svc` shows two Ready endpoints.

## Question 2

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

Use `kubectl explain` to save the recursive schema of `statefulset.spec.volumeClaimTemplates` into `/opt/cka17/sts-vct-schema.txt`. Append the preferred API group/version of `HorizontalPodAutoscaler` (for example `autoscaling/v2`) from `kubectl api-resources` to the same file.

## Question 3

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

In namespace `sts-17`, create a headless Service named `cache-hl` (`clusterIP: None`, port `80`, selecting `app=cache-sts`) and a `StatefulSet` named `cache-sts` with:

- `serviceName: cache-hl`
- `replicas: 3`
- `podManagementPolicy: Parallel`
- Container image `busybox:1.36` running `sleep 3600`
- A `volumeClaimTemplates` entry named `cache-vol` requesting `100Mi` with `accessModes: ["ReadWriteOnce"]` mounted at `/var/cache`

Verify all three Pods start in parallel (use your cluster's default StorageClass if dynamic provisioning is available).

## Question 4

**Difficulty:** Easy

**Target:** 4 minutes

**Score:** 4

Check live Pod CPU utilization across all namespaces using `kubectl top pods -A --sort-by=cpu` and save the output (including the highest CPU-consuming Pod) to `/opt/cka17/top-cpu.txt`. If `metrics.k8s.io` is not installed in your lab cluster, record the `kubectl api-versions | grep metrics` check and the exact error message instead.

## Question 5

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

In namespace `net-17`, create a `NetworkPolicy` named `ledger-strict` applying to Pods labeled `app=ledger` with both `Ingress` and `Egress` policy types:

1. **Ingress:** Allow TCP port `80` **only** from Pods labeled `role=reporter` **inside** namespaces labeled `env=prod` (logical **AND** in a single `from` peer entry).
2. **Egress:** Allow DNS queries on UDP and TCP port `53` only to namespace `kube-system` Pods labeled `k8s-app=kube-dns`.

Verify connectivity from `reporter-ok` (`prod-clients-17`) succeeds while `other-client` (`prod-clients-17`) and `dev-reporter` (`dev-clients-17`) are blocked (requires a CNI that enforces `NetworkPolicy`).

## Question 6

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

Create a Pod named `logger-17` in namespace `stor-17` using image `busybox:1.36` running `sh -c "echo $POD_NAME > /logs/boot.txt && sleep 3600"`. Configure:

- Environment variable `POD_NAME` populated via Downward API `fieldRef` (`metadata.name`).
- An `emptyDir` volume named `log-vol` mounted at `/logs` with `subPathExpr: $(POD_NAME)`.

Verify `logger-17` reaches `Running` (`1/1`) and `/logs/boot.txt` contains `logger-17`.

## Question 7

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

Write a control-plane component inventory to `/opt/cka17/cp-inventory.txt` containing:

1. The local `kubelet --version` output.
2. Client and server versions from `kubectl version`.
3. The list of static Pod manifest filenames inside `/etc/kubernetes/manifests/` (on a `kubeadm` control-plane node).

## Question 8

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

Deployment `ingest-worker` in namespace `trouble-17` cannot start any Pods. Diagnose both failures using `kubectl describe pod` and `kubectl get events -n trouble-17`, update the container image to `nginx:1.27` and remove the invalid `--bad-flag` from the container command (or restore the default `nginx` entrypoint), and verify `ingest-worker` reaches `2/2` Ready replicas.

## Question 9

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

In namespace `gw-17`, create a Gateway API `Gateway` named `hdr-gw` (HTTP port `80`, hostname `app17.local`, same-namespace routes) and an `HTTPRoute` named `header-route` attached to it for `app17.local` with two rules:

- Requests carrying HTTP header `X-Canary: true` route to `canary-svc` on port `80` and apply a `ResponseHeaderModifier` filter adding header `X-Route: canary`.
- All other requests matching path prefix `/` route to `stable-svc` on port `80`.

## Question 10

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

Create a Pod named `host-alias-pod` in namespace `net-17` using image `busybox:1.36` running `sleep 3600`. Configure `spec.hostAliases` so IP `127.0.0.1` maps to hostnames `legacy.internal` and `auth.internal`. Verify `/etc/hosts` inside the Pod contains both entries.

## Question 11

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

Configure group- and user-based RBAC access:

1. Create a `ClusterRole` named `infra-auditor` granting `get`, `list`, and `watch` on `nodes`, `persistentvolumes`, and `namespaces`.
2. Create a `ClusterRoleBinding` named `sre-infra-bind` binding `infra-auditor` to Group `sre-reviewers`.
3. In namespace `sec-17`, create a `RoleBinding` named `bob-edit-bind` binding built-in `ClusterRole` `edit` to User `bob`.
4. Verify with `kubectl auth can-i`:
   - `list nodes --as=alice --as-group=sre-reviewers` returns `yes`.
   - `delete nodes --as=alice --as-group=sre-reviewers` returns `no`.
   - `create deployments -n sec-17 --as=bob` returns `yes`.
   - `create deployments -n net-17 --as=bob` returns `no`.

## Question 12

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

In namespace `cron-17`, create a `CronJob` named `sync-report` with:

- Schedule `0 */6 * * *`
- `concurrencyPolicy: Forbid`
- `startingDeadlineSeconds: 120`
- `successfulJobsHistoryLimit: 2` and `failedJobsHistoryLimit: 1`
- `suspend: false`
- Container image `busybox:1.36` executing `sh -c "echo synced"` with `restartPolicy: OnFailure`

Trigger an immediate manual run using `kubectl create job --from=cronjob/sync-report manual-sync -n cron-17` and confirm `manual-sync` completes with `synced` in its logs.

## Question 13

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

Inspect all `StorageClass` objects in the cluster and write their `NAME`, `PROVISIONER`, `RECLAIMPOLICY`, `VOLUMEBINDINGMODE`, `ALLOWVOLUMEEXPANSION`, and `storageclass.kubernetes.io/is-default-class` annotation value to `/opt/cka17/sc-inventory.txt`.

## Question 14

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

On a `kubeadm` control-plane node, extract the etcd endpoint and TLS certificate paths from `/etc/kubernetes/manifests/etcd.yaml`, then run `etcdctl` (setting `ETCDCTL_API=3`) and save the combined output to `/opt/cka17/etcd-health.txt`:

1. `endpoint health`
2. `endpoint status --write-out=table`
3. `member list --write-out=table`
4. `alarm list`

## Question 15

**Difficulty:** Medium

**Target:** 8 minutes

**Score:** 6

For Deployment `portal-17` in namespace `roll-17` (which has 3 existing revisions):

1. Set `spec.revisionHistoryLimit: 4` and `spec.progressDeadlineSeconds: 60`.
2. Save `kubectl rollout history deploy/portal-17 -n roll-17` to `/opt/cka17/portal-history.txt`.
3. Roll back `portal-17` specifically to revision `1` (`nginx:1.25`) using `--to-revision=1`.
4. Verify the Deployment completes rollout with `2/2` Ready replicas running `nginx:1.25`.

## Question 16

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 10

In namespace `trouble-17`, Deployment `payments-api` is stuck in `CreateContainerConfigError` and Service `payments-svc` cannot route traffic to it. Inspect the Pods, Secrets, ConfigMaps, and Service in `trouble-17` to diagnose and fix **all three** issues:

1. Point `envFrom` in `payments-api` to the existing Secret `payments-secret`.
2. Update the `SERVICE_PORT` `configMapKeyRef` key to `PORT`.
3. Fix the selector on `payments-svc` to match the Pod label `app=payments-api`.

Verify `payments-api` reaches `1/1` Ready and `payments-svc` has a Ready endpoint on port `80`.

## Cleanup

```bash
#!/usr/bin/env bash
set -euo pipefail

kubectl delete ns trouble-17 sts-17 net-17 stor-17 gw-17 sec-17 cron-17 roll-17 prod-clients-17 dev-clients-17 --ignore-not-found
kubectl delete clusterrole infra-auditor --ignore-not-found
kubectl delete clusterrolebinding sre-infra-bind --ignore-not-found
rm -rf /opt/cka17
```
