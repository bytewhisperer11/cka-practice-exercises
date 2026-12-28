# Cluster setup using kubeadm

A lightweight set of scripts and documentation to provision, join, and tear down vanilla Kubernetes clusters with `kubeadm`.

## Repository Structure

The directory is organized as follows:

* **`ARCHITECTURE.md`**: Overview of cluster design, networking, and component layout.
* **`README.md`**: Project overview, setup guide, and usage instructions.
* **`prepare-node.bash`**: Prepare an Ubuntu/Debian node interactively as `worker`, `control-plane`, or `control-plane+worker` (optionally initialize a new cluster with `kubeadm init` + Calico).
* **`join.bash`**: Join a node to an existing cluster as a `worker`, `control-plane`, or `control-plane+worker` (untainted control plane).
* **`cleanup.bash`**: Tear down cluster nodes and clean up configurations.

---

## Getting Started

### Prerequisites
* Linux-based environment (Ubuntu/Debian recommended)
* Root or `sudo` privileges

### 1. Prepare a Node (`prepare-node.bash`)
Run `prepare-node.bash` and pick the node role interactively (`worker`, `control-plane`, or `control-plane+worker`):
```bash
sudo ./prepare-node.bash
```

By default, `prepare-node.bash` performs node preparation only (`containerd`, kernel/sysctl settings, `kubelet`, `kubeadm`, and `kubectl` for control-plane roles). For control-plane roles, it prompts whether to initialize a new cluster (`kubeadm init` + Calico).

You can also run it non-interactively with flags:
```bash
# Prepare a worker node only
sudo ./prepare-node.bash --role worker

# Prepare and initialize the first control-plane node
sudo ./prepare-node.bash --role control-plane --init

# Prepare a single-node / combined control-plane+worker cluster
sudo ./prepare-node.bash --role control-plane+worker --init
```

### 2. Join a Node by Role (`join.bash`)
Use `join.bash` to join a prepared node (or auto-prepare if missing) as a `worker`, an additional `control-plane`, or a combined `control-plane+worker` (removes the `NoSchedule` taint and adds the `worker` role label):

```bash
# On an existing control-plane node, generate credentials:
sudo kubeadm token create --print-join-command
# For control-plane / control-plane+worker roles, also upload certs:
CERT_KEY=$(sudo kubeadm init phase upload-certs --upload-certs | tail -n1)
```

```bash
# Interactive mode
sudo ./join.bash

# Join as worker
sudo ./join.bash --role worker \
  --endpoint <CONTROL_PLANE_IP>:6443 \
  --token <TOKEN> \
  --ca-cert-hash sha256:<HASH>

# Join as additional control-plane
sudo ./join.bash --role control-plane \
  --endpoint <CONTROL_PLANE_IP>:6443 \
  --token <TOKEN> \
  --ca-cert-hash sha256:<HASH> \
  --certificate-key "${CERT_KEY}"

# Join as control-plane + worker (removes NoSchedule taint & labels node as worker)
sudo ./join.bash --role control-plane+worker \
  --endpoint <CONTROL_PLANE_IP>:6443 \
  --token <TOKEN> \
  --ca-cert-hash sha256:<HASH> \
  --certificate-key "${CERT_KEY}"
```

Use `--dry-run` to preview commands without making changes, or `--skip-prep` if the node was already prepared with `prepare-node.bash`.

### 3. Clean Up Cluster Components (`cleanup.bash`)
Run the cleanup script on a node to reset `kubeadm` and remove Kubernetes packages/state:
```bash
sudo ./cleanup.bash
```
