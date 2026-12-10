import 'package:emploi_du_temps/domain/entities/seance.dart';

const _donneesCours = r'''
Filiere;Semestre;Jour;Heure Debut;Heure Fin;Matiere;Salle/Amphi
Informatique Appliquée (IA);S1;Lundi;08:00;10:00;Algèbre 1;
Informatique Appliquée (IA);S1;Lundi;10:00;12:00;Analyse 1;
Informatique Appliquée (IA);S1;Lundi;12:00;13:00;Amphi F;Amphi F
Informatique Appliquée (IA);S1;Mardi;08:00;10:00;Algorithmique et programmation 1;Amphi A
Informatique Appliquée (IA);S1;Mardi;10:00;12:00;Programmation Python;Amphi B
Informatique Appliquée (IA);S1;Mercredi;08:00;10:00;Architecture et fonctionnement des ordinateurs;
Informatique Appliquée (IA);S1;Mercredi;10:00;12:00;Électronique numérique;
Informatique Appliquée (IA);S1;Mercredi;12:00;13:00;Bloc D;Salle 2
Informatique Appliquée (IA);S1;Samedi;10:00;12:00;MTU SoftSkills;
Informatique Appliquée (IA);S1;Samedi;12:00;13:00;Amphi A;Amphi A
Licence BG-G-S5 GAEM;S5;Mardi;10:00;12:00;Géologie du Maroc I (Cours);
Licence BG-G-S5 GAEM;S5;Mardi;12:00;13:00;Dept: G2;Dept G2
Licence BG-G-S5 GAEM;S5;Mardi;14:00;16:00;Powerskills (Cours TC G2MS/IME);
Licence BG-G-S5 GAEM;S5;Mardi;16:00;18:00;Anglais (Cours TC G2MS/IME);
Licence BG-G-S5 GAEM;S5;Mardi;18:00;19:00;Amphi M;Amphi M
Licence BG-G-S5 GAEM;S5;Mercredi;08:00;10:00;Géomatériaux (Cours TC G2MS);
Licence BG-G-S5 GAEM;S5;Mercredi;10:00;12:00;Géophysique (Cours TC G2MS);
Licence BG-G-S5 GAEM;S5;Mercredi;12:00;13:00;Bloc D;D3
Licence BG-G-S5 GAEM;S5;Jeudi;08:00;10:00;Pétrologie Avancée (Cours TC G2MS);
Licence BG-G-S5 GAEM;S5;Jeudi;10:00;12:00;Géologie du Maroc II (Cours);
Licence BG-G-S5 GAEM;S5;Jeudi;12:00;13:00;Bloc D;D4
BG-B-LBS(S)+ LEE (S5);S5;Lundi;08:00;10:00;B: Croissance et développement des plantes;
BG-B-LBS(S)+ LEE (S5);S5;Lundi;10:00;12:00;B: Immunologie;
BG-B-LBS(S)+ LEE (S5);S5;Lundi;12:00;13:00;Amphi M;Amphi M
BG-B-LBS(S)+ LEE (S5);S5;Mardi;14:00;16:00;A: Systématiques et Biodiversités;
BG-B-LBS(S)+ LEE (S5);S5;Mardi;16:00;18:00;A: Immunologie;
BG-B-LBS(S)+ LEE (S5);S5;Mardi;18:00;19:00;Amphi E;Amphi E
BG-B-LBS(S)+ LEE (S5);S5;Mercredi;08:00;10:00;Biotechnologie Vegetale A&RO-ENV;
BG-B-LBS(S)+ LEE (S5);S5;Mercredi;10:00;12:00;B: Physiologie des Grandes Fonctions;
BG-B-LBS(S)+ LEE (S5);S5;Mercredi;12:00;13:00;Amphi F;Amphi F
BG-B-LBS(S)+ LEE (S5);S5;Mercredi;14:00;16:00;A: Génétique Moléculaire;
BG-B-LBS(S)+ LEE (S5);S5;Mercredi;18:00;19:00;Amphi M;Amphi M
BG-B-LBS(S)+ LEE (S5);S5;Jeudi;08:00;10:00;A: Physiologie des Grandes Fonctions;
BG-B-LBS(S)+ LEE (S5);S5;Jeudi;10:00;12:00;A: Croissance et développement des plantes;
BG-B-LBS(S)+ LEE (S5);S5;Jeudi;12:00;13:00;Amphi F;Amphi F
BG-B-LBS(S)+ LEE (S5);S5;Jeudi;14:00;16:00;B: Génétique Moléculaire;
BG-B-LBS(S)+ LEE (S5);S5;Jeudi;16:00;18:00;B: Systématiques et Biodiversités;
BG-B-LBS(S)+ LEE (S5);S5;Jeudi;18:00;19:00;Amphi M;Amphi M
BG-B-LBS(S)+ LEE (S5);S5;Samedi;08:00;10:00;A+B Langue étrangère Anglais;Amphi E
BG-B-LBS(S)+ LEE (S5);S5;Samedi;10:00;12:00;A+B SoftSkills;Amphi B
BG-Géologie;S3;Mardi;14:00;16:00;Pétrographie sédimentaire;
BG-Géologie;S3;Mardi;16:00;18:00;Pétrographie magmatique;
BG-Geologie;S3;Mardi;18:00;19:00;STD;STD: C1
BG-Géologie;S3;Mercredi;14:00;16:00;Tectonique globale;
BG-Géologie;S3;Mercredi;16:00;18:00;Pétrologie métamorphique;
BG-Geologie;S3;Mercredi;18:00;19:00;STD;STD: C1
BG-Géologie;S3;Vendredi;08:00;10:00;Hydrogéologie et hydrologie;
BG-Geologie;S3;Vendredi;10:00;12:00;Tectonique analytique;
BG-Geologie;S3;Vendredi;12:00;13:00;STD;STD: C1
BG-Géologie;S3;Vendredi;16:00;18:00;Lang. étrangère: Français;
BG-Geologie;S3;Vendredi;18:00;19:00;Amphi C;Amphi C
BG-B(S3) (Biologie);S3;Lundi;10:00;12:00;A Langues;
BG-B(S3) (Biologie);S3;Lundi;12:00;13:00;Amphi E;Amphi E
BG-B(S3) (Biologie);S3;Lundi;14:00;16:00;B Biostatistique;
BG-B(S3) (Biologie);S3;Lundi;18:00;19:00;Amphi E;Amphi E
BG-B(S3) (Biologie);S3;Mardi;08:00;10:00;A Biostatistique;
BG-B(S3) (Biologie);S3;Mardi;10:00;12:00;A Écologie générale;
BG-B(S3) (Biologie);S3;Mardi;12:00;13:00;Amphi F;Amphi F
BG-B(S3) (Biologie);S3;Mardi;14:00;16:00;B Informatique pour la Biologie;Bloc D D2
BG-B(S3) (Biologie);S3;Mardi;16:00;18:00;B Langues;Bloc D D3
BG-B(S3) (Biologie);S3;Mercredi;08:00;10:00;A Informatique pour la Biologie;
BG-B(S3) (Biologie);S3;Mercredi;10:00;12:00;A Techniques d'analyses;
BG-B(S3) (Biologie);S3;Mercredi;12:00;13:00;Amphi M;Amphi M
BG-B(S3) (Biologie);S3;Mercredi;14:00;16:00;B Microbiologie générale;
BG-B(S3) (Biologie);S3;Mercredi;16:00;18:00;B Biochimie structurale;
BG-B(S3) (Biologie);S3;Mercredi;18:00;19:00;Amphi B;Amphi B
BG-B(S3) (Biologie);S3;Jeudi;08:00;10:00;B Écologie générale;
BG-B(S3) (Biologie);S3;Jeudi;10:00;12:00;B Techniques d'analyses;
BG-B(S3) (Biologie);S3;Jeudi;12:00;13:00;Amphi M;Amphi M
BG-B(S3) (Biologie);S3;Jeudi;14:00;16:00;A Biochimie structurale;
BG-B(S3) (Biologie);S3;Jeudi;16:00;18:00;A Microbiologie generale;
BG-B(S3) (Biologie);S3;Jeudi;18:00;19:00;Amphi E;Amphi E
BG-Biologie-Geologie;S1;Lundi;08:00;09:00;A Histologie et Notion d'embryologie;Amphi C
BG-Biologie-Geologie;S1;Lundi;09:00;10:00;A Atomistique et liaison chimique;Amphi C
BG-Biologie-Géologie;S1;Lundi;10:00;12:00;C Géologie générale;Amphi C
BG-Biologie-Geologie;S1;Lundi;12:00;13:00;C Soft Skills;Amphi C
BG-Biologie-Géologie;S1;Lundi;14:00;16:00;B Géologie générale;Amphi C
BG-Biologie-Geologie;S1;Lundi;16:00;17:00;B Physique 1;Amphi C
BG-Biologie-Géologie;S1;Mardi;12:00;14:00;B Mathématiques;Amphi C
BG-Biologie-Geologie;S1;Mardi;14:00;16:00;B Histologie et Notion d'embryologie;Amphi C
BG-Biologie-Geologie;S1;Mardi;16:00;18:00;C Atomistique et liaison chimique;Amphi C
BG-Biologie-Géologie;S1;Mercredi;08:00;10:00;C Mathématiques;Amphi C
BG-Biologie-Geologie;S1;Mercredi;10:00;12:00;C Histologie et Notion d'embryologie;Amphi C
BG-Biologie-Géologie;S1;Mercredi;12:00;14:00;A Géologie générale;Amphi C
BG-Biologie-Geologie;S1;Mercredi;14:00;15:00;A Physique1;Amphi A
BG-Biologie-Geologie;S1;Mercredi;15:00;17:00;B Biologie cellulaire;Amphi A
BG-Biologie-Geologie;S1;Mercredi;17:00;19:00;B Soft Skills;Amphi A
BG-Biologie-Geologie;S1;Jeudi;12:00;14:00;B Atomistique et liaison chimique;Amphi C
BG-Biologie-Géologie;S1;Jeudi;14:00;16:00;A Mathématiques;Amphi C
BG-Biologie-Geologie;S1;Jeudi;16:00;18:00;A Biologie cellulaire;Amphi C
BG-Biologie-Geologie;S1;Vendredi;08:00;10:00;C Biologie cellulaire;Amphi C
BG-Biologie-Geologie;S1;Vendredi;10:00;12:00;C Physique1;Amphi C
BG-Biologie-Geologie;S1;Vendredi;12:00;13:00;Amphi C;Amphi C
BG-Biologie-Geologie;S1;Vendredi;14:00;16:00;A Soft Skills;
BG-Biologie-Geologie;S1;Vendredi;18:00;19:00;Amphi C;Amphi C
PC-C S5 (Chimie);S5;Lundi;14:00;16:00;Chimie Organique Fonctionnelle;
PC-C S5 (Chimie);S5;Lundi;18:00;19:00;Bloc C;Salle C2
PC-C S5 (Chimie);S5;Mardi;08:00;10:00;Chimie Quantique et Modélisation;
PC-C S5 (Chimie);S5;Mardi;10:00;12:00;Chimie du Solide et méthodes de caractérisation;
PC-C S5 (Chimie);S5;Mardi;12:00;13:00;Bloc C;Salle C3
PC-C S5 (Chimie);S5;Jeudi;14:00;16:00;Electrochimie;
PC-C S5 (Chimie);S5;Jeudi;18:00;19:00;Bloc C;Salle C2
PC-C S5 (Chimie);S5;Vendredi;08:00;10:00;Cinétique Chimique et Catalyse;
PC-C S5 (Chimie);S5;Vendredi;12:00;13:00;Amphi D;Amphi D
PC-C S5 (Chimie);S5;Samedi;08:00;10:00;Langue Anglais;Amphi F
PC-C S5 (Chimie);S5;Samedi;10:00;12:00;SoftSkills;Amphi B
PC-P-S5 (Physique);S5;Lundi;14:00;16:00;Electronique Analogique Avancée;
PC-P-S5 (Physique);S5;Lundi;16:00;18:00;Physique Nucléaire;
PC-P-S5 (Physique);S5;Lundi;18:00;19:00;Amphi B;Amphi B
PC-P-S5 (Physique);S5;Mardi;10:00;12:00;Mécanique Analytique et Vibrations;
PC-P-S5 (Physique);S5;Mardi;12:00;13:00;Amphi C;Amphi C
PC-P-S5 (Physique);S5;Mercredi;14:00;16:00;Physique Statistique;
PC-P-S5 (Physique);S5;Mercredi;16:00;18:00;Mécanique quantique 2;
PC-P-S5 (Physique);S5;Mercredi;18:00;19:00;Amphi C;Amphi C
PC-P-S5 (Physique);S5;Samedi;08:00;10:00;Langue Anglais;Amphi F
PC-P-S5 (Physique);S5;Samedi;10:00;12:00;SoftSkills intelligence artificielle;Amphi B
PC (Chimie);S3;Lundi;08:00;10:00;Chimie Organique générale;
PC (Chimie);S3;Lundi;10:00;12:00;Chimie descriptive I et Diagramme de Phase;
PC (Chimie);S3;Lundi;12:00;13:00;Bloc C;Salle C1
PC (Chimie);S3;Mardi;10:00;12:00;Chimie des électrolytes;
PC (Chimie);S3;Mardi;12:00;13:00;Bloc C;Salle C2
PC (Chimie);S3;Mercredi;08:00;10:00;Algorithme et Programmation Python;Amphi M
PC (Chimie);S3;Mercredi;10:00;12:00;Mathématiques pour la chimie;Bloc C Salle C1
PC (Chimie);S3;Vendredi;08:00;10:00;Électromagnétisme;
PC (Chimie);S3;Vendredi;12:00;13:00;Bloc C;Salle C2
PC (Chimie);S3;Samedi;10:00;12:00;Langue étrangère 1;
PC (Chimie);S3;Samedi;12:00;13:00;Amphi E;Amphi E
PC-P-S3 (Physique);S3;Lundi;08:00;10:00;B Mécanique solide;
PC-P-S3 (Physique);S3;Lundi;10:00;12:00;B Circuits électriques;
PC-P-S3 (Physique);S3;Lundi;12:00;13:00;Amphi B;Amphi B
PC-P-S3 (Physique);S3;Mardi;14:00;16:00;B Chimie Organique générale;
PC-P-S3 (Physique);S3;Mardi;16:00;18:00;B Électromagnétisme;
PC-P-S3 (Physique);S3;Mardi;18:00;19:00;Amphi B;Amphi B
PC-P-S3 (Physique);S3;Mercredi;08:00;10:00;A Électromagnétisme;
PC-P-S3 (Physique);S3;Mercredi;10:00;12:00;A Chimie Organique générale;
PC-P-S3 (Physique);S3;Mercredi;12:00;13:00;Amphi B;Amphi B
PC-P-S3 (Physique);S3;Jeudi;08:00;10:00;B Mathématiques pour la Physique;
PC-P-S3 (Physique);S3;Jeudi;10:00;12:00;B Thermodynamique 2;
PC-P-S3 (Physique);S3;Jeudi;12:00;13:00;Amphi B;Amphi B
PC-P-S3 (Physique);S3;Jeudi;14:00;16:00;A Circuits électriques;
PC-P-S3 (Physique);S3;Jeudi;16:00;18:00;A Mécanique solide;
PC-P-S3 (Physique);S3;Jeudi;18:00;19:00;Amphi B;Amphi B
PC-P-S3 (Physique);S3;Vendredi;14:00;16:00;A Mathématiques pour la Physique;
PC-P-S3 (Physique);S3;Vendredi;16:00;18:00;A Thermodynamique 2;
PC-P-S3 (Physique);S3;Vendredi;18:00;19:00;Amphi B;Amphi B
PC-P-S3 (Physique);S3;Samedi;08:00;10:00;A Langue étrangère 1;
PC-P-S3 (Physique);S3;Samedi;12:00;13:00;Amphi B;Amphi B
PC-P-S3 (Physique);S3;Samedi;14:00;16:00;B Langue étrangère 1;
PC-P-S3 (Physique);S3;Samedi;18:00;19:00;Amphi B;Amphi B
PC (Sections A et B);S1;Lundi;08:00;10:00;B Analyse 1;
PC (Sections A et B);S1;Lundi;10:00;12:00;B Soft Skills Methodologie de Travail Univ.;
PC (Sections A et B);S1;Lundi;12:00;13:00;Amphi A;Amphi A
PC (Sections A et B);S1;Lundi;14:00;16:00;A Thermochimie;
PC (Sections A et B);S1;Lundi;16:00;18:00;A Analyse 1;
PC (Sections A et B);S1;Lundi;18:00;19:00;Amphi A;Amphi A
PC (Sections A et B);S1;Mardi;14:00;16:00;B Thermochimie;
PC (Sections A et B);S1;Mardi;16:00;18:00;B Algèbre 1;
PC (Sections A et B);S1;Mardi;18:00;19:00;Amphi A;Amphi A
PC (Sections A et B);S1;Mercredi;08:00;10:00;B Atomistique;
PC (Sections A et B);S1;Mercredi;10:00;12:00;B Méca.du point;
PC (Sections A et B);S1;Mercredi;12:00;13:00;Amphi A;Amphi A
PC (Sections A et B);S1;Jeudi;08:00;10:00;A Thermodynamique;
PC (Sections A et B);S1;Jeudi;10:00;12:00;A Méca.du point;
PC (Sections A et B);S1;Jeudi;12:00;13:00;Amphi A;Amphi A
PC (Sections A et B);S1;Jeudi;14:00;16:00;B Thermodynamique;
PC (Sections A et B);S1;Jeudi;18:00;19:00;Amphi A;Amphi A
PC (Sections A et B);S1;Vendredi;08:00;10:00;A Atomistique;
PC (Sections A et B);S1;Vendredi;10:00;12:00;A Algèbre 1;
PC (Sections A et B);S1;Vendredi;12:00;13:00;Amphi A;Amphi A
PC (Sections A et B);S1;Samedi;10:00;12:00;A Soft Skills Methodologie de Travail Univ.;
PC (Sections A et B);S1;Samedi;12:00;13:00;Amphi A;Amphi A
Math Info (MI);S5;Lundi;08:00;10:00;Integration;
Math Info (MI);S5;Lundi;12:00;13:00;Bloc D;Salle D12
Math Info (MI);S5;Mardi;14:00;16:00;Calcul Différentiel;
Math Info (MI);S5;Mardi;18:00;19:00;Bloc D;Salle D12
Math Info (MI);S5;Mercredi;10:00;12:00;Topologie;
Math Info (MI);S5;Mercredi;12:00;13:00;Bloc D;Salle D12
Math Info (MI);S5;Vendredi;08:00;10:00;Optimisation;
Math Info (MI);S5;Vendredi;10:00;12:00;Analyse Numérique;
Math Info (MI);S5;Vendredi;12:00;13:00;Bloc D;Salle D12
Math Info (MI);S5;Samedi;08:00;10:00;Langue étrangère 2 Anglais;
Math Info (MI);S5;Samedi;12:00;13:00;Amphi E;Amphi E
Math Info (MI);S5;Samedi;14:00;16:00;Innovation;
Math Info (MI);S5;Samedi;18:00;19:00;Amphi C;Amphi C
MI GI (Genie Informatique);S5;Lundi;14:00;16:00;IHM en JAVA;
MI GI (Genie Informatique);S5;Lundi;16:00;18:00;Python pour IA;
MI GI (Genie Informatique);S5;Lundi;18:00;19:00;Amphi M;Amphi M
MI GI (Génie Informatique);S5;Mardi;16:00;18:00;Théorie des langages et compilation;
MI GI (Genie Informatique);S5;Mardi;18:00;19:00;Amphi F;Amphi F
MI GI (Genie Informatique);S5;Mercredi;08:00;10:00;Programmation Web avec PHP;
MI GI (Genie Informatique);S5;Mercredi;12:00;13:00;Amphi E;Amphi E
MI GI (Génie Informatique);S5;Jeudi;14:00;16:00;Réseaux TCP;
MI GI (Genie Informatique);S5;Jeudi;16:00;18:00;Langue Anglais;
MI GI (Genie Informatique);S5;Jeudi;18:00;19:00;Bloc D;Salle D2
MI GI (Genie Informatique);S5;Samedi;14:00;16:00;Innovation;
MI GI (Genie Informatique);S5;Samedi;18:00;19:00;Amphi C;Amphi C
MI (Maths);S3;Mardi;08:00;10:00;Algèbre 4;
MI (Maths);S3;Mardi;10:00;12:00;Analyse 4;
MI (Maths);S3;Mardi;12:00;13:00;Amphi E;Amphi E
MI (Maths);S3;Mercredi;14:00;16:00;Probabilités & statistiques;
MI (Maths);S3;Mercredi;16:00;18:00;Informatique 3;
MI (Maths);S3;Mercredi;18:00;19:00;Amphi E;Amphi E
MI (Maths);S3;Vendredi;14:00;16:00;Analyse 5;
MI (Maths);S3;Vendredi;16:00;18:00;Mécanique du solide;
MI (Maths);S3;Vendredi;18:00;19:00;Amphi E;Amphi E
MI (Maths);S3;Samedi;08:00;10:00;Langue étrangère 1;
MI (Maths);S3;Samedi;12:00;13:00;Amphi B;Amphi B
MI-GI S3 Genie Informatique;S3;Mardi;08:00;10:00;Programmation Objet UML;Amphi B
MI-GI S3 Genie Informatique;S3;Mardi;10:00;12:00;Programmation Web 1;Bloc D Salle 2
MI-GI S3 Génie Informatique;S3;Mercredi;14:00;16:00;Probabilités & statistiques;
MI-GI S3 Genie Informatique;S3;Mercredi;16:00;18:00;Programmation en langage C;
MI-GI S3 Genie Informatique;S3;Mercredi;18:00;19:00;Amphi E;Amphi E
MI-GI S3 Genie Informatique;S3;Vendredi;08:00;10:00;Architecture ordinateurs;
MI-GI S3 Génie Informatique;S3;Vendredi;10:00;12:00;Système d'exploitation 1;
MI-GI S3 Genie Informatique;S3;Vendredi;12:00;13:00;Amphi F;Amphi F
MI-GI S3 Génie Informatique;S3;Vendredi;16:00;18:00;Langue étrangère 1;
MI-GI S3 Genie Informatique;S3;Vendredi;18:00;19:00;Amphi C;Amphi C
Math Info (MI);S1;Mardi;08:00;10:00;Thermodynamique;Amphi C
Math Info (MI);S1;Mardi;10:00;12:00;Informatique 1;Amphi A
Math Info (MI);S1;Jeudi;08:00;10:00;Analyse 1;
Math Info (MI);S1;Jeudi;10:00;12:00;Algèbre 1;
Math Info (MI);S1;Jeudi;12:00;13:00;Amphi C;Amphi C
Math Info (MI);S1;Vendredi;14:00;16:00;Mécanique du point;
Math Info (MI);S1;Vendredi;16:00;18:00;Algèbre 2;
Math Info (MI);S1;Vendredi;18:00;19:00;Amphi A;Amphi A
Math Info (MI);S1;Samedi;10:00;12:00;Soft Skills Methodologie de Travail universitaire;
Math Info (MI);S1;Samedi;12:00;13:00;Amphi A;Amphi A
''';

