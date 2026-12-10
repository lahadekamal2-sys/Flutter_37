#!/usr/bin/env python3
"""Génère les modules Dart de polices embarquées pour l'application.

La fiche technique exige les polices Manrope (FR/EN) et IBM Plex Sans
Arabic (AR) disponibles 100 % hors ligne. Les fichiers TTF binaires sont
converties en constantes base64 dans `lib/data/polices/`, chargées au
démarrage par `chargeur_polices.dart` via `FontLoader`.

Usage :
    python3 tool/generer_polices.py <dossier_contenant_les_ttf> [dossier_sortie]

Par défaut : dossier TTF = `assets/fonts`, sortie = `lib/data/polices`.
Sources des polices : https://fonts.google.com (SIL Open Font License).
"""
import base64
import pathlib
import sys

# (fichier ttf, fichier dart, constante, famille, poids, source)
POLICES = [
    (
        "Manrope-400.ttf",
        "manrope_400.dart",
        "kManrope400Base64",
        "Manrope",
        "Regular 400",
        "https://fonts.google.com/specimen/Manrope — SIL Open Font License",
    ),
    (
        "Manrope-500.ttf",
        "manrope_500.dart",
        "kManrope500Base64",
        "Manrope",
        "Medium 500",
        "https://fonts.google.com/specimen/Manrope — SIL Open Font License",
    ),
    (
        "Manrope-600.ttf",
        "manrope_600.dart",
        "kManrope600Base64",
        "Manrope",
        "SemiBold 600",
        "https://fonts.google.com/specimen/Manrope — SIL Open Font License",
    ),
    (
        "Manrope-700.ttf",
        "manrope_700.dart",
        "kManrope700Base64",
        "Manrope",
        "Bold 700",
        "https://fonts.google.com/specimen/Manrope — SIL Open Font License",
    ),
    (
        "Manrope-800.ttf",
        "manrope_800.dart",
        "kManrope800Base64",
        "Manrope",
        "ExtraBold 800",
        "https://fonts.google.com/specimen/Manrope — SIL Open Font License",
    ),
    (
        "IBMPlexSansArabic-Regular.ttf",
        "ibm_plex_sans_arabic_regular.dart",
        "kIbmPlexSansArabicRegularBase64",
        "IBM Plex Sans Arabic",
        "Regular 400",
        "https://fonts.google.com/specimen/IBM+Plex+Sans+Arabic — OFL",
    ),
    (
        "IBMPlexSansArabic-Medium.ttf",
        "ibm_plex_sans_arabic_medium.dart",
        "kIbmPlexSansArabicMediumBase64",
        "IBM Plex Sans Arabic",
        "Medium 500",
        "https://fonts.google.com/specimen/IBM+Plex+Sans+Arabic — OFL",
    ),
    (
        "IBMPlexSansArabic-SemiBold.ttf",
        "ibm_plex_sans_arabic_semibold.dart",
        "kIbmPlexSansArabicSemiBoldBase64",
        "IBM Plex Sans Arabic",
        "SemiBold 600",
        "https://fonts.google.com/specimen/IBM+Plex+Sans+Arabic — OFL",
    ),
    (
        "IBMPlexSansArabic-Bold.ttf",
        "ibm_plex_sans_arabic_bold.dart",
        "kIbmPlexSansArabicBoldBase64",
        "IBM Plex Sans Arabic",
        "Bold 700",
        "https://fonts.google.com/specimen/IBM+Plex+Sans+Arabic — OFL",
    ),
]

ENTETE = """// -----------------------------------------------------------------------------
// FICHIER GÉNÉRÉ — ne pas modifier à la main.
// Régénération : python3 tool/generer_polices.py assets/fonts lib/data/polices
//
// Police : {famille} ({poids})
// Source : {source}
//
// La fiche technique exige ces polices en dur pour un fonctionnement
// 100 % hors ligne : les octets TTF sont embarqués en base64 puis chargés
// au démarrage par `lib/data/polices/chargeur_polices.dart` (FontLoader).
// -----------------------------------------------------------------------------
"""


def genere(dossier_ttf: pathlib.Path, dossier_sortie: pathlib.Path) -> None:
    dossier_sortie.mkdir(parents=True, exist_ok=True)
    for ttf, dart, constante, famille, poids, source in POLICES:
        chemin = dossier_ttf / ttf
        if not chemin.exists():
            print(f"[!] Absent, ignoré : {chemin}")
            continue
        base64_texte = base64.b64encode(chemin.read_bytes()).decode("ascii")
        morceaux = [
            base64_texte[i : i + 120]
            for i in range(0, len(base64_texte), 120)
        ]
        lignes = []
        for i, morceau in enumerate(morceaux):
            prefixe = "    " if i > 0 else ""
            lignes.append(f"{prefixe}'{morceau}'")
        contenu = (
            ENTETE.format(famille=famille, poids=poids, source=source)
            + f"const String {constante} =\n"
            + "\n".join(lignes)
            + ";\n"
        )
        sortie = dossier_sortie / dart
        sortie.write_text(contenu, encoding="utf-8")
        print(
            f"[ok] {sortie}  ({len(base64_texte)} caractères base64, "
            f"{len(chemin.read_bytes())} octets TTF)"
        )


def principal() -> None:
    arguments = sys.argv[1:]
    dossier_ttf = (
        pathlib.Path(arguments[0]) if arguments else pathlib.Path("assets/fonts")
    )
    sortie = (
        pathlib.Path(arguments[1])
        if len(arguments) > 1
        else pathlib.Path("lib/data/polices")
    )
    if not dossier_ttf.exists():
        print(f"Dossier introuvable : {dossier_ttf}")
        sys.exit(1)
    genere(dossier_ttf, sortie)


if __name__ == "__main__":
    principal()
