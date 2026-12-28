#!/usr/bin/env bash
set -euo pipefail

# Tears down kubeadm state, Kubernetes packages, and CNI artifacts on a node.

[[ "${EUID}" -eq 0 ]] || { echo "ERROR: Run with sudo." >&2; exit 1; }

echo "=== Reset kubeadm & stop services ==="
kubeadm reset -f || true
systemctl stop kubelet containerd || true

echo "=== Remove Kubernetes packages ==="
apt-get remove -y --allow-change-held-packages kubeadm kubelet kubectl || true
apt-get autoremove -y

echo "=== Remove Kubernetes state & configs ==="
rm -rf /etc/kubernetes /var/lib/etcd /var/lib/kubelet /etc/cni /opt/cni /root/.kube
rm -f /etc/modules-load.d/k8s.conf /etc/sysctl.d/k8s.conf \
    /etc/apt/sources.list.d/kubernetes.list /etc/apt/keyrings/kubernetes-apt-keyring.gpg

if [[ -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
    USER_HOME="$(getent passwd "${SUDO_USER}" | cut -d: -f6)"
    [[ -n "${USER_HOME}" ]] && rm -rf "${USER_HOME}/.kube"
fi

echo "=== Flush iptables & remove CNI interfaces ==="
# Note: clears all iptables rules on this host.
iptables -F || true
iptables -t nat -F || true
iptables -t mangle -F || true
iptables -X || true
for iface in cni0 flannel.1 tunl0 vxlan.calico; do
    ip link delete "${iface}" 2>/dev/null || true
done

echo "=== Restart containerd ==="
systemctl start containerd || true

echo "Cleanup complete. Reboot recommended (note: /etc/fstab.bak was left intact if created)."
