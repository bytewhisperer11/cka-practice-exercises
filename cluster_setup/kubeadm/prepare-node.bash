#!/usr/bin/env bash
set -euo pipefail

# Prepares an Ubuntu/Debian node for kubeadm (node prep only by default).
# Supports worker, control-plane, and control-plane+worker roles interactively
# or via CLI flags. Control-plane roles can optionally run kubeadm init + Calico.

K8S_VERSION="${K8S_VERSION:-v1.34}"
CALICO_VERSION="${CALICO_VERSION:-v3.30.3}"
CALICO_CIDR="${CALICO_CIDR:-10.244.0.0/16}"
NODE_ROLE="${NODE_ROLE:-}"
INIT_CLUSTER="${INIT_CLUSTER:-}"
DRY_RUN=false
TMPDIR_WORK=""
PASS=0
FAIL=0

trap '[[ -n "${TMPDIR_WORK}" ]] && rm -rf "${TMPDIR_WORK}"' EXIT

usage() {
    cat <<'EOF'
Usage: sudo ./prepare-node.bash [OPTIONS]

Options:
  --role ROLE               worker | control-plane | control-plane+worker
                            (aliases: w, cp, controlplane, both, worker+controlplane)
  --init                    Also run kubeadm init + Calico (control-plane roles only)
  --no-init                 Node prep only; skip init prompt
  --k8s-version VERSION     Kubernetes minor version (default: v1.34)
  --calico-version VERSION  Calico version for --init (default: v3.30.3)
  --pod-cidr CIDR           Pod CIDR for --init (default: 10.244.0.0/16)
  --dry-run                 Show planned actions without modifying the node
  -h, --help                Show help and exit
EOF
}

normalize_role() {
    case "$(echo "$1" | tr '[:upper:]' '[:lower:]' | xargs)" in
        worker|w) echo "worker" ;;
        control-plane|controlplane|cp) echo "control-plane" ;;
        control-plane+worker|worker+control-plane|controlplane+worker|worker+controlplane|both|all)
            echo "control-plane+worker" ;;
        *) echo "ERROR: Invalid role '$1'." >&2; return 1 ;;
    esac
}

parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --role)           NODE_ROLE="${2:?Missing value for --role}"; shift 2 ;;
            --init)           INIT_CLUSTER="true"; shift ;;
            --no-init)        INIT_CLUSTER="false"; shift ;;
            --k8s-version)    K8S_VERSION="${2:?Missing value for --k8s-version}"; shift 2 ;;
            --calico-version) CALICO_VERSION="${2:?Missing value for --calico-version}"; shift 2 ;;
            --pod-cidr)       CALICO_CIDR="${2:?Missing value for --pod-cidr}"; shift 2 ;;
            --dry-run)        DRY_RUN=true; shift ;;
            -h|--help)        usage; exit 0 ;;
            *) echo "ERROR: Unknown option '$1'. Use --help." >&2; exit 1 ;;
        esac
    done
}

select_role() {
    if [[ -z "${NODE_ROLE}" && -t 0 ]]; then
        printf "Select node role:\n  1) worker\n  2) control-plane\n  3) control-plane+worker\n"
        read -r -p "Choice [1-3]: " choice
        case "${choice}" in
            1) NODE_ROLE="worker" ;;
            2) NODE_ROLE="control-plane" ;;
            3) NODE_ROLE="control-plane+worker" ;;
            *) echo "ERROR: Invalid choice '${choice}'." >&2; exit 1 ;;
        esac
    fi
    [[ -n "${NODE_ROLE}" ]] || { echo "ERROR: --role is required." >&2; exit 1; }
    NODE_ROLE="$(normalize_role "${NODE_ROLE}")"

    if [[ "${NODE_ROLE}" == "worker" ]]; then
        [[ "${INIT_CLUSTER}" != "true" ]] || { echo "ERROR: --init requires a control-plane role." >&2; exit 1; }
        INIT_CLUSTER="false"
        PACKAGES=(kubelet kubeadm)
    else
        PACKAGES=(kubelet kubeadm kubectl)
        if [[ -z "${INIT_CLUSTER}" && -t 0 && "${DRY_RUN}" == false ]]; then
            read -r -p "Initialize a new cluster (kubeadm init + Calico)? [y/N]: " reply
            [[ "${reply,,}" =~ ^y(es)?$ ]] && INIT_CLUSTER="true" || INIT_CLUSTER="false"
        fi
        INIT_CLUSTER="${INIT_CLUSTER:-false}"
    fi
}

