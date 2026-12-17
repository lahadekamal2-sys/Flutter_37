#!/usr/bin/env python3
"""Génère assets/data/seed.json : jeu de départ de démonstration (Flutter_37).

Déterministe : relancer le script produit exactement le même fichier.
Les données sont réalistes mais NON officielles ; elles se remplacent par les
vraies données (voir docs/remplacer-les-donnees.md).

    python3 tool/generer_seed.py
"""
import json
import pathlib
import sys

CRENEAUX = [
    "08:15 - 09:45",
    "10:00 - 11:45",
    "14:15 - 15:45",
    "16:00 - 17:45",  # affiché « 16h - 18h » (marge pour les dépassements)
]
JOURS = range(6)  # 0 = lundi … 5 = samedi

# id, nomFr, nomEn, nomAr, bâtiment, étage, capacité, type, x, y
LOCAUX = [
    ("Amphi A", "Amphithéâtre A", "Amphitheater A", "المدرج أ", "Bâtiment Central · Amphis", "RDC", 260, "amphi", 28, 30),
    ("Amphi B", "Amphithéâtre B", "Amphitheater B", "المدرج ب", "Bâtiment Central · Amphis", "RDC", 240, "amphi", 30, 36),
    ("Amphi C", "Amphithéâtre C", "Amphitheater C", "المدرج ج", "Pôle Sciences de la Vie", "RDC", 240, "amphi", 34, 32),
    ("Amphi D", "Amphithéâtre D", "Amphitheater D", "المدرج د", "Pôle Chimie", "RDC", 200, "amphi", 36, 42),
    ("Amphi E", "Amphithéâtre E", "Amphitheater E", "المدرج هـ", "Pôle Sciences", "RDC", 220, "amphi", 25, 26),
    ("Amphi F", "Amphithéâtre F", "Amphitheater F", "المدرج و", "Aile Est", "RDC", 200, "amphi", 46, 38),
    ("Amphi M", "Amphithéâtre M", "Amphitheater M", "المدرج م", "Pôle Multimédia", "RDC", 180, "amphi", 50, 35),
    ("Bloc C · Salle C1", "Bloc C · Salle C1", "Block C · Room C1", "الجناح ج · القاعة C1", "Bloc C", "1er étage", 60, "td", 66, 56),
    ("Bloc C · Salle C2", "Bloc C · Salle C2", "Block C · Room C2", "الجناح ج · القاعة C2", "Bloc C", "1er étage", 60, "td", 68, 58),
    ("Bloc C · Salle C3", "Bloc C · Salle C3", "Block C · Room C3", "الجناح ج · القاعة C3", "Bloc C", "2e étage", 60, "td", 70, 60),
    ("Bloc D · Salle D2", "Bloc D · Salle D2", "Block D · Room D2", "الجناح د · القاعة D2", "Bloc D", "RDC", 50, "td", 74, 44),
    ("Bloc D · Salle D3", "Bloc D · Salle D3", "Block D · Room D3", "الجناح د · القاعة D3", "Bloc D", "RDC", 50, "td", 76, 46),
    ("Bloc D · Salle D4", "Bloc D · Salle D4", "Block D · Room D4", "الجناح د · القاعة D4", "Bloc D", "RDC", 50, "td", 78, 48),
    ("Bloc D · Salle D12", "Bloc D · Salle D12", "Block D · Room D12", "الجناح د · القاعة D12", "Bloc D", "1er étage", 50, "td", 80, 50),
    ("Salle Info 1", "Salle Info 1", "Computer Lab 1", "قاعة المعلوميات 1", "Pôle Informatique", "1er étage", 30, "tp", 56, 62),
    ("Salle Info 2", "Salle Info 2", "Computer Lab 2", "قاعة المعلوميات 2", "Pôle Informatique", "1er étage", 30, "tp", 58, 64),
    ("Salle Info 3", "Salle Info 3", "Computer Lab 3", "قاعة المعلوميات 3", "Pôle Informatique", "1er étage", 30, "tp", 60, 66),
    ("Salle Info 4", "Salle Info 4", "Computer Lab 4", "قاعة المعلوميات 4", "Pôle Informatique", "2e étage", 30, "tp", 62, 68),
    ("Labo Physique", "Laboratoire de physique", "Physics Lab", "مختبر الفيزياء", "Pôle Sciences Physiques", "RDC", 24, "tp", 40, 56),
    ("Labo Chimie", "Laboratoire de chimie", "Chemistry Lab", "مختبر الكيمياء", "Pôle Chimie", "RDC", 24, "tp", 38, 46),
    ("Labo Biologie", "Laboratoire de biologie", "Biology Lab", "مختبر الأحياء", "Pôle Sciences de la Vie", "1er étage", 24, "tp", 32, 36),
]
AMPHIS = [r[0] for r in LOCAUX if r[7] == "amphi"]
CLASSES = [r[0] for r in LOCAUX if r[7] == "td"]
LABOS_INFO = ["Salle Info 1", "Salle Info 2", "Salle Info 3", "Salle Info 4"]

