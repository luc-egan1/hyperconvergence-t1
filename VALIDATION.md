# Validation de la premiere VM et de son deplacement a froid

Test realise le 30 novembre 2026 sur le laboratoire VMware Workstation.

## Resultats observes

| Controle | Resultat |
| --- | --- |
| SSH par cle vers hci01, hci02 et hci03 | Reussi |
| Kubernetes | Trois noeuds Ready |
| KubeVirt v1.10.0 | Deployed, KVM disponible sur les trois noeuds |
| CDI v1.66.1 | Available, composants Running |
| Import Debian 13 | DataVolume debian-demo-root Succeeded, 100 % |
| Demarrage sur hci02 | Running et Ready, SSH fonctionnel |
| Arret puis redemarrage sur hci03 | Running et Ready, SSH fonctionnel |
| Donnees du disque | Fichier temoin identique apres deplacement |
| Agent invite | Actif et connecte |

## Identifiants de preuve

- Namespace : `hci-demo` ; VM : `debian-demo`.
- PVC : `debian-demo-root`.
- PV avant et apres : `pvc-78a596d6-8f14-4601-ac1a-e311bcc13504`.
- Disque : 8 Gio, Longhorn, RWO, Filesystem, trois repliques.
- Fichier invite : `/home/debian/preuve-hci.txt`.
- Date ecrite dans le fichier : `2026-11-30T19:08:07Z`.
- SHA-256 avant et apres : `76cd10f8a19b2c5eb9724a02c042bf10ceb730b6f6aba4d61064ca2ccf492f6f`.
- Machine-id avant et apres : `6f0d27cfeb7d41d3a33662e09be9485e`.
- Boot-id avant le test final sur hci02 : `7b37fe7c-39a8-4965-8f70-498b16bda3d8`.
- Boot-id apres le test final sur hci03 : `de6bca92-6e07-43b8-9a8b-c514ca04eae4`.
- IP du pod apres test : `10.244.2.22` (ephemere). L'acces utilisateur reste le NodePort 30222.

La comparaison automatisee a confirme une empreinte et un machine-id identiques, et un boot-id different. La migration a froid comprend une interruption et un redemarrage ; aucune conservation de RAM ou de processus n'est revendiquee.

## Corrections pendant le test

1. Import Block refuse par les permissions du peripherique dans le conteneur CDI. Le disque encore vide a ete recree en Filesystem, adapte au scenario a froid.
2. Au premier redemarrage, la MAC generee avait change alors que netplan conservait la MAC initiale. La MAC `2e:f8:53:aa:31:ff` est maintenant explicite dans le manifeste. Le test complet hci02 vers hci03 a ensuite ete repete avec succes.

## Rejouer la demonstration

Voir [EXPLOITATION.md](EXPLOITATION.md). Le script est aussi disponible sur hci01 dans `~/hci/scripts/cold-migrate.sh`. La VM reste allumee sur hci03 apres validation.

Les scripts et documents constituent le jalon v1.0.0 du projet. Voir [CHANGELOG.md](CHANGELOG.md) pour le suivi des versions et [docs/VALIDATION-ANSIBLE.md](docs/VALIDATION-ANSIBLE.md) pour les controles Ansible.
