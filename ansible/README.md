# Automatisation du laboratoire HCI

Ces playbooks reprennent la configuration du cluster Debian 13 valide le 30 novembre 2026. `site.yml` prepare les noeuds, initialise le premier control plane, joint les workers puis installe Flannel, Longhorn, KubeVirt et CDI. `audit.yml` controle le cluster existant sans modifier sa configuration.

La v2 ajoute `gui.yml` et le role gui pour KubeVirt Manager 1.5.4. Ce playbook a ete execute et valide sur le cluster actif, independamment de site.yml. Voir [GUI.md](../docs/GUI.md).

## Poste de controle

Le controleur est **hci01**, utilisateur `hciadmin`, avec Ansible dans `/home/hciadmin/hci/ansible-venv`. Le projet est copie dans `/home/hciadmin/hci/project`. Le controleur peut aussi etre un Linux dedie ; dans ce cas, ne pas charger l'overlay `inventory.controller.yml`.

L'execution native d'Ansible sur Windows n'est pas utilisee. WSL2 et Docker Desktop ne sont pas disponibles dans la configuration Windows actuelle, Hyper-V etant desactive pour la virtualisation imbriquee VMware.

Pour reconstruire le controleur depuis une copie du projet :

```bash
cd ~/hci/project/ansible
bash bootstrap-controller.sh
source ~/hci/ansible-venv/bin/activate
```

Ansible Core est fige a **2.20.12**, collection `ansible.posix` a **2.2.2**. La cle privee dediee reste dans `~/.ssh/hci_ansible_ed25519` sur hci01. Elle n'est pas dans le depot. Sa cle publique est autorisee sur les workers uniquement depuis l'adresse 192.168.238.10, sans redirection d'agent, de ports, X11 ni pseudo-terminal.

Le script Windows `setup-ansible-access.ps1` installe cette cle publique via l'acces SSH Windows deja fonctionnel et reprend les cles hote deja approuvees. Sur une nouvelle installation, etablir d'abord cet acces avec `setup-ssh.ps1`, puis executer le bootstrap du controleur et `setup-ansible-access.ps1`.

## Prerequis avant site.yml

- Trois VM Debian 13 amd64 installees, comptes hciadmin existants et droits sudo fonctionnels.
- Noms hci01, hci02, hci03 et adresses statiques deja configures selon l'inventaire.
- SSH, Python 3, sudo et acces Internet/DNS disponibles ; synchronisation horaire necessaire au telechargement HTTPS.
- `/dev/kvm` present sur chaque noeud apres activation de la virtualisation imbriquee.
- Disque systeme de 40 Gio et **autre disque de 80 Gio** sur le chemin par defaut. Adapter `data_device` si le controleur virtuel differe.
- Connexion du controleur vers les noeuds par cle ; verification des cles hote active.

La creation des VM VMware, l'installation Debian et le premier adressage reseau restent des etapes de bootstrap documentees dans [DEX.md](../docs/DEX.md). `site.yml` ne reconfigure pas l'adresse de l'interface d'administration pendant une session SSH.

## Commandes sur hci01

```bash
cd ~/hci/project/ansible
source ~/hci/ansible-venv/bin/activate

# Inventaire et validation sans deploiement
ansible-inventory -i inventory.yml -i inventory.controller.yml --graph
ansible-playbook -i inventory.yml -i inventory.controller.yml site.yml --syntax-check
ansible-playbook -i inventory.yml -i inventory.controller.yml audit.yml

# Interface graphique, apres le socle
ansible-playbook -i inventory.yml -i inventory.controller.yml gui.yml

# Reproduction sur des noeuds neufs, apres inspection physique des disques
ansible-playbook -i inventory.yml -i inventory.controller.yml site.yml -K \
  -e allow_format_empty_data_disk=true

# Un disque ext4 deja prepare ne demande pas le drapeau de formatage
ansible-playbook -i inventory.yml -i inventory.controller.yml site.yml -K
```

`-K` demande le mot de passe sudo de hciadmin dans le terminal. Il n'est ni inscrit dans l'inventaire ni conserve dans les fichiers. Si les mots de passe different selon les noeuds, utiliser un inventaire local avec Ansible Vault ou executer les phases avec une configuration d'elevation adaptee. Ne pas enregistrer de mot de passe en clair dans le depot.

Pour un controleur Linux externe, definir sa cle privee dans un inventaire local et utiliser seulement `-i inventory.yml -i inventory.local.yml`. L'overlay controller rend hci01 local et ne convient pas a un autre poste.

## Comportement des roles

| Role | Responsabilite |
| --- | --- |
| node | Debian/KVM, paquets, modules, swap, sysctls, runtime, depot et versions Kubernetes, services |
| storage | Verifier le disque dedie, initialiser seulement un disque vide autorise, monter ext4 par UUID |
| control_plane | kubeadm init seulement en absence d'admin.conf, kubeconfig local, autorisation workloads dans le lab |
| addons | Installer initialement les composants absents et attendre leur disponibilite |
| gui | Installer KubeVirt Manager depuis le manifeste verifie, catalogue Debian et endpoint interne |

Les workers ne sont joints qu'en absence de `/etc/kubernetes/kubelet.conf`. Le jeton est genere avec une duree de vie de 30 minutes et masque dans les sorties. Aucun `kubeadm reset`, effacement de disque ou remplacement force des proprietaires Kubernetes n'est inclus.

Le stockage exige un disque entier de 80 Gio sans partitions, avec aucun montage autre que `/var/lib/longhorn`. Les signatures sont inspectees avant une creation de filesystem. Un ext4 existant est conserve. Le formatage n'utilise pas `-F` et est desactive par defaut.

Les composants Kubernetes deja installes sont conserves par les roles d'addons ; ce playbook sert a l'installation initiale, pas a l'upgrade ou a la reconciliation complete de leur configuration. Les changements de runtime sont serialises et appliques seulement lorsqu'une modification de fichier les demande. Pour un cluster en production, une maintenance avec evacuation des workloads serait necessaire.

## VM de demonstration

La creation de la VM et le test de deplacement restent des actions explicites, separees de l'installation du cluster :

```powershell
# Depuis Windows, dans le dossier du projet
.\create-demo.ps1
```

Le manifeste `../debian-demo.yaml` doit recevoir la cle publique via ce script. Ne pas l'appliquer avec le texte `REPLACE_WITH_PUBLIC_KEY` intact. Sur hci01, le manifeste effectif se trouve dans `~/hci/manifests/debian-demo.yaml`. La procedure d'utilisation est dans [EXPLOITATION.md](../EXPLOITATION.md).

## Niveau de validation

Les resultats precis des controles sont consignes dans [VALIDATION-ANSIBLE.md](../docs/VALIDATION-ANSIBLE.md). La syntaxe et l'audit du cluster existant peuvent etre valides sans rejouer l'installation. La reconstruction complete depuis trois Debian vierges doit etre testee sur un laboratoire distinct avant de revendiquer une reproduction de bout en bout.
