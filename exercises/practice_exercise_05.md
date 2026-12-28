# Practice Exercise 5

**Timebox:** 60 minutes  
**Questions:** 12

Assume the correct Kubernetes context is configured and required namespaces, controllers, storage components, and cluster services exist unless stated otherwise.

---

## Q1 — Namespace Workload
**Difficulty:** Easy  
**Target:** 4 min  
**Score:** 5 points

Create namespace `team-blue`.

In this namespace, create a Pod named `api-test` using image `nginx:1.27`.

The Pod must have:
- label `app=api-test`
- container name `api`
- container port `80`

Ensure the Pod is running.

---

## Q2 — Secret Consumption
**Difficulty:** Easy  
**Target:** 4 min  
**Score:** 5 points

In namespace `team-blue`, create a Secret named `db-credentials` containing `username=appuser` and `password=cka-pass-2026`.

Create a Pod named `secret-client` using image `busybox:1.36` that runs for 3600 seconds.

Make the username available as environment variable `DB_USER` and the password available as a file at `/etc/db/password`.

Verify that the Pod is running.

---

## Q3 — Resource Scaling
**Difficulty:** Easy  
**Target:** 4 min  
**Score:** 5 points

In namespace `team-blue`, a Deployment named `worker` currently has 2 replicas.

Change the Deployment to run 5 replicas.

Ensure all desired replicas become available.

---

## Q4 — Node Maintenance
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 7 points

Prepare worker node `worker01` for planned maintenance.

Existing application workloads must be safely moved away from the node. DaemonSet-managed Pods may remain.

After the operation, new workloads must not be scheduled on `worker01`.

Verify the node state.

---

## Q5 — Persistent Volume
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 8 points

Create persistent storage named `logs-pv` with capacity `5Gi`, access mode `ReadWriteOnce`, and host path `/data/logs`.

The storage must remain available after its claim is deleted.

In namespace `team-blue`, create a claim named `logs-claim` requesting `2Gi` with `ReadWriteOnce` access.

Ensure `logs-claim` uses `logs-pv`.

Verify that the claim is bound.

---

## Q6 — Multi-Container Pod
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 8 points

In namespace `team-blue`, create a Pod named `log-reader`.

The main container must be named `app`, use image `busybox:1.36`, and continuously append the current date to `/var/log/app.log` every 5 seconds.

A second container named `sidecar`, also using `busybox:1.36`, must continuously display new content written to `/var/log/app.log`.

Both containers must use the same temporary storage for `/var/log`.

Verify that both containers are running.

---

## Q7 — Workload Placement
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 8 points

Node `worker02` has label `dedicated=batch` and taint `dedicated=batch:NoSchedule`.

Create a Pod named `batch-job` in namespace `team-blue` using image `busybox:1.36` and running `sleep 3600`.

It must be eligible to run on `worker02` and must not run on nodes that do not have `dedicated=batch`.

Do not change the existing node label or taint.

Verify the Pod's assigned node.

---

## Q8 — Service Discovery
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 8 points

In namespace `team-blue`, a Deployment named `backend` has Pods labelled `app=backend`. The application listens on TCP port `8080`.

Create a Service named `backend-headless` exposing port `8080`.

DNS resolution for the Service must return the addresses of its individual backend Pods rather than a virtual Service address.

Verify that the Service has backends.

---

## Q9 — Application Availability
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 9 points

In namespace `team-blue`, a Deployment named `payments` has 4 replicas with Pods labelled `app=payments`.

Ensure that voluntary disruptions cannot reduce the number of available `payments` Pods below 3.

Do not modify the Deployment.

Verify the resulting protection state.

---

## Q10 — Certificate Request
**Difficulty:** Hard  
**Target:** 6 min  
**Score:** 11 points

A private key and certificate request already exist at `/tmp/dev-user.key` and `/tmp/dev-user.csr`.

Submit the certificate request to Kubernetes using the name `dev-user`.

The request is for a client certificate used to authenticate as a Kubernetes user.

Approve the request.

Store the issued certificate at `/tmp/dev-user.crt`.

Verify that the certificate request has been approved and issued.

---

## Q11 — etcd Snapshot
**Difficulty:** Hard  
**Target:** 6 min  
**Score:** 12 points

On the control-plane node, create an etcd snapshot at `/opt/backup/etcd-snapshot.db`.

Use the certificates and endpoint configured for the local Kubernetes etcd instance.

Verify the snapshot after it is created.

Do not modify the running etcd configuration.

---

## Q12 — Troubleshoot Scheduling
**Difficulty:** Hard  
**Target:** 6 min  
**Score:** 14 points

In namespace `team-blue`, Deployment `reporting` should run 3 replicas using image `nginx:1.27`.

The Pods must run on nodes labelled `environment=production`.

The Deployment currently has no available replicas.

Do not change the Deployment name, namespace, replica count, image, or required node label.

Identify the reason the Pods cannot be scheduled and correct the workload configuration or eligible node configuration as appropriate.

Do not remove unrelated node labels, taints, or existing workloads.

Ensure all 3 replicas become available and verify their node placement.
