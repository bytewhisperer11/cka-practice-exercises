# Practice Exercise 11

**Timebox:** 60 minutes
**Questions:** 12

## Question 1

**Difficulty:** Easy  
**Target:** 4 minutes  
**Score:** 5

Create a Pod named `nginx-resolver` in namespace `networking` using image `nginx:1.25`. Expose container port `80` and add the label `dns-test=true`.

## Question 2

**Difficulty:** Easy  
**Target:** 4 minutes  
**Score:** 5

Create a namespace named `app-stack`. In this namespace, create a Deployment named `app-server` with 3 replicas using image `httpd:2.4`.

## Question 3

**Difficulty:** Easy  
**Target:** 4 minutes  
**Score:** 5

Expose the `app-server` Deployment from the previous question as a Service named `app-service`. The Service must be created in the `app-stack` namespace, use the NodePort type, and map port `8080` to the container port `80`.

## Question 4

**Difficulty:** Medium  
**Target:** 5 minutes  
**Score:** 8

Create a ConfigMap named `app-config` in namespace `default` containing the key-value pairs `COLOR=blue` and `SIZE=large`. Create a Pod named `config-tester` using image `busybox:1.36` that loads these values as environment variables and runs the command `sleep 3600`.

## Question 5

**Difficulty:** Medium  
**Target:** 5 minutes  
**Score:** 8

In namespace `security-ops`, create a ServiceAccount named `auditor`. Create a Role named `audit-role` granting `get` and `list` permissions on `pods` and `services`. Bind the Role to the `auditor` ServiceAccount using a RoleBinding named `auditor-binding`.

## Question 6

**Difficulty:** Medium  
**Target:** 5 minutes  
**Score:** 8

Create a Pod named `cache-worker` in namespace `default` using image `redis:7.0`. Mount an `emptyDir` volume at the path `/data/cache` within the container.

## Question 7

**Difficulty:** Medium  
**Target:** 5 minutes  
**Score:** 8

Create a Deployment named `batch-processor` in namespace `jobs` with 2 replicas using image `busybox:1.36`. Configure the containers to run the command `sleep 3600`. Ensure the Pods are scheduled exclusively on nodes possessing the label `workload=batch`.

## Question 8

**Difficulty:** Medium  
**Target:** 5 minutes  
**Score:** 8

Create a Job named `db-migrate` in namespace `db-ops` using image `alpine:3.18`. The container must run the command `echo migrated`. Configure the Job so it retries a maximum of 2 times in the event of failure.

## Question 9

**Difficulty:** Hard  
**Target:** 6 minutes  
**Score:** 10

Create a NetworkPolicy named `allow-metrics` in namespace `monitoring`. The policy must apply to Pods labeled `app=prometheus`. Allow ingress traffic on TCP port `9090` only from Pods labeled `role=scraper` in the same namespace. Deny all other ingress traffic to the selected Pods.

## Question 10

**Difficulty:** Hard  
**Target:** 6 minutes  
**Score:** 10

Create a PersistentVolume named `app-data-pv` with a capacity of `2Gi`, an access mode of `ReadWriteOnce`, and a host path of `/mnt/app-data`. Create a PersistentVolumeClaim named `app-data-pvc` in namespace `storage` requesting `1Gi` of storage with `ReadWriteOnce` access. Create a Pod named `storage-pod` in the `storage` namespace using image `nginx:1.25` that mounts the PVC at `/var/www/html`.

## Question 11

**Difficulty:** Hard  
**Target:** 6 minutes  
**Score:** 10

Create a Pod named `health-monitor` in namespace `probe-test` using image `busybox:1.36`. Set the command to `sh -c "touch /tmp/ready && sleep 3600"`. Configure a readiness probe that checks for the existence of `/tmp/ready` using the `cat` command, configuring the probe with an initial delay of 5 seconds.

## Question 12

**Difficulty:** Hard  
**Target:** 5 minutes  
**Score:** 10

On the control-plane node, create a static Pod named `cluster-auditor` using image `busybox:1.36`. Configure it to execute `sleep 86400` and mount the node's `/etc/kubernetes` directory as a read-only volume at the path `/audit-config`.