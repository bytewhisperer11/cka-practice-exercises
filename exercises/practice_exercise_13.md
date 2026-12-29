# Practice Exercise 13

**Timebox:** 120 minutes

**Questions:** 16

**Total Score:** 100

## Environment Setup

Run the following script before starting the exercise. Run `Cleanup` before re-running this script.

```bash
#!/usr/bin/env bash
set -euo pipefail

for ns in ops-13 shop-ns net-13 pci-ns prod-app dev-app storage-13 app-13 helm-13; do
    kubectl create ns "${ns}" 2>/dev/null || true
done
kubectl label ns prod-app env=prod --overwrite
kubectl label ns dev-app env=dev --overwrite
mkdir -p /opt/cka13/charts/api-chart/templates

# Q1: CrashLoopBackOff Pod (bad command)
kubectl -n ops-13 run metrics-agent --image=busybox:1.36 --command -- nonexistent-cmd

# Q3: Existing Ingress + backend + TLS Secret for Gateway API migration
kubectl -n shop-ns create deploy shop-web --image=nginx:1.27
kubectl -n shop-ns expose deploy shop-web --name=shop-svc --port=80
TMP=$(mktemp -d)
openssl req -x509 -nodes -days 365 -newkey rsa:2048 -keyout "$TMP/k" -out "$TMP/c" -subj "/CN=shop.local" >/dev/null 2>&1
kubectl -n shop-ns create secret tls shop-tls --cert="$TMP/c" --key="$TMP/k"
rm -rf "$TMP"
kubectl -n shop-ns create ingress shop-ingress --rule="shop.local/=shop-svc:80,tls=shop-tls"

# Q4: Released Retain PV with stale claimRef
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: PersistentVolume
metadata: { name: legacy-pv }
spec: { capacity: { storage: 2Gi }, accessModes: [ReadWriteOnce], persistentVolumeReclaimPolicy: Retain, storageClassName: manual, hostPath: { path: /opt/cka13/legacy } }
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: old-claim, namespace: storage-13 }
spec: { accessModes: [ReadWriteOnce], storageClassName: manual, resources: { requests: { storage: 1Gi } } }
EOF
kubectl -n storage-13 wait --for=jsonpath='{.status.phase}'=Bound pvc/old-claim --timeout=30s || true
kubectl -n storage-13 delete pvc old-claim --wait=true

# Q7: Service port/targetPort mismatch
kubectl -n net-13 run backend-pod --image=nginx:1.27 -l app=backend --port=80
kubectl -n net-13 expose pod backend-pod --name=backend-svc --port=8080 --target-port=9999
kubectl -n net-13 run app-web --image=busybox:1.36 --command -- sleep 3600

# Q10: Helm release with broken revision 2 (requires helm CLI)
printf "apiVersion: v2\nname: api-chart\nversion: 0.1.0\n" >/opt/cka13/charts/api-chart/Chart.yaml
printf "image: nginx:1.25\n" >/opt/cka13/charts/api-chart/values.yaml
printf "apiVersion: apps/v1\nkind: Deployment\nmetadata:\n  name: api-release\nspec:\n  replicas: 1\n  selector:\n    matchLabels:\n      app: api-release\n  template:\n    metadata:\n      labels:\n        app: api-release\n    spec:\n      containers:\n      - name: api\n        image: {{ .Values.image }}\n" >/opt/cka13/charts/api-chart/templates/deploy.yaml
if command -v helm >/dev/null 2>&1; then
    helm upgrade --install api-chart /opt/cka13/charts/api-chart -n helm-13
    helm upgrade api-chart /opt/cka13/charts/api-chart -n helm-13 --set image=nginx:1.999-bad
fi

# Q11: Multi-port Deployment with named container ports
kubectl apply -f - <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata: { name: multi-port-app, namespace: net-13 }
spec:
  replicas: 1
  selector: { matchLabels: { app: multi-port-app } }
  template:
    metadata: { labels: { app: multi-port-app } }
    spec:
      containers:
      - name: app
        image: nginx:1.27
        ports:
        - { name: http, containerPort: 80 }
        - { name: metrics, containerPort: 9090 }
EOF

# Q12: Pods for cross-namespace NetworkPolicy (AND selector check)
kubectl -n pci-ns run payments-db --image=nginx:1.27 -l app=payments-db --port=80
kubectl -n prod-app run checkout --image=busybox:1.36 -l app=checkout --command -- sleep 3600
kubectl -n prod-app run guest --image=busybox:1.36 -l app=guest --command -- sleep 3600
kubectl -n dev-app run checkout --image=busybox:1.36 -l app=checkout --command -- sleep 3600

# Q14: ConfigMap snippet for subPath mount
kubectl -n app-13 create cm nginx-snippet --from-literal=app.conf=$'server {\n  listen 8081;\n  location / { return 200 "ok"; }\n}\n'

# Q15: OOMKilled Deployment (memory limit far too low for workload)
kubectl apply -f - <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata: { name: mem-hog, namespace: app-13 }
spec:
  replicas: 1
  selector: { matchLabels: { app: mem-hog } }
  template:
    metadata: { labels: { app: mem-hog } }
    spec:
      containers:
      - name: worker
        image: busybox:1.36
        command: ["sh", "-c", "dd if=/dev/zero of=/dev/shm/blob bs=1M count=64 && sleep 3600"]
        resources:
          requests: { memory: "16Mi" }
          limits: { memory: "32Mi" }
EOF
```