class CoursImporte {
  const CoursImporte({
    required this.filiere,
    required this.semestre,
    required this.groupes,
    required this.jour,
    required this.horaire,
    required this.matiere,
    required this.salle,
    this.type = 'Cours',
  });

  final String filiere;
  final String semestre;
  final List<String> groupes;
  final int jour;
  final String horaire;
  final String matiere;
  final String salle;
  final String type;

  Seance pourGroupe(String groupe) => Seance(
    filiere: filiere,
    semestre: semestre,
    groupe: groupe,
    jour: jour,
    type: type,
    matiere: matiere,
    enseignant: type == 'Cours' ? 'À définir' : 'Professeur fictif',
    horaire: horaire,
    salle: salle.isEmpty ? 'Salle non précisée' : salle,
  );
}

class CoursImportes {
  static const _debutStandardParDebutSource = {
    '08:00': '08:15',
    '09:00': '10:00',
    '10:00': '10:00',
    '12:00': '11:45',
    '14:00': '14:15',
    '15:00': '16:00',
    '16:00': '16:00',
    '17:00': '17:45',
    '18:00': '17:45',
  };

  static const _jours = {
    'Lundi': 0,
    'Mardi': 1,
    'Mercredi': 2,
    'Jeudi': 3,
    'Vendredi': 4,
    'Samedi': 5,
  };

