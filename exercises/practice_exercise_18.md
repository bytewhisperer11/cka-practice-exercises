# Practice Exercise 18

**Timebox:** 120 minutes

**Questions:** 17

**Total Score:** 100

## Environment Setup

Run the following script before starting the exercise. Run `Cleanup` before re-running this script.

```bash
#!/usr/bin/env bash
set -euo pipefail

for ns in quota-18 trouble-18 job-18 stor-18 net-18 rbac-18 helm-18 sec-18 gw-18 kust-18 sts-18 ing-18; do
    kubectl create ns "${ns}" 2>/dev/null || true
done
mkdir -p /opt/cka18/charts/orders-chart/templates /opt/cka18/kustomize/base /opt/cka18/kustomize/overlays/prod

# Q1: ResourceQuota exceeded preventing Deployment ReplicaSet from creating Pods
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: ResourceQuota
metadata:
  name: billing-quota
  namespace: quota-18
spec:
  hard:
    requests.cpu: "500m"
    requests.memory: "512Mi"
    limits.cpu: "1"
    limits.memory: "1Gi"
    pods: "4"
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: billing-worker-18
  namespace: quota-18
spec:
  replicas: 2
  selector:
    matchLabels:
      app: billing-worker-18
  template:
    metadata:
      labels:
        app: billing-worker-18
    spec:
      containers:
      - name: web
        image: nginx:1.27
        ports:
        - containerPort: 80
        resources:
          requests:
            cpu: "1000m"
            memory: "2Gi"
          limits:
            cpu: "2000m"
            memory: "4Gi"
EOF

# Q4: WaitForFirstConsumer StorageClass + static PV
kubectl apply -f - <<'EOF'
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: wffc-18
provisioner: kubernetes.io/no-provisioner
volumeBindingMode: WaitForFirstConsumer
---
apiVersion: v1
kind: PersistentVolume
metadata:
  name: wffc-pv-18
spec:
  capacity:
    storage: 1Gi
  accessModes:
  - ReadWriteOnce
  storageClassName: wffc-18
  hostPath:
    path: /opt/cka18/wffc-data
    type: DirectoryOrCreate
EOF

# Q5: ConfigMap script mounted without executable permissions (defaultMode 0644)
kubectl -n trouble-18 create cm runner-script \
    --from-literal=start.sh=$'#!/bin/sh\necho runner-ready\nsleep 3600\n' \
    --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: script-runner-18
  namespace: trouble-18
spec:
  containers:
  - name: runner
    image: busybox:1.36
    command: ["/scripts/start.sh"]
    volumeMounts:
    - name: scripts
      mountPath: /scripts
  volumes:
  - name: scripts
    configMap:
      name: runner-script
EOF

# Q6 & Q10: Pods and Deployment for NetworkPolicy and internalTrafficPolicy Service
kubectl -n net-18 run net-worker-18 --image=busybox:1.36 --labels="app=worker" --command -- sleep 3600 2>/dev/null || true
kubectl -n net-18 create deploy local-api-18 --image=nginx:1.27 --replicas=2 2>/dev/null || true

# Q7 & Q13: RBAC ServiceAccounts, sample Deployment, and Role with wrong apiGroups
kubectl -n rbac-18 create sa ci-check-18 2>/dev/null || true
kubectl -n rbac-18 create role pod-viewer-18 --verb=get,list --resource=pods --dry-run=client -o yaml | kubectl apply -f -
kubectl -n rbac-18 create rolebinding ci-check-bind-18 --role=pod-viewer-18 --serviceaccount=rbac-18:ci-check-18 --dry-run=client -o yaml | kubectl apply -f -
kubectl -n rbac-18 create sa release-bot 2>/dev/null || true
kubectl -n rbac-18 create deploy sample-app-18 --image=nginx:1.27 --replicas=1 2>/dev/null || true
kubectl apply -f - <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: deployer-role
  namespace: rbac-18
rules:
- apiGroups: [""]
  resources: ["deployments"]
  verbs: ["get", "list", "watch"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: release-bot-bind
  namespace: rbac-18
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: deployer-role
subjects:
- kind: ServiceAccount
  name: release-bot
  namespace: rbac-18
EOF

# Q8: Broken local Helm chart (nil pointer template bug + wrong Service selector & targetPort)
cat <<'EOF' >/opt/cka18/charts/orders-chart/Chart.yaml
apiVersion: v2
name: orders-chart
version: 0.1.0
appVersion: "1.27"
EOF
cat <<'EOF' >/opt/cka18/charts/orders-chart/values.yaml
replicaCount: 1
image: nginx:1.27
service:
  port: 80
EOF
cat <<'EOF' >/opt/cka18/charts/orders-chart/templates/deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}
spec:
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels:
      app: {{ .Release.Name }}
  template:
    metadata:
      labels:
        app: {{ .Release.Name }}
    spec:
      containers:
      - name: orders
        image: {{ .Values.container.image }}
        ports:
        - containerPort: 80
EOF
cat <<'EOF' >/opt/cka18/charts/orders-chart/templates/service.yaml
apiVersion: v1
kind: Service
metadata:
  name: {{ .Release.Name }}
spec:
  selector:
    app: {{ .Release.Name }}-bad
  ports:
  - port: {{ .Values.service.port }}
    targetPort: 8080
EOF

# Q11: Backend Services for Gateway API RequestMirror and URLRewrite
kubectl -n gw-18 create deploy primary-app --image=nginx:1.27 2>/dev/null || true
kubectl -n gw-18 expose deploy primary-app --name=primary-svc --port=80 --target-port=80 2>/dev/null || true
kubectl -n gw-18 create deploy shadow-app --image=nginx:1.27 2>/dev/null || true
kubectl -n gw-18 expose deploy shadow-app --name=shadow-svc --port=80 --target-port=80 2>/dev/null || true

# Q12: Kustomize base
cat <<'EOF' >/opt/cka18/kustomize/base/deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api-base
spec:
  replicas: 1
  selector:
    matchLabels:
      app: api-base
  template:
    metadata:
      labels:
        app: api-base
    spec:
      containers:
      - name: api
        image: nginx:1.27
        ports:
        - containerPort: 80
EOF
cat <<'EOF' >/opt/cka18/kustomize/base/kustomization.yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
namespace: kust-18
resources:
- deployment.yaml
EOF

# Q14: 3-replica StatefulSet for partitioned rolling update
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Service
metadata:
  name: queue-hl-18
  namespace: sts-18
spec:
  clusterIP: None
  selector:
    app: queue-sts-18
  ports:
  - name: http
    port: 80
    targetPort: 80
---
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: queue-sts-18
  namespace: sts-18
spec:
  serviceName: queue-hl-18
  replicas: 3
  selector:
    matchLabels:
      app: queue-sts-18
  template:
    metadata:
      labels:
        app: queue-sts-18
    spec:
      containers:
      - name: web
        image: nginx:1.25
        ports:
        - containerPort: 80
EOF

# Q15: Two labeled static PVs for PVC selector binding
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: PersistentVolume
metadata:
  name: pv-gold-18
  labels:
    tier: gold
spec:
  capacity:
    storage: 2Gi
  accessModes:
  - ReadWriteOnce
  storageClassName: manual-18
  hostPath:
    path: /opt/cka18/gold
    type: DirectoryOrCreate
---
apiVersion: v1
kind: PersistentVolume
metadata:
  name: pv-silver-18
  labels:
    tier: silver
spec:
  capacity:
    storage: 2Gi
  accessModes:
  - ReadWriteOnce
  storageClassName: manual-18
  hostPath:
    path: /opt/cka18/silver
    type: DirectoryOrCreate
EOF

# Q16: Backend Service and misconfigured Ingress
kubectl -n ing-18 create deploy portal-app --image=nginx:1.27 2>/dev/null || true
kubectl -n ing-18 expose deploy portal-app --name=portal-svc --port=80 --target-port=80 2>/dev/null || true
kubectl apply -f - <<'EOF'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: portal-ingress
  namespace: ing-18
spec:
  ingressClassName: nginx-legacy
  rules:
  - host: portal18.example.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: portal-service
            port:
              number: 8080
EOF

# Q17: Crash-looping livenessProbe Deployment + UDP Service
kubectl apply -f - <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: session-api-18
  namespace: trouble-18
spec:
  replicas: 1
  selector:
    matchLabels:
      app: session-api-18
  template:
    metadata:
      labels:
        app: session-api-18
    spec:
      containers:
      - name: web
        image: nginx:1.27
        ports:
        - containerPort: 80
        livenessProbe:
          httpGet:
            path: /livez
            port: 80
          initialDelaySeconds: 2
          periodSeconds: 3
          failureThreshold: 1
---
apiVersion: v1
kind: Service
metadata:
  name: session-svc
  namespace: trouble-18
spec:
  selector:
    app: session-api-18
  ports:
  - name: http
    protocol: UDP
    port: 80
    targetPort: 80
EOF
```