## Question 1

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

The Pod `metrics-agent` in namespace `ops-13` is stuck in `CrashLoopBackOff`. Diagnose the failure using `kubectl describe` and `kubectl logs`, then recreate `metrics-agent` using image `busybox:1.36` running `sh -c "while true; do echo ok; sleep 10; done"`. Verify it reaches `Running` (`1/1`) with `0` restarts.

## Question 2

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

Inspect the active kubeconfig. Write the list of all context names and the server URL of the current cluster context into `/opt/cka13/contexts.txt`.

## Question 3

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

In namespace `shop-ns`, migrate the existing Ingress `shop-ingress` to the Gateway API while preserving TLS and routing behavior:

1. Create a `Gateway` named `shop-gw` listening on HTTPS port `443` for hostname `shop.local`, referencing the existing Secret `shop-tls` under `tls.certificateRefs` and allowing routes from the same namespace.
2. Create an `HTTPRoute` named `shop-route` attached to `shop-gw` for hostname `shop.local` and path prefix `/`, routing to Service `shop-svc` on port `80`.

Do not delete `shop-ingress`.

## Question 4

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

The PersistentVolume `legacy-pv` is stuck in `Released` state after its previous claim was deleted. Clear its stale `claimRef` so it becomes `Available` without deleting the PV. Then create a PersistentVolumeClaim named `new-legacy-pvc` in namespace `storage-13` requesting `1Gi` with `ReadWriteOnce` and `storageClassName: manual`, and verify it binds to `legacy-pv`.

## Question 5

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 5

Create a Job named `quick-check` in namespace `ops-13` using image `busybox:1.36` executing `sh -c "echo done"`. Configure the Job with `backoffLimit: 2`, `activeDeadlineSeconds: 30`, and `ttlSecondsAfterFinished: 60`.

## Question 6

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

On a `kubeadm` cluster, inspect available upgrades from the control-plane node using `kubeadm upgrade plan` and record the recommended target version in `/opt/cka13/upgrade-plan.txt`. Then upgrade **one** worker node to match the control-plane minor/patch version: drain the node, unhold and upgrade `kubeadm`, run `kubeadm upgrade node`, upgrade `kubelet`, re-hold both packages, reload and restart `kubelet`, and uncordon the node. Verify the node reports `Ready` on the updated version.

## Question 7

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

In namespace `net-13`, `app-web` cannot reach `http://backend-svc:8080`. Inspect `backend-svc`, its endpoints, and `backend-pod`. Fix `backend-svc` so port `8080` forwards properly to `backend-pod`'s listening port (`80`), and verify `kubectl -n net-13 exec app-web -- wget -qO- --timeout=3 http://backend-svc:8080` succeeds.

## Question 8

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

List the names of all `ClusterRoleBinding` objects in the cluster that grant the `cluster-admin` ClusterRole using `kubectl` JSONPath or `custom-columns`. Save the output (one binding name per line) to `/opt/cka13/admin-bindings.txt`.

