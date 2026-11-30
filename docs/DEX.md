# Dossier d'exploitation — VIRT-07

Version v2.0.0 du 30 novembre 2026. Cette procedure decrit le laboratoire realise, son installation et son exploitation en CLI et GUI. Le schema et les choix sont dans le [DAT](DAT.md). Les resultats effectivement observes sont separes des procedures de reconstruction.

## 1. Preparation du laboratoire

Creer trois VM Debian 13 amd64 dans VMware Workstation avec les ressources du DAT. Utiliser un disque systeme de 40 Gio et un second disque de donnees de 80 Gio. Installer Debian sur le disque de 40 Gio et GRUB sur ce meme disque systeme. Le nom sda/sdb peut varier ; se fier a la taille et au controleur.

Selectionner le reseau **VMnet8 NAT** sur chaque VM. Activer l'exposition AMD-V/VT-x dans les processeurs, VM completement arretee. Apres installation, deconnecter l'ISO pour eviter de relancer l'installateur. Si un ecran noir apparait apres l'installation, verifier d'abord que le disque systeme est choisi au boot et que GRUB y est installe.

Sur le PC de ce laboratoire, Hyper-V etait incompatible avec la virtualisation imbriquee VMware. Le lancement de l'hyperviseur Windows a ete desactive puis Windows redemarre. Cette observation est propre au laboratoire ; ne pas reactiver Hyper-V/WSL2 pendant les tests KVM sans revalider la compatibilite.

Creer l'utilisateur `hciadmin` dans Debian, installer SSH et sudo si necessaire. Depuis la console root Debian :

```bash
apt update
apt install -y openssh-server sudo python3 curl ca-certificates
usermod -aG sudo hciadmin
systemctl enable --now ssh
```

Ouvrir une nouvelle session apres le changement de groupe. Verifier `sudo -v` avec le mot de passe de hciadmin. Aucun mot de passe n'est fourni par ce depot.

## 2. Adresses fixes

Configurer chaque VM depuis sa console VMware. Exemple `/etc/network/interfaces` sur hci01 :

```text
source /etc/network/interfaces.d/*
auto lo
iface lo inet loopback

auto ens33
iface ens33 inet static
    address 192.168.238.10/24
    gateway 192.168.238.2
```

Remplacer l'adresse par `.11` sur hci02 et `.12` sur hci03. Dans le laboratoire, le DNS a ete configure avec `nameserver 192.168.238.2` dans `/etc/resolv.conf` et `/etc/resolv.conf.head`. Si le nouveau Debian utilise resolvconf ou un autre gestionnaire DNS, configurer la persistance dans ce gestionnaire plutot que de supposer que le fichier sera conserve.

Redemarrer le noeud depuis la console, puis verifier :

```bash
hostname
ip -br address
ip route
getent hosts deb.debian.org
grep -Eoc '(vmx|svm)' /proc/cpuinfo
ls -l /dev/kvm
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS
```

L'IP fixe, la route par defaut et la resolution doivent fonctionner. Le nombre d'occurrences vmx/svm doit etre non nul et `/dev/kvm` present. Le disque de donnees doit etre distinct de `/`.

## 3. Acces SSH et controleur Ansible

Depuis Windows :

```powershell
ssh hciadmin@192.168.238.10
ssh hciadmin@192.168.238.11
ssh hciadmin@192.168.238.12
```

Verifier les empreintes des cles hote lors du premier acces. Le script `setup-ssh.ps1` ajoute la cle publique Windows existante `~/.ssh/id_ed25519.pub`, sans copier la cle privee. Il demande les mots de passe dans le terminal si les cles ne sont pas encore autorisees. La configuration realisee a ete verifiee par connexions en mode BatchMode vers les trois noeuds.

Le controleur Ansible fonctionne sur hci01. Copier les fichiers du projet vers `~/hci/project`, puis suivre [ansible/README.md](../ansible/README.md) pour le bootstrap Python, la cle d'automatisation et les commandes. Le script `setup-ansible-access.ps1` utilise l'acces Windows pour autoriser la cle publique du controleur sur les workers.

## 4. Installation du cluster avec Ansible

Depuis hci01, utilisateur hciadmin :

```bash
cd ~/hci/project/ansible
source ~/hci/ansible-venv/bin/activate
ansible-inventory -i inventory.yml -i inventory.controller.yml --graph
ansible-playbook -i inventory.yml -i inventory.controller.yml site.yml --syntax-check
```

Sur trois noeuds neufs, inspecter d'abord le disque de 80 Gio :

