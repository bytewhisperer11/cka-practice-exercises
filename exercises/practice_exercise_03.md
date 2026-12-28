# Practice Exercise 3

**Timebox:** 60 minutes  
**Questions:** 12

Assume required controllers, CRDs, provisioners, and namespaces exist unless stated otherwise.

---

## Q1 — Startup Probe

**Difficulty:** Easy  
**Target:** 4 min  
**Score:** 5 points

Create Pod `startup-app` in namespace `cka-practice`.

Requirements:

```text
image: nginx:1.27
containerPort: 80
```

Configure a startup probe:

```text
HTTP GET /
port: 80
periodSeconds: 5
failureThreshold: 12
```

The container should receive approximately 60 seconds to pass the startup probe.

Verify the configured probe.

---

## Q2 — Init Container + Shared Volume

**Difficulty:** Easy  
**Target:** 4 min  
**Score:** 5 points

Create Pod `init-demo` in namespace `cka-practice`.

Init container:

```text
name: init
image: busybox:1.36
command: sh -c 'echo initialized > /work/status'
```

Application container:

```text
name: app
image: busybox:1.36
command: sh -c 'cat /work/status && sleep 3600'
```

Use a shared `emptyDir` volume mounted at:

```text
/work
```

Verify that the application container can read the file created by the init container.

---

## Q3 — PriorityClass

**Difficulty:** Easy  
**Target:** 4 min  
**Score:** 6 points

Create PriorityClass:

```text
critical-app
```

Requirements:

```text
value: 100000
globalDefault: false
description: Priority for critical application workloads
```

Create Pod `priority-pod` using image `nginx:1.27` and assign this PriorityClass.

Verify the Pod's effective priority.

---

## Q4 — PodDisruptionBudget

**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 7 points

Assume a Deployment has Pods labelled:

```yaml
app: payment
```

Create PodDisruptionBudget:

```text
payment-pdb
```

Requirements:

```text
minAvailable: 2
```

Apply it only to Pods with:

```text
app=payment
```

Verify the PDB status.

---

## Q5 — SecurityContext

**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 7 points

Create Pod `secure-pod` in namespace `cka-practice`.

Requirements:

```text
image: busybox:1.36
command: sleep 3600
runAsUser: 1000
runAsGroup: 3000
fsGroup: 2000
allowPrivilegeEscalation: false
```

Apply the appropriate Pod-level and container-level security settings.

Verify the running process UID.

---

## Q6 — Preferred Node Affinity

**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 7 points

Create Pod:

```text
preferred-ssd
```

Image:

```text
nginx:1.27
```

Prefer nodes labelled:

```text
disk=ssd
```

Use:

```text
preferredDuringSchedulingIgnoredDuringExecution
```

with weight:

```text
100
```

The Pod must still be schedulable on other nodes if an SSD-labelled node is unavailable.

---

## Q7 — StorageClass + Dynamic PVC

**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 8 points

Create StorageClass:

```text
fast-storage
```

Assume the CSI provisioner is:

```text
example.com/fast-csi
```

Requirements:

```text
reclaimPolicy: Delete
allowVolumeExpansion: true
volumeBindingMode: WaitForFirstConsumer
parameter: type=ssd
```

Do not make it the default StorageClass.

Then create PVC:

```text
dynamic-data
```

Requirements:

```text
storageClassName: fast-storage
storage: 4Gi
accessMode: ReadWriteOnce
```

Verify both resources.

---

## Q8 — Topology Spread Constraints

**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 8 points

Assume worker nodes exist across multiple zones.

Create Deployment:

```text
spread-web
```

Requirements:

```text
replicas: 4
image: nginx:1.27
label: app=web
```

Spread Pods using:

```text
topologyKey: topology.kubernetes.io/zone
maxSkew: 1
whenUnsatisfiable: DoNotSchedule
```

The topology spread selector must match:

```text
app=web
```

Verify where the Pods are scheduled.

---

## Q9 — Service Without Selector + EndpointSlice

**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 8 points

Create Service:

```text
external-app
```

Requirements:

```text
port: 80
targetPort: 8080
```

Do **not** configure a selector.

Assume the backend is:

```text
IP: 10.10.20.30
port: 8080
```

Create an EndpointSlice associated with `external-app`.

Use the appropriate Service-name label on the EndpointSlice.

Verify that Kubernetes associates the backend with the Service.

---

## Q10 — NetworkPolicy: Ingress + Egress

**Difficulty:** Hard  
**Target:** 6 min  
**Score:** 12 points

Namespace:

```text
payments
```

Assume these Pods exist:

```text
payment API → app=payment-api
frontend    → app=frontend
database    → app=database
```

Create NetworkPolicy:

```text
payment-policy
```

Apply it to:

```text
app=payment-api
```

Allow ingress only from Pods with:

```text
app=frontend
```

on:

```text
TCP/8080
```

Allow egress only to Pods with:

```text
app=database
```

on:

```text
TCP/5432
```

The policy must not allow other ingress or egress traffic for the selected Pods.

---

## Q11 — Kustomize Base + Production Overlay

**Difficulty:** Hard  
**Target:** 6 min  
**Score:** 13 points

Create:

```text
app/
├── base/
│   ├── deployment.yaml
│   └── kustomization.yaml
└── overlays/
    └── prod/
        └── kustomization.yaml
```

The base Deployment must use:

```text
name: web
image: nginx:1.27
replicas: 1
```

The production overlay must configure:

```text
replicas: 3
namespace: production
image: nginx:1.28
```

Do not duplicate the complete Deployment manifest in the overlay.

Validate with:

```bash
kubectl kustomize app/overlays/prod
```

---

## Q12 — Broken Deployment + Service Repair

**Difficulty:** Hard  
**Target:** 6 min  
**Score:** 14 points

You receive the following Deployment:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: broken-app
spec:
  replicas: 3
  selector:
    matchLabels:
      app: backend
  template:
    metadata:
      labels:
        app: frontend
    spec:
      container:
      - name: web
        image: nginx:1.27
        ports:
        - containerPort: 8080
        resource:
          requests:
            cpu: 100m
```

And this Service:

```yaml
apiVersion: v1
kind: Service
metadata:
  name: broken-service
spec:
  selector:
    app: backend
  ports:
  - port: 80
    targetPort: 80
```

Correct all schema and semantic errors while preserving:

```text
Deployment name: broken-app
replicas: 3
image: nginx:1.27
CPU request: 100m
application port: 8080
Service port: 80
```

Ensure that the Service correctly selects the Deployment Pods and forwards traffic to port `8080`.

Apply the corrected resources and verify:

```text
Deployment availability
Pod labels
Service selector
EndpointSlice/backend association
```