## Question 9

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

On the `kubeadm` control-plane node, back up `/etc/kubernetes/manifests/kube-apiserver.yaml` to `/opt/cka13/kube-apiserver.yaml.bak`. Simulate an API server outage by changing the port in `--etcd-servers=` from `2379` to `2399`. Confirm `kubectl` fails to reach the API server, then diagnose the failure using `crictl ps -a`, `crictl logs`, and `/var/log/pods/`. Restore the correct port in `/etc/kubernetes/manifests/kube-apiserver.yaml` and confirm `kubectl get nodes` succeeds again.

## Question 10

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

In namespace `helm-13`, the Helm release `api-chart` is failing after revision 2. Inspect `helm history api-chart -n helm-13`, render the working chart template with `helm template` to `/opt/cka13/api-chart-rendered.yaml`, and roll back the release to revision `1` using `helm rollback`. Verify the release status is `deployed` and Deployment `api-release` has `1/1` Ready replica.

## Question 11

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

Create a ClusterIP Service named `multi-port-svc` in namespace `net-13` exposing Deployment `multi-port-app` with two named ports:

- `http`: TCP port `8080` targeting named container port `http`
- `metrics`: TCP port `8443` targeting named container port `metrics`

Verify both endpoints appear under `kubectl -n net-13 describe svc multi-port-svc`.

## Question 12

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

In namespace `pci-ns`, create a NetworkPolicy named `allow-prod-checkout` targeting Pods labeled `app=payments-db`. Set `policyTypes` to `Ingress` and allow incoming TCP traffic on port `80` **only** from Pods labeled `app=checkout` inside namespaces labeled `env=prod` (both selectors must match together). Verify from `prod-app/checkout` that reaching `payments-db`'s Pod IP on port `80` succeeds, while `prod-app/guest` and `dev-app/checkout` time out.

## Question 13

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 7

Create a Pod named `custom-dns-pod` in namespace `net-13` using image `busybox:1.36` running `sleep 3600`. Configure `dnsPolicy: None` with:

- `nameservers`: `["10.96.0.10", "1.1.1.1"]`
- `searches`: `["net-13.svc.cluster.local", "svc.cluster.local"]`
- `options`: `ndots` set to `"2"`

Verify `/etc/resolv.conf` inside `custom-dns-pod` matches all configured entries.

## Question 14

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

Create a Pod named `snippet-web` in namespace `app-13` using image `nginx:1.27`. Mount only the `app.conf` key from ConfigMap `nginx-snippet` to `/etc/nginx/conf.d/custom.conf` using `subPath` so default files in `/etc/nginx/conf.d/` remain intact. Verify both `default.conf` and `custom.conf` exist inside `/etc/nginx/conf.d/`.

## Question 15

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

The Deployment `mem-hog` in namespace `app-13` is repeatedly restarting. Diagnose the termination reason and exit code using `kubectl describe pod` (confirm `OOMKilled` / exit code `137`). Update the container's memory request to `128Mi` and limit to `256Mi` without changing the workload command. Verify the new Pod stays `Running` (`1/1`) with `0` restarts for at least 30 seconds.

## Question 16

**Difficulty:** Medium

**Target:** 10 minutes

**Score:** 8

On the `kubeadm` control-plane node:

1. Verify `/etc/crictl.yaml` points `runtime-endpoint` to `unix:///run/containerd/containerd.sock` (create or update it if missing), then save the output of `crictl ps` filtered to running `kube-system` control-plane containers into `/opt/cka13/cri-containers.txt`.
2. Using the etcd certificates from `/etc/kubernetes/manifests/etcd.yaml`, run `etcdctl endpoint health` against the local etcd endpoint and save the output to `/opt/cka13/etcd-health.txt`.

## Cleanup

```bash
#!/usr/bin/env bash
set -euo pipefail

command -v helm >/dev/null 2>&1 && helm uninstall api-chart -n helm-13 2>/dev/null || true
kubectl delete ns ops-13 shop-ns net-13 pci-ns prod-app dev-app storage-13 app-13 helm-13 --ignore-not-found
kubectl delete pv legacy-pv --ignore-not-found
rm -rf /opt/cka13
```
