# VIRT-07 Projet HCI

Version livrée : **v2.0.0 — interface graphique**. KubeVirt Manager est installé et testé. Depuis Windows, lancer `Open-Gui.ps1`, puis ouvrir **http://127.0.0.1:18080**. Voir [la procédure GUI](docs/GUI.md) et [l'historique des versions](CHANGELOG.md). Le socle CLI reste identifié par le tag `v1.0.0`.

Ce dépôt centralise l'architecture, la documentation et les scripts du POC HCI réalisé à partir de composants open source assemblés séparément.

Le cluster de trois nœuds Debian est installé. Kubernetes, Longhorn, KubeVirt et CDI sont opérationnels. Une VM Debian démarre et a été déplacée à froid de hci02 vers hci03 en conservant ses données et son accès SSH. Voir les [preuves de validation](VALIDATION.md) et les [procédures d'exploitation](EXPLOITATION.md).

## Architecture réalisée

| Couche | Composant installé |
| --- | --- |
| Système des nœuds | Debian GNU/Linux 13 |
| Orchestration | Kubernetes v1.35.10 via kubeadm, containerd 1.7.24, Flannel v0.28.10 |
| Virtualisation | KubeVirt v1.10.0 avec QEMU/KVM |
| Stockage distribué | Longhorn v1.13.0, disque dédié de 80 Gio sur chacun des trois nœuds |
| Import des images de VM | CDI v1.66.1 |
| Automatisation | Playbooks Ansible fournis, syntaxe et audit validés sur les trois nœuds |
| Interface web des VM | KubeVirt Manager v1.5.4, accès local par tunnel SSH |

Le POC utilise hci01 (192.168.238.10, 4 vCPU, 12 Gio RAM), hci02 (.11, 4 vCPU, 8 Gio RAM) et hci03 (.12, 4 vCPU, 8 Gio RAM). Chaque nœud possède un disque système de 40 Gio et un disque de données de 80 Gio. hci01 porte l'unique control plane et accepte aussi les workloads.

Le laboratoire fonctionne sur VMware Workstation Pro, avec virtualisation imbriquée et réseau VMnet8 NAT. Les composants HCI sont assemblés dans les invités Debian. Les trois nœuds partagent un même PC physique.

## Fonctions à démontrer

- Créer une VM depuis un modèle.
- Démarrer et arrêter une VM.
- Consulter son état, son hôte et ses ressources.
- Répartir des VM sur plusieurs nœuds avec un stockage distribué.
- Déplacer une VM à froid entre deux nœuds du même cluster en conservant son disque.
- Reproduire l'installation à partir de la documentation et des scripts.

KubeVirt fournit l'API et la CLI des VM. Le GUI permet la consultation, l'arrêt, le démarrage et l'affichage de la console de la VM de démonstration ; ces actions sont validées. La création complète d'une VM neuve via le formulaire reste à tester. Le déplacement à froid reste en CLI et utilise un PVC Longhorn `ReadWriteOnce` en mode `Filesystem`.

## Documents présents

- [DAT — architecture et dimensionnement](docs/DAT.md)
- [DEX — installation, exploitation et dépannage](docs/DEX.md)
- [Ansible — installation et audit](ansible/README.md)
- [Validation Ansible et limites de test](docs/VALIDATION-ANSIBLE.md)
- [Validation VM et déplacement à froid](VALIDATION.md)
- [GUI — accès et utilisation](docs/GUI.md)
- [Validation du GUI](docs/VALIDATION-GUI.md)
- [Sujet du projet](VIRT-07%20%C2%B5projet%20HCI%20from%20scratch.pdf)
- [Fiche à compléter](VIRT-07%20%C2%B5projet%20HCI%20from%20scratch%20fiche%20info.docx)

Les anciennes propositions présentes dans le dossier sont des documents exploratoires. Le DAT et le DEX décrivent l'installation actuelle Kubernetes/KubeVirt/Longhorn.

## Livrables prévus

- DAT avec les composants, leurs justifications, les schémas, le dimensionnement et le plan réseau.
- DEX avec l'installation du premier nœud, l'ajout des suivants, l'utilisation et le dépannage.
- Playbooks Ansible et inventaire exemple.
- Manifests et templates de VM, références et sommes de contrôle des images.
- Procédures et résultats des tests, dont le déplacement à froid.

## Prochaines étapes

1. Tester la création complète d'une nouvelle VM depuis le GUI et compléter les captures du rendu.
2. Tester la reconstruction complète par Ansible sur trois Debian vierges distincts du cluster actuel.
3. Figer l'image Debian par référence datée et compléter les captures pour le rendu final.

Les déploiements seront déclenchés explicitement depuis un poste d'administration. Les fichiers locaux de secrets, les kubeconfigs et les images de disques doivent être conservés hors du dépôt.

## Références techniques

- [Installation de KubeVirt](https://kubevirt.io/user-guide/cluster_admin/installation/)
- [Utilisation et interface de KubeVirt](https://kubevirt.io/user-guide/user_workloads/basic_use/)
- [Documentation Longhorn](https://longhorn.io/docs/)
- [Migration KubeVirt](https://kubevirt.io/user-guide/compute/live_migration/)
