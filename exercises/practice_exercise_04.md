# Practice Exercise 4

**Timebox:** 60 minutes  
**Questions:** 12

Assume the correct Kubernetes context is configured and required namespaces, controllers, and components exist unless stated otherwise.

---

## Q1 — Pod Configuration
**Difficulty:** Easy  
**Target:** 4 min  
**Score:** 5 points

In namespace `cka-practice`, create a Pod named `web-cache` using image `nginx:1.27`.

The container must be named `web`, expose port `80`, have environment variable `CACHE_MODE=enabled`, request `100m` CPU and `128Mi` memory, and be limited to `300m` CPU and `256Mi` memory.

Ensure the Pod is running.

---

## Q2 — ConfigMap
**Difficulty:** Easy  
**Target:** 4 min  
**Score:** 5 points

In namespace `cka-practice`, create a ConfigMap named `application-settings` containing:

```text
APP_MODE=production
LOG_LEVEL=warning
```

Create a Pod named `settings-pod` using image `busybox:1.36` that runs `sleep 3600`.

Make both ConfigMap values available to the container as environment variables.

Verify that `APP_MODE` is available inside the running container.

---

## Q3 — Service
**Difficulty:** Easy  
**Target:** 4 min  
**Score:** 5 points

A Deployment named `inventory` exists in namespace `cka-practice`. Its Pods have label `app=inventory` and the application listens on port `8080`.

Create a Service named `inventory-service` that makes the application available inside the cluster on port `80`.

Verify that the Service has backends.

---

## Q4 — Deployment Update
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 7 points

A Deployment named `frontend` exists in namespace `cka-practice` with 3 replicas and currently uses image `nginx:1.27`.

Update it to `nginx:1.28`.

During the update, at least 2 replicas must remain available and no more than 4 Pods should exist at any time.

Wait for the update to complete successfully.

---

## Q5 — Persistent Storage
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 8 points

A StorageClass named `fast-storage` exists.

In namespace `cka-practice`, create a claim named `web-data` requesting `2Gi` with `ReadWriteOnce` access.

Create a Pod named `storage-client` using image `nginx:1.27` and make the claimed storage available at `/usr/share/nginx/html`.

Verify the claim and Pod states.

---

## Q6 — Scheduling
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 8 points

Nodes intended for database workloads have the label `workload=database`.

Create a Pod named `database-client` in namespace `cka-practice` using image `nginx:1.27`.

The Pod must run only on nodes intended for database workloads.

Do not modify existing node labels. Verify the node selected for the Pod.

---

## Q7 — ServiceAccount Permissions
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 8 points

In namespace `cka-practice`, create a ServiceAccount named `deployment-reader`.

Grant this ServiceAccount permission to `get`, `list`, and `watch` Deployments in the same namespace.

It must not receive permission to create, update, patch, or delete Deployments.

Verify that the ServiceAccount can list Deployments and cannot delete them.

---

## Q8 — Network Access Control
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 8 points

In namespace `cka-practice`, application Pods have labels `app=frontend` and `app=orders`. The `orders` application listens on TCP port `8080`.

Create a NetworkPolicy named `orders-access` that applies to the `orders` Pods.

Only Pods labelled `app=frontend` may initiate connections to the `orders` Pods on TCP port `8080`.

Other incoming connections to the selected Pods must not be allowed by this policy.

---

## Q9 — Ingress Routing
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 9 points

In namespace `cka-practice`, these Services already exist:

```text
store-service     port 80
checkout-service  port 8080
```

An Ingress controller using class `nginx` is available.

Create an Ingress named `shop-ingress` for host `shop.cka.example`.

Route traffic as follows:

```text
/          → store-service:80
/checkout  → checkout-service:8080
```

Requests beginning with either path must match the corresponding backend.

---

## Q10 — CoreDNS Configuration
**Difficulty:** Hard  
**Target:** 6 min  
**Score:** 11 points

Configure cluster DNS so that queries for names under `corp.internal` are forwarded to DNS server `10.20.30.40`.

Preserve the existing cluster DNS configuration.

Ensure the DNS Pods are healthy after the change.

---

## Q11 — Static Pod
**Difficulty:** Hard  
**Target:** 6 min  
**Score:** 12 points

On the control-plane node, create a static Pod named `node-web` using image `nginx:1.27`.

The container must expose port `80`.

The kubelet on this node watches `/etc/kubernetes/manifests`.

Ensure the Pod is created and visible through the Kubernetes API.

---

## Q12 — Troubleshoot Application Connectivity
**Difficulty:** Hard  
**Target:** 6 min  
**Score:** 14 points

In namespace `cka-practice`, a Deployment named `catalog` should provide an application through Service `catalog-service`.

The desired configuration is:

```text
Deployment replicas: 3
Pod label: app=catalog
Application port: 8080
Service port: 80
```

The following resources are currently configured:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: catalog
  namespace: cka-practice
spec:
  replicas: 3
  selector:
    matchLabels:
      app: catalog
  template:
    metadata:
      labels:
        app: catalogue
    spec:
      containers:
      - name: catalog
        image: nginx:1.27
        ports:
        - containerPort: 8080
---
apiVersion: v1
kind: Service
metadata:
  name: catalog-service
  namespace: cka-practice
spec:
  selector:
    app: catalog
  ports:
  - port: 80
    targetPort: 80
```

Correct the configuration so that the Deployment becomes healthy and `catalog-service` has usable backends on the application's port.

Do not change the resource names, replica count, image, application port, or Service port.

Verify the final state.
