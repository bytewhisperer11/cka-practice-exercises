# Practice Exercise 1

**Timebox:** 60 minutes\
**Questions:** 12\
**Total:** 100 points\

Assume the correct kubeconfig/context has already been configured unless
a question explicitly says otherwise.

------------------------------------------------------------------------

## Q1 --- Pod + Resources

**Difficulty:** Easy\
**Target:** 4 min
**Score:** 5 points

Create namespace `cka-practice`.

Create a Pod named `resource-pod`.

Requirements:

-   Namespace: `cka-practice`
-   Image: `nginx:1.27`
-   Container name: `web`
-   CPU request: `100m`
-   CPU limit: `500m`
-   Memory request: `128Mi`
-   Memory limit: `256Mi`

Validate that the Pod is running.

------------------------------------------------------------------------

## Q2 --- ConfigMap + Environment Variables

**Difficulty:** Easy\
**Target:** 4 min
**Score:** 7 points

Create a ConfigMap named `app-config` in namespace `cka-practice`.

It must contain:

``` text
APP_ENV=production
LOG_LEVEL=info
```

Create a Pod named `config-pod` using image `busybox:1.36`.

Run:

``` text
sleep 3600
```

Expose **all keys from the ConfigMap as environment variables** inside
the container.

Verify with `kubectl exec` that both variables are present.

------------------------------------------------------------------------

## Q3 --- Secret as Volume

**Difficulty:** Medium\
**Target:** 5 min
**Score:** 7 points

Create a generic Secret named `db-secret` containing:

``` text
username=admin
password=cka123
```

Create Pod `secret-pod` using image `nginx:1.27`.

Mount the Secret at:

``` text
/etc/db-secret
```

The resulting files should include:

``` text
/etc/db-secret/username
/etc/db-secret/password
```

Do **not** manually base64-encode values unless necessary.

------------------------------------------------------------------------

## Q4 --- Deployment

**Difficulty:** Easy\
**Target:** 4 min
**Score:** 7 points

Create Deployment `frontend`.

Requirements:

``` text
namespace: cka-practice
replicas: 3
image: nginx:1.27
containerPort: 80
```

Use this label:

``` yaml
app: frontend
```

Ensure the Deployment selector correctly matches its Pod template
labels.

------------------------------------------------------------------------

## Q5 --- Service

**Difficulty:** Easy\
**Target:** 4 min
**Score:** 7 points

Expose the previous `frontend` Deployment using a Service named
`frontend-service`.

Requirements:

``` text
type: NodePort
port: 80
targetPort: 80
nodePort: 30080
```

Do not modify the Deployment.

Verify that the Service has endpoints.

------------------------------------------------------------------------

## Q6 --- Rolling Update

**Difficulty:** Medium\
**Target:** 4 min
**Score:** 7 points

Modify the existing `frontend` Deployment.

Requirements:

``` yaml
strategy:
  type: RollingUpdate
  rollingUpdate:
    maxUnavailable: 1
    maxSurge: 1
```

Change its image from `nginx:1.27` to `nginx:1.28`.

Verify that the rollout completes successfully.

You should know the commands to:

-   check rollout status
-   view rollout history
-   undo the rollout

Do **not** actually undo it.

------------------------------------------------------------------------

## Q7 --- PVC + Pod

**Difficulty:** Medium\
**Target:** 6 min
**Score:** 10 points

A StorageClass named `local-storage` already exists.

Create PVC `app-pvc`.

Requirements:

``` text
StorageClass: local-storage
AccessMode: ReadWriteOnce
Storage: 2Gi
```

Create Pod `storage-pod` using image `nginx:1.27`.

Mount the PVC at:

``` text
/usr/share/nginx/html
```

------------------------------------------------------------------------

## Q8 --- ServiceAccount + RBAC

**Difficulty:** Medium\
**Target:** 7 min
**Score:** 12 points

Inside namespace `cka-practice`, create ServiceAccount `pod-reader`.

Create Role `pod-reader-role`.

It must allow only:

``` text
get
list
watch
```

against:

``` text
pods
```

Create RoleBinding `pod-reader-binding` binding the Role to the
`pod-reader` ServiceAccount.

Verify authorization using `kubectl auth can-i`.

Test at least:

``` text
list pods → yes
delete pods → no
```

------------------------------------------------------------------------

## Q9 --- Node Scheduling

**Difficulty:** Medium\
**Target:** 5 min
**Score:** 9 points

Assume one node has:

``` text
disk=ssd
```

Create Pod `ssd-pod` using `nginx:1.27`.

The Pod must run **only on nodes with `disk=ssd`**.

Use:

``` text
requiredDuringSchedulingIgnoredDuringExecution
```

Do **not** use `nodeSelector`.

------------------------------------------------------------------------

## Q10 --- Taint + Toleration

**Difficulty:** Medium\
**Target:** 5 min
**Score:** 7 points

Assume a node is tainted:

``` text
workload=special:NoSchedule
```

Create Pod `special-pod` using image `nginx:1.27`.

Configure the appropriate toleration.

> The toleration does **not** need to guarantee that the Pod schedules
> onto that node. It only needs to permit scheduling onto a node
> carrying this taint.

------------------------------------------------------------------------

## Q11 --- NetworkPolicy

**Difficulty:** Hard\
**Target:** 7 min
**Score:** 14 points

Namespace `cka-practice` contains:

``` text
frontend Pods → app=frontend
backend Pods  → app=backend
```

Create NetworkPolicy `backend-policy`.

Apply it to:

``` text
app=backend
```

Requirements:

Only Pods with `app=frontend` may initiate ingress traffic to backend
Pods on `TCP/8080`.

Do not allow other ingress traffic through this policy.

------------------------------------------------------------------------

## Q12 --- CronJob

**Difficulty:** Medium\
**Target:** 5 min
**Score:** 8 points

Create CronJob `backup-job`.

Requirements:

``` text
namespace: cka-practice
image: busybox:1.36
schedule: every 5 minutes
command: echo backup-complete
restartPolicy: OnFailure
successfulJobsHistoryLimit: 2
failedJobsHistoryLimit: 1
```

Validate the manifest without waiting for the schedule to execute.
