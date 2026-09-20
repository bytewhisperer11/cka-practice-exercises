# Practice Exercise 7

**Timebox:** 60 minutes  
**Questions:** 12

---

## Q1 — ConfigMap Volume
**Difficulty:** Easy  
**Target:** 4 min  
**Score:** 5 points

In namespace `cka-practice`, create ConfigMap `web-settings` with `index.html` containing `CKA practice`.

Create Pod `web-config` using `nginx:1.27` and make that file available at `/usr/share/nginx/html/index.html`.

---

## Q2 — Lifecycle
**Difficulty:** Easy  
**Target:** 4 min  
**Score:** 5 points

In namespace `cka-practice`, create Pod `lifecycle-demo` using `busybox:1.36`, running `sleep 3600`.

When the container starts, write `started` to `/tmp/status`. When it terminates, write `stopped` to `/tmp/termination-status`.

---

## Q3 — Cluster-Wide Read Access
**Difficulty:** Easy  
**Target:** 4 min  
**Score:** 6 points

Create ServiceAccount `audit-reader` in namespace `cka-practice`.

Grant it read-only access to Pods in all namespaces. Verify it can list Pods cluster-wide but cannot delete them.

---

## Q4 — Pod Affinity
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 8 points

In namespace `cka-practice`, create Pod `cache-client` using `nginx:1.27`.

Schedule it on a node hosting a Pod in the same namespace labelled `app=cache`.

---

## Q5 — Pod Anti-Affinity
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 8 points

In namespace `cka-practice`, create Deployment `web-ha` with 3 replicas using `nginx:1.27` and label `app=web-ha`.

Ensure its Pods are placed on different nodes whenever possible.

---

## Q6 — Ingress TLS
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 8 points

In namespace `cka-practice`, Service `secure-web` listens on port `80`. Secret `web-tls` contains the TLS certificate and key for `secure.cka.example`.

Create Ingress `secure-web-ingress` for host `secure.cka.example`, routing `/` to `secure-web:80` and using the supplied certificate.

---

## Q7 — Projected Volume
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 8 points

In namespace `cka-practice`, ConfigMap `app-config` and Secret `app-secret` already exist.

Create Pod `projected-app` using `nginx:1.27`. Make both resources available together under `/etc/app-config`.

---

## Q8 — HTTPRoute Redirect
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 8 points

Gateway `cka-gateway` exists in namespace `cka-practice`. Create HTTPRoute `legacy-route` for host `legacy.cka.example`.

Requests to `/old` must be redirected to `/new` on the same host. Use HTTP status code `302`.

---

## Q9 — ClusterRoleBinding
**Difficulty:** Medium  
**Target:** 5 min  
**Score:** 8 points

Bind the existing ClusterRole `node-reader` to ServiceAccount `node-auditor` in namespace `cka-practice`.

The binding must grant the role's permissions cluster-wide.

---

## Q10 — Custom Resource
**Difficulty:** Hard  
**Target:** 6 min  
**Score:** 11 points

A namespaced CRD `gadgets.example.com` is already installed. Its kind is `Gadget`, API version `example.com/v1`, and its schema requires integer field `spec.replicas`.

In namespace `cka-practice`, create Gadget `demo-gadget` with `spec.replicas` set to `2`.

---

## Q11 — Control-Plane Static Pod
**Difficulty:** Hard  
**Target:** 6 min  
**Score:** 12 points

On the control-plane node, create a static Pod named `metrics-sidecar` using image `busybox:1.36`.

The container must run `sleep 3600` and have environment variable `MODE=monitor`.

The kubelet watches `/etc/kubernetes/manifests`. Ensure the Pod is visible through the Kubernetes API.

---

## Q12 — Storage and Scheduling
**Difficulty:** Hard  
**Target:** 6 min  
**Score:** 13 points

In namespace `cka-practice`, create Deployment `zone-app` with 3 replicas using `nginx:1.27`.

Spread the Pods across available zones, with no zone hosting more than one additional Pod compared with another eligible zone. If that distribution cannot be satisfied, leave the affected Pods unscheduled rather than violating the constraint.
