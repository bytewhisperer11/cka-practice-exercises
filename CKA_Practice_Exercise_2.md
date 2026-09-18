# Practice Exercise 2

**Timebox:** 75--90 minutes\
**Questions:** 16\
**Total:** 100 points\
Gateway API

Assume required controllers/CRDs are already installed unless stated
otherwise.

------------------------------------------------------------------------

## Q1 --- Liveness + Readiness Probes

**Difficulty:** Easy\
**Target:** 5 min
**Score:** 5 points

Create Pod `health-pod` in namespace `cka-practice`.

Requirements:

``` text
image: nginx:1.27
containerPort: 80
```

Configure a readiness probe:

``` text
HTTP GET /
port: 80
initialDelaySeconds: 5
periodSeconds: 5
```

Configure a liveness probe:

``` text
HTTP GET /
port: 80
initialDelaySeconds: 10
periodSeconds: 10
```

Verify both probe states.

------------------------------------------------------------------------

## Q2 --- Init Container

**Difficulty:** Easy\
**Target:** 5 min
**Score:** 5 points

Create Pod `init-demo`.

Init container:

``` text
name: init
image: busybox:1.36
```

Command:

``` bash
sh -c 'echo initialized > /work/status'
```

Main container:

``` text
name: app
image: busybox:1.36
```

Command:

``` bash
sh -c 'cat /work/status && sleep 3600'
```

Both containers must share an `emptyDir` volume mounted at `/work`.

------------------------------------------------------------------------

## Q3 --- SecurityContext

**Difficulty:** Medium\
**Target:** 5 min
**Score:** 6 points

Create Pod `secure-pod` using image `busybox:1.36`.

Command:

``` text
sleep 3600
```

Configure:

``` text
runAsUser: 1000
runAsGroup: 3000
fsGroup: 2000
allowPrivilegeEscalation: false
```

Verify the running process UID.

------------------------------------------------------------------------

## Q4 --- DaemonSet

**Difficulty:** Medium\
**Target:** 5 min
**Score:** 5 points

Create DaemonSet `node-agent` in namespace `cka-practice`.

Requirements:

``` text
image: busybox:1.36
```

Command:

``` bash
sh -c 'while true; do echo node-agent; sleep 30; done'
```

Label:

``` yaml
app: node-agent
```

One Pod should run on every eligible worker node.

------------------------------------------------------------------------

## Q5 --- Job

**Difficulty:** Easy\
**Target:** 4 min
**Score:** 4 points

Create Job `data-job`.

Requirements:

``` text
image: busybox:1.36
completions: 3
parallelism: 2
```

Command:

``` text
echo processing
```

Set:

``` yaml
restartPolicy: Never
```

Verify that all three executions eventually complete.

------------------------------------------------------------------------

## Q6 --- HorizontalPodAutoscaler

**Difficulty:** Medium\
**Target:** 5 min
**Score:** 6 points

Assume Deployment `frontend` already exists.

Configure an HPA named `frontend-hpa`.

Requirements:

``` text
minReplicas: 2
maxReplicas: 10
CPU utilization target: 70%
```

Use:

``` text
autoscaling/v2
```

Do not recreate the Deployment.

------------------------------------------------------------------------

## Q7 --- ResourceQuota

**Difficulty:** Medium\
**Target:** 5 min
**Score:** 5 points

Create namespace `team-a`.

Create ResourceQuota `team-a-quota`.

Limits:

``` text
requests.cpu: 2
requests.memory: 2Gi
limits.cpu: 4
limits.memory: 4Gi
pods: 10
```

Verify quota consumption.

------------------------------------------------------------------------

## Q8 --- LimitRange

**Difficulty:** Medium\
**Target:** 5 min
**Score:** 5 points

Inside namespace `team-a`, create LimitRange `container-limits`.

For containers configure defaults:

``` text
default CPU limit: 500m
default memory limit: 256Mi
default CPU request: 100m
default memory request: 128Mi
```

Create a Pod without explicit resources and verify the defaults were
injected.

------------------------------------------------------------------------

## Q9 --- PersistentVolume + PVC

**Difficulty:** Medium\
**Target:** 7 min
**Score:** 8 points