IA = "IA — Intelligence artificielle"
GI = "GI — Génie informatique"
RT = "RT — Réseaux et télécommunications"
MI = "MI — Mathématiques et informatique"
PC = "PC — Physique et chimie"
BG = "BG — Biologie et géologie"

# (filière, semestre) -> groupes
CATALOGUE = {
    IA: {"S3": ["G1", "G2"], "S5": ["G1", "G2", "G3", "G4"], "S6": ["G1", "G2"]},
    GI: {"S3": ["G1", "G2", "G3"], "S5": ["G1", "G2"]},
    RT: {"S3": ["G1", "G2"], "S5": ["G1", "G2", "G3"]},
    MI: {"S3": ["G1", "G2"], "S5": ["G1", "G2"]},
    PC: {"S3": ["G1", "G2"], "S5": ["G1", "G2"]},
    BG: {"S3": ["G1", "G2"], "S5": ["G1", "G2"]},
}

# module = (matière, enseignant, avec TD, avec TP)
INFO_LABS = LABOS_INFO
MODULES = {
    (IA, "S3"): ([("Algorithmique avancée", "Pr. Benkirane", 1, 1), ("Bases de données", "Pr. Zerouali", 1, 1), ("Probabilités et statistiques", "Pr. Haddadi", 1, 0), ("Programmation orientée objet", "Pr. Lahlou", 1, 1), ("Systèmes d'exploitation", "Pr. Tazi", 0, 1)], INFO_LABS),
    (IA, "S5"): ([("Développement mobile", "Pr. Serraji", 1, 1), ("Développement web", "Pr. Alaoui", 1, 1), ("Apprentissage automatique", "Pr. Benkirane", 1, 1), ("Réseaux informatiques", "Pr. Idrissi", 1, 0), ("Bases de données avancées", "Pr. Zerouali", 1, 0)], INFO_LABS),
    (IA, "S6"): ([("Traitement du langage naturel", "Pr. Haddadi", 1, 1), ("Vision par ordinateur", "Pr. Serraji", 1, 1), ("Big Data", "Pr. Zerouali", 1, 1), ("Éthique et intelligence artificielle", "Pr. Lahlou", 0, 0), ("Projet tutoré", "Pr. Tazi", 0, 1)], INFO_LABS),
    (GI, "S3"): ([("Structures de données", "Pr. Chraibi", 1, 1), ("Architecture des ordinateurs", "Pr. Mernissi", 1, 0), ("Bases de données", "Pr. Belhaj", 1, 1), ("Applications web", "Pr. Fassi", 1, 1), ("Mathématiques discrètes", "Pr. Ouazzani", 1, 0)], INFO_LABS),
    (GI, "S5"): ([("Architecture logicielle", "Pr. Chraibi", 1, 0), ("Sécurité applicative", "Pr. Mernissi", 1, 1), ("Cloud computing", "Pr. Belhaj", 1, 1), ("Génie logiciel", "Pr. Fassi", 1, 1), ("Gestion de projet", "Pr. Ouazzani", 0, 0)], INFO_LABS),
    (RT, "S3"): ([("Réseaux locaux", "Pr. Bennani", 1, 1), ("Transmission numérique", "Pr. Sebti", 1, 1), ("Administration des systèmes", "Pr. Kettani", 1, 1), ("Électronique numérique", "Pr. Guessous", 1, 1), ("Traitement du signal", "Pr. Amraoui", 1, 0)], INFO_LABS),
    (RT, "S5"): ([("Réseaux sans fil", "Pr. Bennani", 1, 1), ("Cybersécurité", "Pr. Kettani", 1, 1), ("Télécommunications", "Pr. Sebti", 1, 0), ("Programmation réseau", "Pr. Guessous", 1, 1), ("Systèmes embarqués", "Pr. Amraoui", 0, 1)], INFO_LABS),
    (MI, "S3"): ([("Analyse 3", "Pr. Berrada", 1, 0), ("Algèbre linéaire", "Pr. Cherkaoui", 1, 0), ("Algorithmique", "Pr. Slaoui", 1, 1), ("Probabilités", "Pr. Kabbaj", 1, 0), ("Programmation Python", "Pr. Slaoui", 0, 1)], INFO_LABS),
    (MI, "S5"): ([("Analyse numérique", "Pr. Berrada", 1, 1), ("Optimisation", "Pr. Cherkaoui", 1, 0), ("Théorie des graphes", "Pr. Kabbaj", 1, 0), ("Bases de données", "Pr. Slaoui", 1, 1), ("Statistique inférentielle", "Pr. Tahiri", 1, 1)], INFO_LABS),
    (PC, "S3"): ([("Thermodynamique", "Pr. Lamrani", 1, 1), ("Électromagnétisme", "Pr. Jabri", 1, 1), ("Chimie organique", "Pr. Naciri", 1, 1), ("Mécanique quantique", "Pr. Sqalli", 1, 0), ("Méthodes numériques", "Pr. Jabri", 0, 0)], ["Labo Physique", "Labo Chimie"]),
    (PC, "S5"): ([("Physique du solide", "Pr. Lamrani", 1, 1), ("Chimie analytique", "Pr. Naciri", 1, 1), ("Spectroscopie", "Pr. Sqalli", 1, 1), ("Optique", "Pr. Jabri", 1, 1), ("Chimie des matériaux", "Pr. Naciri", 1, 0)], ["Labo Physique", "Labo Chimie"]),
    (BG, "S3"): ([("Biologie cellulaire", "Pr. Rahmouni", 1, 1), ("Génétique", "Pr. Ghazi", 1, 1), ("Pétrologie", "Pr. Zniber", 1, 1), ("Biostatistique", "Pr. Karimi", 1, 0), ("Écologie générale", "Pr. Ghazi", 0, 1)], ["Labo Biologie", "Labo Chimie"]),
    (BG, "S5"): ([("Physiologie animale", "Pr. Rahmouni", 1, 1), ("Biotechnologie", "Pr. Ghazi", 1, 1), ("Géologie du Maroc", "Pr. Zniber", 1, 1), ("Hydrogéologie", "Pr. Zniber", 1, 0), ("Immunologie", "Pr. Karimi", 1, 1)], ["Labo Biologie", "Labo Chimie"]),
}

