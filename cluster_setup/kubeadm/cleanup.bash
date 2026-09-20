#!/bin/bash

if [ "$(id -u)" -ne 0 ]; then
    echo "ERROR: Please run using sudo."
    exit 1
fi

set -euo pipefail

echo "=== Reset kubeadm ==="

kubeadm reset -f || true

echo "=== Stop Services ==="

systemctl stop kubelet || true
systemctl stop containerd || true

echo "=== Remove Kubernetes Packages ==="

apt-get remove -y \
  kubeadm \
  kubelet \
  kubectl --allow-change-held-packages || true

apt-get autoremove -y

echo "=== Remove Kubernetes Directories ==="

rm -rf /etc/kubernetes
rm -rf /var/lib/etcd
rm -rf /var/lib/kubelet
rm -rf /etc/cni
rm -rf /opt/cni
rm -rf ~/.kube

echo "=== Clean Network Rules ==="

iptables -F || true
iptables -t nat -F || true
iptables -t mangle -F || true
iptables -X || true

echo "=== Remove CNI Interfaces ==="

ip link delete cni0 2>/dev/null || true
ip link delete flannel.1 2>/dev/null || true
ip link delete tunl0 2>/dev/null || true
ip link delete vxlan.calico 2>/dev/null || true

echo "=== Restart Containerd ==="

systemctl start containerd || true

echo ""
echo "Cluster cleanup completed."
echo ""
echo "Recommended reboot:"
echo "reboot"
