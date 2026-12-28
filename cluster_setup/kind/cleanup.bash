#!/usr/bin/env bash
set -euo pipefail

# Deletes one or all local kind clusters created for CKA practice.

CLUSTER_NAME="${CLUSTER_NAME:-cka}"
DELETE_ALL=false
DRY_RUN=false

usage() {
    cat <<'EOF'
Usage: ./cleanup.bash [OPTIONS]

Options:
  --name NAME   Cluster name to delete (default: cka)
  --all         Delete all kind clusters
  --dry-run     Print clusters that would be deleted without removing them
  -h, --help    Show help and exit
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --name)    CLUSTER_NAME="${2:?Missing value for --name}"; shift 2 ;;
        --all)     DELETE_ALL=true; shift ;;
        --dry-run) DRY_RUN=true; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "ERROR: Unknown option '$1'. Use --help." >&2; exit 1 ;;
    esac
done

command -v kind >/dev/null 2>&1 || { echo "ERROR: 'kind' is not installed." >&2; exit 1; }

if [[ "${DELETE_ALL}" == true ]]; then
    mapfile -t TARGETS < <(kind get clusters 2>/dev/null || true)
    [[ "${#TARGETS[@]}" -gt 0 ]] || { echo "No kind clusters found."; exit 0; }
else
    if ! kind get clusters 2>/dev/null | grep -qx "${CLUSTER_NAME}"; then
        echo "Cluster '${CLUSTER_NAME}' does not exist; nothing to delete."
        exit 0
    fi
    TARGETS=("${CLUSTER_NAME}")
fi

for name in "${TARGETS[@]}"; do
    if [[ "${DRY_RUN}" == true ]]; then
        echo "Would run: kind delete cluster --name ${name}"
    else
        echo "=== Deleting kind cluster '${name}' ==="
        kind delete cluster --name "${name}"
    fi
done
