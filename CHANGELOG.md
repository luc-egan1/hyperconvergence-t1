# Historique des versions

## v2.0.0 — 30 novembre 2026

- KubeVirt Manager 1.5.4 installe, service interne et tunnel SSH local Windows.
- Scripts Open-Gui.ps1 et Close-Gui.ps1 pour ouvrir et fermer l'acces navigateur.
- VM Debian et disque integres par labels ; topologie CPU explicite pour l'affichage.
- Consultation, arret/demarrage et console noVNC verifies dans le navigateur ; fichier temoin conserve.
- Playbook Ansible gui.yml execute avec succes ; manifeste officiel et SHA-256 conserves dans le projet.
- Catalogue d'image Debian, procedure d'utilisation et compte rendu de validation ajoutes.

Limites : creation complete d'une VM neuve par formulaire encore a tester, deplacement a froid conserve en CLI, pas de Prometheus, pas de SSO par utilisateur. Voir [la validation GUI](docs/VALIDATION-GUI.md).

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
- La branche `v2-gui` conserve l'etape d'ajout de l'interface graphique.
- Le jalon v2.0.0 correspond a l'installation et aux fonctions effectivement validees du GUI.
