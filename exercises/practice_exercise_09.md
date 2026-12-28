# Practice Exercise 9

**Time Limit:** 60 minutes  
**Total Questions:** 12

---

## Question 1 — Ingress TLS

**Difficulty:** Medium | **Target:** 5 min | **Score:** 8

In namespace `web`, an Ingress named `portal` routes host `portal.example.test` to Service `portal-svc` on port `8080` at path `/`.

Configure HTTPS for this host using the existing TLS Secret `portal-cert`. Keep the HTTP routing behavior unchanged.

---

## Question 2 — Projected Volume

**Difficulty:** Hard | **Target:** 6 min | **Score:** 11

In namespace `ops`, create a Pod named `identity-view` using image `busybox:1.36` that runs `sleep 3600`.

Mount a single projected volume at `/var/run/identity` containing:
- the Pod's ServiceAccount token, with audience `https://kubernetes.default.svc` and expiration of 3600 seconds;
- the `kube-root-ca.crt` ConfigMap key `ca.crt`;
- the namespace value from the Downward API, stored in a file named `namespace`.

---

## Question 3 — ExternalName Service

**Difficulty:** Easy | **Target:** 4 min | **Score:** 5

In namespace `apps`, create a Service named `legacy-api` that resolves to the external DNS name `api.legacy.example.net`.

The Service must not select Pods.

---

## Question 4 — Pod Anti-Affinity

**Difficulty:** Medium | **Target:** 5 min | **Score:** 8

In namespace `payments`, update Deployment `ledger` so that its Pods prefer not to be scheduled on the same node as another Pod labeled `app=ledger`.

Use a preferred rule with weight `100`, scoped to the `payments` namespace. Preserve the Deployment's existing configuration.

---

## Question 5 — ClusterRoleBinding

**Difficulty:** Medium | **Target:** 5 min | **Score:** 8

A ClusterRole named `pod-observer` already exists. Bind it to the ServiceAccount `audit-reader` in namespace `audit`.

Do not modify the existing ClusterRole or ServiceAccount.

---

## Question 6 — Lifecycle Hooks

**Difficulty:** Easy | **Target:** 4 min | **Score:** 6

Create a Pod named `hook-demo` in namespace `default` using image `busybox:1.36`, running `sleep 3600`.

Configure its container to create `/tmp/started` when the container starts and execute `sleep 5` immediately before the container stops.

---

## Question 7 — Pod Affinity

**Difficulty:** Hard | **Target:** 6 min | **Score:** 11

In namespace `catalog`, update Deployment `catalog-worker` so its Pods are required to run on nodes that already host at least one Pod labeled `tier=frontend` in the same namespace.

Preserve the Deployment's existing configuration and replica count.

---

## Question 8 — ConfigMap Mounted as Volume

**Difficulty:** Easy | **Target:** 4 min | **Score:** 5

A ConfigMap named `site-settings` exists in namespace `web` and contains keys `theme` and `banner`.

Create a Pod named `site-preview` using image `busybox:1.36` that runs `sleep 3600`. Mount the ConfigMap at `/etc/site-settings` as files, without defining environment variables from it.

---

## Question 9 — HTTPRoute Redirect Filter

**Difficulty:** Medium | **Target:** 5 min | **Score:** 8

An HTTPRoute named `shop-route` exists in namespace `store` and has a rule matching path prefix `/old`.

Update the route so requests matching `/old` are redirected to `/new` with HTTP status code `302`. Preserve all unrelated route configuration.

---

## Question 10 — Static Pod

**Difficulty:** Hard | **Target:** 6 min | **Score:** 13

On the control-plane node, create a static Pod named `node-check` using image `busybox:1.36` that runs `sleep 3600`.

The Pod must have label `app=node-check` and request `50m` CPU and `32Mi` memory.

---

## Question 11 — ClusterRole

**Difficulty:** Medium | **Target:** 5 min | **Score:** 8

Create a ClusterRole named `configmap-auditor` that grants read-only access to ConfigMaps across all namespaces. It must allow listing and retrieving ConfigMaps, but not creating, updating, patching, or deleting them.

---

## Question 12 — Pod Disruption Budget

**Difficulty:** Medium | **Target:** 5 min | **Score:** 9

In namespace `checkout`, create a PodDisruptionBudget named `checkout-pdb` for Pods labeled `app=checkout`.

Ensure that at least 2 matching Pods remain available during voluntary disruptions.