  static final List<CoursImporte> toutes = _charger();

  static String horaireBeta(String heureDebutSource) {
    final debut = _debutStandardParDebutSource[heureDebutSource];
    if (debut == null) {
      throw FormatException('Heure de début inconnue: $heureDebutSource');
    }

    final morceaux = debut.split(':').map(int.parse).toList();
    final finEnMinutes = morceaux[0] * 60 + morceaux[1] + 90;
    final fin =
        '${(finEnMinutes ~/ 60).toString().padLeft(2, '0')}:'
        '${(finEnMinutes % 60).toString().padLeft(2, '0')}';
    return '$debut - $fin';
  }

  static List<CoursImporte> _charger() {
    final lignes = _donneesCours.trim().split(RegExp(r'\r?\n'));
    return lignes
        .skip(1)
        .map((ligne) {
          final colonnes = ligne
              .split(';')
              .map((valeur) => valeur.trim())
              .toList();
          if (colonnes.length != 7) {
            throw FormatException('Ligne de cours invalide: $ligne');
          }
          final jour = _jours[colonnes[2]];
          if (jour == null) {
            throw FormatException('Jour invalide dans la ligne: $ligne');
          }
          final matiereBrute = colonnes[5];
          final prefixeGroupe = RegExp(r'^(A\+B|A|B|C):?\s+(.+)$')
              .firstMatch(matiereBrute);
          final groupe = prefixeGroupe?.group(1);
          final matiere = prefixeGroupe?.group(2)?.trim() ?? matiereBrute;
          final groupes = switch (groupe) {
            'A+B' => const ['A', 'B'],
            'A' => const ['A'],
            'B' => const ['B'],
            'C' => const ['C'],
            _ => const ['Tous'],
          };

          return CoursImporte(
            filiere: _normaliserFiliere(colonnes[0]),
            semestre: colonnes[1],
            groupes: groupes,
            jour: jour,
            horaire: horaireBeta(colonnes[3]),
            matiere: matiere,
            salle: colonnes[6],
          );
        })
        .toList(growable: false);
  }