# Événements de démonstration : (filière, semestre, groupe, matière, type) -> effet
CHANGEMENT_SALLE = {(IA, "S5", "G1", "Bases de données avancées", "TD")}
ANNULATION = {(GI, "S5", "G1", "Cloud computing", "TD")}


class Occupation:
    """Empêche tout conflit de salle, d'enseignant ou de groupe."""

    def __init__(self):
        self.salles = {}
        self.profs = set()
        self.groupes = set()

    def libre(self, jour, creneau, salle, prof, groupes):
        cle_salle = self.salles.get((jour, creneau, salle))
        if cle_salle is not None:
            return False
        if (jour, creneau, prof) in self.profs:
            return False
        return all((jour, creneau, g) not in self.groupes for g in groupes)

    def prendre(self, jour, creneau, salle, prof, groupes):
        self.salles[(jour, creneau, salle)] = prof
        self.profs.add((jour, creneau, prof))
        self.groupes.update((jour, creneau, g) for g in groupes)


PAS = 7  # pas de décalage ; ajusté par main() jusqu'à trouver une solution


def placer(occ, rang, groupes, prof, salles):
    """Premier (jour, créneau, salle) libre, en partant d'un point décalé."""
    candidats = [(j, c) for j in JOURS for c in range(len(CRENEAUX))
                ]  # samedi inclus
    depart = (rang * PAS) % len(candidats)
    for i in range(len(candidats)):
        jour, creneau = candidats[(depart + i) % len(candidats)]
        for salle in salles:
            if occ.libre(jour, creneau, salle, prof, groupes):
                occ.prendre(jour, creneau, salle, prof, groupes)
                return jour, creneau, salle
    raise RuntimeError("Aucun créneau libre")


