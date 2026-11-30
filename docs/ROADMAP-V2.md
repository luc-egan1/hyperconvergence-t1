# V2 — Interface graphique

Branche : `v2-gui`. Version de travail : `2.0.0-dev`.

Le socle CLI, la VM de demonstration, Longhorn, les playbooks et la documentation de la v1 sont conserves. Cette branche accueille la prochaine etape du projet ; une interface n'est pas encore choisie ou installee.

## Objectif

Disposer d'une interface utilisable depuis le PC Windows pour consulter les VM et leurs ressources, les demarrer et les arreter, et demontrer leur gestion sur le cluster existant.

## Etapes

- [ ] Choisir une interface compatible avec les versions installees de Kubernetes et KubeVirt.
- [ ] Definir l'acces navigateur et son authentification.
- [ ] Installer l'interface et verifier l'acces depuis Windows.
- [ ] Afficher la VM Debian, son noeud, ses ressources et son etat.
- [ ] Tester demarrage et arret depuis l'interface.
- [ ] Verifier les possibilites de creation/import et de placement d'une VM.
- [ ] Documenter les actions disponibles et celles qui restent en CLI.
- [ ] Integrer l'installation au projet et actualiser DAT, DEX et preuves.
- [ ] Verifier que la VM, le stockage et le deplacement a froid restent fonctionnels.
- [ ] Publier le jalon `v2.0.0` apres validation.

## Suivi

Chaque changement fait l'objet d'un commit descriptif. Le tag v2.0.0 ne doit pas annoncer des fonctions non validees. Une fonction absente de l'interface sera signalee dans le DEX plutot que supposee disponible.
