# Dossier d'architecture technique — VIRT-07

Version v2.0.0 du 30 novembre 2026. Perimetre : POC HCI construit par assemblage de composants sur trois noeuds Debian, avec administration CLI et GUI.

## Objectif et choix

L'objectif est de regrouper calcul, stockage distribue et orchestration pour heberger des VM, les administrer et les deplacer entre noeuds. Le laboratoire doit permettre une installation documentee et des essais reproductibles par un autre groupe.

| Besoin | Composant | Justification dans le POC |
| --- | --- | --- |
| Systeme des noeuds | Debian 13 | Base Linux commune, paquets disponibles, administration explicite |
| Runtime des pods | containerd 1.7.24 | Runtime CRI fourni par Debian ; configuration systemd et CNI connue |
| Orchestration | Kubernetes v1.35.10 via kubeadm | API, scheduling et reconciliation des composants |
| Reseau des pods | Flannel v0.28.10 VXLAN | Reseau inter-noeuds pour les pods et services du lab |
| Calcul virtualise | KubeVirt v1.10.0, QEMU/KVM | VM gerees par l'API Kubernetes, acceleration KVM |
| Stockage distribue | Longhorn v1.13.0 | Volumes persistants et replication sur les trois disques dedies |
| Import des disques | CDI v1.66.1 | Import d'images cloud dans un PVC |
| Automatisation | Ansible Core 2.20.12 | Preparation des noeuds, bootstrap du cluster et audit |
| Interface graphique | KubeVirt Manager 1.5.4 | Consultation et cycle de vie des VM, console navigateur |

VMware Workstation fournit les machines du laboratoire. La solution HCI est installee dans les invites Debian ; le projet ne repose pas sur une distribution HCI integree. Une ancienne piste Proxmox/Ceph/Nutanix existe dans les documents exploratoires, mais ne decrit pas l'architecture realisee.

## Vue d'ensemble

```mermaid
flowchart TB
  PC["PC Windows — 64 Gio RAM\nVMware Workstation Pro"]
  Admin["Administration Windows\nSSH par cle"]
  subgraph Lab["VMnet8 NAT — 192.168.238.0/24"]
    N1["hci01 — .10\n4 vCPU / 12 Gio\nControl plane + workloads\nControleur Ansible"]
    N2["hci02 — .11\n4 vCPU / 8 Gio\nWorker + KVM"]
    N3["hci03 — .12\n4 vCPU / 8 Gio\nWorker + KVM"]
    SDS["Longhorn\n3 disques dedies de 80 Gio\n3 repliques par volume"]
    VM["VM Debian demo\n1 vCPU / 1 Gio / disque 8 Gio\nExecution sur un seul noeud"]
    N1 --- SDS
    N2 --- SDS
    N3 --- SDS
    SDS --- VM
  end
  PC --- Lab
  Admin --> N1
  N1 --> N2
  N1 --> N3
```

Les 12 vCPU declares dans les trois VM sont des ressources virtuelles partageant le CPU physique. Les 28 Gio de RAM attribues aux noeuds laissent de la marge a Windows et VMware. Aucun test de performance ou engagement de capacite de production n'est revendique.

## Dimensionnement et adressage

| Noeud | Adresse | CPU/RAM | Systeme | Donnees |
| --- | --- | --- | --- | --- |
| hci01 | 192.168.238.10/24 | 4 vCPU, 12 Gio | 40 Gio | 80 Gio |
| hci02 | 192.168.238.11/24 | 4 vCPU, 8 Gio | 40 Gio | 80 Gio |
| hci03 | 192.168.238.12/24 | 4 vCPU, 8 Gio | 40 Gio | 80 Gio |

- Interface des noeuds : `ens33` ; passerelle et DNS VMware : `192.168.238.2`.
- Poste Windows sur le reseau VMware : `192.168.238.1`.
- Plage DHCP du laboratoire : `.128` a `.254` ; les trois IP statiques sont en dehors.
- API Kubernetes : `192.168.238.10:6443`.
- Reseau pods : `10.244.0.0/16` ; services : `10.96.0.0/12`.
- Sous-reseaux pods observes : hci01 `10.244.0.0/24`, hci02 `10.244.1.0/24`, hci03 `10.244.2.0/24`.

Les adresses des pods sont ephemeres. L'acces utilisateur a la VM passe par un service NodePort `30222/TCP`, accessible depuis Windows via `192.168.238.10`. Cela ne donne pas une IP VM directement rattachee au reseau physique. L'acces sortant de la VM utilise le binding masquerade KubeVirt et le reseau des pods.

## Stockage

Les disques systeme et donnees sont distincts. Le disque de donnees de chaque noeud utilise le chemin stable `/dev/disk/by-path/pci-0000:00:10.0-scsi-0:0:1:0`. Ses noms `sda`/`sdb` peuvent changer. Le filesystem est ext4 sur le disque entier, monte a `/var/lib/longhorn` par UUID dans fstab.