## Question 1

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

In namespace `quota-18`, Deployment `billing-worker-18` reports `0/2` available replicas and no Pods exist. Diagnose why its ReplicaSet cannot create Pods using `kubectl describe rs -n quota-18` and `kubectl get events -n quota-18`. Without modifying `ResourceQuota` `billing-quota`, update the container's CPU and memory requests and limits on `billing-worker-18` so both replicas fit comfortably inside `billing-quota` (and remain viable for `nginx:1.27`). Verify `billing-worker-18` reaches `2/2` Ready replicas.

## Question 2

**Difficulty:** Easy

**Target:** 4 minutes

**Score:** 4

On a `kubeadm` cluster, inspect ConfigMap `kubeadm-config` and ConfigMap `kubelet-config` (or the versioned `kubelet-config-*` ConfigMap if present) in namespace `kube-system`. Save the following values to `/opt/cka18/cluster-config.txt`:

1. `kubernetesVersion`
2. `networking.podSubnet`
3. `networking.serviceSubnet`
4. `networking.dnsDomain`
5. `cgroupDriver`

## Question 3

**Difficulty:** Medium

**Target:** 6 minutes

**Score:** 5

Create an indexed `Job` named `shard-job-18` in namespace `job-18` with:

- `completionMode: Indexed`
- `completions: 4`
- `parallelism: 2`
- `backoffLimit: 2`
- `restartPolicy: Never`
- Image `busybox:1.36` executing `sh -c "echo processing shard $JOB_COMPLETION_INDEX"`

