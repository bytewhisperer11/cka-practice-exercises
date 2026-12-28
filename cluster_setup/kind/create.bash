#!/usr/bin/env bash
set -euo pipefail

# Creates a local multi-node Kubernetes cluster using kind for CKA practice.
# Supports interactive prompts or CLI flags, optional Calico CNI (for full
# NetworkPolicy testing), and post-creation verification.

CLUSTER_NAME="${CLUSTER_NAME:-cka}"
CONTROL_PLANES="${CONTROL_PLANES:-1}"
WORKERS="${WORKERS:-2}"
K8S_VERSION="${K8S_VERSION:-v1.34.0}"
KIND_VERSION="${KIND_VERSION:-v0.33.0}"
CNI="${CNI:-default}"               # default (kindnet) | calico
CALICO_VERSION="${CALICO_VERSION:-v3.30.3}"
POD_CIDR="${POD_CIDR:-10.244.0.0/16}"
DRY_RUN=false
INTERACTIVE=true
TMPDIR_WORK=""
PASS=0
FAIL=0

trap '[[ -n "${TMPDIR_WORK}" ]] && rm -rf "${TMPDIR_WORK}"' EXIT

usage() {
    cat <<'EOF'
Usage: ./create.bash [OPTIONS]

Options:
  --name NAME               Cluster name (default: cka)
  --control-planes N        Number of control-plane nodes (default: 1)
  --workers N               Number of worker nodes (default: 2)
  --k8s-version VERSION     kindest/node tag (default: v1.34.0)
  --kind-version VERSION    kind CLI version if auto-installed (default: v0.33.0)
  --cni default|calico      CNI plugin (default: default/kindnet)
  --calico-version VERSION  Calico version when --cni calico (default: v3.30.3)
  --pod-cidr CIDR           Pod subnet CIDR (default: 10.244.0.0/16)
  --dry-run                 Print generated kind config without creating cluster
  -h, --help                Show help and exit
EOF
}

parse_args() {
    [[ $# -gt 0 ]] && INTERACTIVE=false
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --name)           CLUSTER_NAME="${2:?Missing value for --name}"; shift 2 ;;
            --control-planes) CONTROL_PLANES="${2:?Missing value for --control-planes}"; shift 2 ;;
            --workers)        WORKERS="${2:?Missing value for --workers}"; shift 2 ;;
            --k8s-version)    K8S_VERSION="${2:?Missing value for --k8s-version}"; shift 2 ;;
            --kind-version)   KIND_VERSION="${2:?Missing value for --kind-version}"; shift 2 ;;
            --cni)            CNI="${2:?Missing value for --cni}"; shift 2 ;;
            --calico-version) CALICO_VERSION="${2:?Missing value for --calico-version}"; shift 2 ;;
            --pod-cidr)       POD_CIDR="${2:?Missing value for --pod-cidr}"; shift 2 ;;
            --dry-run)        DRY_RUN=true; shift ;;
            -h|--help)        usage; exit 0 ;;
            *) echo "ERROR: Unknown option '$1'. Use --help." >&2; exit 1 ;;
        esac
    done
}

prompt_inputs() {
    [[ "${INTERACTIVE}" == true && -t 0 ]] || return 0
    read -r -p "Cluster name [${CLUSTER_NAME}]: " reply
    CLUSTER_NAME="${reply:-${CLUSTER_NAME}}"
    read -r -p "Control-plane nodes [${CONTROL_PLANES}]: " reply
    CONTROL_PLANES="${reply:-${CONTROL_PLANES}}"
    read -r -p "Worker nodes [${WORKERS}]: " reply
    WORKERS="${reply:-${WORKERS}}"
    read -r -p "CNI (default/calico) [${CNI}]: " reply
    CNI="${reply:-${CNI}}"
}

validate_inputs() {
    [[ "${CLUSTER_NAME}" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?$ ]] \
        || { echo "ERROR: --name must be lowercase alphanumeric/hyphens." >&2; exit 1; }
    [[ "${CONTROL_PLANES}" =~ ^[1-9][0-9]*$ ]] \
        || { echo "ERROR: --control-planes must be a positive integer." >&2; exit 1; }
    [[ "${WORKERS}" =~ ^[0-9]+$ ]] \
        || { echo "ERROR: --workers must be a non-negative integer." >&2; exit 1; }
    CNI="$(echo "${CNI}" | tr '[:upper:]' '[:lower:]')"
    [[ "${CNI}" == "default" || "${CNI}" == "calico" ]] \
        || { echo "ERROR: --cni must be 'default' or 'calico'." >&2; exit 1; }
}