prepare_os_and_runtime() {
    export DEBIAN_FRONTEND=noninteractive

    echo "=== Disable Swap & Configure Kernel ==="
    swapoff -a
    [[ -f /etc/fstab ]] && sed -i.bak '/[[:space:]]swap[[:space:]]/ { /^[[:space:]]*#/! s/^/#/; }' /etc/fstab

    printf "overlay\nbr_netfilter\n" >/etc/modules-load.d/k8s.conf
    modprobe overlay
    modprobe br_netfilter

    cat >/etc/sysctl.d/k8s.conf <<'EOF'
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF
    sysctl --system

    echo "=== Install containerd ==="
    rm -f /etc/apt/sources.list.d/kubernetes.list
    apt-get update
    apt-get install -y containerd curl gpg apt-transport-https ca-certificates

    mkdir -p /etc/containerd
    containerd config default >/etc/containerd/config.toml
    sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
    grep -qE '^[[:space:]]*SystemdCgroup = true' /etc/containerd/config.toml \
        || { echo "ERROR: Failed to enable SystemdCgroup in containerd config." >&2; exit 1; }

    systemctl daemon-reload
    systemctl enable --now containerd
    systemctl restart containerd
}

install_kubernetes() {
    echo "=== Install Kubernetes ${K8S_VERSION} (${NODE_ROLE}) ==="
    mkdir -p -m 0755 /etc/apt/keyrings
    curl -fsSL "https://pkgs.k8s.io/core:/stable:/${K8S_VERSION}/deb/Release.key" \
        | gpg --dearmor --yes -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
    chmod 644 /etc/apt/keyrings/kubernetes-apt-keyring.gpg

    echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/${K8S_VERSION}/deb/ /" \
        >/etc/apt/sources.list.d/kubernetes.list

    apt-get update
    apt-get install -y "${PACKAGES[@]}"
    apt-mark hold "${PACKAGES[@]}"
    systemctl enable kubelet
}