| Noeud | UUID donnees |
| --- | --- |
| hci01 | 2874bcd5-2c30-4ab9-bedb-f39ddb50f1ef |
| hci02 | c90b036c-e885-4e1f-8b63-926bb899a1b2 |
| hci03 | 9c0f0ef6-dcd8-4ba9-b587-3c5973281b55 |

Les prerequis Longhorn sont `open-iscsi`, `nfs-common`, le module `iscsi_tcp` et le service `iscsid`. La StorageClass `longhorn` utilise le moteur v1 et trois repliques demandees. La VM de demonstration utilise un PVC 8 Gio, RWO, Filesystem. CDI y importe l'image Debian et KubeVirt utilise le disque persistant.

Les 240 Gio de stockage virtuel brut sur les trois noeuds ne representent pas 240 Gio de donnees utiles avec trois repliques. Le plafond theorique avant reserves et metadonnees est de l'ordre d'un disque de 80 Gio ; la capacite reellement planifiable doit etre lue dans Longhorn. Les fichiers VMDK partagent en outre le stockage physique du PC.

## Fonctionnement du deplacement a froid

1. Verifier la sante du volume et du noeud cible.
2. Arreter la VM avec `runStrategy: Halted` et attendre la disparition de son VMI.
3. Modifier le placement dans le template vers le noeud cible.
4. Redemarrer avec `runStrategy: Always` et attendre VM/agent prets.
5. Verifier le noeud obtenu, le meme PVC, l'acces SSH et le fichier temoin.

Longhorn fournit le meme volume apres detachement et rattachement au nouveau noeud. La RAM et les processus ne sont pas conserves : une interruption et un nouveau demarrage sont attendus. La MAC est explicite dans le manifeste pour conserver la configuration netplan de Debian.

## Acces et administration

L'administration SSH utilise `hciadmin` et des cles. La connexion SSH root par mot de passe n'est pas requise. L'elevation de privilege reste via sudo et son mot de passe. Le kubeconfig administrateur est conserve sur hci01, en mode 0600. Les jetons kubeadm sont generes a la demande et ne sont pas dans l'inventaire.

Le controleur Ansible est hci01. Sa cle dediee vers les workers est limitee a l'adresse source de hci01 ; elle reste privee sur ce noeud. Les mots de passe et kubeconfigs ne sont pas versionnes. La VM Debian accepte la cle publique de l'administrateur via cloud-init, sans mot de passe SSH.

Le GUI est un Deployment dans le namespace kubevirt-manager, avec Service ClusterIP sur 8080. Open-Gui.ps1 ouvre un tunnel SSH Windows, lie a 127.0.0.1:18080, vers ce service. L'identite SSH controle l'ouverture du tunnel ; le GUI utilise son ServiceAccount pour les operations Kubernetes. Il n'y a pas de SSO ou d'isolation par utilisateur dans ce modele d'administration du laboratoire. Le manifeste upstream est conserve avec son SHA-256. Les demandes CPU/RAM du GUI sont 100m/128 Mi et ses limites 500m/512 Mi.

Les flux necessaires comprennent SSH TCP 22, API Kubernetes TCP 6443, kubelet TCP 10250, VXLAN Flannel UDP 8472 et le NodePort de demonstration TCP 30222. Les composants Longhorn/KubeVirt/CDI communiquent aussi par le reseau des pods et les services Kubernetes. Cette liste explique les flux du lab ; elle n'est pas une politique de filtrage complete de production.

## Disponibilite, limites et evolution

- Le control plane unique est un point de panne : pas de HA de l'API Kubernetes.
- Tous les noeuds partagent le PC et le stockage physique : pas de tolerance a une panne physique du PC.
- Trois repliques Longhorn sont constatees saines ; un scenario de panne/reconstruction d'un noeud n'a pas encore ete valide.
- Les volumes ne sont pas sauvegardes hors cluster. Replication et sauvegarde ne sont pas equivalentes.
- La migration a chaud, la creation complete d'une VM par formulaire GUI et l'automatisation de VMware/installation Debian ne font pas partie des fonctions actuellement validees.
- La reconstruction integrale par Ansible depuis des noeuds vierges reste a tester sur un laboratoire distinct.

## Preuves et references

Voir [VALIDATION.md](../VALIDATION.md), [VALIDATION-ANSIBLE.md](VALIDATION-ANSIBLE.md) et le [DEX](DEX.md).

- [Kubernetes kubeadm](https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/)
- [KubeVirt : placement des VM](https://kubevirt.io/user-guide/compute/node_assignment/)
- [KubeVirt : strategies de fonctionnement](https://kubevirt.io/user-guide/compute/run_strategies/)
- [Longhorn](https://longhorn.io/docs/)
- [CDI](https://github.com/kubevirt/containerized-data-importer)
- [Ansible](https://docs.ansible.com/projects/ansible/latest/)