  static String _normaliserFiliere(String filiere) => switch (filiere) {
    'BG-Geologie' => 'BG-Géologie',
    'BG-Biologie-Geologie' => 'BG-Biologie-Géologie',
    'MI GI (Genie Informatique)' => 'MI GI (Génie Informatique)',
    'MI-GI S3 Genie Informatique' => 'MI-GI S3 Génie Informatique',
    _ => filiere,
  };

  static Map<int, List<Seance>> pour({
    required String filiere,
    required String semestre,
    required String groupe,
  }) {
    final coursSelectionnes = toutes.where(
      (cours) =>
          cours.filiere == filiere &&
          cours.semestre == semestre &&
          (cours.groupes.contains(groupe) || cours.groupes.contains('Tous')),
    );
    if (coursSelectionnes.isEmpty) return const <int, List<Seance>>{};

    final matiereBase = coursSelectionnes
        .firstWhere(
          (cours) => !cours.matiere.startsWith(RegExp(r'Amphi|Bloc|STD')),
          orElse: () => coursSelectionnes.first,
        )
        .matiere;

    final tdTpFictifs = <CoursImporte>[
      CoursImporte(
        filiere: filiere,
        semestre: semestre,
        groupes: [groupe],
        jour: 1,
        horaire: horaireBeta('14:00'),
        matiere: 'TD fictif - $matiereBase',
        salle: 'Salle TD fictive',
        type: 'TD',
      ),
      CoursImporte(
        filiere: filiere,
        semestre: semestre,
        groupes: [groupe],
        jour: 3,
        horaire: horaireBeta('14:00'),
        matiere: 'TP fictif - $matiereBase',
        salle: 'Labo TP fictif',
        type: 'TP',
      ),
    ];

    final seances = <Seance>[
      ...coursSelectionnes.map((cours) => cours.pourGroupe(groupe)),
      ...tdTpFictifs.map((cours) => cours.pourGroupe(groupe)),
    ];
    final parJour = <int, List<Seance>>{};
    for (final seance in seances) {
      parJour.putIfAbsent(seance.jour!, () => []).add(seance);
    }
    for (final seancesDuJour in parJour.values) {
      seancesDuJour.sort((a, b) => a.horaire.compareTo(b.horaire));
    }
    return parJour;
  }
}
