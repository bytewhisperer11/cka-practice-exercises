# CKA Practice Exercises

Hands-on practice exercises, troubleshooting scenarios, and cluster setup scripts to prepare for the Certified Kubernetes Administrator (CKA) exam.

## Repository Structure

```text
cka-practice-exercises/
├── cluster_setup/
│   ├── kind/                 # Local multi-node cluster via kind (create, cleanup)
│   └── kubeadm/              # Ubuntu/Debian kubeadm cluster (prepare-node, join, cleanup)
├── exercises/
│   └── practice_exercise_1.md ... practice_exercise_12.md
├── LICENSE
└── README.md
```

## Cluster Setup

Choose either option depending on the tasks you want to practice:

* **Local (`kind`)** — fast multi-node cluster in Docker with optional Calico CNI and auto-install for `kind` (`v0.33.0`). Best for workloads, networking, storage, and RBAC exercises. See [`cluster_setup/kind/README.md`](cluster_setup/kind/README.md).
  ```bash
  ./cluster_setup/kind/create.bash --name cka --workers 2 --cni calico
  ```
* **Multi-node VM (`kubeadm`)** — Ubuntu/Debian node prep (`prepare-node.bash`), role-based joining (`join.bash` for `worker`, `control-plane`, or `control-plane+worker`), and teardown (`cleanup.bash`). Recommended for host-level CKA tasks (`etcd` backup/restore, `kubelet`, static pods, upgrades). See [`cluster_setup/kubeadm/README.md`](cluster_setup/kubeadm/README.md).
  ```bash
  sudo ./cluster_setup/kubeadm/prepare-node.bash
  sudo ./cluster_setup/kubeadm/join.bash
  ```

## Prerequisites

* A running Kubernetes cluster (spin one up using `cluster_setup/kind/` or `cluster_setup/kubeadm/`).
* `kubectl` configured to talk to your cluster.
* A terminal text editor (`vim` or `nano`) for fast YAML editing.

## Practice Exercises

| # | File | Questions |
|---:|---|---:|
| 1 | [`exercises/practice_exercise_1.md`](exercises/practice_exercise_1.md) | 12 |
| 2 | [`exercises/practice_exercise_2.md`](exercises/practice_exercise_2.md) | 16 |
| 3 | [`exercises/practice_exercise_3.md`](exercises/practice_exercise_3.md) | 12 |
| 4 | [`exercises/practice_exercise_4.md`](exercises/practice_exercise_4.md) | 12 |
| 5 | [`exercises/practice_exercise_5.md`](exercises/practice_exercise_5.md) | 12 |
| 6 | [`exercises/practice_exercise_6.md`](exercises/practice_exercise_6.md) | 13 |
| 7 | [`exercises/practice_exercise_7.md`](exercises/practice_exercise_7.md) | 12 |
| 8 | [`exercises/practice_exercise_8.md`](exercises/practice_exercise_8.md) | 13 |
| 9 | [`exercises/practice_exercise_9.md`](exercises/practice_exercise_9.md) | 12 |
| 10 | [`exercises/practice_exercise_10.md`](exercises/practice_exercise_10.md) | 12 |
| 11 | [`exercises/practice_exercise_11.md`](exercises/practice_exercise_11.md) | 14 |
| 12 | [`exercises/practice_exercise_12.md`](exercises/practice_exercise_12.md) | 17 |

**Total:** 157 questions across 12 exercise sets.

## How to Use This Guide

1. Clone this repository to your workstation or lab host.
2. Spin up a practice cluster using `cluster_setup/kind/` or `cluster_setup/kubeadm/`.
3. Work through the sets starting from `exercises/practice_exercise_1.md`.
4. Read each prompt carefully for required namespaces, labels, node constraints, and file paths.
5. Prefer imperative `kubectl` commands to save time, and fall back to declarative YAML when needed.
6. Verify your work with `kubectl get`, `kubectl describe`, and `kubectl auth can-i` as appropriate.
7. Run the exercise's cleanup script (when included) before starting the next set.

## License

See [`LICENSE`](LICENSE) in the repository root.
