# Interface graphique — KubeVirt Manager

## Acces depuis Windows

L'interface installee est **KubeVirt Manager 1.5.4**, namespace `kubevirt-manager`. Son service reste de type ClusterIP. Le navigateur Windows y accede au travers d'un tunnel SSH authentifie par la cle de hciadmin sur hci01.

Dans PowerShell, depuis le dossier du projet :

```powershell
.\Open-Gui.ps1
```

Ouvrir ensuite **http://127.0.0.1:18080**. Le tunnel tourne en arriere-plan et ecoute seulement sur la boucle locale Windows. Il n'y a pas de mot de passe web supplementaire dans cette configuration : l'acces distant est ouvert par la session SSH. Les utilisateurs et applications du poste Windows doivent etre de confiance.

Pour fermer l'acces navigateur sans arreter les VM :

```powershell
.\Close-Gui.ps1
```

Apres un redemarrage du PC ou une coupure SSH, relancer Open-Gui.ps1. Si le port est occupe par un autre programme, utiliser `-Port 18081`, puis la meme option pour fermer le tunnel. Les journaux et PID sont dans `tmp/`, exclus de Git.

## Fonctions validees

| Action | Resultat |
| --- | --- |
| Dashboard | Trois noeuds visibles |
| Virtual Machines | debian-demo visible dans hci-demo, noeud hci03, 1 vCPU et 1 Gi de RAM |
| Power off | Arret demande dans le navigateur, VM Halted et VMI supprime |
| Power on | Redemarrage demande dans le navigateur, VM Running et agent connecte |
| Console | noVNC connecte, invite de connexion Debian affiche |
| Donnees | Fichier temoin conserve apres arret/demarrage, meme SHA-256 |
| Ansible | gui.yml execute avec succes sur hci01 |

La VM a ete initialisee avec une cle SSH et un compte dont le mot de passe est verrouille. La console affiche Debian, mais un login local par mot de passe n'est pas configure. Pour administrer l'invite :

```powershell
ssh -p 30222 debian@192.168.238.10
```

## Actions courantes

Dans **Virtual Machines**, chercher `debian-demo` puis ouvrir **Actions**. `Power off` arrete la VM et `Power on` la redemarre. Cliquer sur son nom pour consulter Overview, Details, Networking, Disks, Logs, Serial et Console. L'indicateur vert et l'etat `running` confirment l'execution.

`Config` est disponible lorsque la VM est arretee et ouvre les ressources CPU/memoire. Le dialogue a ete inspecte sans modifier ces ressources. Ne pas utiliser **Delete** pour arreter une VM.

Le bouton **Live Migrate** concerne la migration a chaud, qui n'est pas le scenario valide. Le disque actuel est RWO ; conserver la procedure a froid decrite dans [EXPLOITATION.md](../EXPLOITATION.md) et le script `cold-migrate.sh`. Le changement de noeud a froid reste realise en CLI dans cette version.

## Creation et catalogue

Le bouton `+` de Virtual Machines ouvre le formulaire Basic, Metadata, CPU/Memory, Disk, Networking, Cloud-Init, User Data et Init Script. Le formulaire de creation et les choix de disque ont ete inspectes. Une image **Debian 13 genericcloud amd64** est enregistree dans le namespace hci-demo via `gui/images.yaml`.

Pour un essai futur : choisir le namespace hci-demo, un nom unique, le type custom avec 1 socket/1 coeur/1 thread et 1 Gi de memoire, un disque Image Debian 13 de 8 Gio sur `longhorn`, `ReadWriteOnce`, `Filesystem` et bus virtio. Fournir une configuration cloud-init adaptee avec une cle publique et une MAC stable pour permettre les redemarrages. La creation complete d'une nouvelle VM depuis ce formulaire n'a pas ete executee dans cette validation. Le chemin de creation deja valide reste `create-demo.ps1` et le manifeste versionne.

Les menus de metriques avancees, autoscaling et Cluster API ne signifient pas que leurs services sont installes. Prometheus n'est pas deploye dans le POC ; les metriques de consommation avancees ne sont pas validees.

## Reinstaller avec Ansible

Sur hci01, utilisateur hciadmin :

```bash
cd ~/hci/project/ansible
source ~/hci/ansible-venv/bin/activate
ansible-playbook -i inventory.yml -i inventory.controller.yml gui.yml --syntax-check
ansible-playbook -i inventory.yml -i inventory.controller.yml gui.yml
```

Le role copie le manifeste officiel versionne, verifie son SHA-256, l'applique et ajoute demandes/limites de ressources et sondes HTTP. Il attend le rollout, enregistre le catalogue Debian puis verifie le service interne et sa reponse HTTP 200. Les volumes, noeuds et composants du socle ne sont pas reinstallees par ce playbook.

Le manifeste upstream conserve ses entetes Apache-2.0. Reference :

```text
https://github.com/kubevirt-manager/kubevirt-manager/releases/download/v1.5.4/bundled-v1.5.4.yaml
SHA-256 : 1b15ad76a87fffc00f168b31998efe18861544b2b0ff2a2726da751673a533d3
```

Demandes : CPU 100m, RAM 128 Mi. Limites : CPU 500m, RAM 512 Mi. Les permissions API sont celles du manifeste officiel, via le ServiceAccount kubevirt-manager ; elles couvrent notamment les VM, disques et plusieurs ressources d'administration du cluster. Ce GUI est reserve aux administrateurs de confiance du laboratoire. Une separation par utilisateur avec SSO/RBAC n'est pas mise en place.

## Integration des VM existantes

L'interface filtre les ressources gerees par le label `kubevirt-manager.io/managed: "true"`. Ce label a ete ajoute a la VM, au DataVolume et au template du VMI de demonstration ; il est aussi dans le manifeste local pour les nouvelles installations.

La topologie CPU est explicite (`cores: 1`, `sockets: 1`, `threads: 1`) pour eviter un affichage de zero vCPU par le GUI lorsque les valeurs implicites ne sont pas ecrites dans l'objet VM. L'adresse MAC fixe de la v1 est conservee.

## References

- [KubeVirt Manager](https://docs.kubevirt-manager.io/)
- [Release 1.5.4](https://github.com/kubevirt-manager/kubevirt-manager/releases/tag/v1.5.4)
- [Procedure de validation](VALIDATION-GUI.md)
