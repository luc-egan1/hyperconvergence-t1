# Validation du GUI — 30 novembre 2026

## Etat valide

KubeVirt Manager **1.5.4** est installe sur le cluster existant. Le Deployment possede une replique disponible et le service reste ClusterIP sur le port 8080. Le tunnel SSH Windows permet un acces HTTP 200 sur `http://127.0.0.1:18080`.

## Tests effectues dans le navigateur

1. Dashboard charge et trois noeuds detectes.
2. VM `hci-demo/debian-demo` affichee sur hci03.
3. Topologie CPU rendue explicite, affichage confirme de 1 vCPU et 1Gi.
4. Action **Power off** : message `Stopped: debian-demo`, puis controle Kubernetes de l'etat Halted et de l'absence de VMI.
5. Action **Power on** : message `Started: debian-demo`, puis VMI Ready et AgentConnected. Details affiche `Running: true` et `Status: running`.
6. Console noVNC ouverte : ecran `Debian GNU/Linux 13 debian-demo tty1` et invite `debian-demo login:` visibles.
7. Formulaire de creation et options de disque inspectes sans creer une seconde VM.
8. Dialogue Config inspecte sur la VM arretee : sockets, coeurs, threads et memoire disponibles. Dialogue ferme sans changement et VM remise en marche.

## Verification des donnees

Une connexion SSH a l'invite apres l'arret/demarrage graphique a confirme :

- agent qemu-guest-agent actif et cloud-init termine ;
- fichier `/home/debian/preuve-hci.txt` toujours present ;
- SHA-256 `76cd10f8a19b2c5eb9724a02c042bf10ceb730b6f6aba4d61064ca2ccf492f6f` ;
- machine-id `6f0d27cfeb7d41d3a33662e09be9485e` identique a la v1.

Le PVC reste `debian-demo-root`, PV `pvc-78a596d6-8f14-4601-ac1a-e311bcc13504`, 8 Gio, Longhorn, RWO, Filesystem.

## Ansible

`gui.yml --syntax-check` a reussi. Le playbook `gui.yml` a ensuite ete execute sur hci01 :

```text
hci01 : ok=17 changed=7 unreachable=0 failed=0 skipped=0 rescued=0 ignored=0
```

Les changements correspondent aux fichiers, permissions du repertoire de manifests, application des ressources et catalogue d'images. Le role a confirme le digest du manifeste et la reponse HTTP 200 du GUI. Le playbook complet de reconstruction du socle n'a pas ete relance.

## Limites du test

La creation d'une VM neuve via le formulaire, la modification effective des ressources, l'authentification locale dans la console, les metriques Prometheus et la migration a chaud ne sont pas valides. Le deplacement a froid conserve sa procedure CLI validee en v1. L'image du catalogue Debian utilise encore latest.

Cette livraison v2 valide l'administration graphique de la VM existante et son acces console, avec une installation Ansible du GUI. Elle ne revendique pas l'activation de tous les menus de l'application.