install_kind() {
    local os arch url target="${TMPDIR_WORK}/kind"
    case "$(uname -s)" in
        Linux)  os="linux" ;;
        Darwin) os="darwin" ;;
        *) echo "ERROR: Unsupported OS '$(uname -s)' for auto-installing kind." >&2; exit 1 ;;
    esac
    case "$(uname -m)" in
        x86_64|amd64)   arch="amd64" ;;
        aarch64|arm64)  arch="arm64" ;;
        *) echo "ERROR: Unsupported architecture '$(uname -m)' for auto-installing kind." >&2; exit 1 ;;
    esac
    url="https://kind.sigs.k8s.io/dl/${KIND_VERSION}/kind-${os}-${arch}"
    echo "=== Installing kind ${KIND_VERSION} (${os}/${arch}) ==="
    curl -fsSL -o "${target}" "${url}"
    chmod +x "${target}"
    if [[ -w /usr/local/bin ]]; then
        install -m 0755 "${target}" /usr/local/bin/kind
    else
        sudo install -m 0755 "${target}" /usr/local/bin/kind
    fi
}

check_prereqs() {
    for bin in docker kubectl curl; do
        command -v "${bin}" >/dev/null 2>&1 \
            || { echo "ERROR: '${bin}' is not installed." >&2; exit 1; }
    done
    docker info >/dev/null 2>&1 \
        || { echo "ERROR: Docker daemon is not running or inaccessible." >&2; exit 1; }
    command -v kind >/dev/null 2>&1 || install_kind
    if kind get clusters 2>/dev/null | grep -qx "${CLUSTER_NAME}"; then
        echo "ERROR: kind cluster '${CLUSTER_NAME}' already exists. Run ./cleanup.bash --name ${CLUSTER_NAME} first." >&2
        exit 1
    fi
}

generate_config() {
    local cfg="$1"
    {
        echo "kind: Cluster"
        echo "apiVersion: kind.x-k8s.io/v1alpha4"
        echo "networking:"
        echo "  podSubnet: \"${POD_CIDR}\""
        if [[ "${CNI}" == "calico" ]]; then
            echo "  disableDefaultCNI: true"
        fi
        echo "nodes:"
        for ((i = 1; i <= CONTROL_PLANES; i++)); do
            echo "  - role: control-plane"
        done
        for ((i = 1; i <= WORKERS; i++)); do
            echo "  - role: worker"
        done
    } >"${cfg}"
}

install_calico() {
    echo "=== Install Calico ${CALICO_VERSION} ==="
    local manifest="${TMPDIR_WORK}/calico.yaml"
    curl -fsSL -o "${manifest}" \
        "https://raw.githubusercontent.com/projectcalico/calico/${CALICO_VERSION}/manifests/calico.yaml"
    sed -i -E \
        -e 's|^([[:space:]]*)# (- name: CALICO_IPV4POOL_CIDR)|\1\2|' \
        -e "s|^([[:space:]]*)# (  value: \")192\\.168\\.0\\.0/16(\")|\1\2${POD_CIDR}\3|" \
        -e "s|192\\.168\\.0\\.0/16|${POD_CIDR}|g" \
        "${manifest}"
    kubectl apply -f "${manifest}"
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

verify_cluster() {
    local expected_nodes=$((CONTROL_PLANES + WORKERS))
    local expected_ctx="kind-${CLUSTER_NAME}"
    echo
    echo "=== Verify kind Cluster ==="
    kubectl wait --for=condition=Ready nodes --all --timeout=120s >/dev/null 2>&1 || true

    check "Cluster listed in kind" bash -c "kind get clusters | grep -qx '${CLUSTER_NAME}'"
    check "Context set to ${expected_ctx}" bash -c "[[ \"\$(kubectl config current-context)\" == '${expected_ctx}' ]]"
    check "Node count is ${expected_nodes}" bash -c "[[ \$(kubectl get nodes --no-headers | wc -l) -eq ${expected_nodes} ]]"
    check "All nodes Ready" kubectl wait --for=condition=Ready nodes --all --timeout=10s
    if [[ "${CNI}" == "calico" ]]; then
        check "Calico DaemonSet exists" kubectl -n kube-system get daemonset calico-node
    fi

    echo
    echo "Verification: ${PASS} passed, ${FAIL} failed."
    [[ "${FAIL}" -eq 0 ]] || { echo "ERROR: Verification failed." >&2; exit 1; }
}

main() {
    parse_args "$@"
    prompt_inputs
    validate_inputs

    TMPDIR_WORK="$(mktemp -d)"
    local cfg="${TMPDIR_WORK}/kind-config.yaml"
    generate_config "${cfg}"

    if [[ "${DRY_RUN}" == true ]]; then
        echo "Cluster: ${CLUSTER_NAME} | Image: kindest/node:${K8S_VERSION} | CNI: ${CNI}"
        echo "--- Generated kind config ---"
        cat "${cfg}"
        exit 0
    fi

    check_prereqs
    echo "=== Create kind Cluster (${CLUSTER_NAME}) ==="
    kind create cluster --name "${CLUSTER_NAME}" --image "kindest/node:${K8S_VERSION}" --config "${cfg}"

    if [[ "${CNI}" == "calico" ]]; then
        install_calico
    fi

    verify_cluster
    echo
    echo "=== Cluster Ready (${CLUSTER_NAME}) ==="
    kubectl get nodes -o wide
}

main "$@"