```bash
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS \
  /dev/disk/by-path/pci-0000:00:10.0-scsi-0:0:1:0
```

Le playbook refuse un disque partitionne, un autre filesystem ou un disque monte ailleurs. L'initialisation est desactivee par defaut. Pour des disques neufs et vides verifies :

```bash
ansible-playbook -i inventory.yml -i inventory.controller.yml site.yml -K \
  -e allow_format_empty_data_disk=true
```

Un disque ext4 existant est conserve et monte par UUID. Un jeton court est genere pour chaque worker neuf, masque dans les logs. Les fichiers d'identite kubeadm existants empechent une nouvelle initialisation ou un nouveau join. Les roles n'effectuent pas de reset du cluster.

Ordre effectif :

1. Paquets, swap, modules, sysctls et containerd sur les noeuds, un par un.
2. Verification et montage des disques de donnees.
3. Initialisation de hci01 et installation du kubeconfig pour hciadmin.
4. Installation de Flannel.
5. Join de hci02 et hci03.
6. Attente des noeuds Ready, installation initiale de Longhorn, KubeVirt et CDI.

Les parametres `SystemdCgroup = true` et `bin_dir = "/opt/cni/bin"` sont appliques dans containerd. Le service iscsid et le module iscsi_tcp sont necessaires aux volumes Longhorn. Les versions principales et le chemin du disque sont centralises dans `ansible/group_vars/all.yml`.

La syntaxe du playbook et l'audit du cluster actuel ont un niveau de validation distinct de la reconstruction sur noeuds vierges : consulter [VALIDATION-ANSIBLE.md](VALIDATION-ANSIBLE.md).

## 5. Controles apres installation

Sur hci01 avec hciadmin :

```bash
kubectl get nodes -o wide
kubectl get pods -A -o wide
kubectl get kubevirt -n kubevirt
kubectl get cdi
kubectl get nodes \
  -o custom-columns='NODE:.metadata.name,KVM:.status.allocatable.devices\.kubevirt\.io/kvm'
```

Les trois noeuds doivent etre Ready, les composants disponibles et KVM annonce sur chacun. La valeur `1k` observee est une ressource logique du device plugin, pas une capacite de 1 000 VM.

Sur chaque noeud :

```bash
findmnt /var/lib/longhorn
systemctl is-active containerd kubelet iscsid chrony
/usr/sbin/swapon --show
```

Lancer l'audit Ansible :

```bash
cd ~/hci/project/ansible
source ~/hci/ansible-venv/bin/activate
ansible-playbook -i inventory.yml -i inventory.controller.yml audit.yml
```

L'audit est sans become et ne modifie pas la configuration du cluster. Il verifie OS/adresses/KVM/services/swap/forwarding/montage/CNI/cgroup, puis Kubernetes, Flannel, Longhorn, KubeVirt et CDI. Il affiche la VM si elle existe. Les fichiers temporaires normaux d'Ansible peuvent etre crees dans le compte utilisateur.

## 6. Creation et utilisation de la premiere VM

Depuis Windows, dossier du projet :

```powershell
.\create-demo.ps1
```

Le script remplit la cle publique dans `debian-demo.yaml`, conserve le manifeste effectif sur hci01 puis l'applique. Il cree le namespace hci-demo, le DataVolume debian-demo-root, la VM debian-demo et son service SSH. Le demarrage initial est cible sur hci02. Le disque de 8 Gio est importe depuis l'image officielle Debian 13 genericcloud. Le compte invite est `debian` et n'a pas de mot de passe SSH.

L'image est actuellement referencee par une URL `latest`. Les manifests des composants sont versions, mais une reproduction strictement identique du disque necessite de remplacer cette URL par une reference datee et de conserver sa somme de controle avant le rendu final.

Sur hci01 :

```bash
kubectl get dv,vm,vmi,pvc,pods -n hci-demo -o wide
kubectl wait --for=condition=Ready dv/debian-demo-root -n hci-demo --timeout=300s
# Lorsque le VMI existe :
kubectl wait --for=condition=Ready vmi/debian-demo -n hci-demo --timeout=240s
```

Depuis Windows :

```powershell
ssh -p 30222 debian@192.168.238.10
```

Pour creer plusieurs VM, changer le nom de la VM, du PVC, les labels/selecteurs, le NodePort et l'adresse MAC. Un meme PVC RWO n'est pas un modele a partager entre plusieurs VM.

## 7. Arret, demarrage et deplacement a froid

Voir les commandes completes dans [EXPLOITATION.md](../EXPLOITATION.md). Le script sur hci01 s'utilise ainsi :

