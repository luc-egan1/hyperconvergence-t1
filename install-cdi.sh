set -eu
mkdir -p "$HOME/hci/manifests"
cd "$HOME/hci/manifests"
curl -fL --retry 3 https://github.com/kubevirt/containerized-data-importer/releases/download/v1.66.1/cdi-operator.yaml -o cdi-operator-v1.66.1.yaml
curl -fL --retry 3 https://github.com/kubevirt/containerized-data-importer/releases/download/v1.66.1/cdi-cr.yaml -o cdi-cr-v1.66.1.yaml
kubectl apply --server-side -f cdi-operator-v1.66.1.yaml
kubectl wait --for=condition=Established crd/cdis.cdi.kubevirt.io --timeout=60s
kubectl apply -f cdi-cr-v1.66.1.yaml
kubectl get cdi
kubectl get pods -n cdi -o wide