configure_kubeconfig() {
    mkdir -p /root/.kube
    cp -f /etc/kubernetes/admin.conf /root/.kube/config
    chmod 600 /root/.kube/config
    export KUBECONFIG=/root/.kube/config

    if [[ -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
        local home_dir
        home_dir="$(getent passwd "${SUDO_USER}" | cut -d: -f6)"
        if [[ -n "${home_dir}" ]]; then
            mkdir -p "${home_dir}/.kube"
            cp -f /etc/kubernetes/admin.conf "${home_dir}/.kube/config"
            chown "${SUDO_USER}:$(id -gn "${SUDO_USER}")" "${home_dir}/.kube/config"
            chmod 600 "${home_dir}/.kube/config"
        fi
    fi
}

enable_worker_scheduling() {
    local node="$1"
    for ((i = 1; i <= 30; i++)); do
        kubectl get node "${node}" >/dev/null 2>&1 && break
        sleep 2
    done
    local taints
    taints="$(kubectl get node "${node}" -o jsonpath='{range .spec.taints[*]}{.key}:{.effect}{"\n"}{end}')"
    if grep -qx 'node-role.kubernetes.io/control-plane:NoSchedule' <<<"${taints}"; then
        kubectl taint nodes "${node}" node-role.kubernetes.io/control-plane:NoSchedule-
    fi
    kubectl label nodes "${node}" node-role.kubernetes.io/worker= --overwrite
}

init_cluster() {
    TMPDIR_WORK="$(mktemp -d)"
    echo "=== Initialize Control Plane ==="
    if [[ -f /etc/kubernetes/admin.conf ]]; then
        echo "Cluster already initialized; skipping kubeadm init."
    else
        kubeadm init --pod-network-cidr="${CALICO_CIDR}"
    fi
    configure_kubeconfig

    echo "=== Install Calico ${CALICO_VERSION} ==="
    local manifest="${TMPDIR_WORK}/calico.yaml"
    curl -fsSL -o "${manifest}" \
        "https://raw.githubusercontent.com/projectcalico/calico/${CALICO_VERSION}/manifests/calico.yaml"
    sed -i -E \
        -e 's|^([[:space:]]*)# (- name: CALICO_IPV4POOL_CIDR)|\1\2|' \
        -e "s|^([[:space:]]*)# (  value: \")192\\.168\\.0\\.0/16(\")|\1\2${CALICO_CIDR}\3|" \
        -e "s|192\\.168\\.0\\.0/16|${CALICO_CIDR}|g" \
        "${manifest}"
    grep -q "${CALICO_CIDR}" "${manifest}" \
        || { echo "ERROR: Failed to patch CALICO_IPV4POOL_CIDR in calico.yaml." >&2; exit 1; }
    kubectl apply -f "${manifest}"

    if [[ "${NODE_ROLE}" == "control-plane+worker" ]]; then
        enable_worker_scheduling "$(hostname | tr '[:upper:]' '[:lower:]')"
    fi
}

check() {
    local label="$1"; shift
    if "$@" >/dev/null 2>&1; then
        echo "[PASS] ${label}"
        PASS=$((PASS + 1))
    else
        echo "[FAIL] ${label}" >&2
        FAIL=$((FAIL + 1))
    fi
}

verify_setup() {
    echo
    echo "=== Verify Node Preparation ==="
    check "Swap disabled" bash -c '[[ -z "$(swapon --show --noheadings 2>/dev/null || true)" ]]'
    check "Module loaded: overlay" test -d /sys/module/overlay
    check "Module loaded: br_netfilter" test -d /sys/module/br_netfilter
    for key in net.bridge.bridge-nf-call-iptables net.bridge.bridge-nf-call-ip6tables net.ipv4.ip_forward; do
        check "sysctl ${key} = 1" bash -c "[[ \"\$(sysctl -n ${key} 2>/dev/null || true)\" == 1 ]]"
    done
    check "containerd active" systemctl is-active --quiet containerd
    check "containerd enabled" systemctl is-enabled --quiet containerd
    check "containerd SystemdCgroup = true" grep -qE '^[[:space:]]*SystemdCgroup = true' /etc/containerd/config.toml
    check "kubelet enabled" systemctl is-enabled --quiet kubelet
    for pkg in "${PACKAGES[@]}"; do
        check "Installed: ${pkg}" command -v "${pkg}"
        check "Held: ${pkg}" bash -c "apt-mark showhold 2>/dev/null | grep -qx ${pkg}"
    done

    if [[ "${INIT_CLUSTER}" == "true" ]]; then
        echo
        echo "=== Verify Control Plane ==="
        check "admin.conf exists" test -f /etc/kubernetes/admin.conf
        check "root kubeconfig exists" test -f /root/.kube/config
        check "API server /readyz ok" bash -c '[[ "$(kubectl get --raw /readyz 2>/dev/null || true)" == ok ]]'
        check "Calico DaemonSet exists" kubectl -n kube-system get daemonset calico-node
        check "Calico controllers Deployment exists" kubectl -n kube-system get deployment calico-kube-controllers
        if [[ "${NODE_ROLE}" == "control-plane+worker" ]]; then
            local node
            node="$(hostname | tr '[:upper:]' '[:lower:]')"
            check "NoSchedule taint removed (${node})" bash -c \
                "t=\$(kubectl get node '${node}' -o jsonpath='{range .spec.taints[*]}{.key}:{.effect}{\"\\n\"}{end}' 2>/dev/null) && ! grep -qx 'node-role.kubernetes.io/control-plane:NoSchedule' <<<\"\$t\""
            check "worker role label set (${node})" bash -c \
                "kubectl get node '${node}' -o go-template='{{range \$k, \$v := .metadata.labels}}{{\$k}}{{\"\\n\"}}{{end}}' 2>/dev/null | grep -qx 'node-role.kubernetes.io/worker'"
        fi
    fi

    echo
    echo "Verification: ${PASS} passed, ${FAIL} failed."
    [[ "${FAIL}" -eq 0 ]] || { echo "ERROR: Verification failed." >&2; exit 1; }
}

main() {
    parse_args "$@"
    [[ "${DRY_RUN}" == true || "${EUID}" -eq 0 ]] || { echo "ERROR: Run with sudo." >&2; exit 1; }
    select_role

    if [[ "${DRY_RUN}" == true ]]; then
        echo "Role: ${NODE_ROLE} | K8s: ${K8S_VERSION} | Packages: containerd ${PACKAGES[*]}"
        echo "Init cluster: ${INIT_CLUSTER} | Verification: enabled"
        [[ "${INIT_CLUSTER}" == "true" ]] && echo "Calico: ${CALICO_VERSION} | Pod CIDR: ${CALICO_CIDR}"
        exit 0
    fi

    prepare_os_and_runtime
    install_kubernetes
    if [[ "${INIT_CLUSTER}" == "true" ]]; then
        init_cluster
    fi
    verify_setup

    echo
    if [[ "${INIT_CLUSTER}" == "true" ]]; then
        echo "=== Cluster Ready ==="
        kubeadm token create --print-join-command
    else
        echo "=== Node Prepared (${NODE_ROLE}) ==="
        echo "Next: sudo ./join.bash --role ${NODE_ROLE}"
    fi
}

main "$@"