Verify that all four indexed Pods (`0` through `3`) succeed and their logs display the expected shard index.

## Question 4

**Difficulty:** Easy

**Target:** 4 minutes

**Score:** 4

In namespace `stor-18`, create a `PersistentVolumeClaim` named `wffc-pvc-18` requesting `500Mi` with `ReadWriteOnce` access and `storageClassName: wffc-18`. Observe why it stays `Pending` using `kubectl describe pvc wffc-pvc-18 -n stor-18` and save the exact binding event message to `/opt/cka18/wffc-status.txt`. Then create a Pod named `wffc-pod-18` in `stor-18` using image `busybox:1.36` running `sleep 3600` that mounts `wffc-pvc-18` at `/data`, and confirm `wffc-pvc-18` transitions to `Bound` and `wffc-pod-18` reaches `Running` (`1/1`).

## Question 5

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

The Pod `script-runner-18` in namespace `trouble-18` fails to start `/scripts/start.sh` from ConfigMap `runner-script`. Diagnose the error with `kubectl describe pod` and `kubectl logs`, then recreate `script-runner-18` with executable permissions on the mounted ConfigMap volume (octal `0755` / decimal `493`) **without modifying `runner-script`**. Verify `script-runner-18` reaches `Running` (`1/1`) with `0` restarts and its logs contain `runner-ready`.

## Question 6

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

In namespace `net-18`, configure two additive `NetworkPolicy` objects to lock down outbound traffic while permitting specific access for `net-worker-18` (`app=worker`):

1. `default-deny-egress`: targets all Pods in `net-18` (`podSelector: {}`), sets `policyTypes: ["Egress"]`, and permits no egress traffic.
2. `allow-dns-and-api`: targets Pods labeled `app=worker`, sets `policyTypes: ["Egress"]`, and allows:
   - DNS queries on UDP and TCP port `53` only to Pods labeled `k8s-app=kube-dns` in namespace `kube-system` (using `kubernetes.io/metadata.name: kube-system`).
   - TCP port `443` traffic only to CIDR `198.51.100.0/24`.

## Question 7

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

