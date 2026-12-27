#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
    echo "ERROR: Please run using sudo." >&2
    exit 1
fi

# Match this to your control-plane version (e.g., v1.34 or v1.36)
K8S_VERSION="${K8S_VERSION:-v1.34}"

# Override via environment variables, or generate fresh values on the control plane with:
#   kubeadm token create --print-join-command
CONTROL_PLANE_ENDPOINT="${CONTROL_PLANE_ENDPOINT:-192.168.1.7:6443}"
JOIN_TOKEN="${JOIN_TOKEN:-}"
DISCOVERY_HASH="${DISCOVERY_HASH:-}"

if [[ -z "${JOIN_TOKEN}" || -z "${DISCOVERY_HASH}" ]]; then
    echo "ERROR: Set JOIN_TOKEN and DISCOVERY_HASH before running." >&2
    echo "Example:" >&2
    echo "  sudo K8S_VERSION=v1.34 \\" >&2
    echo "       CONTROL_PLANE_ENDPOINT=192.168.1.7:6443 \\" >&2
    echo "       JOIN_TOKEN='<token>' \\" >&2
    echo "       DISCOVERY_HASH='sha256:<hash>' \\" >&2
    echo "       $0" >&2
    exit 1
fi

export DEBIAN_FRONTEND=noninteractive

echo "=== Disable Swap ==="
swapoff -a
if [[ -f /etc/fstab ]]; then
    sed -i.bak '/[[:space:]]swap[[:space:]]/ { /^[[:space:]]*#/! s/^/#/; }' /etc/fstab
fi

echo "=== Kernel Modules ==="
cat >/etc/modules-load.d/k8s.conf <<EOF
overlay
br_netfilter
EOF
modprobe overlay
modprobe br_netfilter

echo "=== Sysctl Settings ==="
cat >/etc/sysctl.d/k8s.conf <<EOF
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF
sysctl --system

echo "=== Install Prerequisites & Containerd ==="
rm -f /etc/apt/sources.list.d/kubernetes.list
apt-get update
apt-get install -y containerd curl gpg apt-transport-https ca-certificates

mkdir -p /etc/containerd
containerd config default >/etc/containerd/config.toml
sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml

if ! grep -qE '^[[:space:]]*SystemdCgroup = true' /etc/containerd/config.toml; then
    echo "ERROR: Failed to enable SystemdCgroup in /etc/containerd/config.toml" >&2
    exit 1
fi

systemctl daemon-reload
systemctl enable containerd
systemctl restart containerd

echo "=== Install Kubernetes ${K8S_VERSION} (Worker) ==="
mkdir -p -m 0755 /etc/apt/keyrings
curl -fsSL "https://pkgs.k8s.io/core:/stable:/${K8S_VERSION}/deb/Release.key" \
    | gpg --dearmor --yes -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
chmod 644 /etc/apt/keyrings/kubernetes-apt-keyring.gpg

echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/${K8S_VERSION}/deb/ /" \
    >/etc/apt/sources.list.d/kubernetes.list

apt-get update
apt-get install -y kubelet kubeadm
apt-mark hold kubelet kubeadm
systemctl enable kubelet

echo "=== Check Control Plane Reachability ==="
API_HOST="${CONTROL_PLANE_ENDPOINT%:*}"
API_PORT="${CONTROL_PLANE_ENDPOINT##*:}"
if ! timeout 5 bash -c "cat </dev/null >/dev/tcp/${API_HOST}/${API_PORT}" 2>/dev/null; then
    echo "ERROR: Cannot reach control plane API server at ${CONTROL_PLANE_ENDPOINT}" >&2
    exit 1
fi

echo "=== Join Cluster ==="
if [[ -f /etc/kubernetes/kubelet.conf ]]; then
    echo "Node already joined (/etc/kubernetes/kubelet.conf exists); skipping kubeadm join."
else
    kubeadm join "${CONTROL_PLANE_ENDPOINT}" \
        --token "${JOIN_TOKEN}" \
        --discovery-token-ca-cert-hash "${DISCOVERY_HASH}"
fi

echo
echo "=== Worker Joined ==="
echo "Verify from the control plane with: kubectl get nodes"
