#!/bin/bash

if [ "$(id -u)" -ne 0 ]; then
    echo "ERROR: Please run using sudo."
    exit 1
fi

set -euo pipefail

K8S_VERSION="v1.34"
CALICO_VERSION="v3.30.3"
CALICO_CIDR="10.244.0.0/16"

echo "=== Disable Swap ==="
swapoff -a
sed -i.bak '/ swap / s/^/#/' /etc/fstab

echo "=== Kernel Modules ==="
cat >/etc/modules-load.d/k8s.conf <<EOF
overlay
br_netfilter
EOF

modprobe overlay
modprobe br_netfilter

echo "=== Sysctl Settings ==="
cat >/etc/sysctl.d/k8s.conf <<EOF
net.bridge.bridge-nf-call-iptables=1
net.bridge.bridge-nf-call-ip6tables=1
net.ipv4.ip_forward=1
EOF

sysctl --system

echo "=== Install Containerd ==="
apt-get update || true
apt-get install -y containerd curl gpg apt-transport-https ca-certificates || true

mkdir -p /etc/containerd

containerd config default >/etc/containerd/config.toml

sed -i  's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml || true

systemctl daemon-reload
systemctl enable containerd
systemctl restart containerd

echo "=== Install Kubernetes ${K8S_VERSION} ==="

mkdir -p /etc/apt/keyrings

curl -fsSL https://pkgs.k8s.io/core:/stable:/${K8S_VERSION}/deb/Release.key | gpg -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/${K8S_VERSION}/deb/ /" > /etc/apt/sources.list.d/kubernetes.list

apt-get update || true

apt-get install -y kubelet kubeadm kubectl || true

apt-mark hold kubelet kubeadm kubectl || true

systemctl enable kubelet

echo "=== Initialize Control Plane ==="

kubeadm init

mkdir -p $HOME/.kube

cp -f /etc/kubernetes/admin.conf $HOME/.kube/config

chown $(id -u):$(id -g) $HOME/.kube/config

export KUBECONFIG=$HOME/.kube/config

rm -f calico.yaml

echo "=== Install Calico ==="

curl -L -o calico.yaml https://raw.githubusercontent.com/projectcalico/calico/${CALICO_VERSION}/manifests/calico.yaml

sed -i "s#192.168.0.0/16#${CALICO_CIDR}#g" calico.yaml

kubectl apply -f calico.yaml

clear

echo
echo "=== Cluster Ready ==="
echo

kubeadm token create --print-join-command