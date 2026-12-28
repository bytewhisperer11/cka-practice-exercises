#!/usr/bin/env bash
set -euo pipefail

# Joins a node to an existing kubeadm cluster as worker, control-plane, or
# control-plane+worker. Delegates node prep to ./prepare-node.bash if needed.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
K8S_VERSION="${K8S_VERSION:-v1.34}"
NODE_ROLE="${NODE_ROLE:-}"
API_ENDPOINT="${API_ENDPOINT:-}"
JOIN_TOKEN="${JOIN_TOKEN:-}"
CA_CERT_HASH="${CA_CERT_HASH:-}"
CERTIFICATE_KEY="${CERTIFICATE_KEY:-}"
NODE_NAME="${NODE_NAME:-}"
APISERVER_ADVERTISE_ADDRESS="${APISERVER_ADVERTISE_ADDRESS:-}"
PREP_MODE="auto"   # auto | force | skip
DRY_RUN=false

usage() {
    cat <<'EOF'
Usage: sudo ./join.bash [OPTIONS]

Options:
  --role ROLE                       worker | control-plane | control-plane+worker
                                    (aliases: w, cp, controlplane, both, worker+controlplane)
  --endpoint HOST:PORT              Control-plane endpoint (e.g. 10.0.0.10:6443)
  --token TOKEN                     kubeadm bootstrap token
  --ca-cert-hash HASH               sha256:<64-hex> or bare <64-hex>
  --certificate-key KEY             Certificate key (required for control-plane roles)
  --node-name NAME                  Override node name
  --apiserver-advertise-address IP  Advertise IP for additional control-plane nodes
  --k8s-version VERSION             Kubernetes minor version if auto-prepping (default: v1.34)
  --prepare                         Always run ./prepare-node.bash before joining
  --skip-prep                       Skip node prep check/execution
  --dry-run                         Print commands without making changes
  -h, --help                        Show help and exit

Generate join credentials on an existing control-plane node:
  Worker:  sudo kubeadm token create --print-join-command
  CP/Both: CERT_KEY=$(sudo kubeadm init phase upload-certs --upload-certs | tail -n1)
           sudo kubeadm token create --print-join-command --certificate-key "${CERT_KEY}"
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
            --endpoint)       API_ENDPOINT="${2:?Missing value for --endpoint}"; shift 2 ;;
            --token)          JOIN_TOKEN="${2:?Missing value for --token}"; shift 2 ;;
            --ca-cert-hash)   CA_CERT_HASH="${2:?Missing value for --ca-cert-hash}"; shift 2 ;;
            --certificate-key) CERTIFICATE_KEY="${2:?Missing value for --certificate-key}"; shift 2 ;;
            --node-name)      NODE_NAME="${2:?Missing value for --node-name}"; shift 2 ;;
            --apiserver-advertise-address)
                APISERVER_ADVERTISE_ADDRESS="${2:?Missing value for --apiserver-advertise-address}"; shift 2 ;;
            --k8s-version)    K8S_VERSION="${2:?Missing value for --k8s-version}"; shift 2 ;;
            --prepare)        PREP_MODE="force"; shift ;;
            --skip-prep)      PREP_MODE="skip"; shift ;;
            --dry-run)        DRY_RUN=true; shift ;;
            -h|--help)        usage; exit 0 ;;
            *) echo "ERROR: Unknown option '$1'. Use --help." >&2; exit 1 ;;
        esac
    done
}

prompt_if_empty() {
    local var="$1" prompt="$2" reply
    if [[ -z "${!var}" && -t 0 ]]; then
        read -r -p "${prompt}: " reply
        printf -v "${var}" '%s' "${reply}"
    fi
}

collect_inputs() {
    if [[ -z "${NODE_ROLE}" && -t 0 ]]; then
        printf "Select node role to join as:\n  1) worker\n  2) control-plane\n  3) control-plane+worker\n"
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

    prompt_if_empty API_ENDPOINT "Control-plane endpoint (HOST:PORT)"
    prompt_if_empty JOIN_TOKEN "Bootstrap token"
    prompt_if_empty CA_CERT_HASH "Discovery CA cert hash (sha256:<hex> or <hex>)"
    [[ "${NODE_ROLE}" != "worker" ]] && prompt_if_empty CERTIFICATE_KEY "Certificate key"

    [[ -n "${API_ENDPOINT}" && -n "${JOIN_TOKEN}" && -n "${CA_CERT_HASH}" ]] \
        || { echo "ERROR: --endpoint, --token, and --ca-cert-hash are required." >&2; exit 1; }
    [[ "${NODE_ROLE}" == "worker" || -n "${CERTIFICATE_KEY}" ]] \
        || { echo "ERROR: --certificate-key is required for role '${NODE_ROLE}'." >&2; exit 1; }

    if [[ "${CA_CERT_HASH}" =~ ^[0-9a-fA-F]{64}$ ]]; then
        CA_CERT_HASH="sha256:${CA_CERT_HASH}"
    elif [[ ! "${CA_CERT_HASH}" =~ ^sha256:[0-9a-fA-F]{64}$ ]]; then
        echo "ERROR: Invalid --ca-cert-hash format. Expected sha256:<64-hex-chars>." >&2
        exit 1
    fi
}

