# Validation Ansible — 30 novembre 2026

## Livrables

- Inventaire des trois noeuds et overlay pour execution du controleur sur hci01.
- Variables centralisees pour les versions, reseaux, disque et options du laboratoire.
- `site.yml` et roles node, storage, control_plane, addons.
- `audit.yml` en lecture seule, sans sudo.
- Bootstrap isole du controleur et script d'installation de sa cle publique.
- Documentation d'installation, d'exploitation et d'architecture.

## Tests executes

Controleur : hci01, compte hciadmin, Python 3.13.5, Ansible Core **2.20.12**, collection **ansible.posix 2.2.2**. La cle privee d'automatisation est conservee sur hci01 ; seuls les workers acceptent sa cle publique, depuis l'IP de hci01.

Commandes lancees depuis `~/hci/project/ansible` :

```bash
ansible-inventory -i inventory.yml -i inventory.controller.yml --graph
ansible-playbook -i inventory.yml -i inventory.controller.yml site.yml --syntax-check
ansible-playbook -i inventory.yml -i inventory.controller.yml audit.yml --syntax-check
ansible-playbook -i inventory.yml -i inventory.controller.yml audit.yml
```

L'inventaire et les deux controles de syntaxe ont reussi. Apres correction du chemin absolu de swapon et de l'acces aux tableaux JSON, l'audit complet a reussi :

```text
PLAY RECAP
hci01 : ok=25 changed=0 unreachable=0 failed=0 skipped=0 rescued=0 ignored=0
hci02 : ok=17 changed=0 unreachable=0 failed=0 skipped=0 rescued=0 ignored=0
hci03 : ok=17 changed=0 unreachable=0 failed=0 skipped=0 rescued=0 ignored=0
```

Controles reussis : Debian/adresse IP, presence de KVM, services containerd/kubelet/chrony/iscsid actifs, swap inactif, forwarding IPv4 actif, montage ext4 du bon disque Longhorn, configuration CNI/cgroup, paquets installes, trois noeuds Kubernetes Ready avec KVM, disponibilite KubeVirt/CDI/Flannel/Longhorn/CSI, volumes sains avec trois repliques.

La VM debian-demo est restee Running et Ready sur hci03 pendant cet audit. Aucun changement de configuration des noeuds ou du cluster n'a ete applique par `audit.yml`. L'installation du controleur Python et de sa cle SSH constitue la preparation de l'outillage, distincte de l'audit.

## Ce qui n'a pas ete execute

`site.yml` n'a pas ete rejoue avec elevation de privilege sur le cluster actif. Sa verification de syntaxe ne prouve pas une reconstruction de bout en bout, ni l'idempotence de toutes ses taches. Le formatage conditionnel, kubeadm init/join et l'installation initiale des composants doivent encore etre testes sur trois Debian vierges dans un laboratoire distinct.

Le playbook preserve les identites kubeadm existantes et les composants deja installes. Il ne realise pas les upgrades, la gestion automatique des adresses VMware, la creation des VM VMware, une politique de sauvegarde ou le deploiement de l'interface graphique.

L'URL de l'image Debian de demonstration est encore `latest` : l'installation de la VM est fonctionnelle mais sa reproductibilite binaire exacte reste a figer par image datee et somme de controle.
