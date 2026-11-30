# Historique des versions

## v2.0.0-dev — en preparation

- Branche `v2-gui` creee depuis le socle CLI valide.
- Selection, installation et validation d'une interface graphique de gestion des VM a realiser.
- Aucun tag v2.0.0 livre pour l'instant ; voir [le plan de validation](docs/ROADMAP-V2.md).

## v1.0.0 — 30 novembre 2026

Premiere version fonctionnelle du laboratoire HCI en CLI.

- Trois noeuds Debian 13, Kubernetes v1.35.10 et Flannel v0.28.10 operationnels.
- Stockage Longhorn v1.13.0 sur trois disques dedies, volumes sains avec trois repliques.
- KubeVirt v1.10.0, CDI v1.66.1 et premiere VM Debian 13.
- Deplacement a froid hci02 vers hci03 valide : meme volume, fichier temoin identique et SSH retabli.
- Adresse MAC explicite pour conserver le reseau de l'invite lors des redemarrages.
- Playbooks Ansible de preparation et d'installation, inventaire et audit sans sudo.
- Controles de syntaxe Ansible reussis ; audit des trois noeuds sans erreur ni changement.
- DAT, DEX, procedures et preuves de validation fournis.

Limites : reconstruction integrale depuis des noeuds vierges encore a tester, image Debian encore referencee par une URL latest, aucune interface graphique validee, aucun test de migration a chaud ou de panne physique du PC.

## Politique de version

- `main` conserve les etapes livrees et validees.
- Chaque progression est conservee par un commit descriptif.
- Un tag `vX.Y.Z` identifie un jalon livre ; il n'est pas deplace ensuite.
- `VERSION` indique la version du contenu de la branche.
- Le travail sur l'interface graphique se poursuit dans `v2-gui`, version `2.0.0-dev`.
- Le tag `v2.0.0` sera cree apres installation et validation du GUI, pas au debut de son developpement.
