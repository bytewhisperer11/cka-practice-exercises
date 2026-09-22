# Practice Exercise 19

**Timebox:** 60 minutes

**Questions:** 14

## Environment Setup

Run the following script before starting the exercise to provision the required base resources.

```bash
#!/bin/bash
# Create namespaces
kubectl create namespace payroll
kubectl create namespace devops
kubectl create namespace vault
kubectl create namespace web-apps

# Create existing workloads for modification/exposure
kubectl create deployment api-gateway --image=nginx:1.24 -n web-apps
kubectl run legacy-api --image=nginx:1.25 -n devops --labels="app=legacy-api"
kubectl run crashing-db --image=redis:invalid-tag -n payroll

# Create existing services
kubectl create service clusterip api-gateway-svc --tcp=80:80 -n web-apps

# Label and taint a node for scheduling tasks
NODE_NAME=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}')
kubectl label nodes $NODE_NAME env=staging --overwrite
kubectl taint nodes $NODE_NAME special=gpu:NoSchedule --overwrite

```

## Question 1

**Difficulty:** Easy

**Target:** 3 minutes

**Score:** 4

Create a Pod named `payroll-worker` in namespace `payroll` using image `busybox:1.36`. Configure the container to execute `sleep 4800`. Add the label `tier=worker` and the annotation `build=stable`.

## Question 2

**Difficulty:** Easy

**Target:** 4 minutes

**Score:** 5

Create a Deployment named `auth-service` in namespace `vault` with 3 replicas using image `nginx:1.25`. Expose container port `443`.

## Question 3

**Difficulty:** Easy

**Target:** 4 minutes

**Score:** 5

Create a Service named `legacy-api-svc` in namespace `devops` to expose the existing `legacy-api` Pod. Use the `NodePort` service type and route incoming traffic on port `8080` to the target container port `80`.

## Question 4

**Difficulty:** Easy

**Target:** 4 minutes

**Score:** 5

Create a ConfigMap named `app-config` in namespace `web-apps` containing the literal key `MAX_CONNECTIONS` with the value `500`. Create a Pod named `web-client` using image `alpine:3.18` that maps this ConfigMap key as an environment variable named `MAX_CONN`. Set the container command to `sleep 3600`.

## Question 5

**Difficulty:** Medium

**Target:** 5 minutes

**Score:** 7

Create a Pod named `gpu-processor` in namespace `devops` using image `busybox:1.36` and the command `sleep 3600`. Ensure this Pod is scheduled onto the node tainted with `special=gpu:NoSchedule` by providing the appropriate toleration. Additionally, use node affinity to require the node label `env=staging`.

## Question 6

**Difficulty:** Medium

**Target:** 5 minutes

**Score:** 8

In namespace `web-apps`, create a ServiceAccount named `ci-bot`. Create a Role named `deployment-manager` that permits the `create`, `update`, and `patch` verbs on `deployments` and `services`. Bind this Role to the `ci-bot` ServiceAccount using a RoleBinding named `ci-binding`.

## Question 7

**Difficulty:** Medium

**Target:** 5 minutes

**Score:** 8

The existing Pod `crashing-db` in namespace `payroll` is failing to start. Identify the misconfiguration, delete the crashing Pod, and recreate it named `stable-db` using the valid image `redis:7.0`. Configure a readiness probe that executes the command `redis-cli ping` with an initial delay of 5 seconds and a period of 10 seconds.

## Question 8

**Difficulty:** Medium

**Target:** 5 minutes

**Score:** 8

Create a Job named `daily-report` in namespace `payroll` using image `busybox:1.36`. The container must execute the command `echo "report generated"`. Configure the Job to require 5 successful completions in total and allow up to 3 Pods to run in parallel.

## Question 9

**Difficulty:** Medium

**Target:** 6 minutes

**Score:** 8

Create a PersistentVolume named `archive-pv` with a capacity of `5Gi`, access mode `ReadWriteOnce`, and a `hostPath` of `/opt/archive`. Next, create a PersistentVolumeClaim named `archive-pvc` in namespace `vault` requesting `3Gi` of storage with `ReadWriteOnce` access. Finally, create a Pod named `archive-processor` in the same namespace using image `nginx:1.25` that mounts the PVC at `/var/archive`.

## Question 10

**Difficulty:** Hard

**Target:** 5 minutes

**Score:** 10

Create a NetworkPolicy named `vault-lockdown` in namespace `vault`. The policy must target Pods labeled `app=auth-service`. Allow incoming TCP traffic on port `443` only from Pods labeled `access=granted` within the same namespace. Explicitly deny all other ingress and egress traffic for the targeted Pods.

## Question 11

**Difficulty:** Hard

**Target:** 6 minutes

**Score:** 10

In namespace `web-apps`, create an Ingress named `gateway-ingress`. Route incoming requests for the host `api.example.com` with the path `/v1` to the existing Service `api-gateway-svc` on port `80`.

## Question 12

**Difficulty:** Hard

**Target:** 6 minutes

**Score:** 10

Create a Pod named `log-analyzer` in namespace `devops` containing two containers: `app` using image `nginx:1.25` and `analyzer` using image `busybox:1.36` running `sh -c "tail -f /var/log/nginx/access.log"`. Create an `emptyDir` volume and mount it at the path `/var/log/nginx` in both containers so they can share files.

## Question 13

**Difficulty:** Hard

**Target:** 5 minutes

**Score:** 10

Scale the existing Deployment `api-gateway` in namespace `web-apps` to 4 replicas. Configure the deployment strategy to be `RollingUpdate`. Set `maxSurge` to `2` and `maxUnavailable` to `0`. Update the container image to `nginx:1.25`.

## Question 14

**Difficulty:** Hard

**Target:** 5 minutes

**Score:** 10

Create a Pod named `secure-processor` in namespace `payroll` using image `alpine:3.18` and the command `sleep 3600`. Configure the Pod's security context so that the container runs as user ID `1005`, group ID `2005`, explicitly disables privilege escalation (`allowPrivilegeEscalation: false`), and mounts the root filesystem as read-only.