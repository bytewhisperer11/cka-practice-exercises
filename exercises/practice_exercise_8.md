# Practice Exercise 8

**Timebox:** 60 minutes
**Questions:** 12

## Question 1

**Difficulty:** Easy  
**Target:** 4 minutes  
**Score:** 5

Create a Pod named `audit-client` in namespace `ops` using image `busybox:1.36`. Set the container command so it remains running, and add labels `app=audit-client` and `tier=ops`.

## Question 2

**Difficulty:** Easy  
**Target:** 4 minutes  
**Score:** 5

In namespace `payments`, create a ConfigMap named `payment-settings` with the entries `MODE=production` and `TIMEOUT=30`. Create a Pod named `payment-api` using image `nginx:1.25` that receives both values as environment variables.

## Question 3

**Difficulty:** Easy  
**Target:** 5 minutes  
**Score:** 5

Create a Service named `catalog` in namespace `store` that exposes Pods labeled `app=catalog` on port `8080` and forwards traffic to container port `8080`. Use a service type appropriate for access from outside the cluster.

## Question 4

**Difficulty:** Medium  
**Target:** 5 minutes  
**Score:** 8

Create a Deployment named `worker` in namespace `batch` with three replicas using image `busybox:1.36`. Each Pod must run `sleep 3600`, include the label `app=worker`, and request `100m` CPU and `128Mi` memory.

## Question 5

**Difficulty:** Medium  
**Target:** 5 minutes  
**Score:** 8

In namespace `reports`, create a Pod named `report-reader` that mounts the existing Secret `report-credentials` as files under `/etc/report`. The Secret contains keys `username` and `password`. Do not expose the values as environment variables.

## Question 6

**Difficulty:** Medium  
**Target:** 5 minutes  
**Score:** 8

In namespace `frontend`, create a Pod named `frontend` using image `nginx:1.25`. Schedule it only onto nodes labeled `workload=frontend`. The requirement must be mandatory for scheduling.

## Question 7

**Difficulty:** Medium  
**Target:** 5 minutes  
**Score:** 8

Create a PersistentVolume named `logs-pv` with capacity `2Gi`, access mode `ReadWriteOnce`, and host path `/var/local/app-logs`. Create a matching claim named `logs-claim` in namespace `logging`, then create a Pod named `log-reader` that mounts the claim at `/var/log/app`.

## Question 8

**Difficulty:** Medium  
**Target:** 5 minutes  
**Score:** 8

In namespace `monitoring`, create a Pod named `metrics-agent` with two containers: `agent` using image `busybox:1.36` and `sidecar` using image `busybox:1.36`. Both containers must share the same writable directory mounted at `/var/metrics`.

## Question 9

**Difficulty:** Medium  
**Target:** 5 minutes  
**Score:** 8

Create a Job named `db-check` in namespace `ops` using image `busybox:1.36`. The container must run `echo database-ok`, complete successfully once, and retain no more than one retry after failure.

## Question 10

**Difficulty:** Hard  
**Target:** 6 minutes  
**Score:** 10

Create a NetworkPolicy named `api-ingress` in namespace `secure` for Pods labeled `app=api`. Permit ingress on TCP port `8443` only from Pods labeled `app=gateway` in the same namespace. Deny all other ingress traffic to the selected Pods.

## Question 11

**Difficulty:** Hard  
**Target:** 6 minutes  
**Score:** 10

Create a Deployment named `web` in namespace `web` with four replicas using image `nginx:1.25`. Expose it internally through a Service named `web`. Configure the workload so that no more than one unavailable replica is allowed during updates and at least three replicas remain available.

## Question 12

**Difficulty:** Hard  
**Target:** 6 minutes  
**Score:** 10

In namespace `edge`, create an Ingress named `edge-routes` that routes requests for host `shop.example.com` with path `/store` to Service `storefront` on port `80`. Requests to `/admin` on the same host must be routed to Service `admin-panel` on port `8080`.

## Question 13

**Difficulty:** Hard  
**Target:** 6 minutes  
**Score:** 10

On the control-plane node, create a static Pod named `node-health` using image `busybox:1.36`. It must execute `sh -c "echo healthy && sleep 3600"` and include the label `component=node-health`.
