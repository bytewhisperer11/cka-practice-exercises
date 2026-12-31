# Practice Exercise 16

**Timebox:** 120 minutes

**Questions:** 16

**Total Score:** 100

## Environment Setup

Run the following script before starting the exercise. Run `Cleanup` before re-running this script.

```bash
#!/usr/bin/env bash
set -euo pipefail

for ns in trouble-16 app-16 ing-16 rbac-16 stor-16 gw-16 helm-16 probe-16; do
    kubectl create ns "${ns}" 2>/dev/null || true
done
mkdir -p /opt/cka16/charts/svc-app/templates /opt/cka16/local-vol

# Q1 & Q7: Real DB Service + Pod whose initContainer waits on wrong DNS name
kubectl -n trouble-16 create deploy orders-db --image=nginx:1.27
kubectl -n trouble-16 expose deploy orders-db --name=orders-db-svc --port=80
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata: { name: orders-api, namespace: trouble-16 }
spec:
  initContainers:
  - name: init-wait
    image: busybox:1.36
    command: ["sh", "-c", "until nslookup old-db-svc.trouble-16.svc.cluster.local; do echo waiting; sleep 2; done"]
  containers:
  - name: api
    image: nginx:1.27
EOF

# Q2: Existing Deployment for kubectl diff / server-side dry-run
kubectl -n app-16 create deploy web-16 --image=nginx:1.25 --replicas=1

# Q3: Backend Service for Ingress rewrite-target
kubectl -n ing-16 create deploy shop-api --image=nginx:1.27
kubectl -n ing-16 expose deploy shop-api --name=shop-api-svc --port=80

# Q4: Existing Deployment for imperative set env / set resources
kubectl -n app-16 create deploy worker-16 --image=busybox:1.36 -- sh -c "sleep 3600"

# Q5: ServiceAccount + two ConfigMaps for resourceNames RBAC restriction
kubectl -n rbac-16 create sa flag-bot
kubectl -n rbac-16 create cm app-feature-flags --from-literal=new_ui=false
kubectl -n rbac-16 create cm other-flags --from-literal=debug=false

# Q9: Existing Deployment for rollout pause & resume
kubectl -n app-16 create deploy batch-api --image=nginx:1.25 --replicas=1

# Q11: Backend Service for Gateway API method match + redirect
kubectl -n gw-16 create deploy v1-app --image=nginx:1.27
kubectl -n gw-16 expose deploy v1-app --name=v1-svc --port=80

# Q14: Minimal local Helm chart to package & install with custom values
printf "apiVersion: v2\nname: svc-app\nversion: 0.1.0\n" >/opt/cka16/charts/svc-app/Chart.yaml
printf "replicas: 1\nport: 80\nimage: nginx:1.27\n" >/opt/cka16/charts/svc-app/values.yaml
printf "apiVersion: apps/v1\nkind: Deployment\nmetadata:\n  name: {{ .Release.Name }}\nspec:\n  replicas: {{ .Values.replicas }}\n  selector:\n    matchLabels:\n      app: {{ .Release.Name }}\n  template:\n    metadata:\n      labels:\n        app: {{ .Release.Name }}\n    spec:\n      containers:\n      - name: web\n        image: {{ .Values.image }}\n        ports:\n        - containerPort: {{ .Values.port }}\n" >/opt/cka16/charts/svc-app/templates/deploy.yaml
```

## Question 1

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

The Pod `orders-api` in namespace `trouble-16` is stuck in `Init:0/1`. Diagnose the problem using `kubectl logs` on the init container, recreate `orders-api` waiting on the real Service DNS name `orders-db-svc.trouble-16.svc.cluster.local`, and verify the Pod reaches `Running` (`1/1`).

## Question 2

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

Test scaling Deployment `web-16` in namespace `app-16` to `3` replicas using `--dry-run=server` (and `kubectl diff` if supported) **without modifying the live Deployment**. Save the diff or dry-run `spec.replicas` output to `/opt/cka16/web-diff.txt`, and confirm live `web-16` still has `1` replica.

## Question 3

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

In namespace `ing-16`, create an `Ingress` named `shop-rewrite` using `ingressClassName: nginx` with annotation `nginx.ingress.kubernetes.io/rewrite-target: /$2`. Route host `store.example.com`, path `/shop(/|$)(.*)`, `pathType: ImplementationSpecific`, to Service `shop-api-svc` on port `80`.

## Question 4

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

Using imperative `kubectl set` commands on Deployment `worker-16` in namespace `app-16`:

1. Set environment variable `WORKER_MODE=fast`.
2. Set container CPU request `50m`, CPU limit `100m`, memory request `32Mi`, and memory limit `64Mi`.

Verify the updated Pod runs with the new env var and resource limits.

## Question 5

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

In namespace `rbac-16`, create a `Role` named `single-cm-editor` that allows `get` and `patch` on `configmaps` **restricted strictly** to `resourceNames: ["app-feature-flags"]`. Bind it to ServiceAccount `flag-bot` via RoleBinding `flag-bot-binding`. Verify:

- `kubectl auth can-i patch configmap/app-feature-flags --as=system:serviceaccount:rbac-16:flag-bot -n rbac-16` returns `yes`.
- `kubectl auth can-i patch configmap/other-flags --as=system:serviceaccount:rbac-16:flag-bot -n rbac-16` returns `no`.

