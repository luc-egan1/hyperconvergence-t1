#!/usr/bin/env bash
set -euo pipefail
version=v1.5.4
mkdir -p "$HOME/hci/manifests"
manifest="$HOME/hci/manifests/kubevirt-manager-$version.yaml"
if [ -f "$HOME/hci/project/gui/vendor/kubevirt-manager-$version.yaml" ]; then
  cp "$HOME/hci/project/gui/vendor/kubevirt-manager-$version.yaml" "$manifest"
fi
if [ ! -f "$manifest" ]; then
  curl -fsSL --retry 3 "https://github.com/kubevirt-manager/kubevirt-manager/releases/download/$version/bundled-$version.yaml" -o "$manifest"
fi
printf '1b15ad76a87fffc00f168b31998efe18861544b2b0ff2a2726da751673a533d3  %s\n' "$manifest" | sha256sum -c -
kubectl apply --server-side -f "$manifest"
kubectl patch deployment kubevirt-manager -n kubevirt-manager --type=strategic --patch-file "$HOME/hci/project/gui/deployment-patch.yaml"
kubectl rollout status deployment/kubevirt-manager -n kubevirt-manager --timeout=180s
kubectl create namespace hci-demo --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -f "$HOME/hci/project/gui/images.yaml"
kubectl get pod,svc -n kubevirt-manager -o wide
