import 'dart:convert';

import 'package:flutter/services.dart' show ByteData, FontLoader;

import 'ibm_plex_sans_arabic_bold.dart' as plex_bold;
import 'ibm_plex_sans_arabic_medium.dart' as plex_medium;
import 'ibm_plex_sans_arabic_regular.dart' as plex_regular;
import 'ibm_plex_sans_arabic_semibold.dart' as plex_semibold;
import 'manrope_400.dart' as manrope_400;
import 'manrope_500.dart' as manrope_500;
import 'manrope_600.dart' as manrope_600;
import 'manrope_700.dart' as manrope_700;
import 'manrope_800.dart' as manrope_800;

/// Charge les polices de la fiche technique embarquées en base64.
///
/// Fiche technique §1 : Manrope (400–800) pour le français et l'anglais,
/// IBM Plex Sans Arabic (400–700) pour l'arabe. Le chargement passe par
/// [FontLoader] : aucune dépendance réseau, aucun fichier d'actif requis.
///
/// Tout échec est ignoré silencieusement : l'application démarre toujours,
/// avec la police système en repli le cas échéant.
Future<void> chargerPolicesEmbarquees() async {
  final familles = <String, List<String>>{
    'Manrope': [
      manrope_400.kManrope400Base64,
      manrope_500.kManrope500Base64,
      manrope_600.kManrope600Base64,
      manrope_700.kManrope700Base64,
      manrope_800.kManrope800Base64,
    ],
    'IBMPlexSansArabic': [
      plex_regular.kIbmPlexSansArabicRegularBase64,
      plex_medium.kIbmPlexSansArabicMediumBase64,
      plex_semibold.kIbmPlexSansArabicSemiBoldBase64,
      plex_bold.kIbmPlexSansArabicBoldBase64,
    ],
  };

  for (final entree in familles.entries) {
    try {
      final loader = FontLoader(entree.key);
      for (final base64Police in entree.value) {
        try {
          final octets = base64Decode(base64Police);
          loader.addFont(Future<ByteData>.value(ByteData.view(octets.buffer)));
        } catch (_) {
          // Une police illisible ne bloque pas les autres.
        }
      }
      await loader.load();
    } catch (_) {
      // Le démarrage ne doit jamais dépendre des polices.
    }
  }
}