def construire():
    occ = Occupation()
    seances, rang = [], 0
    for (filiere, semestre), (modules, labos) in MODULES.items():
        groupes = CATALOGUE[filiere][semestre]
        cle = lambda g: f"{filiere}|{semestre}|{g}"
        for matiere, prof, td, tp in modules:
            rang += 1
            groupes_cle = [cle(g) for g in groupes]
            jour, creneau, salle = placer(occ, rang, groupes_cle, prof, AMPHIS)
            for g in groupes:
                seances.append((filiere, semestre, g, jour, creneau, "CM", matiere, prof, salle, None))
            for g in groupes:
                if td:
                    rang += 1
                    j, c, s = placer(occ, rang, [cle(g)], prof, CLASSES)
                    ancienne = None
                    if (filiere, semestre, g, matiere, "TD") in CHANGEMENT_SALLE:
                        ancienne, s = s, next(
                            r for r in CLASSES
                            if r != s and (j, c, r) not in occ.salles)
                        occ.prendre(j, c, s, prof, [])
                    seances.append((filiere, semestre, g, j, c, "TD", matiere, prof, s, ancienne))
                if tp:
                    rang += 1
                    j, c, s = placer(occ, rang, [cle(g)], prof, labos)
                    seances.append((filiere, semestre, g, j, c, "TP", matiere, prof, s, None))
    return seances


def vers_json(seances):
    ordre = sorted(seances, key=lambda s: (list(CATALOGUE).index(s[0]), s[1], s[2], s[3], s[4]))
    lignes = []
    for f, sem, g, jour, c, typ, mat, prof, salle, ancienne in ordre:
        entree = {"filiere": f, "semestre": sem, "groupe": g, "jour": jour,
                  "horaire": CRENEAUX[c], "type": typ, "matiere": mat,
                  "enseignant": prof, "salle": salle}
        cle = (f, sem, g, mat, typ)
        if ancienne:
            entree["ancienneSalle"] = ancienne
        if cle in ANNULATION:
            entree["annulee"] = True
        lignes.append("    " + json.dumps(entree, ensure_ascii=False))
    # Le plan du campus de l'app a 4 blocs (indices 0 à 3).
    blocs = {"amphi": 0, "td": 3, "tp": 2}
    locaux = [
        {"nom": i, "batiment": b, "etage": e, "capacite": cap,
         "bloc": blocs[t]}
        for i, fr, en, ar, b, e, cap, t, x, y in LOCAUX
    ]
    entete = {"version": 1, "donnees": "demonstration", "catalogue": CATALOGUE, "locaux": locaux}
    texte = json.dumps(entete, ensure_ascii=False, indent=1)
    return texte[:-2] + ',\n "seances": [\n' + ",\n".join(lignes) + "\n ]\n}\n"


def main():
    racine = pathlib.Path(__file__).resolve().parent.parent
    cible = racine / "assets" / "data" / "seed.json"
    cible.parent.mkdir(parents=True, exist_ok=True)
    global PAS
    for PAS in range(1, 60):
        try:
            seances = construire()
            break
        except RuntimeError:
            continue
    else:
        raise RuntimeError("Aucun planning sans conflit trouvé")
    cible.write_text(vers_json(seances), encoding="utf-8")
    json.loads(cible.read_text(encoding="utf-8"))
    print(f"{len(seances)} séances écrites dans {cible}")


if __name__ == "__main__":
    sys.exit(main())