Create PV `manual-pv`.

Requirements:

``` text
capacity: 5Gi
accessModes:
- ReadWriteOnce
persistentVolumeReclaimPolicy: Retain
storageClassName: manual
```

Use:

``` yaml
hostPath:
  path: /mnt/cka-data
```

Create PVC `manual-pvc`.

Requirements:

``` text
request: 2Gi
accessMode: ReadWriteOnce
storageClassName: manual
```

Ensure the PVC binds to the intended PV.

------------------------------------------------------------------------

## Q10 --- Ingress

**Difficulty:** Medium\
**Target:** 7 min
**Score:** 8 points

Assume these Services exist:

``` text
web-service:80
api-service:8080
```

Create Ingress `application-ingress`.

Use:

``` text
ingressClassName: nginx
```

Host:

``` text
cka.example.com
```

Routing:

``` text
/       → web-service:80
/api    → api-service:8080
```

Use `PathPrefix`.

Validate the generated routing configuration.

------------------------------------------------------------------------

## Q11 --- Gateway API: Gateway

**Difficulty:** Medium\
**Target:** 6 min
**Score:** 7 points

Assume Gateway API is installed and a GatewayClass exists named `nginx`.

Create Gateway `cka-gateway` in namespace `cka-practice`.

Requirements:

``` text
GatewayClass: nginx
listener name: http
protocol: HTTP
port: 80
```

Accept HTTPRoutes from the same namespace.

Use:

``` yaml
gateway.networking.k8s.io/v1
```

where available.

------------------------------------------------------------------------

## Q12 --- Gateway API: HTTPRoute

**Difficulty:** Hard\
**Target:** 8 min
**Score:** 9 points

Using Gateway `cka-gateway`, create `app-route`.

Host:

``` text
apps.cka.example.com
```

Routing:

``` text
/      → web-service:80
/api   → api-service:8080
```

Both routes should use `PathPrefix`.

Attach the HTTPRoute to `cka-gateway`.

Verify:

``` bash
kubectl get httproute
kubectl describe httproute app-route
```

------------------------------------------------------------------------

## Q13 --- Gateway API Traffic Split

**Difficulty:** Hard\
**Target:** 7 min
**Score:** 8 points

Assume:

``` text
app-v1-service:80
app-v2-service:80
```

exist.

Create HTTPRoute `canary-route` attached to `cka-gateway`.

Route:

``` text
/canary
```

Traffic distribution:

``` text
app-v1-service → 90
app-v2-service → 10
```

Use backend weights.

------------------------------------------------------------------------

## Q14 --- LoadBalancer Service

**Difficulty:** Easy\
**Target:** 4 min
**Score:** 4 points

Assume Deployment `frontend` has Pods labelled:

``` yaml
app: frontend
```

Create Service `frontend-lb`.

Requirements:

``` text
type: LoadBalancer
port: 80
targetPort: 80
```

Use the correct selector.

Verify endpoints independently from external load balancer provisioning.

------------------------------------------------------------------------

## Q15 --- CoreDNS Configuration

**Difficulty:** Hard\
**Target:** 7 min
**Score:** 8 points

Inspect:

``` bash
kubectl -n kube-system get configmap coredns
```

Modify CoreDNS so queries for:

``` text
example.internal
```

are forwarded to DNS server:

``` text
10.10.10.10
```

Add the required zone block to the existing Corefile.

Do **not** destroy the existing Kubernetes DNS configuration.

After editing:

1.  Validate the ConfigMap.
2.  Restart or trigger rollout of CoreDNS if required.
3.  Verify CoreDNS Pods become healthy.

------------------------------------------------------------------------

## Q16 --- Static Pod

**Difficulty:** Hard\
**Target:** 7 min
**Score:** 7 points

On a control-plane node, create a static Pod manifest:

``` text
/etc/kubernetes/manifests/static-web.yaml
```

Requirements:

``` text
name: static-web
image: nginx:1.27
containerPort: 80
```

Do **not** use `kubectl apply`.

The kubelet must create the Pod from the static Pod manifest.

Verify the resulting mirror Pod through the API server.