## Question 6

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

Create a Pod named `fsgroup-pod` in namespace `stor-16` using image `busybox:1.36` running `sh -c "touch /data/testfile && sleep 3600"`. Set Pod-level `securityContext.runAsUser: 2000` and `securityContext.fsGroup: 3000`, and mount an `emptyDir` volume at `/data`. Verify `ls -ln /data/testfile` shows UID `2000` and GID `3000`.

## Question 7

**Difficulty:** Easy

**Target:** 4 minutes

**Score:** 4

Inspect the `EndpointSlice` resource(s) backing Service `orders-db-svc` in namespace `trouble-16`. Write the Ready endpoint IP address(es) (one per line) to `/opt/cka16/db-endpoints.txt`.

## Question 8

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

On a `kubeadm` control-plane node, perform a certificate and bootstrap token check and save findings to `/opt/cka16/node-certs.txt`:

1. Record active bootstrap tokens via `kubeadm token list`.
2. Record the issuer and expiration date of `/etc/kubernetes/pki/ca.crt` using `openssl x509`.
3. Record the subject and expiration date of `/var/lib/kubelet/pki/kubelet-client-current.pem`.

## Question 9

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

Manage a batched update on Deployment `batch-api` in namespace `app-16`:

1. Pause the rollout (`kubectl rollout pause`).
2. Update image to `nginx:1.27`, set env var `BATCH_ENV=prod`, and scale to `3` replicas.
3. Confirm no new rollout progresses while paused, then run `kubectl rollout resume` and verify `batch-api` completes a single rollout with `3/3` Ready replicas.

## Question 10

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

Output every node's `NAME`, `CAPACITY_CPU`, `ALLOC_CPU`, `CAPACITY_MEM`, and `ALLOC_MEM` using `kubectl get nodes -o custom-columns=...` into `/opt/cka16/node-resources.txt`.

## Question 11

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

In namespace `gw-16`, create a Gateway API `Gateway` named `edge-16-gw` (HTTP port `80`, hostname `api16.local`, same-namespace routes) and an `HTTPRoute` named `method-route` attached to it with two rules for `api16.local`:

- Path prefix `/v1` with HTTP method `GET` routes to `v1-svc` on port `80`.
- Path prefix `/old` applies a `RequestRedirect` filter returning status code `301` redirecting path prefix to `/v1`.

## Question 12

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

Choose a worker node and create a `PersistentVolume` named `pinned-pv` (`capacity: 1Gi`, `accessModes: [ReadWriteOnce]`, `storageClassName: local-pinned`, `local.path: /opt/cka16/local-vol`) with `spec.nodeAffinity.required` pinning it to that node's `kubernetes.io/hostname`. Create `PersistentVolumeClaim` `pinned-pvc` in `stor-16` binding to `pinned-pv`, and mount it at `/mnt/local` in a `busybox:1.36` Pod `pinned-pod` (`sleep 3600`). Confirm `pinned-pod` schedules onto the pinned node.

## Question 13

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

List all `Warning` events across all namespaces sorted by `.lastTimestamp` and save them to `/opt/cka16/warning-events.txt`.

## Question 14

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

Using the Helm chart at `/opt/cka16/charts/svc-app`:

1. Package the chart into `/opt/cka16/` using `helm package`.
2. Create `/opt/cka16/prod-values.yaml` overriding `replicas: 2` and `port: 8080`.
3. Install the packaged `.tgz` archive as release `svc-app` in namespace `helm-16` using `-f /opt/cka16/prod-values.yaml`.
4. Verify `helm -n helm-16 list` reports `deployed` and Deployment `svc-app` exposes container port `8080` with `2` replicas.

## Question 15

**Difficulty:** Medium

**Target:** 8 minutes

**Score:** 6

Create a Pod named `slow-boot` in namespace `probe-16` using image `busybox:1.36` running `sh -c "sleep 12 && touch /tmp/ready && sleep 3600"`. Configure:

- `startupProbe` executing `cat /tmp/ready` (`periodSeconds: 3`, `failureThreshold: 10`).
- `livenessProbe` executing `cat /tmp/ready` (`periodSeconds: 5`, `failureThreshold: 2`).

Verify `slow-boot` transitions to `Running` (`1/1`) with `0` restarts after 30 seconds.

## Question 16

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 10

Diagnose cluster DNS health and save all findings to `/opt/cka16/dns-diag.txt`:

1. Verify CoreDNS Pods in `kube-system` are `Running` and inspect `cm/coredns` for `loop` and `forward` plugins.
2. Run a temporary `busybox:1.36` Pod to execute `nslookup kubernetes.default.svc.cluster.local` and record the resolved ClusterIP and CoreDNS server IP.
3. Check the CoreDNS Service (`kube-dns`) endpoints via `kubectl -n kube-system get endpointslices -l kubernetes.io/service-name=kube-dns`.

## Cleanup

```bash
#!/usr/bin/env bash
set -euo pipefail

command -v helm >/dev/null 2>&1 && helm uninstall svc-app -n helm-16 2>/dev/null || true
kubectl delete ns trouble-16 app-16 ing-16 rbac-16 stor-16 gw-16 helm-16 probe-16 --ignore-not-found
kubectl delete pv pinned-pv --ignore-not-found
rm -rf /opt/cka16
```
