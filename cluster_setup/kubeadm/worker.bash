#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
    echo "ERROR: Please run using sudo." >&2
    exit 1
fi

# Match this to your control-plane version (e.g., v1.34 or v1.36)
K8S_VERSION="${K8S_VERSION:-v1.34}"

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

echo
echo "=== Worker Node Ready to Join ==="
echo "Run the 'sudo kubeadm join ...' command printed by your control plane."
