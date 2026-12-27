#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
    echo "ERROR: Please run using sudo." >&2
    exit 1
fi

K8S_VERSION="${K8S_VERSION:-v1.34}"
CALICO_VERSION="${CALICO_VERSION:-v3.30.3}"
CALICO_CIDR="${CALICO_CIDR:-10.244.0.0/16}"

export DEBIAN_FRONTEND=noninteractive

TMPDIR_WORK="$(mktemp -d)"
trap 'rm -rf "${TMPDIR_WORK}"' EXIT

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
# Remove any stale Kubernetes repo from an earlier failed run so apt-get update succeeds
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

echo "=== Install Kubernetes ${K8S_VERSION} ==="
mkdir -p -m 0755 /etc/apt/keyrings
curl -fsSL "https://pkgs.k8s.io/core:/stable:/${K8S_VERSION}/deb/Release.key" \
    | gpg --dearmor --yes -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
chmod 644 /etc/apt/keyrings/kubernetes-apt-keyring.gpg

echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/${K8S_VERSION}/deb/ /" \
    >/etc/apt/sources.list.d/kubernetes.list

apt-get update
apt-get install -y kubelet kubeadm kubectl
apt-mark hold kubelet kubeadm kubectl
systemctl enable kubelet

echo "=== Initialize Control Plane ==="
if [[ -f /etc/kubernetes/admin.conf ]]; then
    echo "Cluster already initialized (/etc/kubernetes/admin.conf exists); skipping kubeadm init."
else
    kubeadm init --pod-network-cidr="${CALICO_CIDR}"
fi

# Configure kubeconfig for root (used by kubectl below)
mkdir -p /root/.kube
cp -f /etc/kubernetes/admin.conf /root/.kube/config
chmod 600 /root/.kube/config
export KUBECONFIG=/root/.kube/config

# Also configure kubeconfig for the invoking non-root user, if run via sudo
if [[ -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
    USER_HOME="$(getent passwd "${SUDO_USER}" | cut -d: -f6)"
    if [[ -n "${USER_HOME}" ]]; then
        mkdir -p "${USER_HOME}/.kube"
        cp -f /etc/kubernetes/admin.conf "${USER_HOME}/.kube/config"
        chown "${SUDO_USER}:$(id -gn "${SUDO_USER}")" "${USER_HOME}/.kube/config"
        chmod 600 "${USER_HOME}/.kube/config"
    fi
fi

echo "=== Install Calico ${CALICO_VERSION} ==="
CALICO_MANIFEST="${TMPDIR_WORK}/calico.yaml"
curl -fsSL -o "${CALICO_MANIFEST}" \
    "https://raw.githubusercontent.com/projectcalico/calico/${CALICO_VERSION}/manifests/calico.yaml"

sed -i -E \
    -e 's|^([[:space:]]*)# (- name: CALICO_IPV4POOL_CIDR)|\1\2|' \
    -e "s|^([[:space:]]*)# (  value: \")192\\.168\\.0\\.0/16(\")|\1\2${CALICO_CIDR}\3|" \
    -e "s|192\\.168\\.0\\.0/16|${CALICO_CIDR}|g" \
    "${CALICO_MANIFEST}"

if ! grep -q "${CALICO_CIDR}" "${CALICO_MANIFEST}"; then
    echo "ERROR: Failed to set CALICO_IPV4POOL_CIDR=${CALICO_CIDR} in calico.yaml" >&2
    exit 1
fi

kubectl apply -f "${CALICO_MANIFEST}"

echo
echo "=== Cluster Ready ==="
echo "Join command:"
kubeadm token create --print-join-command
