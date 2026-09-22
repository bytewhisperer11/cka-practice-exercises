# Practice Exercise 13

**Timebox:** 60 minutes

**Questions:** 14

## Question 1

**Difficulty:** Easy  
**Target:** 3 minutes  
**Score:** 4

Create a Pod named `sys-logger` in namespace `observability` using image `busybox:1.36`. Configure the container to execute `sleep 3600`. Add the label `app=sys-logger` and the annotation `version=v1`.

## Question 2

**Difficulty:** Easy  
**Target:** 4 minutes  
**Score:** 5

Create a Deployment named `backend-api` in namespace `staging` with 3 replicas using image `nginx:1.25`. Expose container port `8080`.

## Question 3

**Difficulty:** Easy  
**Target:** 4 minutes  
**Score:** 5

Create a Service named `backend-api-svc` in namespace `staging` to expose the `backend-api` Pods. Use the `NodePort` service type and route incoming traffic on port `80` to the target container port `8080`.

## Question 4

**Difficulty:** Easy  
**Target:** 4 minutes  
**Score:** 5

Create a Secret named `api-keys` in namespace `default` containing the literal key `api_key` with the value `123456`. Create a Pod named `key-consumer` using image `alpine:3.18` that maps this Secret key as an environment variable named `API_KEY`. Set the container command to `sleep 3600`.

## Question 5

**Difficulty:** Medium  
**Target:** 5 minutes  
**Score:** 7

Create a ConfigMap named `haproxy-cfg` in namespace `proxy` containing the key `haproxy.cfg` with the value `mode http`. Create a Pod named `haproxy` using image `haproxy:2.8` that mounts this ConfigMap as a volume at the path `/usr/local/etc/haproxy/`.

## Question 6

**Difficulty:** Medium  
**Target:** 5 minutes  
**Score:** 8

Create a Pod named `db-node` in namespace `data` using image `redis:7.0`. Use node affinity to ensure this Pod is scheduled exclusively onto nodes possessing the label `disk=nvme`. The requirement must be strictly enforced during scheduling.

## Question 7

**Difficulty:** Medium  
**Target:** 5 minutes  
**Score:** 8

In namespace `sec-ops`, create a ServiceAccount named `security-scanner`. Create a Role named `pod-reader` that permits the `get`, `watch`, and `list` verbs on `pods`. Bind this Role to the `security-scanner` ServiceAccount using a RoleBinding named `scanner-binding`.

## Question 8

**Difficulty:** Medium  
**Target:** 5 minutes  
**Score:** 8

Create a Job named `db-cleanup` in namespace `ops` using image `busybox:1.36`. The container must execute the command `echo "cleaning up"`. Configure the Job to require 6 successful completions in total and allow up to 4 Pods to run in parallel.

## Question 9

**Difficulty:** Medium  
**Target:** 6 minutes  
**Score:** 8

Create a PersistentVolume named `pv-analytics` with a capacity of `4Gi`, access mode `ReadWriteMany`, and a `hostPath` of `/data/analytics`. Next, create a PersistentVolumeClaim named `pvc-analytics` in namespace `analytics` requesting `4Gi` of storage with `ReadWriteMany` access. Finally, create a Pod named `data-processor` in the same namespace using image `nginx:1.25` that mounts the PVC at `/var/data`.

## Question 10

**Difficulty:** Hard  
**Target:** 5 minutes  
**Score:** 10

Create a Pod named `api-monitor` in namespace `monitoring` using image `busybox:1.36`. Set the command to `sh -c "touch /tmp/ready && sleep 3600"`. Configure a liveness probe using the command `cat /tmp/ready` with an initial delay of 5 seconds and a period of 10 seconds. Configure a readiness probe executing the exact same command with a period of 5 seconds.

## Question 11

**Difficulty:** Hard  
**Target:** 6 minutes  
**Score:** 10

Create a NetworkPolicy named `db-secure` in namespace `finance`. The policy must target Pods labeled `app=database`. Allow incoming TCP traffic on port `5432` only from Pods labeled `app=backend` within the same namespace. Explicitly deny all other ingress and egress traffic for the targeted database Pods.

## Question 12

**Difficulty:** Hard  
**Target:** 6 minutes  
**Score:** 10

Create a Pod named `app-sync` in namespace `sync` containing two containers: `main` using image `nginx:1.25` and `helper` using image `busybox:1.36` running `sleep 3600`. Create an `emptyDir` volume and mount it at the path `/var/sync-data` in both containers so they can share files.

## Question 13

**Difficulty:** Hard  
**Target:** 5 minutes  
**Score:** 10

Create a Deployment named `web-scale` in namespace `production` using image `nginx:1.25` with 4 replicas. Configure the deployment strategy to be `RollingUpdate`. Set `maxSurge` to `2` and `maxUnavailable` to `1`.

## Question 14

**Difficulty:** Hard  
**Target:** 5 minutes  
**Score:** 10

On the control-plane node, create a static Pod named `static-web` using image `nginx:1.25`. Expose container port `80` and ensure the Pod is placed in the correct directory so it is automatically started and managed by the kubelet.