In namespace `rbac-18`, generate a short-lived bound ServiceAccount token (`--duration=1h`) for `ci-check-18` using `kubectl create token`. Use that token via `--token` (without saving the raw JWT to disk or committing it anywhere) to run:

1. `kubectl auth can-i get pods -n rbac-18`
2. `kubectl auth can-i delete pods -n rbac-18`

Write both check results and the requested token lifetime (`1h`) to `/opt/cka18/token-audit.txt`.

## Question 8

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 8

A local Helm chart at `/opt/cka18/charts/orders-chart` fails validation and has broken Service wiring. Perform all of the following:

1. Run `helm lint /opt/cka18/charts/orders-chart` and fix the template bug in `templates/deployment.yaml` so it references the correct image value from `values.yaml`.
2. Fix `templates/service.yaml` so the Service selector matches the Deployment Pod labels and `targetPort` forwards to `nginx`'s listening port (`80`).
3. Re-run `helm lint` until it reports no failures, then install release `orders-18` into namespace `helm-18` overriding `replicaCount` to `2` and `service.port` to `8080`.
4. Verify `orders-18` is `deployed`, the Deployment has `2/2` Ready replicas, and the Service has two Ready endpoints. Save `helm get values orders-18 -n helm-18` to `/opt/cka18/orders-values.txt`.

## Question 9

**Difficulty:** Medium

**Target:** 6 minutes

**Score:** 5

Create a Pod named `hardened-18` in namespace `sec-18` using image `busybox:1.36` running `sleep 3600` with hardened security settings:

- `runAsNonRoot: true`
- `runAsUser: 1000`
- `allowPrivilegeEscalation: false`
- Linux capabilities: drop `ALL`
- `seccompProfile.type: RuntimeDefault`

Verify inside the running container that `id` reports UID `1000` and `/proc/1/status` shows `NoNewPrivs: 1` and `CapEff: 0000000000000000`.

## Question 10

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

In namespace `net-18`, expose Deployment `local-api-18` via a `ClusterIP` Service named `local-api-svc` on TCP port `80` targeting port `80`, configured with:

- `appProtocol: http`
- `internalTrafficPolicy: Local`

