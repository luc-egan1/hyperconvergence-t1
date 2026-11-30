# V2 — Interface graphique

Branche : `v2-gui`. Jalon : `v2.0.0`.

Le socle CLI de la v1 est conserve. KubeVirt Manager 1.5.4 est installe et les fonctions d'administration de la VM existante ont ete validees. Voir [GUI.md](GUI.md) et [VALIDATION-GUI.md](VALIDATION-GUI.md).

## Objectif

Disposer d'une interface utilisable depuis le PC Windows pour consulter les VM et leurs ressources, les demarrer et les arreter, et demontrer leur gestion sur le cluster existant.

## Etapes

- [x] Installer KubeVirt Manager 1.5.4 et tester les actions sur le cluster actuel.
- [x] Definir l'acces navigateur par tunnel SSH authentifie.
- [x] Verifier l'acces depuis Windows.
- [x] Afficher la VM Debian, son noeud, 1 vCPU, 1Gi et son etat.
- [x] Tester demarrage et arret depuis l'interface, puis verifier SSH et les donnees.
- [x] Afficher la console noVNC de Debian.
- [x] Inspecter le formulaire de creation et enregistrer le catalogue Debian.
- [x] Documenter les actions disponibles et conserver le deplacement a froid en CLI.
- [x] Executer le role Ansible GUI et actualiser DAT, DEX et preuves.
- [ ] Creer une VM neuve depuis le formulaire et tester son cycle complet.
- [ ] Tester une modification effective des ressources depuis Config.

## Suivi

Chaque changement fait l'objet d'un commit descriptif. Le jalon v2.0.0 couvre les fonctions testees de la VM existante ; les extensions encore a valider restent listees ci-dessus. La migration a chaud, le SSO et Prometheus ne sont pas inclus.
