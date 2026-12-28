# Cluster setup using kind

Lightweight scripts to spin up and tear down local multi-node Kubernetes clusters with `kind` for CKA practice.

## Directory Structure

* **`create.bash`**: Create a local `kind` cluster (interactive or flag-driven), optionally with Calico CNI, and verify node readiness.
* **`cleanup.bash`**: Delete one or all `kind` clusters.

---

## Prerequisites
* Docker (running)
* `kubectl`
* `curl`
* [`kind`](https://kind.sigs.k8s.io/) (auto-installed by `create.bash` if missing; override version with `--kind-version` / `KIND_VERSION`, default `v0.33.0`)

## Usage

### 1. Create a Cluster (`create.bash`)
Run interactively:
```bash
./create.bash
```

Or non-interactively with flags:
```bash
# Default: 1 control-plane, 2 workers, kindnet CNI
./create.bash --name cka --workers 2

# With Calico CNI (recommended for NetworkPolicy exercises)
./create.bash --name cka --workers 2 --cni calico

# Multi-control-plane cluster with a pinned Kubernetes version
./create.bash --name cka --control-planes 2 --workers 2 --k8s-version v1.34.0

# Preview the generated kind config without creating anything
./create.bash --dry-run --workers 2 --cni calico
```

### 2. Clean Up (`cleanup.bash`)
```bash
# Delete default 'cka' cluster
./cleanup.bash

# Delete a named cluster
./cleanup.bash --name cka

# Delete all kind clusters
./cleanup.bash --all
```

> **Note:** `kind` runs nodes as Docker containers, so host-level `kubeadm` tasks (e.g., `etcd` backup via host paths, `kubelet` systemd unit debugging) are better practiced on a `kubeadm` cluster under `cluster_setup/kubeadm/`.
