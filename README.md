# Emploi du Temps - FSO

Application multiplateforme développée avec **Flutter** pour la consultation et la gestion des emplois du temps de la Faculté des Sciences d'Oujda (FSO)

## Architecture du projet
Le code est structuré en trois dossiers distincts :
* `data`: accès aux données et modèles.
* `domain`: logique métier de l'application.
* `presentation` : écrans et composants visuels.

## Back-end local
Le service Go lit les emplois du temps depuis une feuille Google Sheets et conserve une copie de cache dans SQLite. Les responsables modifient la feuille; l'API est en lecture seule.

Consultez [`backend/README.md`](./backend/README.md) pour configurer la feuille, le compte de service et le lancement local. Aucun fichier de credentials Google ne doit être ajouté au dépôt.

## Aperçu de la maquette version 1 :

<img width="780" height="1688" alt="1 · Profil" src="https://github.com/user-attachments/assets/ff2fd121-95d8-40f5-8b39-c6cb108f867c" />
<img width="780" height="1688" alt="4 · Notifications" src="https://github.com/user-attachments/assets/01745234-2c40-41c1-a037-344bf38c6423" />
<img width="780" height="1688" alt="3 · Détail séance" src="https://github.com/user-attachments/assets/d0c0249c-a6a8-4d97-a860-7243ec13f24c" />
<img width="780" height="1688" alt="2 · Planning" src="https://github.com/user-attachments/assets/87eb77f7-a90b-490f-af06-23f4a18ef274" />