```bash
bash ~/hci/scripts/cold-migrate.sh hci02
bash ~/hci/scripts/cold-migrate.sh hci03
```

Verifier avant le test que les volumes Longhorn sont sains. Le script attend l'arret du VMI avant de changer de noeud puis attend Ready et AgentConnected. Si l'attente d'arret echoue, il ne poursuit pas le changement de placement. Il n'effectue ni suppression du PVC ni extinction forcee.

La verification finale se fait dans l'invite : contenu et SHA-256 du fichier temoin identiques, machine-id identique, boot-id different, SSH revenu. Le test observe est documente dans [VALIDATION.md](../VALIDATION.md).

## 8. Depannage

| Symptome | Diagnostic et action |
| --- | --- |
| SSH root refuse | Utiliser hciadmin, puis sudo ; ne pas supposer que le mot de passe root est un mot de passe SSH autorise |
| Commandes de paquets refusees | Verifier le prompt et utiliser sudo ou une vraie session root |
| kubectl tente localhost:8080 | Session sans kubeconfig ; utiliser hciadmin sur hci01 |
| Noeud absent apres join | Executer join sur le worker voulu, avec privilege root ; verifier ensuite sur hci01 |
| /dev/kvm absent | Eteindre le guest, activer la virtualisation imbriquee, redemarrer et controler les flags CPU |
| CoreDNS ContainerCreating, plugin flannel introuvable | Comparer le chemin CNI containerd avec /opt/cni/bin ; corriger puis redemarrer containerd en maintenance |
| Webhook Longhorn joignable seulement depuis son noeud | Tester les IP pod/service depuis plusieurs noeuds et controler Flannel ; un rollout restart du DaemonSet Flannel a resolu le cas observe |
| CRD trop grande pour l'annotation | Installer la CRD avec server-side apply ; ne pas forcer tous les conflits sans examiner le champ concerne |
| CDI Block permission denied | Le cas realise utilise Filesystem ; pour Block, etudier les droits des devices dans containerd avant de modifier tous les noeuds |
| VM Running mais SSH absent apres deplacement | Verifier IP guest, agent et console ; conserver une MAC explicite correspondant au netplan genere |
| Alerte CD-ROM dans findmnt --verify | Distinguer une alerte sur media absent d'une erreur du montage Longhorn |

Commandes de diagnostic utiles :

```bash
kubectl get events -n hci-demo --sort-by=.lastTimestamp
kubectl describe vmi debian-demo -n hci-demo
kubectl logs -n hci-demo -l app=debian-demo -c guest-console-log --tail=80
kubectl get pods -n longhorn-system -o wide
kubectl get volumes.longhorn.io -n longhorn-system
```

## 9. Suspension, reprise et sauvegarde

Pour une interruption planifiee, arreter proprement les VM de travail, puis les noeuds. Si une suspension VMware est utilisee, reprendre les trois noeuds et attendre la synchronisation horaire et la disponibilite avant les tests. Ne pas traiter des snapshots independants des trois noeuds comme une sauvegarde coherente du cluster.

Apres reprise, controler `chronyc tracking`, `kubectl get nodes`, l'audit Ansible, les montages et la sante Longhorn. Ne jamais reformater les disques a la reprise. La sauvegarde hors cluster et sa restauration ne sont pas encore mises en place ; elles restent un point a traiter dans une evolution de production.

## 10. Etat de livraison

La VM, le stockage replique et le deplacement a froid sont valides. Les playbooks et leur audit sont fournis, avec leur niveau de test explicite. KubeVirt Manager 1.5.4 est installe et ses actions de consultation, arret/demarrage et console sont validees. Les documents actuels sont en Markdown dans le projet et peuvent etre exportes pour le rendu final.

## 11. Interface graphique

Depuis Windows, executer `Open-Gui.ps1` et ouvrir **http://127.0.0.1:18080**. Pour fermer uniquement le tunnel, executer `Close-Gui.ps1`. Les VM ne sont pas arretees par la fermeture du tunnel.

Sur hci01, la reinstallation du GUI utilise le playbook dedie, sans sudo :

```bash
cd ~/hci/project/ansible
source ~/hci/ansible-venv/bin/activate
ansible-playbook -i inventory.yml -i inventory.controller.yml gui.yml
```

Voir [GUI.md](GUI.md) pour les commandes, les labels, le catalogue, les limites et [VALIDATION-GUI.md](VALIDATION-GUI.md) pour les tests realises. L'action Live Migrate du GUI ne remplace pas le script de migration a froid du POC.
