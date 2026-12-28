# CKA Practice Exercises

Hands-on scenarios, troubleshooting labs, and cluster setup scripts for Certified Kubernetes Administrator (CKA) exam prep.

> **Why no solutions?** I've earned the CKA, and these questions are written to closely match what you'll face in the real exam. They are designed to build fluency and confidence in solving tasks within the **2-hour** exam window—solutions are intentionally omitted so you rely on `kubectl`, official docs, and real troubleshooting instead of looking up answers.
>
> **Study tip:** I solved the first 10 questions repeatedly in the last 10 days before my exam. I recommend practicing each set over 30 days to build speed and muscle memory (more questions will be added soon).

## Structure

```text
cka-practice-exercises/
├── cluster_setup/
│   ├── kind/        # Local multi-node cluster via kind
│   └── kubeadm/     # Ubuntu/Debian kubeadm cluster
├── exercises/       # Numbered CKA practice sets
├── LICENSE
└── README.md
```

## Cluster Setup

* **Local (`kind`)** — see [`cluster_setup/kind/README.md`](cluster_setup/kind/README.md) (auto-installs `kind` if missing, optional Calico CNI):
  ```bash
  ./cluster_setup/kind/create.bash --name cka --workers 2 --cni calico
  ```
* **Multi-node VM (`kubeadm`)** — see [`cluster_setup/kubeadm/README.md`](cluster_setup/kubeadm/README.md):
  ```bash
  sudo ./cluster_setup/kubeadm/prepare-node.bash
  sudo ./cluster_setup/kubeadm/join.bash
  ```

## Quick Start

1. Clone this repo and create a cluster using `cluster_setup/kind/` or `cluster_setup/kubeadm/`.
2. Open any exercise set in [`exercises/`](exercises/) and follow its setup script (if present).
3. Solve tasks using imperative `kubectl` commands where possible, verify with `kubectl get`/`describe`/`auth can-i`, and run cleanup before starting the next set.

## License

See [`LICENSE`](LICENSE).
