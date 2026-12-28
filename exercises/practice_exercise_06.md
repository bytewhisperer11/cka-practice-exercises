# Practice Exercise 6

**Timebox:** 60 minutes  
**Questions:** 13

Assume the correct Kubernetes context is configured and required namespaces, controllers, storage components, and cluster services exist unless stated otherwise.

---

## Q1 — Pod Labels
**Difficulty:** Easy  
**Target:** 3 min  
**Score:** 4 points

In namespace `cka-lab`, create a Pod named `web-one` using image `nginx:1.27`.

Configure the Pod with labels `app=web` and `tier=frontend`. The container must be named `nginx` and expose TCP port `80`.

Ensure the Pod is running.

---

## Q2 — Deployment
**Difficulty:** Easy  
**Target:** 4 min  
**Score:** 5 points

In namespace `cka-lab`, create a Deployment named `api` with 3 replicas using image `nginx:1.27`.

The Pods must have label `app=api`.

Ensure all replicas become available.

---

## Q3 — Service Exposure
**Difficulty:** Easy  
**Target:** 4 min  
**Score:** 5 points

In namespace `cka-lab`, Pods belonging to application `api` are labelled `app=api`. The application listens on TCP port `8080`.

Create a Service named `api-service` that exposes the application inside the cluster on port `80`.

Verify that the Service has backends.

---

## Q4 — Job
**Difficulty:** Easy  
**Target:** 4 min  
**Score:** 5 points

In namespace `cka-lab`, create a workload named `data-check` using image `busybox:1.36`.

It must execute `echo validation-complete`.

The task must run successfully once and finish.

Verify successful completion.

---

## Q5 — Resource Quota
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 7 points

In namespace `development`, enforce these limits:

```text
maximum Pods: 10
total requested CPU: 2
total requested memory: 4Gi
total CPU limits: 4
total memory limits: 8Gi
```

Name the resource `development-quota`.

Verify the configured limits.

---

## Q6 — Container Health
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 7 points

In namespace `cka-lab`, create a Pod named `health-web` using image `nginx:1.27`.

Kubernetes must determine that the container is ready only when an HTTP request to `/healthz` on port `80` succeeds.

The first check must occur 5 seconds after container startup and repeat every 10 seconds.

Ensure the Pod is created successfully.

---

## Q7 — Scheduled Workload
**Difficulty:** Medium  
**Target:** 4 min  
**Score:** 7 points

In namespace `cka-lab`, create a workload named `cleanup` using image `busybox:1.36`.

It must execute `echo cleanup` every 15 minutes.

Failed executions may be retried once.

Verify the workload configuration.

---

## Q8 — Namespace Traffic Isolation
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 8 points

In namespace `secure-apps`, Pods labelled `app=database` listen on TCP port `5432`.

Only Pods in namespace `backend` may connect to these database Pods on TCP port `5432`.

No other incoming connections to the selected database Pods should be permitted.

The namespace `backend` has label `team=backend`.

Name the resource `database-access`.

---

## Q9 — Storage Expansion
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 8 points

In namespace `cka-lab`, claim `application-data` is currently bound and requests `2Gi`.

Its StorageClass supports volume expansion.

Increase the requested storage capacity to `5Gi`.

Do not replace the claim.

Verify the resulting capacity and claim state.

---

## Q10 — Workload Availability
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 9 points

In namespace `cka-lab`, Deployment `frontend` runs 5 replicas with Pods labelled `app=frontend`.

During voluntary disruptions, at least 80% of these Pods must remain available.

Create the required resource named `frontend-availability`.

Do not modify the Deployment.

Verify the protection state.

---

## Q11 — Control Plane Component
**Difficulty:** Hard  
**Target:** 5 min  
**Score:** 11 points

On the control-plane node, the Kubernetes API server must additionally enable this admission plugin:

```text
NamespaceLifecycle
```

Preserve all admission plugins that are already enabled.

Apply the change and ensure the API server becomes healthy again.

Verify that the control-plane component is running.

---

## Q12 — Cluster Upgrade
**Difficulty:** Hard  
**Target:** 5 min  
**Score:** 12 points

Upgrade the control-plane node from Kubernetes `v1.34.8` to `v1.35.2`.

Upgrade only the control-plane node.

Existing workloads must be handled safely during the operation.

When complete, verify that the node reports Kubernetes version `v1.35.2` and returns to a schedulable state.

---

## Q13 — Troubleshoot Service Connectivity
**Difficulty:** Hard  
**Target:** 6 min  
**Score:** 12 points

In namespace `cka-lab`, Service `orders-service` should route traffic to Pods managed by Deployment `orders`.

The intended configuration is:

```text
Deployment replicas: 3
Pod label: app=orders
application port: 8080
Service port: 80
```

Users report that requests to `orders-service` fail.

Do not change the Deployment name, Service name, replica count, container image, application port, or Service port.

Identify and correct all Kubernetes configuration issues preventing the Service from reaching healthy application Pods.

Ensure all 3 replicas are available.

Verify that `orders-service` has usable backends and routes traffic to port `8080`.