ensure_node_prepared() {
    local missing=false required=(containerd kubelet kubeadm)
    [[ "${NODE_ROLE}" != "worker" ]] && required+=(kubectl)
    for bin in "${required[@]}"; do
        command -v "${bin}" >/dev/null 2>&1 || { missing=true; break; }
    done

    if [[ "${PREP_MODE}" == "skip" ]]; then
        [[ "${missing}" == false ]] \
            || { echo "ERROR: Missing '${bin}' (--skip-prep set). Run sudo ./prepare-node.bash first." >&2; exit 1; }
        return 0
    fi

    if [[ "${PREP_MODE}" == "force" || "${missing}" == true ]]; then
        echo "=== Preparing node via prepare-node.bash ==="
        "${SCRIPT_DIR}/prepare-node.bash" --role "${NODE_ROLE}" --no-init --k8s-version "${K8S_VERSION}"
    fi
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
    echo "=== Enable workload scheduling on ${node} ==="
    for ((i = 1; i <= 30; i++)); do
        kubectl get node "${node}" >/dev/null 2>&1 && break
        sleep 2
    done
    local taints
    taints="$(kubectl get node "${node}" -o jsonpath='{range .spec.taints[*]}{.key}:{.effect}{"\n"}{end}')"
    for t in node-role.kubernetes.io/control-plane:NoSchedule node-role.kubernetes.io/master:NoSchedule; do
        if grep -qx "${t}" <<<"${taints}"; then
            kubectl taint nodes "${node}" "${t}-"
        fi
    done
    kubectl label nodes "${node}" node-role.kubernetes.io/worker= --overwrite
}

main() {
    parse_args "$@"
    [[ "${DRY_RUN}" == true || "${EUID}" -eq 0 ]] || { echo "ERROR: Run with sudo." >&2; exit 1; }
    collect_inputs

    if [[ "${DRY_RUN}" == false && -f /etc/kubernetes/kubelet.conf ]]; then
        echo "ERROR: Already joined (/etc/kubernetes/kubelet.conf exists). Run sudo ./cleanup.bash first." >&2
        exit 1
    fi

    local target_node="${NODE_NAME:-$(hostname | tr '[:upper:]' '[:lower:]')}"
    local join_cmd=(kubeadm join "${API_ENDPOINT}" --token "${JOIN_TOKEN}" --discovery-token-ca-cert-hash "${CA_CERT_HASH}")
    [[ -n "${NODE_NAME}" ]] && join_cmd+=(--node-name "${NODE_NAME}")
    if [[ "${NODE_ROLE}" != "worker" ]]; then
        join_cmd+=(--control-plane --certificate-key "${CERTIFICATE_KEY}")
        [[ -n "${APISERVER_ADVERTISE_ADDRESS}" ]] && join_cmd+=(--apiserver-advertise-address "${APISERVER_ADVERTISE_ADDRESS}")
    fi

    if [[ "${DRY_RUN}" == true ]]; then
        echo "Role: ${NODE_ROLE} | Prep mode: ${PREP_MODE}"
        printf 'Would run:'; printf ' %q' "${join_cmd[@]}"; echo
        [[ "${NODE_ROLE}" != "worker" ]] && echo "  # Configure kubeconfig for root and \$SUDO_USER"
        [[ "${NODE_ROLE}" == "control-plane+worker" ]] && echo "  kubectl taint nodes ${target_node} node-role.kubernetes.io/control-plane:NoSchedule- && label worker="
        exit 0
    fi

    ensure_node_prepared
    echo "=== Joining cluster as ${NODE_ROLE} ==="
    "${join_cmd[@]}"

    if [[ "${NODE_ROLE}" != "worker" ]]; then
        configure_kubeconfig
        if [[ "${NODE_ROLE}" == "control-plane+worker" ]]; then
            enable_worker_scheduling "${target_node}"
        fi
        echo "=== Node Joined (${NODE_ROLE}) ==="
        kubectl get node "${target_node}" -o wide
    else
        echo "=== Node Joined (worker) ==="
        echo "Verify from a control-plane node: kubectl get nodes -o wide"
    fi
}

main "$@"
