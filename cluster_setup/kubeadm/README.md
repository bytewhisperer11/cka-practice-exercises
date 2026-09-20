# Cluster setup using kubeadm

A lightweight set of scripts and documentation to provision and manage vanilla Kubernetes clusters smoothly.

## 📂 Repository Structure

The repository is organized as follows:

* **`ARCHITECTURE.md`**: Detailed overview of the cluster design, networking, and component layout.
* **`README.md`**: Project overview, setup guide, and usage instructions.
* **`cleanup.bash`**: Shell script to tear down cluster nodes and clean up configurations[cite: 1].
* **`controlplane.bash`**: Automation script for initializing and configuring the Kubernetes control plane[cite: 1].
* **`worker.bash`**: Automation script for joining worker nodes to the cluster[cite: 1].

---

## 🚀 Getting Started

### Prerequisites
* Linux-based environment (Ubuntu/Debian recommended)
* Root or `sudo` privileges
* Container runtime installed on all nodes

### 1. Setting up the Control Plane
Run the control plane script on your designated master node[cite: 1]:
```bash
sudo ./controlplane.bash
```

### 1. Joining Worker with Control Plane
Run the worker script on your designated worker node[cite: 1]:
```bash
sudo ./worker.bash
```
### 1. Cleaning  Cluster components
Run the clean up script on your designated node[cite: 1]:
```bash
sudo ./cleanup.bash
```