Next, look up the Pod IP of one `local-api-18` replica, test Pod DNS lookup for `<dashed-pod-ip>.net-18.pod.cluster.local` from a temporary `busybox:1.36` Pod in namespace `default` (so Q6's egress policy in `net-18` does not block it) using `nslookup`, and save the output to `/opt/cka18/pod-fqdn.txt`.

## Question 11

**Difficulty:** Hard

**Target:** 10 minutes

**Score:** 9

In namespace `gw-18`, create a Gateway API `Gateway` named `mirror-gw` (HTTP port `80`, hostname `mirror18.local`, allowing routes from the same namespace, using your cluster's `GatewayClass`) and an `HTTPRoute` named `mirror-route` attached to it for `mirror18.local` with two rules:

1. Requests matching path prefix `/checkout` route to `primary-svc` on port `80` **and** apply a `RequestMirror` filter mirroring traffic to `shadow-svc` on port `80`.
2. Requests matching **exact** path `/health` apply a `URLRewrite` filter replacing the full path with `/` (`ReplaceFullPath`) and route to `primary-svc` on port `80`.

Verify `mirror-route` with `kubectl -n gw-18 describe httproute mirror-route`.

## Question 12

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

Build a Kustomize production overlay under `/opt/cka18/kustomize/overlays/prod` referencing the base at `../../base`:

1. Set `namePrefix: prod-`.
2. Use `secretGenerator` to generate a Secret named `app-secret` containing literal `API_TOKEN=demo-18`.
3. Add a strategic merge patch file setting `replicas: 2` on `api-base` and injecting environment variable `API_TOKEN` from Secret key reference `app-secret` / `API_TOKEN` (use the unprefixed name `app-secret` so Kustomize appends the prefix and content hash automatically).

Apply with `kubectl apply -k /opt/cka18/kustomize/overlays/prod` and verify Deployment `prod-api-base` in `kust-18` reaches `2/2` Ready with `API_TOKEN=demo-18` set in its Pods and a hash-suffixed `prod-app-secret-*` Secret created.

## Question 13

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

In namespace `rbac-18`, ServiceAccount `release-bot` is bound to Role `deployer-role`, yet cannot list `deployments` or scale `sample-app-18`. Diagnose the misconfiguration in `deployer-role` and fix it—without using wildcards (`*`) or granting `delete`—so that:

- `kubectl auth can-i list deployments --as=system:serviceaccount:rbac-18:release-bot -n rbac-18` returns `yes`.
- `kubectl auth can-i patch deployments/scale --as=system:serviceaccount:rbac-18:release-bot -n rbac-18` returns `yes`.
- `kubectl auth can-i delete deployments --as=system:serviceaccount:rbac-18:release-bot -n rbac-18` returns `no`.

## Question 14

**Difficulty:** Hard

**Target:** 8 minutes

**Score:** 7

Perform a partitioned rolling update on StatefulSet `queue-sts-18` (`3` replicas running `nginx:1.25`) in namespace `sts-18`:

1. Configure `spec.updateStrategy.type: RollingUpdate` with `spec.updateStrategy.rollingUpdate.partition: 2`.
2. Update the container image to `nginx:1.27`.
3. Confirm that **only** Pod `queue-sts-18-2` rolls over to `nginx:1.27` while `queue-sts-18-0` and `queue-sts-18-1` remain on `nginx:1.25` (all `3/3` Ready).
4. Write each Pod's name and active container image (one per line) to `/opt/cka18/sts-partition.txt`.

## Question 15

**Difficulty:** Medium

**Target:** 7 minutes

**Score:** 6

Two `Available` PersistentVolumes (`pv-gold-18` and `pv-silver-18`) share `storageClassName: manual-18` and capacity `2Gi`. Perform the following in namespace `stor-18`:

1. Create a `PersistentVolumeClaim` named `gold-claim-18` requesting `1Gi` with `ReadWriteOnce`, `storageClassName: manual-18`, and a label `selector` matching `tier: gold` so it binds strictly to `pv-gold-18` (not `pv-silver-18`).
2. Create a Pod named `reader-18` using image `busybox:1.36` running `sleep 3600` that mounts `gold-claim-18` at `/mnt/ro-gold` with `readOnly: true`.
3. Confirm `gold-claim-18` is `Bound` to `pv-gold-18` and that running `touch /mnt/ro-gold/check` inside `reader-18` fails with a read-only filesystem error.

## Question 16

**Difficulty:** Easy

**Target:** 5 minutes

**Score:** 4

In namespace `ing-18`, Ingress `portal-ingress` fails to target Service `portal-svc` on port `80` for host `portal18.example.com`. Inspect `kubectl get ingressclass`, the Ingress manifest, and the Services in `ing-18`. Correct the `ingressClassName` (using `nginx` or the cluster's available `IngressClass`), backend Service name, and port number. Verify `kubectl -n ing-18 describe ingress portal-ingress` displays the corrected backend `portal-svc:80` with Ready endpoint address(es).

## Question 17

**Difficulty:** Hard

**Target:** 11 minutes

**Score:** 8

In namespace `trouble-18`, Deployment `session-api-18` repeatedly restarts and Service `session-svc` cannot accept HTTP traffic over TCP. Diagnose both failures using `kubectl describe pod`, `kubectl get events -n trouble-18`, and `kubectl describe svc session-svc -n trouble-18`:

1. Fix the `livenessProbe` on `session-api-18` to check HTTP path `/` on port `80` with `failureThreshold: 3`.
2. Fix `session-svc` to use TCP rather than UDP on port `80`.

Verify `session-api-18` stays `1/1` Ready with `0` restarts for at least 30 seconds and that `wget -qO- --timeout=3 http://session-svc` succeeds from a temporary `busybox:1.36` Pod in `trouble-18`.

## Cleanup

```bash
#!/usr/bin/env bash
set -euo pipefail

command -v helm >/dev/null 2>&1 && helm uninstall orders-18 -n helm-18 2>/dev/null || true
kubectl delete ns quota-18 trouble-18 job-18 stor-18 net-18 rbac-18 helm-18 sec-18 gw-18 kust-18 sts-18 ing-18 --ignore-not-found
kubectl delete pv wffc-pv-18 pv-gold-18 pv-silver-18 --ignore-not-found
kubectl delete sc wffc-18 --ignore-not-found
rm -rf /opt/cka18
```
