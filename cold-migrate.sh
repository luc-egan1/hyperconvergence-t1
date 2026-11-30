#!/usr/bin/env bash
set -euo pipefail
target=${1:-hci03}
case "$target" in hci01|hci02|hci03) ;; *) echo 'Usage: cold-migrate.sh hci01|hci02|hci03' >&2; exit 1 ;; esac
namespace=hci-demo
vm=debian-demo
kubectl wait --for=condition=Ready "node/$target" --timeout=30s
source_node=$(kubectl get vmi "$vm" -n "$namespace" -o jsonpath='{.status.nodeName}')
if [ "$source_node" = "$target" ]; then
    echo "La VM fonctionne deja sur $target."
    exit 0
fi
printf 'Deplacement a froid de %s : %s -> %s\n' "$vm" "$source_node" "$target"
kubectl patch vm "$vm" -n "$namespace" --type=merge -p '{"spec":{"runStrategy":"Halted"}}'
kubectl wait --for=delete "vmi/$vm" -n "$namespace" --timeout=180s
# The old instance has stopped before another node is selected.
patch=$(printf '{"spec":{"template":{"spec":{"nodeSelector":{"kubernetes.io/hostname":"%s"}}}}}' "$target")
kubectl patch vm "$vm" -n "$namespace" --type=merge -p "$patch"
kubectl patch vm "$vm" -n "$namespace" --type=merge -p '{"spec":{"runStrategy":"Always"}}'
# VMI creation is asynchronous.
for attempt in $(seq 1 30); do
    if kubectl get vmi "$vm" -n "$namespace" >/dev/null 2>&1; then break; fi
    sleep 2
done
kubectl wait --for=condition=Ready "vmi/$vm" -n "$namespace" --timeout=240s
kubectl wait --for=condition=AgentConnected "vmi/$vm" -n "$namespace" --timeout=120s
actual_node=$(kubectl get vmi "$vm" -n "$namespace" -o jsonpath='{.status.nodeName}')
test "$actual_node" = "$target"
kubectl get vm,vmi,pvc -n "$namespace" -o wide
echo 'Deplacement termine. Verifier aussi les donnees depuis le systeme invite.'
